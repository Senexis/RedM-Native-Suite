-- Native Minigames API, loaded in any resource with:
--     client_script "@native-minigames/client/api.lua"
-- It defines the global NativeMinigames in that resource. The table game HUD
-- shows one table at a time: NativeMinigames.Open("poker") opens it for this
-- resource and gives its handle, whose GetPlayer, GetCommunityCard, GetTotal,
-- GetTimer and GetMenu give the handles of its parts. native-minigames plays no
-- game itself. NativeMinigames.OpenFillet(entity) shows the five finger fillet
-- prop screen's key icons on a prop and gives its handle, whose GetIcon gives
-- the handle of each icon. When native-minigames restarts, we open the table and
-- the prop screen again and give them the keys we set

if NativeMinigames and NativeMinigames.__api then return end

-- The resource we talk to
local CORE <const> = "native-minigames"

-- The events: "start", which this API raises when native-minigames starts again
local EVENTS <const> = { start = true }

NativeMinigames = { __api = true }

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

        error(("[NativeMinigames] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeMinigames",
    namespace = NativeMinigames,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setIfRunning <const> = helpers.SetIfRunning
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch, as in
--- `seat:Update({ state = NativeMinigames.unset })`. A nil leaves the key as is.
NativeMinigames.unset = { __nativeMinigamesUnset = true }

-- The table we opened ({ game, set, limits }, or nil), the keys we set on it by
-- handle id, and the handles we made by id
local opened = nil
local setKeys = {}
local handles = {}

-- The fillet prop screen we opened ({ entity }, or nil), the keys we set on its
-- icons by index, and the handles we made by id
local openedFillet = nil
local filletKeys = {}
local filletHandles = {}

-- How many icons the fillet prop screen has
local FILLET_ICONS <const> = 6

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    unknownMessage = 'The only event is "start". Not listening.',
})

--- Sets one key of a handle in native-minigames, and keeps it for a restart.
---@param id string The handle's id, such as "player2".
---@param key string The key.
---@param value any Its new value; nil gives the key back to its default.
---@return boolean ok
local function setKey(id, key, value)
    if not opened then
        printWarning("This resource has no table open. Ignoring the value.", {
            { "Handle", id },
            { "Key", tostring(key) },
        })
        return false
    end

    local details = { { "Handle", id }, { "Key", tostring(key) } }
    if not setIfRunning("SetKey", details, id, key, value) then return false end

    setKeys[id] = setKeys[id] or {}
    setKeys[id][key] = value
    return true
end

--- Gets one key of a handle as it shows.
---@param id string The handle's id.
---@param key string The key.
---@return any value
local function getKey(id, key)
    if not isRunning() then return nil end
    return getCore():GetKey(id, key)
end

--- Gets the handle of an id, making it the first time.
---@param id string The handle's id.
---@param methods table The named methods of its kind.
---@param fields table? More fields of the handle, such as its index.
---@return table handle
local function getHandle(id, methods, fields)
    if handles[id] then return handles[id] end

    local handle = { __nativeMinigamesHandle = true, id = id }
    for name, value in pairs(fields or {}) do
        handle[name] = value
    end

    handles[id] = setmetatable(handle, { __index = createDynamicIndex(methods) })
    return handles[id]
end

--- Gets how many seats, tokens and rows this resource's open table has.
---@return table? limits
local function getLimits()
    return opened and opened.limits
end

--- Checks an index against one of the open table's limits.
---@param index any The index, from 1.
---@param limit string The limit's name, such as "players".
---@return boolean ok
local function isInLimit(index, limit)
    local limits = getLimits()
    return limits ~= nil and math.type(index) == "integer" and index >= 1 and index <= limits[limit]
end

-- ===================================================================
-- Handles
-- ===================================================================

-- Each kind of handle shares Set, Update and Get; seats and the table add theirs
local Part = {}
local Seat = {}
local Table = {}

--- Sets one key, or several from a table. Nil gives the key back to its default.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Part:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey(self.id, key, value)
end

--- Changes several keys at once. NativeMinigames.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Part:Update(patch)
    return setEach(self, patch)
end

--- Gets one key as it shows. Same as handle:Get<Key>().
---@param key string The key.
---@return any value The value as it shows: the one set, else the key's
--- default; nil for a key the handle doesn't have.
function Part:Get(key)
    return getKey(self.id, key)
end

for _, methods in ipairs({ Seat, Table }) do
    methods.Set = Part.Set
    methods.Update = Part.Update
    methods.Get = Part.Get
end

--- Gets one of the seat's tokens: a card, a domino or a life, in its hand.
---@param index integer From 1 to the game's tokens.
---@return table? token Nil for an index the game doesn't have.
function Seat:GetToken(index)
    if not isInLimit(index, "tokens") then return nil end
    return getHandle(("%s.token%d"):format(self.id, index), Part)
end

--- Gets the token in the seat's second hand, which the HUD shows after the first
--- hand. It is built the first time one of its keys is set.
---@param index integer 1.
---@return table? token Nil for an index the game doesn't have.
function Seat:GetSecondToken(index)
    if not isInLimit(index, "secondTokens") then return nil end
    return getHandle(("%s.second%d"):format(self.id, index), Part)
end

--- Gets the seat's number.
---@return integer index From 1.
function Seat:GetIndex()
    return self.index
end

--- Gets one of the table's seats in the player stack, from the bottom.
---@param index integer From 1 to the game's seats.
---@return table? seat Nil for an index the game doesn't have.
function Table:GetPlayer(index)
    if not isInLimit(index, "players") then return nil end
    return getHandle("player" .. index, Seat, { index = index })
end

--- Gets one of the community cards, the big cards in the totals stack. Only poker
--- has them.
---@param index integer From 1 to 5.
---@return table? card Nil for an index the game doesn't have.
function Table:GetCommunityCard(index)
    if not isInLimit(index, "community") then return nil end
    return getHandle("community" .. index, Part)
end

--- Gets one of the totals stack's rows: a text and an amount, such as the pot.
---@param index integer From 1 to the game's rows.
---@return table? total Nil for an index the game doesn't have.
function Table:GetTotal(index)
    if not isInLimit(index, "totals") then return nil end
    return getHandle("total" .. index, Part)
end

--- Gets the score timer at the top of the screen.
---@return table timer
function Table:GetTimer()
    return getHandle("timer", Part)
end

--- Gets the rules menu, the side menu with the game's rules.
---@return table menu
function Table:GetMenu()
    return getHandle("menu", Part)
end

--- Gets how many seats, tokens and rows the table has.
---@return table? limits { players, tokens, secondTokens, community, totals,
--- sets }, or nil when it isn't open.
function Table:GetLimits()
    return getLimits()
end

--- Gets the table's game.
---@return string? game "poker", "dominoes" or "fillet"; nil when it isn't open.
function Table:GetGame()
    return opened and opened.game
end

--- Closes the table: the HUD and its menu go off the screen.
---@return boolean closed False when the table wasn't open.
function Table:Close()
    return NativeMinigames.Close()
end

-- ===================================================================
-- The Table
-- ===================================================================

--- Opens the table game HUD for this resource, in place of the one it had open.
--- Another resource's open table refuses it.
---@param game string "poker", "dominoes" or "fillet".
---@param set integer? The cards' or dominoes' look; 1 by default.
---@return table? table The table's handle; nil when it was refused.
function NativeMinigames.Open(game, set)
    if not isRunning() then
        printWarning("native-minigames isn't running. Not opening the table.")
        return nil
    end

    local ok, problem = getCore():Open(game, set)
    if not ok then
        printWarning("The table was refused. Not opening it.", {
            { "Game", tostring(game) },
            { "Problem", problem },
        })
        return nil
    end

    opened = { game = game, set = set, limits = getCore():GetLimits() }
    setKeys = {}
    handles = {}
    return getHandle("table", Table)
end

--- Closes this resource's table: the HUD and its menu go off the screen.
---@return boolean closed False when this resource had no table open.
function NativeMinigames.Close()
    if not opened then return false end

    opened = nil
    setKeys = {}
    handles = {}
    if not isRunning() then return true end
    return getCore():Close() == true
end

--- Gets this resource's open table.
---@return table? table Nil when this resource has no table open.
function NativeMinigames.GetTable()
    if not opened then return nil end
    return getHandle("table", Table)
end

--- Gets the table that is open, whichever resource opened it.
---@return table? open { game, set, owner }, or nil when none is.
function NativeMinigames.GetOpen()
    if not isRunning() then return nil end
    return getCore():GetOpen()
end

-- ===================================================================
-- The fillet prop screen
-- ===================================================================

local Fillet = {}
local Icon = {}

--- Gets the fillet handle of an id, making it the first time.
---@param id string "fillet" or "icon<n>".
---@param methods table The named methods of its kind.
---@param fields table? More fields of the handle, such as its index.
---@return table handle
local function getFilletHandle(id, methods, fields)
    if filletHandles[id] then return filletHandles[id] end

    local handle = { __nativeMinigamesHandle = true, id = id }
    for name, value in pairs(fields or {}) do
        handle[name] = value
    end

    filletHandles[id] = setmetatable(handle, { __index = createDynamicIndex(methods) })
    return filletHandles[id]
end

--- Sets one key of an icon, or several from a table. Nil gives the key back to its
--- default.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Icon:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end

    if not openedFillet then
        printWarning("This resource has no fillet prop screen open. Ignoring the value.", {
            { "Icon", self.index },
            { "Key", tostring(key) },
        })
        return false
    end

    local details = { { "Icon", self.index }, { "Key", tostring(key) } }
    if not setIfRunning("SetFilletKey", details, self.index, key, value) then return false end

    filletKeys[self.index] = filletKeys[self.index] or {}
    filletKeys[self.index][key] = value
    return true
end

--- Changes several keys at once. NativeMinigames.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok
function Icon:Update(patch)
    return setEach(self, patch)
end

--- Gets one key as it shows. Same as icon:Get<Key>().
---@param key string The key: "name", "visible" or "pulsing".
---@return any value The value as it shows: the one set, else the key's default.
function Icon:Get(key)
    if not isRunning() then return nil end
    return getCore():GetFilletKey(self.index, key)
end

--- Gets the icon's number.
---@return integer index From 1.
function Icon:GetIndex()
    return self.index
end

--- Gets one of the prop screen's key icons.
---@param index integer From 1 to 6.
---@return table? icon Nil for an index the screen doesn't have.
function Fillet:GetIcon(index)
    if math.type(index) ~= "integer" or index < 1 or index > FILLET_ICONS then return nil end
    return getFilletHandle("icon" .. index, Icon, { index = index })
end

--- Gets the prop the screen shows on.
---@return integer? entity Nil once the screen is closed.
function Fillet:GetEntity()
    return openedFillet and openedFillet.entity
end

--- Closes the prop screen.
---@return boolean closed False when it wasn't open.
function Fillet:Close()
    return NativeMinigames.CloseFillet()
end

--- Opens the five finger fillet prop screen for this resource on a
--- p_fivefingerfillet_rt prop, in place of the one it had open. Another
--- resource's open prop screen refuses it.
---@param entity integer The prop.
---@return table? screen The prop screen's handle; nil when it was refused.
function NativeMinigames.OpenFillet(entity)
    if not isRunning() then
        printWarning("native-minigames isn't running. Not opening the prop screen.")
        return nil
    end

    local ok, problem = getCore():OpenFillet(entity)
    if not ok then
        printWarning("The prop screen was refused. Not opening it.", {
            { "Entity", tostring(entity) },
            { "Problem", problem },
        })
        return nil
    end

    openedFillet = { entity = entity }
    filletKeys = {}
    filletHandles = {}
    return getFilletHandle("fillet", Fillet)
end

--- Closes this resource's prop screen: the icons go off the prop.
---@return boolean closed False when this resource had no prop screen open.
function NativeMinigames.CloseFillet()
    if not openedFillet then return false end

    openedFillet = nil
    filletKeys = {}
    filletHandles = {}
    if not isRunning() then return true end
    return getCore():CloseFillet() == true
end

--- Gets this resource's open prop screen.
---@return table? screen Nil when this resource has none open.
function NativeMinigames.GetFillet()
    if not openedFillet then return nil end
    return getFilletHandle("fillet", Fillet)
end

--- Gets the prop screen that is open, whichever resource opened it.
---@return table? open { entity, owner }, or nil when none is.
function NativeMinigames.GetOpenFillet()
    if not isRunning() then return nil end
    return getCore():GetOpenFillet()
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "start" (native-minigames started again, after this API
--- opened our table again with the keys we set).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@return fun() off Stops listening.
function NativeMinigames.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-minigames and opens our table and prop screen again with
--- the keys we set. A core that already has this resource registered keeps what it
--- has.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(nil, function()
        if opened and getCore():Open(opened.game, opened.set) then
            for id, keys in pairs(setKeys) do
                for key, value in pairs(keys) do
                    getCore():SetKey(id, key, value)
                end
            end
        end

        if openedFillet and getCore():OpenFillet(openedFillet.entity) then
            for index, keys in pairs(filletKeys) do
                for key, value in pairs(keys) do
                    getCore():SetFilletKey(index, key, value)
                end
            end
        end
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE or not register() then return end

    listeners.RunAfter("start", {}, false, "A start handler")
end)

register()
