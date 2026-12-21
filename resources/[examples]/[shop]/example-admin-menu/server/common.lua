-- The admin menu's server side, shared parts: who may use it, the callbacks only
-- admins may call, and the data kept between restarts (player records, history,
-- bans, the whitelist, saved places and admins) in data.json in this resource's
-- folder. Each callback checks the ace permission on the server, so a client
-- can't skip it. Give it with `add_ace group.admin adminmenu allow` (or
-- `builtin.everyone` on a test server); the permission's name is in config.lua

local Config <const> = ExampleAdminMenu.Config

---@class AdminServer
---@field data table What is kept between restarts, see DEFAULT_DATA.
---@field startedAt integer The os.time() the server started at, see below.
local AdminServer = {
    data = nil,
    startedAt = os.time(),
}
ExampleAdminMenu.AdminServer = AdminServer

-- When the server started: the server gives no start time, so the first start of
-- this resource stands in for it, kept in the global state, which lasts as long
-- as the server runs. With the resource ensured in server.cfg that is the
-- server's start; a resource started later counts from then
local STARTED_KEY <const> = "exampleAdminMenu:startedAt"
if tonumber(GlobalState[STARTED_KEY]) then
    AdminServer.startedAt = tonumber(GlobalState[STARTED_KEY])
else
    GlobalState:set(STARTED_KEY, AdminServer.startedAt, false)
end

-- How often changed data is saved
local FLUSH_INTERVAL_MS <const> = 5000

-- How often AdminServer.WaitFor checks again
local CHECK_INTERVAL_MS <const> = 50

-- The data file in this resource's folder
local DATA_FILE <const> = "data.json"

--- Gets what the data holds before anything is saved.
---@return table data
local function getDefaultData()
    return {
        -- Every player seen, by their key (see AdminServer.GetKey)
        players = {},
        -- The bans in force, by ban id
        bans = {},
        -- The next ban, history and report id
        nextId = 1,
        -- The whitelist: whether it is on, who is on it, and who asked to join
        whitelist = { enabled = false, allowed = {}, requests = {} },
        -- Whether only admins may join
        locked = false,
        -- The places admins saved, as { label, x, y, z }
        places = {},
        -- The players made admin from the menu, by key
        admins = {},
    }
end

--- Loads the data file, or starts fresh when there is none.
local function loadData()
    local text = LoadResourceFile(GetCurrentResourceName(), DATA_FILE)
    local ok, data = pcall(json.decode, text or "")
    AdminServer.data = getDefaultData()
    if not ok or type(data) ~= "table" then return end

    for key, value in pairs(data) do
        AdminServer.data[key] = value
    end
end

-- Whether the data changed since it was last written
local dirty = false

--- Marks the data as changed; it is written within a few seconds.
function AdminServer.Save()
    dirty = true
end

--- Writes the data file now when it changed.
local function flushData()
    if not dirty then return end

    dirty = false
    SaveResourceFile(
        GetCurrentResourceName(),
        DATA_FILE,
        json.encode(AdminServer.data, {
            indent = true,
        }),
        -1
    )
end

--- Writes the data file now when it changed, such as when this resource stops.
AdminServer.Flush = flushData

loadData()

CreateThread(function()
    while true do
        Wait(FLUSH_INTERVAL_MS)
        flushData()
    end
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        flushData()
    end
end)

--- Gives out the next id for a ban, a history entry or a report.
---@return integer id
function AdminServer.NextId()
    local id = AdminServer.data.nextId
    AdminServer.data.nextId = id + 1
    AdminServer.Save()
    return id
end

--- Checks whether a player may use the admin menu.
---@param player integer|string A server id.
---@return boolean
function AdminServer.IsAllowed(player)
    local result = IsPlayerAceAllowed(tostring(player), Config.permission)
    return result == true or result == 1
end

--- Checks whether a server id is a connected player.
---@param player any The server id a client sent.
---@return boolean
function AdminServer.IsOnline(player)
    return type(player) == "number" and GetPlayerName(tostring(player)) ~= nil
end

--- Gets a player's name.
---@param player integer A server id.
---@return string name
function AdminServer.GetName(player)
    return GetPlayerName(tostring(player)) or AdminServer.Translate("server.player", {
        serverId = player,
    })
end

--- Translates one of this resource's texts into the server's language, for texts
--- the server shows itself, such as kick and ban messages.
---@param key string The text's key in the language files.
---@param values table? The values for the text's placeholders.
---@return string text
function AdminServer.Translate(key, values)
    return exports["native-shop"]:Translate(key, values)
end

--- Gets a player's position as a plain table, which events carry safely.
---@param player integer A server id.
---@return table position { x, y, z }
function AdminServer.GetPosition(player)
    local position = GetEntityCoords(GetPlayerPed(tostring(player)))
    return { x = position.x, y = position.y, z = position.z }
end

--- Gets a player's identifiers by kind, such as { license = "license:abc" }. The
--- ip is left out: admins should not see it, and bans don't use it.
---@param player integer|string A server id, or a connecting player's temp id.
---@return table<string, string> identifiers
function AdminServer.GetIdentifiers(player)
    local identifiers = {}
    for _, identifier in ipairs(GetPlayerIdentifiers(tostring(player)) or {}) do
        local kind = identifier:match("^(%w+):")
        if kind and kind ~= "ip" then
            identifiers[kind] = identifier
        end
    end

    return identifiers
end

--- Gets the key the data keeps a player under: their license, or another
--- identifier when the server gives none.
---@param identifiers table<string, string> From AdminServer.GetIdentifiers.
---@return string? key Nil when the player has no identifier at all.
function AdminServer.GetKey(identifiers)
    if identifiers.license then return identifiers.license end

    local _, first = next(identifiers)
    return first
end

--- Gets a player's record, making one when the player is new.
---@param key string The player's key.
---@param name string? The player's name, for a new record.
---@return table record { name, identifiers, firstSeen, lastSeen, playSeconds,
--- history }
function AdminServer.GetRecord(key, name)
    local players = AdminServer.data.players
    if not players[key] then
        players[key] = {
            name = name or key,
            identifiers = {},
            firstSeen = os.time(),
            lastSeen = os.time(),
            playSeconds = 0,
            history = {},
        }
        AdminServer.Save()
    end

    return players[key]
end

--- Sends every admin on the server an event.
---@param name string The event name.
---@param ... any The event's values.
function AdminServer.TriggerAdmins(name, ...)
    for _, player in ipairs(GetPlayers()) do
        if AdminServer.IsAllowed(player) then
            TriggerClientEvent(name, tonumber(player), ...)
        end
    end
end

-- How often an admin may ask for data the menus show while they are on screen
local READ_LIMIT <const> = { count = 30, perMs = 10000 }

-- How often an admin may do something
local ACTION_LIMIT <const> = { count = 10, perMs = 10000 }

-- What an admin is told when a callback refuses them for the permission
local NO_ACCESS <const> = NativeShop.GetText("common.noAccess", { permission = Config.permission })

-- The admin menu's English texts, for the audit lines; loaded on the first one
local englishTexts = nil

--- Gets a text in English without color tokens, for the server console. Gives
--- nil for a game text or an unknown key.
---@param text any The text.
---@return string? english
local function getEnglishText(text)
    if text == nil then return nil end
    if type(text) ~= "table" then return (tostring(text):gsub("~[^~]*~", "")) end
    if not text.__nativeText then return nil end

    if not englishTexts then
        local source = LoadResourceFile(GetCurrentResourceName(), "locales/en.lua")
        local chunk = source and load(source, "@locales/en.lua", "t", {})
        local ok = false
        local texts = nil
        if chunk then
            ok, texts = pcall(chunk)
        end

        englishTexts = ok and type(texts) == "table" and texts or {}
    end

    -- Find the key, then fill in its values
    local found = englishTexts
    for part in text.__nativeText:gmatch("[^%.]+") do
        found = type(found) == "table" and found[part] or nil
    end

    if type(found) ~= "string" then return nil end

    local values = text.values or {}
    return (found
        :gsub("{([%w_]+)}", function(name)
            return getEnglishText(values[name])
        end)
        :gsub("~[^~]*~", ""))
end

--- Prints an audit line for a call to the server console, as the library does, but
--- with its result in English rather than as a text key.
---@param entry table The library's audit entry: { name, player, playerName,
--- arguments, status, ok, reason }.
function AdminServer.Audit(entry)
    local list = {}
    for index = 1, entry.arguments.n or #entry.arguments do
        list[index] = entry.arguments[index]
    end

    local outcome = entry.status == "ok" and (entry.ok and "ok" or "refused") or entry.status
    local reason = getEnglishText(entry.reason)
    print(("[ExampleAdminMenu] Audit: %s (%d) used %s %s: %s%s"):format(entry.playerName, entry.player, entry.name, #list > 0 and json.encode(list) or "[]", outcome, reason and (" (" .. reason .. ")") or ""))
end

--- Registers a callback only admins may call that gets data for a menu, such as
--- the player list. The handler gets the admin's server id and returns true and
--- what the menu shows.
---@param name string The callback's name.
---@param handler function The handler.
function AdminServer.RegisterRead(name, handler)
    NativeShop.RegisterCallback(name, handler, {
        ace = Config.permission,
        reason = NO_ACCESS,
        rateLimit = READ_LIMIT,
    })
end

--- Registers an audited callback only admins may call that does something, such
--- as a kick. The handler gets the admin's server id and returns ok and a text.
---@param name string The callback's name.
---@param handler function The handler.
---@param rateLimit table? { count, perMs }; 10 calls in 10 seconds when left out.
function AdminServer.RegisterAction(name, handler, rateLimit)
    NativeShop.RegisterCallback(name, handler, {
        ace = Config.permission,
        reason = NO_ACCESS,
        rateLimit = rateLimit or ACTION_LIMIT,
        audit = AdminServer.Audit,
    })
end

--- Waits until a check passes or the time runs out, as a callback waiting for a
--- client does.
---@param check fun(): boolean The check.
---@param timeoutMs integer The longest to wait, in ms.
---@return boolean passed Whether the check passed in time.
function AdminServer.WaitFor(check, timeoutMs)
    local deadline = GetGameTimer() + timeoutMs
    while not check() do
        if GetGameTimer() >= deadline then return false end
        Wait(CHECK_INTERVAL_MS)
    end

    return true
end
