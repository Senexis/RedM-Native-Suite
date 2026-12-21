-- What the client knows from the server, kept in one store that the menus' rows
-- read: the players (online and recent), each player's stats and record, the
-- bans, the reports, the server state, the resources and the saved places. The
-- server's callbacks answer with patches for it, and polls ask again while a
-- menu that shows the data is on screen

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

-- What the server last said (see the read callbacks in server/*.lua)
-- online: the players on the server
-- recent: the players seen before who are not on the server
-- stats: the { stamina, deadEye, speed } each player last reported, by server id
-- records: each player's record, by key; false for a key the server never saw
-- details: what the game says about each nearby player, by server id
-- bans, reports, resources, places: the lists of each menu
-- server: the server state, false until it comes in
-- now: the server's os.time() when it last sent something with times in it
-- roster: who is online and seen before, as one text (see getRoster), so the
-- player lists rebuild only when someone joins or leaves
Admin.data = NativeShop.CreateStore({
    online = {},
    recent = {},
    stats = {},
    records = {},
    details = {},
    bans = {},
    reports = {},
    resources = {},
    places = {},
    server = false,
    now = 0,
    roster = "",
})

-- The keys of the store whose tables a patch adds to, rather than replacing them
local MERGED_KEYS <const> = { stats = true, records = true }

-- The player whose stats and record a menu read last, which their polls ask for
-- again
local watched = { serverId = nil, key = nil }

--- Checks whether two values hold the same data, table by table.
---@param first any
---@param second any
---@return boolean
local function isSame(first, second)
    if type(first) ~= "table" or type(second) ~= "table" then return first == second end

    for key, value in pairs(first) do
        if not isSame(value, second[key]) then return false end
    end

    for key in pairs(second) do
        if first[key] == nil then return false end
    end

    return true
end

--- Writes a value into a table of the store unless it holds the same data, so
--- the rows that read it update only on a change.
---@param target table The store, or a table in it.
---@param key any The key.
---@param value any The new value.
local function write(target, key, value)
    if not isSame(NativeShop.ToPlain(target)[key], value) then
        target[key] = value
    end
end

--- Gets the players on the server and seen before as one text, which changes only
--- when one joins, leaves or is seen again, not when their position or ping does.
---@param data table The plain data.
---@return string roster
local function getRoster(data)
    local parts = {}
    for _, player in ipairs(data.online) do
        parts[#parts + 1] = tostring(player.serverId)
    end

    parts[#parts + 1] = "|"
    for _, player in ipairs(data.recent) do
        parts[#parts + 1] = player.key
    end

    return table.concat(parts, ",")
end

--- Writes a callback's answer into the store: each key of the patch, adding to
--- the stats and the records.
---@param patch table? The patch, by store key.
function Admin.ApplyPatch(patch)
    if type(patch) ~= "table" then return end

    for key, value in pairs(patch) do
        if MERGED_KEYS[key] and type(value) == "table" then
            for id, entry in pairs(value) do
                write(Admin.data[key], id, entry)
            end
        else
            write(Admin.data, key, value)
        end
    end

    -- The player lists rebuild only when the players on them change
    Admin.data.roster = getRoster(NativeShop.ToPlain(Admin.data))
end

--- Asks the server for data in a thread of its own, and writes the answer into the
--- store. Nothing changes when the server refuses or does not answer.
---@param name string The read callback's name.
---@param ... any Its arguments.
function Admin.Fetch(name, ...)
    if not NativeShop.IsAllowed("admin") then return end

    local arguments = table.pack(...)
    CreateThread(function()
        local ok, patch = NativeShop.Request(name, table.unpack(arguments, 1, arguments.n))
        if ok then
            Admin.ApplyPatch(patch)
        end
    end)
end

--- Calls an action callback, writes the patch it answers with into the store, and
--- returns what a row's handler shows: whether it worked and the text.
---@param name string The action callback's name.
---@param ... any Its arguments.
---@return boolean ok
---@return any text
function Admin.Run(name, ...)
    local ok, text, patch = NativeShop.Request(name, ...)
    if ok then
        Admin.ApplyPatch(patch)
    end

    return ok, text
end

--- Keeps a store key filled from a read callback while a menu on screen reads it.
--- A poll can't wait for the server, so it keeps its value until the answer lands.
---@param key string The store key menus read.
---@param name string The read callback's name.
---@param intervalMs integer How often to ask.
---@param getArgument (fun(): any)? Gets the argument; nothing is asked while nil.
local function pollServer(key, name, intervalMs, getArgument)
    Admin.data:Poll(key, function()
        local argument = getArgument and getArgument()
        if not getArgument or argument ~= nil then
            Admin.Fetch(name, argument)
        end

        return NativeShop.ToPlain(Admin.data)[key]
    end, intervalMs)
end

pollServer("online", "players", Config.refreshMs)
pollServer("reports", "reports", Config.refreshMs)
pollServer("server", "serverState", Config.refreshMs)
pollServer("bans", "bans", Config.refreshMs)
pollServer("resources", "resources", Config.refreshMs)
pollServer("places", "places", Config.refreshMs)
pollServer("stats", "stats", 1000, function()
    return watched.serverId
end)
pollServer("records", "record", Config.refreshMs, function()
    return watched.key
end)

--- Finds an online player in the latest list by server id.
---@param serverId integer The player's server id.
---@return table? player The server's list entry; nil when they are not in it.
function Admin.FindPlayer(serverId)
    for _, player in ipairs(Admin.data.online) do
        if player.serverId == serverId then return player end
    end
end

--- Finds an online player in the latest list by key.
---@param key string The player's key.
---@return table? player
function Admin.FindPlayerByKey(key)
    for _, player in ipairs(Admin.data.online) do
        if player.key == key then return player end
    end
end

--- Gets what the menu shows about an online player. Players nearby are read from
--- the game; far ones from the server's list, which knows less.
---@param player table An entry of the server's list.
---@return table details { you, health, status, distance, meters, position, nearby
--- }
function Admin.GetDetails(player)
    local you = player.serverId == GetPlayerServerId(PlayerId())
    local playerIndex = GetPlayerFromServerId(player.serverId)
    local position = player.position
    local health = player.health
    local status = player.vehicle and NativeShop.GetText("players.status.vehicle") or NativeShop.GetText("players.unknown")
    local nearby = playerIndex ~= -1

    -- Read a player nearby from the game, which knows more
    if nearby then
        local ped = GetPlayerPed(playerIndex)
        position = GetEntityCoords(ped)
        health = Admin.GetPercent(GetEntityHealth(ped), GetEntityMaxHealth(ped)) or health
        if Admin.IsTrue(IsEntityDead(ped)) then
            status = NativeShop.GetText("players.status.dead")
        elseif Admin.IsTrue(IsPedOnMount(ped)) then
            status = NativeShop.GetText("players.status.horseback")
        elseif GetVehiclePedIsIn(ped, false) ~= 0 then
            status = NativeShop.GetText("players.status.vehicle")
        else
            status = NativeShop.GetText("players.status.foot")
        end
    end

    local here = GetEntityCoords(PlayerPedId())
    local meters = #(here - vector3(position.x, position.y, position.z))
    return {
        you = you,
        health = health,
        status = status,
        distance = you and NativeShop.GetText("players.you") or NativeShop.FormatDistance(meters),
        meters = you and 0 or meters,
        position = position,
        nearby = nearby,
    }
end

--- Gets what the game says about every online player, for the details poll.
---@return table details Admin.GetDetails() of each online player, by server id.
local function readDetails()
    local details = {}
    for _, player in ipairs(NativeShop.ToPlain(Admin.data).online) do
        details[player.serverId] = Admin.GetDetails(player)
    end

    return details
end

Admin.data:Poll("details", readDetails, 1000)

--- Gets a player's record, and has it asked for again while a menu that reads it
--- shows.
---@param key string? The player's key.
---@return table|false|nil record False when never seen, nil while it loads.
function Admin.GetRecord(key)
    if not key then return nil end

    watched.key = key
    return Admin.data.records[key]
end

--- Gets the stats another player's client last reported, and has them asked for
--- again while a menu that reads them shows. Your own come from the game.
---@param serverId integer? The player's server id.
---@return table stats { stamina, deadEye, speed }, empty when nothing is known.
function Admin.GetReportedStats(serverId)
    if not serverId then return {} end
    if serverId == GetPlayerServerId(PlayerId()) then return Admin.GetStats() end

    watched.serverId = serverId
    return Admin.data.stats[serverId] or {}
end

-- Ask for the reports once the permission comes in, so the main menu can count
-- them
NativeShop.AddEventHandler("permission", function(event)
    if event.permission == "admin" and event.allowed then
        Admin.Fetch("reports")
    end
end)

-- Stamina, dead eye and speed are known only to this client, so it reports them
RegisterNetEvent(ExampleAdminMenu.NAME .. ":reportStats", function(id)
    TriggerServerEvent(ExampleAdminMenu.NAME .. ":statsReport", id, Admin.GetStats())
end)
