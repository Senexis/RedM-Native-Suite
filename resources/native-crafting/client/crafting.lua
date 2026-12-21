-- Opening and closing the game's crafting app, and what happens while it is open:
-- one loop each frame reads its UI events (a new filter tab, a recipe focused or
-- accepted) and the menu's prompts, keeps the controls the game's menu blocks from
-- acting, notices when the player left, and closes it on the suite's interrupts. A
-- craft hides the menu as the game does, asks the resource that opened it, and
-- brings the menu back with the keys that resource set meanwhile: the menu changes
-- nothing on its own answer

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Bind <const> = NativeLib.Bind
local App <const> = NativeLib.App
local Flow <const> = NativeLib.Flow
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local Prompts <const> = NativeLib.Prompts
local AppSession <const> = NativeLib.AppSession
local Config <const> = NativeCrafting.Config
local Recipes <const> = NativeCrafting.Recipes
local MenuPrompts <const> = NativeCrafting.MenuPrompts
local Render <const> = NativeCrafting.Render

---@class Crafting
---@field session table? The open menu; nil while it is shut.
---@field opening boolean Whether an open is loading the texts and pictures.
local Crafting = {
    session = nil,
    opening = false,
}
NativeCrafting.Crafting = Crafting

-- The UI app, its state machine and the channel its events come on
local APP <const> = "CRAFTING"
local MACHINE <const> = `CRAFTING`
local CHANNEL <const> = `CRAFTING_MENU`

-- The UI events, and the hash a row's accept carries
local ITEM_FOCUSED <const> = Util.GetHash("ITEM_FOCUSED")
local ITEM_SELECTED <const> = Util.GetHash("ITEM_SELECTED")
local TAB_PAGE_INCREMENT <const> = Util.GetHash("TAB_PAGE_INCREMENT")
local TAB_PAGE_DECREMENT <const> = Util.GetHash("TAB_PAGE_DECREMENT")
local ITEM_EVENT <const> = Util.GetHash("CRAFTING_MENU_ITEM_EVENT")

-- The game's crafting sounds
local SOUNDSET <const> = "SSCRFT_Sounds"

-- The game's six filter tabs, in order; their titles are known by hash only. An
-- open's categories option picks or adds tabs
local GameText <const> = Text.GetGameText
local CATEGORIES <const> = {
    { id = "provisions", label = GameText(0x6B08D2D2) },
    { id = "tonics", label = GameText(0x1B7C9613) },
    { id = "ammo", label = GameText(0x0C8C162E) },
    { id = "weapons", label = GameText(0xB97E3F47) },
    { id = "hunting", label = GameText(0x622D0829) },
    { id = "horse_care", label = GameText(0xCC4E59CD) },
}

-- The tab of recipes that name none
local DEFAULT_CATEGORY <const> = "provisions"

-- The optional prompts, by the menu key that hides one
local PROMPT_KEYS <const> = {
    filter = "filterPrompt",
    effects = "effectsPrompt",
    quantity = "quantityPrompt",
    variants = "variantsPrompt",
}

-- The texture dictionaries every open loads: the game's item icons
local DICTS <const> = { "inventory_items", "inventory_items_mp" }

-- The text block with the menu's texts (the tabs, prompts and tips: CAMP_REC_*,
-- CRFT_ING_*), which the game's crafting script loads before it opens the menu
local TEXT_BLOCKS <const> = { "CAMP" }

-- How long opening waits for the pictures, and a transition for the state machine
local LOAD_WAIT_MS <const> = 3000
local TRANSITION_WAIT_MS <const> = 1000

-- The controls the game's crafting menu keeps from acting while it is open
local BLOCKED_CONTROLS <const> = {
    `INPUT_ATTACK`,
    `INPUT_ATTACK2`,
    `INPUT_MELEE_ATTACK`,
    `INPUT_OPEN_SATCHEL_MENU`,
    `INPUT_PLAYER_MENU`,
    `INPUT_OPEN_JOURNAL`,
    `INPUT_MULTIPLAYER_INFO`,
    `INPUT_MOVE_LR`,
    `INPUT_MOVE_UD`,
    `INPUT_OPEN_WHEEL_MENU`,
    `INPUT_QUICK_EQUIP_ITEM`,
    `INPUT_TOGGLE_HOLSTER`,
}

-- The number of the last craft asked of a resource
local craftSerial = 0

-- The menu's app session, made below
local appSession

--- Plays one of the game's crafting sounds, when the config allows.
---@param name string
local function playSound(name)
    if Config.sounds ~= false then
        Prompts.PlaySound(name, SOUNDSET)
    end
end

-- ===================================================================
-- What the menu shows
-- ===================================================================

--- Gets the current tab's id.
---@param session table
---@return string? id
local function getCategoryId(session)
    local category = session.categories[session.current]
    return category and category.id
end

--- Gets the tab a recipe shows under.
---@param recipe table
---@return string id
local function getRecipeCategory(recipe)
    return recipe.category or DEFAULT_CATEGORY
end

--- Gets the tabs of an open: the categories option (ids of the game's tabs, or
--- tables of their own, which visible = false leaves out) or the game's six. A
--- recipe whose tab isn't among them shows under the first.
---@param option any The open's categories option.
---@param recipes table[]
---@return table[] categories { id, label }
local function readCategories(option, recipes)
    local byId = {}
    for _, category in ipairs(CATEGORIES) do
        byId[category.id] = category
    end

    local categories = {}
    local entries = CATEGORIES
    if type(option) == "table" then
        entries = option
    end

    for _, entry in ipairs(entries) do
        local category = type(entry) == "table" and entry or byId[entry]
        if type(category) == "table" and category.id ~= nil and category.visible ~= false then
            categories[#categories + 1] = {
                id = category.id,
                label = category.label or tostring(category.id),
            }
        end
    end

    if #categories == 0 then
        categories[1] = { id = DEFAULT_CATEGORY, label = Text.GetGameText("RECIPES") }
    end

    -- Give recipes of an unknown tab the first
    local known = {}
    for _, category in ipairs(categories) do
        known[category.id] = true
    end

    for _, recipe in ipairs(recipes) do
        if not known[getRecipeCategory(recipe)] then
            recipe.category = categories[1].id
        end
    end

    return categories
end

--- Gets the recipes the current tab shows: with Craftable Only, those the resource
--- set craftable.
---@param session table
---@return table[] recipes
local function getShown(session)
    local categoryId = getCategoryId(session)
    local recipes = {}
    for _, recipe in ipairs(session.recipes) do
        if getRecipeCategory(recipe) == categoryId and (not session.craftableOnly or recipe.craftable) then
            recipes[#recipes + 1] = recipe
        end
    end

    return recipes
end

--- Starts or stops the game's preview of how the focused recipe's item changes the
--- cores.
---@param session table
---@param recipe table? Nil stops it.
local function setPreview(session, recipe)
    if session.previewing then
        StopItemPreview()
        session.previewing = false
    end

    if not recipe or not recipe.preview or not recipe.itemDatabase then return end

    StartItemPreview(joaat(recipe.itemDatabase), recipe.preview == "horse" and 2 or 1)
    session.previewing = true
end

--- Checks whether the focused recipe has an Effects page.
---@param recipe table?
---@return boolean
local function hasEffectsPage(recipe)
    return recipe ~= nil and (recipe.description ~= nil or recipe.preview ~= nil)
end

--- Shows the prompts for the focused recipe.
---@param session table
local function showPrompts(session)
    local recipe = session.focused and session.focused.recipe
    local prompts = {}
    for name, key in pairs(PROMPT_KEYS) do
        prompts[name] = session.menuKeys[key]
    end
    local batching = session.batching and recipe ~= nil and Recipes.CanBatch(recipe)

    MenuPrompts.Show("leave", {})
    MenuPrompts.Show("craft", {
        label = Recipes.GetPromptLabel(recipe, recipe and Recipes.GetCraftCount(recipe, batching) or 1),
        enabled = recipe ~= nil and recipe.craftable,
    })
    MenuPrompts.Show("filter", prompts.filter ~= false and {
        label = Text.GetGameString(session.craftableOnly and "CAMP_REC_ALL" or "CAMP_REC_AVL", ""),
    } or nil)
    MenuPrompts.Show("variants", (prompts.variants ~= false and recipe and #recipe.variants > 1) and {} or nil)
    MenuPrompts.Show("effects", (prompts.effects ~= false and hasEffectsPage(recipe)) and {
        label = Text.GetGameString(session.effectsPage and "INGREDIENTS" or "INFO", ""),
    } or nil)
    MenuPrompts.Show("quantity", (prompts.quantity ~= false and recipe and Recipes.CanBatch(recipe)) and {} or nil)
    session.promptsShown = next(MenuPrompts.prompts) ~= nil
end

--- Writes the focused recipe's ingredients, variant counter, tip and page, and its
--- prompts.
---@param session table
local function showFocused(session)
    local focused = session.focused
    local recipe = focused and focused.recipe
    if not recipe then
        setPreview(session, nil)
        Render.Ingredients(nil)
        Render.Variant(0, 0)
        Render.Page(false)
        local emptyTip = session.emptyTip and Text.ToString(session.emptyTip) or Text.GetGameString("CRFT_NO_REC_TIP", "")
        Render.Tip(#session.rows == 0 and emptyTip or "")

        -- A new tab with recipes focuses its first one a moment later: prompts
        -- already shown keep their state until then, so they don't flicker
        if #session.rows == 0 or not session.promptsShown then
            showPrompts(session)
        end

        return
    end

    local count = Recipes.GetCraftCount(recipe, session.batching and Recipes.CanBatch(recipe))
    Render.Ingredients(Recipes.GetLines(recipe, count))
    Render.Variant(recipe.variant, #recipe.variants, recipe.variantVisible, recipe.variantText)
    Render.Tip(focused.result or Recipes.GetTip(recipe))

    local effects = session.effectsPage and hasEffectsPage(recipe)
    Render.Page(effects, recipe.description, recipe.preview)
    setPreview(session, effects and recipe or nil)
    showPrompts(session)
end

--- Writes the current tab's rows again, keeping the focused recipe when it still
--- shows.
---@param session table
local function drawRows(session)
    local recipes = getShown(session)
    session.rows = recipes
    Render.Recipes(recipes)

    local focused = session.focused
    local focusedId = focused and focused.recipe.id
    session.focused = nil
    for index, recipe in ipairs(recipes) do
        if recipe.id == focusedId then
            session.focused = { recipe = recipe, index = index, result = focused.result }
        end
    end

    showFocused(session)
end

--- Writes what changed after the recipes' keys changed: the rows in place when the
--- same recipes still show, else the whole tab.
---@param session table
local function refresh(session)
    local recipes = getShown(session)
    local same = #recipes == #session.rows
    for index, recipe in ipairs(recipes) do
        same = same and session.rows[index].id == recipe.id
    end

    if not same then
        drawRows(session)
        return
    end

    session.rows = recipes
    for index, recipe in ipairs(recipes) do
        Render.rows[index].recipe = recipe
        Render.UpdateRow(index)
    end

    if session.focused then
        session.focused.recipe = recipes[session.focused.index]
    end

    showFocused(session)
end

-- ===================================================================
-- Crafting
-- ===================================================================

--- Asks the state machine for a transition, waiting a little for it to take
--- requests.
---@param transition string "FOCUS_CAMERA" or "RESTORE_MENU".
---@return boolean requested
local function requestTransition(transition)
    Util.WaitFor(function()
        return Flow.CanRequestTransition(MACHINE)
    end, TRANSITION_WAIT_MS)

    return Flow.RequestTransition(MACHINE, transition)
end

--- Checks whether the session ended or is closing, so a craft's answer is moot.
---@param session table
---@return boolean
local function hasEnded(session)
    return Crafting.session ~= session or appSession:GetCloseReason() ~= nil
end

--- Asks the resource that opened the menu to craft, and waits for its answer. A
--- missing handler, or no answer in time, counts as a failed craft.
---@param session table
---@param recipe table
---@param details table The craft's event.
---@return table answer { ok, reason }.
local function askToCraft(session, recipe, details)
    craftSerial = craftSerial + 1
    session.craft = { serial = craftSerial, answer = nil }
    local asked = Consumers.Call(session.owner, {
        call = "craft",
        serial = craftSerial,
        event = Util.Copy(details),
    })

    if asked ~= true then
        Util.DebugWarn(session.owner, "The crafting menu was opened without onCraft, so nothing can be crafted.", {
            { "Recipe", recipe.id },
        })
        session.craft = nil
        return { ok = false }
    end

    Util.WaitFor(function()
        return session.craft.answer ~= nil or hasEnded(session)
    end, Config.craftTimeoutMs or 30000)

    local answer = session.craft.answer
    session.craft = nil
    if not answer and not hasEnded(session) then
        Util.Warn("onCraft didn't answer in time. The craft counts as failed.", {
            { "Resource", session.owner },
            { "Recipe", recipe.id },
        })
    end

    return answer or { ok = false }
end

--- Crafts the focused recipe: hides the menu, asks the resource that opened it and
--- brings the menu back, with the error tip when it said no. Runs in a thread.
---@param session table
local function craft(session)
    local focused = session.focused
    local recipe = focused and focused.recipe
    if not recipe or session.crafting then return end

    if not recipe.craftable then
        Prompts.PlaySound("NAV_ERROR", "HUD_SHOP_SOUNDSET")
        return
    end

    local count = Recipes.GetCraftCount(recipe, session.batching and Recipes.CanBatch(recipe))
    local details = {
        recipe = recipe.id,
        item = recipe.item,
        variant = recipe.variant,
        count = count,
        amount = recipe.amount * count,
        ingredients = Recipes.GetTotals(recipe, count),
    }

    -- Hide the menu while the craft plays, as the game does
    session.crafting = true
    focused.result = nil
    setPreview(session, nil)
    MenuPrompts.HideAll()
    requestTransition("FOCUS_CAMERA")

    -- Ask the resource that opened the menu, and wait for its answer
    local answer = askToCraft(session, recipe, details)
    if hasEnded(session) then
        session.crafting = false
        return
    end

    -- The answer: the event, or the error tip. What the craft changed is the
    -- resource's to set
    if answer.ok then
        Consumers.Emit(session.owner, "crafted", details)
    else
        Prompts.PlaySound("NAV_ERROR", "HUD_SHOP_SOUNDSET")
        local reason = answer.reason ~= nil and Text.ToString(answer.reason) or Text.GetGameString("CRFT_ING_NEED", "")
        focused.result = Text.ToErrorText(reason)
    end

    -- Bring the menu back with the keys set meanwhile
    requestTransition("RESTORE_MENU")
    session.crafting = false
    refresh(session)
end

--- Takes the answer of the resource that opened the menu to a craft.
---@param resource string The resource that answered.
---@param serial integer The craft's number.
---@param ok any Whether it crafted: anything but false is yes.
---@param reason any Why not, as text.
function Crafting.FinishCraft(resource, serial, ok, reason)
    local session = Crafting.session
    if not session or not session.craft or session.owner ~= resource or session.craft.serial ~= serial then
        return
    end

    session.craft.answer = { ok = ok ~= false, reason = reason }
end

-- ===================================================================
-- Changes from the resource that opened it
-- ===================================================================

--- Replaces the recipes of the open menu, when the resource opened it.
---@param resource string
---@param list any
---@return boolean ok
function Crafting.SetRecipes(resource, list)
    local session = Crafting.session
    if not session or session.owner ~= resource then return false end

    session.definitions = type(list) == "table" and list or {}
    Crafting.Reload(session)
    return true
end

--- Reads the open menu's recipe definitions again, keeping the tab and each
--- recipe's variant, and writes what changed.
---@param session table
function Crafting.Reload(session)
    local current = getCategoryId(session)
    local variants = {}
    for _, recipe in ipairs(session.recipes) do
        variants[recipe.id] = recipe.variant
    end

    session.recipes = Recipes.Read(session.definitions, session.owner)
    for _, recipe in ipairs(session.recipes) do
        recipe.variant = math.min(variants[recipe.id] or 1, #recipe.variants)
    end

    session.categories = readCategories(session.categoryOption, session.recipes)
    session.current = 1
    for index, category in ipairs(session.categories) do
        if category.id == current then
            session.current = index
        end
    end

    if session.launched and not session.crafting then
        Render.Filter(session.categories, session.current)
        refresh(session)
    end
end

--- Checks whether a value is the API's marker that clears a key.
---@param value any
---@return boolean
local function isUnset(value)
    return type(value) == "table" and value.__nativeCraftingUnset == true
end

--- Changes keys of one recipe of the open menu, when the resource opened it.
---@param resource string
---@param id any The recipe's id.
---@param patch any Key -> new value; the unset value clears one.
---@return boolean ok
---@return string? problem
function Crafting.SetRecipeKeys(resource, id, patch)
    local session = Crafting.session
    if not session or session.owner ~= resource then
        return false, "the crafting menu isn't open, or another resource opened it"
    end
    if type(patch) ~= "table" then return false, "the keys are a table" end

    local definition = nil
    for _, entry in ipairs(session.definitions) do
        if type(entry) == "table" and tostring(entry.id) == tostring(id) then
            definition = entry
        end
    end

    if not definition then return false, ("the menu has no recipe %q"):format(tostring(id)) end

    for key, value in pairs(patch) do
        if key == "id" then return false, "a recipe's id can't change" end
        if isUnset(value) then
            value = nil
        end

        definition[key] = value
    end

    Crafting.Reload(session)
    return true
end

--- Changes the header's title of the open menu, when the resource opened it.
---@param resource string
---@param title any The text; nil for the game's ("Crafting").
---@return boolean ok
function Crafting.SetTitle(resource, title)
    local session = Crafting.session
    if not session or session.owner ~= resource then return false end

    Render.Title(title or Text.GetGameText("CRAFTING"))
    return true
end

--- Shows or hides one of the open menu's optional prompts, when the resource
--- opened it.
---@param resource string
---@param key string filterPrompt, effectsPrompt, quantityPrompt or variantsPrompt.
---@param on boolean? False hides the prompt; nil shows it where it applies.
---@return boolean ok
function Crafting.SetPrompt(resource, key, on)
    local session = Crafting.session
    if not session or session.owner ~= resource then return false end

    if on ~= nil then
        on = on == true
    end

    session.menuKeys[key] = on
    showPrompts(session)
    return true
end

--- Changes the tip of the open menu while it has no recipes, when the resource
--- opened it.
---@param resource string
---@param text any The text; nil for the game's.
---@return boolean ok
function Crafting.SetEmptyTip(resource, text)
    local session = Crafting.session
    if not session or session.owner ~= resource then return false end

    session.emptyTip = text
    showFocused(session)
    return true
end

-- ===================================================================
-- UI events and prompts
-- ===================================================================

--- Handles the player moving to another filter tab.
---@param session table
local function onTabChanged(session)
    session.current = Util.Clamp(Render.GetFilterIndex(), 1, #session.categories)
    Render.Filter(session.categories, session.current)
    session.focused = nil
    drawRows(session)
    Consumers.Emit(session.owner, "category", { category = getCategoryId(session) })
end

--- Handles a row the player moved to.
---@param session table
---@param event table The UI event.
local function onFocused(session, event)
    local index = Render.FindRow(event.datastore)
    local recipe = index and session.rows[index]
    if not recipe then return end

    if not session.focused or session.focused.recipe ~= recipe then
        session.focused = { recipe = recipe, index = index }
        Consumers.Emit(session.owner, "focus", { recipe = recipe.id })
    end

    showFocused(session)
end

--- Handles one UI event.
---@param event table The UI event, as NativeLib.UiEvents gives it.
local function handleEvent(event)
    local session = Crafting.session
    if not session or session.crafting then return end

    if event.event == TAB_PAGE_INCREMENT or event.event == TAB_PAGE_DECREMENT then
        onTabChanged(session)
    elseif event.event == ITEM_FOCUSED then
        onFocused(session, event)
    elseif event.event == ITEM_SELECTED and event.hash == ITEM_EVENT then
        CreateThread(function()
            craft(session)
        end)
    end
end

--- Moves the focused recipe to its next or previous variant.
---@param session table
---@param step integer 1 or -1.
local function changeVariant(session, step)
    local focused = session.focused
    local recipe = focused and focused.recipe
    if not recipe or #recipe.variants <= 1 then return end

    recipe.variant = Util.Wrap(recipe.variant + step, #recipe.variants)
    focused.result = nil
    playSound(step < 0 and "Nav_Left" or "Nav_Right")
    Render.UpdateRow(focused.index)
    showFocused(session)
    Consumers.Emit(session.owner, "variant", { recipe = recipe.id, variant = recipe.variant })
end

--- Reads the menu's prompts.
---@param session table
local function readPrompts(session)
    if MenuPrompts.WasUsed("leave") then
        appSession:Close("back")
    elseif MenuPrompts.WasUsed("craft") then
        CreateThread(function()
            craft(session)
        end)
    elseif MenuPrompts.WasUsed("filter") then
        session.craftableOnly = not session.craftableOnly
        playSound("toggle_craftable_all")
        drawRows(session)
    elseif MenuPrompts.WasUsed("variants", 0) then
        changeVariant(session, -1)
    elseif MenuPrompts.WasUsed("variants", 1) then
        changeVariant(session, 1)
    elseif MenuPrompts.WasUsed("effects") then
        session.effectsPage = not session.effectsPage
        playSound("toggle_ingredients_effects")
        showFocused(session)
    elseif MenuPrompts.WasUsed("quantity") then
        session.batching = not session.batching
        playSound("toggle_craftable_all")
        showFocused(session)
    end
end

-- ===================================================================
-- The loop while it is open
-- ===================================================================

--- Ends the session after the app closed, and tells everyone.
---@param reason string Why it closed.
local function finish(reason)
    local session = Crafting.session
    if not session then return end

    setPreview(session, nil)
    MenuPrompts.Stop()
    Render.Clear()
    Crafting.session = nil
    Consumers.Emit(session.owner, "close", { reason = reason })
    TriggerEvent(NativeCrafting.NAME .. ":closed", reason)
end

--- Keeps the controls the game's crafting menu blocks from acting this frame.
local function blockControls()
    for _, control in ipairs(BLOCKED_CONTROLS) do
        DisableControlAction(0, control, false)
    end
end

--- Runs every frame while the menu is open, after the app session's checks.
local function tick()
    local session = Crafting.session
    if Config.blockControls then
        blockControls()
    end

    if not session.crafting then
        readPrompts(session)
    end
end

-- The menu's UI events, prompts and interrupts, every frame while it is open
appSession = AppSession.Create({
    name = "crafting",
    app = APP,
    channel = CHANNEL,
    onEvent = handleEvent,
    onFrame = tick,
    onClosing = function(reason)
        if reason == "back" then
            playSound("Exit")
        end
    end,
    onFinish = finish,
})

--- Loads the menu's texts and the pictures of an open's recipes and ingredients.
--- Only a thread can wait.
---@param recipes table[]
local function load(recipes)
    Text.RequestBlocks(TEXT_BLOCKS)
    local dicts = {}
    for _, dict in ipairs(DICTS) do
        dicts[dict] = true
    end

    for _, recipe in ipairs(recipes) do
        Bind.RequestImages(recipe.image, dicts)
        for _, variant in ipairs(recipe.variants) do
            for _, ingredient in ipairs(variant) do
                Bind.RequestImages(ingredient.image, dicts)
            end
        end
    end

    local missing = Bind.WaitForDicts(dicts, LOAD_WAIT_MS)
    if #missing > 0 then
        Util.DebugWarn(NativeLib.RESOURCE, "Some pictures didn't load in time and may show blank at first:", {
            { "Dictionaries", table.concat(missing, ", ") },
        })
    end

    if not Text.LoadBlocks(TEXT_BLOCKS, LOAD_WAIT_MS) then
        Util.DebugWarn(NativeLib.RESOURCE, "The game's crafting texts didn't load in time, so some may be blank.", {
            { "Text blocks", table.concat(TEXT_BLOCKS, ", ") },
        })
    end
end

--- Finds the place of a tab, the first tab when none has that id.
---@param categories table[]
---@param id string? The tab's id.
---@return integer index
local function findCategoryIndex(categories, id)
    local found = 1
    for index, category in ipairs(categories) do
        if category.id == id then
            found = index
        end
    end

    return found
end

--- Builds the session of an open crafting menu.
---@param owner string The resource that opens it.
---@param options table The open's options.
---@param recipes table[] The recipes, read.
---@param categories table[] The tabs.
---@param current integer The tab to open on.
---@return table session
local function createSession(owner, options, recipes, categories, current)
    return {
        owner = owner,
        recipes = recipes,
        definitions = type(options.recipes) == "table" and options.recipes or {},
        categoryOption = options.categories,
        categories = categories,
        current = current,
        craftableOnly = options.craftableOnly == true,
        menuKeys = {
            filterPrompt = options.filterPrompt,
            effectsPrompt = options.effectsPrompt,
            quantityPrompt = options.quantityPrompt,
            variantsPrompt = options.variantsPrompt,
        },
        emptyTip = options.emptyTip,
        effectsPage = false,
        batching = false,
        rows = {},
    }
end

--- Opens the crafting menu for a resource. Call it from a thread: it waits for the
--- pictures.
---@param owner string The resource opening it, which answers its crafts.
---@param options table? title, recipes, categories, category,
--- craftableOnly, interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "empty",
--- "canceled", "busy" or an interrupt's reason.
function Crafting.Open(owner, options)
    options = type(options) == "table" and options or {}
    if Crafting.session or Crafting.opening then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end

    local recipes = Recipes.Read(options.recipes, owner)
    if #recipes == 0 then return false, "empty" end

    local categories = readCategories(options.categories, recipes)
    local current = findCategoryIndex(categories, options.category)
    local details = { category = categories[current].id }
    if not Consumers.Check(owner, "open", details) then return false, "canceled" end

    Crafting.opening = true
    load(recipes)
    Crafting.opening = false
    if Crafting.session then return false, "open" end

    local session = createSession(owner, options, recipes, categories, current)
    Crafting.session = session

    -- Fill the datastore before the app reads it, as the game's script does
    Render.Init(options.title or Text.GetGameText("CRAFTING"))
    Render.Filter(categories, current)
    drawRows(session)

    if not App.Launch(APP) then
        Crafting.session = nil
        Render.Clear()
        return false, "busy"
    end

    session.launched = true
    MenuPrompts.Start()
    showFocused(session)
    playSound("Craft_Items_Enter")
    appSession:Begin(enabled)
    Consumers.Emit(owner, "open", details)
    TriggerEvent(NativeCrafting.NAME .. ":opened", Util.Copy(details))
    return true
end

--- Closes the crafting menu.
---@param reason string? Why: "script" by default.
function Crafting.Close(reason)
    appSession:Close(reason)
end

--- Checks whether the crafting menu is open.
---@return boolean
function Crafting.IsOpen()
    return Crafting.session ~= nil
end

--- Closes the crafting menu at once, as when the resource stops. The app closes
--- even when this copy of the resource didn't open it, such as one left running by
--- a copy that stopped.
function Crafting.CloseNow()
    appSession:CloseNow()
end

--- Closes the menu when the resource that opened it stops.
---@param resource string
function Crafting.OnResourceStop(resource)
    local session = Crafting.session
    if session and session.owner == resource then
        appSession:Close("stopped")
    end
end
