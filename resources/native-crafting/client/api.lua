-- Native Crafting API, loaded in any resource with:
--     client_script "@native-crafting/client/api.lua"
-- It defines the global NativeCrafting in that resource. The menu a resource opens
-- is its own: its recipes are copied into native-crafting, each a handle with a
-- setter for every key the menu shows (craftable, crafts, an ingredient's have and
-- enough ...), and its onCraft stays here, where native-crafting calls our
-- dispatcher to run it. A craft changes nothing in the menu: onCraft sets what
-- changed. Call Open from a thread: it waits for the pictures

if NativeCrafting and NativeCrafting.__api then return end

-- The resource we talk to
local CORE <const> = "native-crafting"

-- The events, and those that have a before phase
local EVENTS <const> = {
    open = true,
    close = true,
    category = true,
    focus = true,
    variant = true,
    crafted = true,
}
local CANCELABLE <const> = { open = true }

NativeCrafting = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeCrafting] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeCrafting",
    namespace = NativeCrafting,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local printError <const> = helpers.PrintError
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch:
--- `recipe:Update({ tip = NativeCrafting.unset })`. A nil in a patch leaves the key
--- as it is; recipe:Set(key, nil) clears it too.
NativeCrafting.unset = { __nativeCraftingUnset = true }

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    cancelable = CANCELABLE,
    listening = "phase",
    unknownMessage = "The crafting menu has no event by this name. Not listening.",
    beforeMessage = 'Only "open" has a "before" phase. Not listening.',
})

-- The onCraft of the menu this resource opened, and the recipes of the menu this
-- resource opened last (definitions by id, in order, and their handles)
local craftHandler = nil
local definitions = {}
local order = {}
local handles = {}

--- Copies a value deeply, leaving functions out.
---@param value any
---@return any
local function copy(value)
    if type(value) == "function" then return nil end
    if type(value) ~= "table" then return value end

    local result = {}
    for key, entry in pairs(value) do
        result[key] = copy(entry)
    end

    return result
end

--- Marks a game text, by key or hash, for any text of a recipe, an ingredient, a
--- tab or a reason. The game's tab titles are known only by hash.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeCrafting.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Opening
-- ===================================================================

--- Keeps the recipes this resource gave, for their handles.
---@param recipes any The recipes, as Open takes them.
local function keepRecipes(recipes)
    definitions = {}
    order = {}
    handles = {}
    for _, recipe in ipairs(type(recipes) == "table" and recipes or {}) do
        if type(recipe) == "table" and recipe.id ~= nil and not definitions[tostring(recipe.id)] then
            definitions[tostring(recipe.id)] = copy(recipe)
            order[#order + 1] = tostring(recipe.id)
        end
    end
end

--- Opens the crafting menu; call it from a thread. onCraft gets each craft in a
--- thread of its own while the menu is hidden, and returns false and a reason to
--- refuse it (without one, every craft is refused).
---@param options table recipes, onCraft, title, categories, category,
--- craftableOnly, emptyTip, the four prompt keys and interrupts (see Recipes).
---@return boolean ok
---@return string? reason Why it didn't open: "stopped", "open", "disabled",
--- "empty" (no recipe to show), "canceled", "busy" or an interrupt's reason.
function NativeCrafting.Open(options)
    if not isRunning() then return false, "stopped" end
    if type(options) ~= "table" then
        printWarning("NativeCrafting.Open needs an options table with recipes. Not opening.")
        return false, "empty"
    end

    if options.onCraft ~= nil and type(options.onCraft) ~= "function" then
        printWarning("onCraft is a function. Opening without it, so nothing can be crafted.")
    end

    local ok, reason = getCore():Open(copy(options))
    if ok then
        craftHandler = type(options.onCraft) == "function" and options.onCraft or nil
        keepRecipes(options.recipes)
    end

    return ok, reason
end

--- Closes the crafting menu.
function NativeCrafting.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether a crafting menu is open, whichever resource opened it.
---@return boolean open
function NativeCrafting.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Replaces the recipes of the menu this resource opened.
---@param recipes table[] The recipes, as Open takes them.
---@return boolean ok False when the menu isn't open or another resource opened it.
function NativeCrafting.SetRecipes(recipes)
    if not isRunning() or getCore():SetRecipes(copy(recipes)) ~= true then return false end

    keepRecipes(recipes)
    return true
end

-- ===================================================================
-- Recipes & the Menu
-- ===================================================================

local Recipe = {}
local RecipeMetatable = { __index = createDynamicIndex(Recipe) }
local Menu = {}
local menuHandle = setmetatable({
    __nativeCraftingMenu = true,
}, {
    __index = createDynamicIndex(Menu),
})
local menuKeys = {}

-- The menu's keys
local MENU_KEYS <const> = {
    title = true,
    emptyTip = true,
    filterPrompt = true,
    effectsPrompt = true,
    quantityPrompt = true,
    variantsPrompt = true,
}

--- Sends a recipe's changed keys to native-crafting, warning when it refused them.
---@param id string The recipe's id.
---@param patch table Key -> new value, NativeCrafting.unset clearing one.
---@return boolean ok
local function sendKeys(id, patch)
    if not isRunning() or not getCore():IsOpen() then return true end

    local ok, problem = getCore():SetRecipeKeys(id, copy(patch))
    if not ok and problem then
        printWarning("A recipe's keys were refused. Ignoring them.", {
            { "Recipe", id },
            { "Problem", problem },
        })
    end

    return ok == true
end

--- Sets one key of the recipe, or several from a table, and the menu shows it at
--- once. Same as recipe:Set<Key>(value), such as SetCraftable; nil clears a key.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when native-crafting refused it.
function Recipe:Set(key, value)
    if type(key) == "table" then return self:Update(key) end

    return self:Update({ [key] = value == nil and NativeCrafting.unset or value })
end

--- Changes several keys of the recipe at once. NativeCrafting.unset clears one.
---@param patch table Key -> new value; an id in it is refused.
---@return boolean ok False when the patch has an id or was refused.
function Recipe:Update(patch)
    local definition = definitions[self.id]
    if not definition or type(patch) ~= "table" then return false end
    if patch.id ~= nil then
        printWarning("A recipe's id can't change. Ignoring it.", { { "Recipe", self.id } })
        return false
    end

    if not sendKeys(self.id, patch) then return false end

    for key, value in pairs(patch) do
        if value == NativeCrafting.unset then
            definition[key] = nil
        else
            definition[key] = copy(value)
        end
    end

    return true
end

--- Gets one key of the recipe, as this resource set it. Same as recipe:Get<Key>().
---@param key string The key.
---@return any value
function Recipe:Get(key)
    local definition = definitions[self.id]
    return definition and copy(definition[key])
end

--- Gets the handle of a recipe of the menu this resource opened last.
---@param id any The recipe's id.
---@return table? recipe Nil when that menu has no such recipe.
function NativeCrafting.GetRecipe(id)
    id = tostring(id)
    if not definitions[id] then return nil end

    handles[id] = handles[id] or setmetatable({
        __nativeCraftingRecipe = true,
        id = id,
    }, RecipeMetatable)
    return handles[id]
end

--- Gets the handles of every recipe of the menu this resource opened last, in the
--- order given.
---@return table[] recipes
function NativeCrafting.GetRecipes()
    local recipes = {}
    for _, id in ipairs(order) do
        recipes[#recipes + 1] = NativeCrafting.GetRecipe(id)
    end

    return recipes
end

--- Sets one key of the menu, or several from a table. Same as
--- menu:Set<Key>(value), such as SetTitle or SetFilterPrompt (false hides it).
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Menu:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    if not MENU_KEYS[key] then
        printWarning("The menu has no such key. Ignoring it.", {
            { "Key", tostring(key) },
        })
        return false
    end

    menuKeys[key] = value
    if isRunning() and getCore():IsOpen() then
        if key == "title" then
            getCore():SetTitle(copy(value))
        elseif key == "emptyTip" then
            getCore():SetEmptyTip(copy(value))
        else
            getCore():SetPrompt(key, value)
        end
    end

    return true
end

--- Changes several keys of the menu at once. NativeCrafting.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Menu:Update(patch)
    local ok = true
    for key, value in pairs(type(patch) == "table" and patch or {}) do
        if not self:Set(key, value ~= NativeCrafting.unset and value or nil) then
            ok = false
        end
    end

    return ok
end

--- Gets one key of the menu, as this resource set it. Same as menu:Get<Key>().
---@param key string The key.
---@return any value
function Menu:Get(key)
    return copy(menuKeys[key])
end

--- Gets the handle of the menu this resource opens, for its keys that aren't a
--- recipe's: title, emptyTip and the four prompt keys.
---@return table menu The handle, with Set, Update, Get and Set<Key>/Get<Key>.
function NativeCrafting.GetMenu()
    return menuHandle
end

--- Turns native-crafting's debug printing on or off, as the native_crafting_debug
--- convar does.
---@param on boolean True turns debug warnings on.
function NativeCrafting.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to a crafting menu event: "open", "close", "category", "focus",
--- "variant" or "crafted". A "before" handler ("open" only) cancels by returning
--- false or calling event:Cancel(), and must not wait.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@param options table? phase ("before" or "after") and allResources.
---@return fun() off Stops listening.
function NativeCrafting.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local off = listeners.Add(name, handler, options.phase, options.allResources == true)
    return off
end

--- Copies an event from native-crafting for handlers: a recipe of this resource's
--- menu becomes its handle; another resource's (heard with allResources) stays its
--- id.
---@param event table? The event.
---@param scope string "own" or "all".
---@return table event
local function completeEvent(event, scope)
    local complete = copy(event or {})
    if complete.recipe ~= nil and scope == "own" then
        complete.recipe = NativeCrafting.GetRecipe(complete.recipe) or complete.recipe
    end

    return complete
end

--- Runs onCraft in a thread of its own and gives native-crafting its answer. An
--- error answers false.
---@param serial integer The craft's number.
---@param event table The craft.
---@return boolean asked Whether this resource has an onCraft.
local function runCraft(serial, event)
    local handler = craftHandler
    if not handler then return false end

    CreateThread(function()
        local ran, ok, reason = pcall(handler, completeEvent(event, "own"))
        if not ran then
            printError("onCraft", ok)
            ok = false
            reason = nil
        end

        if isRunning() then
            getCore():FinishCraft(serial, ok ~= false, reason)
        end
    end)

    return true
end

--- Runs what native-crafting asks of this resource.
---@param message table { call = "event" | "before" | "craft", name, event, all,
--- serial }.
---@return any result False from "before" when a handler canceled the event;
--- whether "craft" was taken.
local function dispatch(message)
    -- Whose things the event is about: our own become handles for the handlers
    local scope = message.all and "all" or "own"

    -- Happens after an event, for our listeners
    if message.call == "event" then
        if message.name == "close" and not message.all then
            craftHandler = nil
        end

        listeners.RunAfter(message.name, function()
            return completeEvent(message.event, scope)
        end, message.all)

    -- Happens before a cancelable event; the handlers run at once and may cancel it
    elseif message.call == "before" then
        return listeners.RunBefore(message.name, completeEvent(message.event, scope), message.all)

    -- The player crafted in the menu we opened
    elseif message.call == "craft" then
        return runCraft(message.serial, message.event)
    end

    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-crafting and tells it which events we listen to, as after
--- it restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, listeners.ResendListening)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE then
        register()
    end
end)

register()
