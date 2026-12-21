-- Native Shelf client API, loaded in any resource with:
--     client_script "@native-shelf/client/api.lua"
-- It defines the global NativeShelf in that resource. The game's store shelves
-- show prompts on a shelf item only when a script answers for it: each item added
-- here is a handle with a setter for every key the prompts and the examine card
-- read. The player's buy, steal, take, examine and put back arrive as events;
-- native-shelf charges, gives and adds bounty for nothing. When native-shelf
-- restarts, we give it our items and mode again

if NativeShelf and NativeShelf.__clientApi then return end

-- The resource we talk to
local CORE <const> = "native-shelf"

-- The events: the shelves', and "start", which this API raises when native-shelf
-- starts again
local EVENTS <const> = {
    examine = true,
    putBack = true,
    buy = true,
    take = true,
    steal = true,
    start = true,
}

NativeShelf = { __clientApi = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: the load guard
        -- reports that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeShelf] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeShelf",
    namespace = NativeShelf,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setKey <const> = helpers.SetThroughCore
local registerWithCore <const> = helpers.Register

-- Our event listeners; "start" is raised here, not by native-shelf
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    localEvents = { start = true },
    listening = "name",
    unknownMessage = "The shelves have no event by this name. Not listening.",
})

--- Clears a key when it is the value in Update, as in
--- `item:Update({ ammo = NativeShelf.unset })`.
NativeShelf.unset = { __nativeShelfUnset = true }

-- The items we added, by id, with the keys we set on them, and the mode we set
local added = {}
local ownMode = nil

-- ===================================================================
-- Items
-- ===================================================================

local Item = {}
local ItemMetatable = { __index = createDynamicIndex(Item) }

--- Gets the handle of an item.
---@param id integer The item's id.
---@return table item
local function getItemHandle(id)
    return setmetatable({ __nativeShelfItem = true, id = id }, ItemMetatable)
end

--- Adds a shelf item, or sets keys on one already added. The game shows its
--- prompts once an item is added; it goes away when this resource stops.
---@param item string|integer The item's name, such as "consumable_bread_roll",
--- or hash.
---@param keys table? Any item key.
---@return table? item The item's handle; nil when it was refused (a warning
--- says why) or native-shelf doesn't run.
function NativeShelf.AddItem(item, keys)
    if not isRunning() then return nil end

    local id, problem = getCore():AddItem(item, keys)
    if not id then
        helpers.PrintWarning("A shelf item was refused. Ignoring it.", {
            { "Item", tostring(item) },
            { "Problem", problem },
        })
        return nil
    end

    added[id] = added[id] or { item = item, keys = {} }
    for key, value in pairs(keys or {}) do
        added[id].keys[key] = value
    end

    return getItemHandle(id)
end

--- Gets the handle of an item any resource added.
---@param item string|integer The item's name or hash.
---@return table? item Nil when no resource added it.
function NativeShelf.GetItem(item)
    if not isRunning() then return nil end

    local id = getCore():FindItem(item)
    return id and getItemHandle(id) or nil
end

--- Gets the handles of every item, whichever resource added it.
---@return table[] items The item handles; empty when native-shelf doesn't run.
function NativeShelf.GetItems()
    local items = {}
    if not isRunning() then return items end

    for _, id in ipairs(getCore():GetItemIds()) do
        items[#items + 1] = getItemHandle(id)
    end

    return items
end

--- Removes every item this resource added.
---@return integer count How many were removed.
function NativeShelf.ClearItems()
    added = {}
    if not isRunning() then return 0 end
    return getCore():ClearItems()
end

--- Sets one key of the item, or several from a table. Same as
--- `item:Set<Key>(value)`, such as `item:SetPrice(0.5)` or `item:SetAmmo(...)`.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; nil gives the key back to its default.
---@return boolean ok False when it was refused or the item was removed.
function Item:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    local ok = setKey("SetItemKey", {
        { "Item", self.id },
        { "Key", key },
    }, self.id, key, value)
    if ok and added[self.id] then
        added[self.id].keys[key] = value
    end

    return ok
end

--- Changes several keys of the item at once. NativeShelf.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function Item:Update(patch)
    return setEach(self, patch)
end

--- Gets one key of the item as it shows. Same as `item:Get<Key>()`.
---@param key string The key.
---@return any value Nil when the item was removed.
function Item:Get(key)
    if not isRunning() then return nil end
    return getCore():GetItemKey(self.id, key)
end

--- Removes the item, so the game shows no prompt on it.
---@return boolean removed False when it was removed already.
function Item:Remove()
    added[self.id] = nil
    return isRunning() and getCore():RemoveItem(self.id) == true
end

--- Checks whether the item is still added.
---@return boolean exists False when it was removed or native-shelf doesn't run.
function Item:Exists()
    return isRunning() and getCore():HasItem(self.id) == true
end

-- ===================================================================
-- The Store Mode
-- ===================================================================

--- Sets the store mode the player is in: "buy" (Browse and Buy prompts, and the
--- examine card), "steal" (Steal prompts), or nil for Take.
---@param mode string? "buy", "steal" or nil.
---@return boolean ok False when it was refused.
function NativeShelf.SetMode(mode)
    if not isRunning() then
        ownMode = mode
        return true
    end

    local ok = setKey("SetMode", { { "Mode", tostring(mode) } }, mode)
    if ok then
        ownMode = mode
    end

    return ok
end

--- Gets the store mode, whichever resource set it.
---@return string? mode "buy", "steal", or nil for none.
function NativeShelf.GetMode()
    if not isRunning() then return nil end
    return getCore():GetMode()
end

--- Turns native-shelf's debug printing on or off, as the native_shelf_debug
--- convar does.
---@param on boolean True turns debug mode on.
function NativeShelf.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "examine", "putBack", "buy", "take", "steal" or "start"
--- (native-shelf restarted, after this API gave it our items and mode again).
--- The shelf events carry `item` (the handle) and `entity`; buy, take and steal
--- add `quantity`, `examined`, `price` and `gold`.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event, in a thread of its own.
---@return fun() off Stops listening.
function NativeShelf.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

--- Completes an event from native-shelf with the item's handle.
---@param event table? The event: item as an id, entity, and for a take its
--- quantity, examined, price and gold.
---@return table completed The event the handler gets.
local function completeEvent(event)
    local completed = {}
    for key, value in pairs(event or {}) do
        completed[key] = value
    end

    if completed.item then
        completed.item = getItemHandle(completed.item)
    end

    return completed
end

--- Runs what native-shelf asks of this resource.
---@param message table { call = "event", name, event }.
local function dispatch(message)
    if message.call ~= "event" then return nil end
    listeners.RunAfter(message.name, completeEvent(message.event))
    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-shelf, tells it which events we listen to, and gives it
--- our items and mode again, as after it restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        listeners.ResendListening()
        for _, entry in pairs(added) do
            getCore():AddItem(entry.item, entry.keys)
        end

        if ownMode then
            getCore():SetMode(ownMode)
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE and register() then
        listeners.RunAfter("start", {})
    end
end)

register()
