-- The player list and every action that reaches another player: healing,
-- teleports, freezing, spectating, trolls, weapons, messages and announcements

local AdminServer <const> = ExampleAdminMenu.AdminServer
local Config <const> = ExampleAdminMenu.Config

-- The trolls a client may be sent
local TROLLS <const> = {
    drunk = true,
    high = true,
    fire = true,
    lightning = true,
    attack = true,
    everyone = true,
    ragdoll = true,
    buck = true,
    stamina = true,
    heaven = true,
    cuff = true,
    invisible = true,
    haunt = true,
    scare = true,
    kill = true,
    bolas = true,
}

-- The os.time() each player joined at, by server id
local joined = {}

-- Each player's key in the data, by server id
local keys = {}

-- The players frozen now, by server id
local frozen = {}

-- Where each player was when they were last brought, as { x, y, z }, by server id
local broughtFrom = {}

-- The state bag key that holds when a player joined. It lives with the player's
-- connection, so their session keeps its start when this resource restarts
local JOINED_KEY <const> = "exampleAdminMenu:joinedAt"

-- The global state key that holds the most players online at once, kept for as
-- long as the server runs
local PEAK_KEY <const> = "exampleAdminMenu:peak"

--- Counts the players online now towards the most at once.
local function updatePeak()
    local peak = math.max(tonumber(GlobalState[PEAK_KEY]) or 0, #GetPlayers())
    GlobalState:set(PEAK_KEY, peak, false)
end

--- Starts a player's record for this session: their name, identifiers and join
--- time. A player on before this resource restarted keeps their session.
---@param player integer The player's server id.
local function startSession(player)
    local state = Player(player).state
    local joinedAt = tonumber(state[JOINED_KEY])
    if not joinedAt then
        joinedAt = os.time()
        state:set(JOINED_KEY, joinedAt, false)
    end

    joined[player] = joinedAt
    local identifiers = AdminServer.GetIdentifiers(player)
    local key = AdminServer.GetKey(identifiers)
    keys[player] = key
    updatePeak()
    if not key then return end

    local record = AdminServer.GetRecord(key, AdminServer.GetName(player))
    record.name = AdminServer.GetName(player)
    record.identifiers = identifiers
    record.lastSeen = os.time()

    -- The session this resource left open when it stopped goes on
    if record.openSession and record.openSession.start == joinedAt then
        record.openSession = nil
    end

    AdminServer.Save()
end

--- Ends a player's session: adds its length to their play time.
---@param player integer The player's server id.
local function endSession(player)
    local key = keys[player]
    local record = key and AdminServer.data.players[key]
    if record then
        record.playSeconds = (record.playSeconds or 0) + os.time() - (joined[player] or os.time())
        record.lastSeen = os.time()
        record.openSession = nil
        AdminServer.Save()
    end

    joined[player] = nil
    keys[player] = nil
    frozen[player] = nil
    broughtFrom[player] = nil
end

-- Pick up the players already on, then count the play time of those who left
-- while this resource was stopped, up to when it stopped
for _, player in ipairs(GetPlayers()) do
    startSession(tonumber(player))
end

for _, record in pairs(AdminServer.data.players) do
    local open = record.openSession
    if open then
        record.playSeconds = (record.playSeconds or 0) + math.max(0, (open["until"] or open.start) - open.start)
        record.openSession = nil
        AdminServer.Save()
    end
end

AddEventHandler("playerJoining", function()
    startSession(source)
end)

AddEventHandler("playerDropped", function()
    endSession(source)
end)

-- When this resource stops, the sessions stay open in the data: they go on when
-- it starts again, and a player who left meanwhile gets the time up to now
AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    local now = os.time()
    for player, joinedAt in pairs(joined) do
        local record = keys[player] and AdminServer.data.players[keys[player]]
        if record then
            record.openSession = { start = joinedAt, ["until"] = now }
            record.lastSeen = now
        end
    end

    AdminServer.Save()
    AdminServer.Flush()
end)

--- Gets an online player's key in the data.
---@param player integer The player's server id.
---@return string? key
function AdminServer.GetPlayerKey(player)
    return keys[player]
end

--- Gets how long a player has been on this session, in seconds.
---@param player integer The player's server id.
---@return integer seconds
function AdminServer.GetSessionSeconds(player)
    return os.time() - (joined[player] or os.time())
end

--- Gets the most players online at once since the server started (since this
--- resource first started, when it came later).
---@return integer peak
function AdminServer.GetPeak()
    return tonumber(GlobalState[PEAK_KEY]) or #GetPlayers()
end

--- Counts the warnings, kicks, bans and notes in a player's history.
---@param key string? The player's key.
---@return table counts { warn, kick, ban, note }
function AdminServer.CountHistory(key)
    local counts = { warn = 0, kick = 0, ban = 0, note = 0 }
    local record = key and AdminServer.data.players[key]
    for _, entry in ipairs(record and record.history or {}) do
        counts[entry.kind] = (counts[entry.kind] or 0) + 1
    end

    return counts
end

--- Gets the player list as the menu's store keeps it: online and recent players.
--- Far players are unknown to the client, so their position and health come here.
---@return table patch { online, recent, now }
function AdminServer.GetPlayersPatch()
    local online = {}
    local onlineKeys = {}
    for _, player in ipairs(GetPlayers()) do
        local serverId = tonumber(player)
        local ped = GetPlayerPed(player)
        local maxHealth = GetEntityMaxHealth(ped)
        local key = keys[serverId]
        onlineKeys[key or ""] = true
        online[#online + 1] = {
            serverId = serverId,
            key = key,
            name = GetPlayerName(player),
            position = AdminServer.GetPosition(serverId),
            health = maxHealth > 0 and math.floor(GetEntityHealth(ped) / maxHealth * 100 + 0.5) or nil,
            vehicle = GetVehiclePedIsIn(ped, false) ~= 0,
            session = AdminServer.GetSessionSeconds(serverId),
            frozen = frozen[serverId] == true,
            brought = broughtFrom[serverId] ~= nil,
            admin = AdminServer.IsAllowed(serverId),
            ping = GetPlayerPing(player),
        }
    end

    -- The players seen before, last seen first
    local recent = {}
    for key, record in pairs(AdminServer.data.players) do
        if not onlineKeys[key] then
            recent[#recent + 1] = { key = key, name = record.name, lastSeen = record.lastSeen }
        end
    end

    table.sort(recent, function(first, second)
        return first.lastSeen > second.lastSeen
    end)

    for index = #recent, Config.recentLimit + 1, -1 do
        recent[index] = nil
    end

    return { online = online, recent = recent, now = os.time() }
end

--- Checks the server id a client sent: an online player, and not the admin when
--- they may not be.
---@param admin integer The admin's server id.
---@param target any The server id the client sent.
---@param notSelf boolean? Whether the admin may not pick themselves.
---@return boolean ok
---@return table? reason Why not.
local function checkTarget(admin, target, notSelf)
    if not AdminServer.IsOnline(target) then
        return false, NativeShop.GetText("server.notOnline")
    end
    if notSelf and target == admin then return false end

    return true
end

AdminServer.CheckTarget = checkTarget

local registerRead <const> = AdminServer.RegisterRead
local registerAction <const> = AdminServer.RegisterAction

registerRead("players", function()
    return true, AdminServer.GetPlayersPatch()
end)

registerAction("heal", function(admin, target)
    local ok, reason = checkTarget(admin, target)
    if not ok then return false, reason end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":heal", target, AdminServer.GetName(admin))
    return true, NativeShop.GetText("players.healed", { name = AdminServer.GetName(target) })
end)

-- The stats each admin waits for, by request id: false until the player's client
-- answers
local statsAnswers = {}

-- The player each stats request went to, by request id
local statsTargets = {}

-- The last stats request id
local statsCount = 0

-- A player's stamina, dead eye and speed are known only to their own client: the
-- server asks it, waits for the answer and hands it to the admin
registerRead("stats", function(admin, target)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end

    statsCount = statsCount + 1
    local id = statsCount
    statsAnswers[id] = false
    statsTargets[id] = target
    TriggerClientEvent(ExampleAdminMenu.NAME .. ":reportStats", target, id)
    AdminServer.WaitFor(function()
        return statsAnswers[id] ~= false
    end, 2000)

    local stats = statsAnswers[id]
    statsAnswers[id] = nil
    statsTargets[id] = nil
    if not stats then return false end

    return true, { stats = { [target] = stats } }
end)

RegisterNetEvent(ExampleAdminMenu.NAME .. ":statsReport", function(id, stats)
    if statsTargets[id] ~= source or statsAnswers[id] ~= false or type(stats) ~= "table" then
        return
    end

    statsAnswers[id] = {
        stamina = tonumber(stats.stamina),
        deadEye = tonumber(stats.deadEye),
        speed = tonumber(stats.speed),
    }
end)

registerAction("goTo", function(admin, target)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":teleport", admin, AdminServer.GetPosition(target))
    return true, NativeShop.GetText("server.wentTo", { name = AdminServer.GetName(target) })
end)

registerAction("bring", function(admin, target)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end

    broughtFrom[target] = AdminServer.GetPosition(target)
    TriggerClientEvent(ExampleAdminMenu.NAME .. ":teleport", target, AdminServer.GetPosition(admin), NativeShop.GetText("server.broughtYou", { admin = AdminServer.GetName(admin) }))
    return true, NativeShop.GetText("server.brought", {
        name = AdminServer.GetName(target),
    }), AdminServer.GetPlayersPatch()
end)

-- Sends a player back to where they were when they were last brought
registerAction("sendBack", function(admin, target)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end
    if not broughtFrom[target] then
        return false, NativeShop.GetText("players.adminPlayerTeleport.tooltip")
    end

    local position = broughtFrom[target]
    broughtFrom[target] = nil
    TriggerClientEvent(ExampleAdminMenu.NAME .. ":teleport", target, position, NativeShop.GetText("server.sentYouBack", { admin = AdminServer.GetName(admin) }))
    return true, NativeShop.GetText("server.sentBack", {
        name = AdminServer.GetName(target),
    }), AdminServer.GetPlayersPatch()
end)

-- Sends a player to the admin's waypoint, landing on the ground there
registerAction("sendToWaypoint", function(admin, target, x, y)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end
    if type(x) ~= "number" or type(y) ~= "number" then return false end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":teleport", target, { x = x, y = y }, NativeShop.GetText("server.sentYouToWaypoint", { admin = AdminServer.GetName(admin) }))
    return true, NativeShop.GetText("players.sentToYourWaypoint", {
        name = AdminServer.GetName(target),
    })
end)

-- Puts the admin in a free seat of the vehicle the player drives or rides in
registerAction("rideAlong", function(admin, target)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end

    local vehicle = GetVehiclePedIsIn(GetPlayerPed(tostring(target)), false)
    if vehicle == 0 then return false, NativeShop.GetText("actions.theyAreNotIn") end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":rideAlong", admin, NetworkGetNetworkIdFromEntity(vehicle), AdminServer.GetPosition(target))
    return true
end)

registerAction("freeze", function(admin, target, on)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end

    frozen[target] = on == true or nil
    TriggerClientEvent(ExampleAdminMenu.NAME .. ":frozen", target, frozen[target] == true)
    return true, frozen[target] and NativeShop.GetText("players.frozen") or NativeShop.GetText("players.unfrozen"), AdminServer.GetPlayersPatch()
end)

registerAction("troll", function(admin, target, kind)
    local ok, reason = checkTarget(admin, target)
    if not ok then return false, reason end
    if not TROLLS[kind] then return false end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":troll", target, kind)
    return true, NativeShop.GetText("players.sentTo", { name = AdminServer.GetName(target) })
end)

-- What each weapons action says it did
local WEAPON_RESULTS <const> = {
    give = "picker.gave",
    remove = "self.remove.removedEveryWeapon",
    ammo = "self.ammo.refilled",
    all = "self.giveAll.gaveEveryWeapon",
    allAmmo = "self.allAmmo.filledEveryKindOf",
}

-- Gives a player a weapon by its name, takes all their weapons, or fills their
-- ammo; the player's own client does it
registerAction("weapons", function(admin, target, action, weapon, label)
    local ok, reason = checkTarget(admin, target)
    if not ok then return false, reason end
    if not WEAPON_RESULTS[action] then return false end
    if action == "give" and (type(weapon) ~= "string" or not weapon:match("^[%w_]+$")) then
        return false, NativeShop.GetText("picker.isNotAWeapon", { model = tostring(weapon) })
    end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":weapons", target, action, weapon)
    return true, NativeShop.GetText(WEAPON_RESULTS[action], {
        label = type(label) == "string" and label or weapon,
    })
end)

-- Spectating starts from the target's position: the client moves under them until
-- the game streams their ped in
registerAction("spectate", function(admin, target)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":spectate", admin, target, AdminServer.GetName(target), AdminServer.GetPosition(target))
    return true
end)

-- Spectates the next or previous player, by server order, never the admin
registerAction("spectateNext", function(admin, current, direction)
    -- List the other players, and find the one spectated now among them
    local others = {}
    local currentIndex = 0
    for _, player in ipairs(GetPlayers()) do
        local serverId = tonumber(player)
        if serverId ~= admin then
            others[#others + 1] = serverId
            if serverId == current then
                currentIndex = #others
            end
        end
    end

    if #others < 2 then return false, NativeShop.GetText("spectate.thereIsNoOne") end

    -- Spectate the one after or before them, wrapping around
    local nextIndex = (currentIndex - 1 + (direction == -1 and -1 or 1)) % #others + 1
    local target = others[nextIndex]
    TriggerClientEvent(ExampleAdminMenu.NAME .. ":spectate", admin, target, AdminServer.GetName(target), AdminServer.GetPosition(target))
    return true
end)

registerAction("announce", function(admin, message)
    if type(message) ~= "string" or message == "" then return false end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":announcement", -1, AdminServer.GetName(admin), message:sub(1, 200))
    return true, NativeShop.GetText("server.announce.announced")
end)

-- A message to one player, shown on their screen
registerAction("message", function(admin, target, message)
    local ok, reason = checkTarget(admin, target, true)
    if not ok then return false, reason end
    if type(message) ~= "string" or message == "" then return false end

    TriggerClientEvent(ExampleAdminMenu.NAME .. ":message", target, AdminServer.GetName(admin), message:sub(1, 200))
    return true, NativeShop.GetText("players.message.messageSent")
end)

-- Deletes entities by their network ids, as the server owns networked entities
registerAction("delete", function(_, networkIds)
    if type(networkIds) ~= "table" then return false end

    for _, networkId in ipairs(networkIds) do
        local entity = type(networkId) == "number" and NetworkGetEntityFromNetworkId(networkId) or 0
        if entity ~= 0 and DoesEntityExist(entity) then
            DeleteEntity(entity)
        end
    end

    return true
end)
