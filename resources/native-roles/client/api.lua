-- Native Roles client API, loaded in any resource with:
--     client_script "@native-roles/client/api.lua"
-- It defines the global NativeRoles in that resource. The app shows role cards
-- and each role's page of ranks and kit items, each a handle with a setter for
-- every property the game's UI reads. What the player does (unlock a role,
-- claim, buy or take a kit item with tokens) arrives as an event with the
-- handles, and changes nothing until a handler sets it, so XP, ranks, money and
-- saving are your own. Call Open from a thread: it waits for the cards' pictures

if NativeRoles and NativeRoles.__clientApi then return end

-- The resource we talk to
local CORE <const> = "native-roles"

-- The events: the app's, and "start", which this API raises when native-roles
-- starts again
local EVENTS <const> = {
    open = true,
    close = true,
    focus = true,
    page = true,
    unlock = true,
    claim = true,
    buy = true,
    tokens = true,
    start = true,
}

NativeRoles = { __clientApi = true }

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

        error(("[NativeRoles] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeRoles",
    namespace = NativeRoles,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setKey <const> = helpers.SetThroughCore
local registerWithCore <const> = helpers.Register

-- Our event listeners; "start" is raised here, not by native-roles
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    localEvents = { start = true },
    listening = "name",
    unknownMessage = "The role progression app has no event by this name. Not listening.",
})

--- Marks a text the game already has, by its text key, for any text of a role,
--- rank or kit item.
---@param key string The game's text key.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeRoles.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Opening
-- ===================================================================

--- Opens the role progression app on the role cards, or on one role's page. Call
--- it from a thread: it waits for the cards' pictures.
---@param options table? role (the role whose page shows first) and interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "noRoles",
--- "unknownRole", "busy", "stopped" or an interrupt's name.
function NativeRoles.Open(options)
    if not isRunning() then return false, "stopped" end
    return getCore():Open(options)
end

--- Closes the role progression app.
function NativeRoles.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether the role progression app is open.
---@return boolean
function NativeRoles.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Turns native-roles' debug printing on or off, as the native_roles_debug convar
--- does.
---@param on boolean
function NativeRoles.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Roles
-- ===================================================================

local Role = {}
local Rank = {}
local Item = {}
local RoleMetatable = { __index = createDynamicIndex(Role) }
local RankMetatable = { __index = createDynamicIndex(Rank) }
local ItemMetatable = { __index = createDynamicIndex(Item) }

--- Gets the handle of a role.
---@param id string The role's id.
---@return table role
local function getRoleHandle(id)
    return setmetatable({ __nativeRole = true, id = id }, RoleMetatable)
end

--- Gets the handle of one of a role's ranks.
---@param id string The role's id.
---@param number integer The rank.
---@return table rank
local function getRankHandle(id, number)
    return setmetatable({ __nativeRoleRank = true, role = id, number = number }, RankMetatable)
end

--- Gets the handle of a kit item.
---@param id string The role's id.
---@param itemId string The item's id.
---@return table item
local function getItemHandle(id, itemId)
    return setmetatable({ __nativeRoleItem = true, role = id, id = itemId }, ItemMetatable)
end

--- Adds a role, or replaces the one with its id. It goes away when this resource
--- stops.
---@param definition table id, any role key, ranks and kit (see Roles).
---@return table? role The role's handle; nil when the definition was refused.
function NativeRoles.AddRole(definition)
    if not isRunning() then return nil end
    if not setKey("AddRole", {
        { "Role", type(definition) == "table" and definition.id },
    }, definition) then
        return nil
    end

    return getRoleHandle(definition.id)
end

--- Gets a role's handle.
---@param id string The role's id.
---@return table? role Nil when there is no such role.
function NativeRoles.GetRole(id)
    if not isRunning() or not getCore():HasRole(id) then return nil end
    return getRoleHandle(id)
end

--- Gets every role's handle, in the order the cards show.
---@return table[] roles
function NativeRoles.GetRoles()
    local roles = {}
    if not isRunning() then return roles end

    for _, id in ipairs(getCore():GetRoleIds()) do
        roles[#roles + 1] = getRoleHandle(id)
    end

    return roles
end

--- Sets one key of the role, or several from a table. Same as
--- role:Set<Key>(value), such as SetLocked, SetRank or SetProgress.
---@param key string|table The role key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Role:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey("SetRoleKey", { { "Role", self.id }, { "Key", key } }, self.id, key, value)
end

--- Changes several keys of the role at once.
---@param patch table Key -> new value.
function Role:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the role. Same as role:Get<Key>().
---@param key string The role key.
---@return any value
function Role:Get(key)
    if not isRunning() then return nil end
    return getCore():GetRoleKey(self.id, key)
end

--- Gets the handle of one of the role's ranks.
---@param number integer The rank, from 1 to the end of the last tab of five.
---@return table? rank Nil when the role has no such rank.
function Role:GetRank(number)
    if not isRunning() or math.type(number) ~= "integer" then return nil end
    if number < 1 or number > getCore():GetRankCount(self.id) then return nil end
    return getRankHandle(self.id, number)
end

--- Adds a kit item to the role, or replaces the one with its id.
---@param definition table id, rank (whose tab shows it) and any kit item key.
---@return table? item The item's handle; nil when the definition was refused.
function Role:AddKitItem(definition)
    if not setKey("AddKitItem", {
        { "Role", self.id },
        { "Item", type(definition) == "table" and definition.id },
    }, self.id, definition) then
        return nil
    end

    return getItemHandle(self.id, definition.id)
end

--- Gets the handle of one of the role's kit items.
---@param id string The item's id.
---@return table? item Nil when there is no such item.
function Role:GetKitItem(id)
    if not isRunning() or not getCore():HasKitItem(self.id, id) then return nil end
    return getItemHandle(self.id, id)
end

--- Gets the handles of the role's kit items, in the order they were added.
---@return table[] items
function Role:GetKitItems()
    local items = {}
    if not isRunning() then return items end

    for _, id in ipairs(getCore():GetKitItemIds(self.id)) do
        items[#items + 1] = getItemHandle(self.id, id)
    end

    return items
end

--- Shows the game's rank-up toast for a rank of the role. Its prompt opens the
--- role's page on that rank.
---@param number integer The rank.
---@return boolean shown
function Role:ShowRankUp(number)
    return isRunning() and getCore():ShowRankUp(self.id, number) == true
end

--- Removes the role.
---@return boolean removed
function Role:Remove()
    return isRunning() and getCore():RemoveRole(self.id) == true
end

--- Sets one key of the rank, or several from a table. Same as
--- rank:Set<Key>(value), such as SetStatus ("complete", "current" or "locked").
---@param key string|table The rank key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Rank:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey("SetRankKey", {
        { "Role", self.role },
        { "Rank", self.number },
        { "Key", key },
    }, self.role, self.number, key, value)
end

--- Changes several keys of the rank at once.
---@param patch table Key -> new value.
function Rank:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the rank. Same as rank:Get<Key>().
---@param key string The rank key.
---@return any value
function Rank:Get(key)
    if not isRunning() then return nil end
    return getCore():GetRankKey(self.role, self.number, key)
end

--- Gets the handle of the rank's role.
---@return table role
function Rank:GetRole()
    return getRoleHandle(self.role)
end

--- Sets one key of the kit item, or several from a table. Same as
--- item:Set<Key>(value), such as SetPrice ({} to claim, { cash } or { gold }).
---@param key string|table The kit item key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Item:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey("SetItemKey", {
        { "Role", self.role },
        { "Item", self.id },
        { "Key", key },
    }, self.role, self.id, key, value)
end

--- Changes several keys of the kit item at once.
---@param patch table Key -> new value.
function Item:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the kit item. Same as item:Get<Key>().
---@param key string The kit item key.
---@return any value
function Item:Get(key)
    if not isRunning() then return nil end
    return getCore():GetItemKey(self.role, self.id, key)
end

--- Gets the handle of the kit item's role.
---@return table role
function Item:GetRole()
    return getRoleHandle(self.role)
end

--- Removes the kit item from its role.
---@return boolean removed
function Item:Remove()
    return isRunning() and getCore():RemoveKitItem(self.role, self.id) == true
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "open", "close", "focus", "page", "unlock", "claim",
--- "buy", "tokens" or "start" (native-roles restarted: add your roles again). An
--- action's event changes nothing itself: set what changed, or call
--- event:Refuse(text).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event, in a thread of its own.
---@return fun() off Stops listening.
function NativeRoles.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

--- Completes an event from native-roles with handles.
---@param event table The event: role and item as ids, rank as a number.
---@return table completed The event the handler gets.
local function completeEvent(event)
    local completed = {}
    for key, value in pairs(event or {}) do
        completed[key] = value
    end

    if event.role then
        completed.role = getRoleHandle(event.role)
        if event.rank then
            completed.rank = getRankHandle(event.role, event.rank)
        end
        if event.item then
            completed.item = getItemHandle(event.role, event.item)
        end
    end

    local serial = event.serial
    completed.serial = nil
    completed.Refuse = function(_, text)
        if serial and isRunning() then
            getCore():Refuse(serial, text)
        end
    end

    return completed
end

--- Runs what native-roles asks of this resource.
---@param message table { call = "event", name, event }.
local function dispatch(message)
    if message.call ~= "event" then return nil end
    listeners.RunAfter(message.name, completeEvent(message.event))
    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-roles and tells it which events we listen to, as
--- after it restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, listeners.ResendListening)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE and register() then
        listeners.RunAfter("start", {})
    end
end)

register()
