-- Moderation: warnings, kicks, bans, notes and each player's history, the
-- whitelist, closing the server to new players, and making admins. Bans and the
-- whitelist are checked as a player connects

local AdminServer <const> = ExampleAdminMenu.AdminServer
local Config <const> = ExampleAdminMenu.Config

local registerRead <const> = AdminServer.RegisterRead
local registerAction <const> = AdminServer.RegisterAction

--- Finds the online player with a key.
---@param key string The player's key.
---@return integer? player Their server id; nil when they are not on.
local function findOnline(key)
    for _, player in ipairs(GetPlayers()) do
        if AdminServer.GetPlayerKey(tonumber(player)) == key then return tonumber(player) end
    end
end

--- Adds an entry to a player's history.
---@param key string The player's key.
---@param kind string "warn", "kick", "ban", "unban" or "note".
---@param admin integer The admin's server id.
---@param reason string What the admin typed.
---@param extra table? More fields, such as { expires }.
---@return table entry
local function addHistory(key, kind, admin, reason, extra)
    local record = AdminServer.GetRecord(key)
    local entry = {
        id = AdminServer.NextId(),
        kind = kind,
        reason = reason,
        admin = AdminServer.GetName(admin),
        time = os.time(),
    }
    for field, value in pairs(extra or {}) do
        entry[field] = value
    end

    record.history[#record.history + 1] = entry
    AdminServer.Save()
    return entry
end

--- Checks a typed reason, cutting it to 200 characters.
---@param reason any What the client sent.
---@return string? reason Nil when it is not text or empty.
local function cleanReason(reason)
    if type(reason) ~= "string" or reason == "" then return nil end

    return reason:sub(1, 200)
end

--- Gets the ban in force on any of a player's identifiers, removing bans that ran
--- out.
---@param identifiers table<string, string> From AdminServer.GetIdentifiers.
---@return table? ban
local function findBan(identifiers)
    local wanted = {}
    for _, kind in ipairs(Config.banIdentifiers) do
        if identifiers[kind] then
            wanted[identifiers[kind]] = true
        end
    end

    for id, ban in pairs(AdminServer.data.bans) do
        if ban.expires ~= 0 and ban.expires <= os.time() then
            AdminServer.data.bans[id] = nil
            AdminServer.Save()
        else
            for _, identifier in ipairs(ban.identifiers) do
                if wanted[identifier] then return ban end
            end
        end
    end
end

--- Writes how long a ban lasts, such as "Expires 2026-10-23 14:00 UTC" or
--- "Permanent".
---@param ban table The ban.
---@return string text
local function formatExpiry(ban)
    if ban.expires == 0 then return AdminServer.Translate("server.ban.permanent") end

    return AdminServer.Translate("server.ban.expires", {
        date = os.date("!%Y-%m-%d %H:%M", ban.expires),
    })
end

--- Writes the message a banned player sees when they try to join.
---@param ban table The ban.
---@return string text
local function getBanMessage(ban)
    return AdminServer.Translate("server.ban.message", {
        reason = ban.reason,
        admin = ban.admin,
        expiry = formatExpiry(ban),
        number = ban.id,
    })
end

--- Gets the ban in force on a player's key, if any.
---@param key string The player's key.
---@return table? ban
local function findBanByKey(key)
    local record = AdminServer.data.players[key]
    local identifiers = record and record.identifiers or {}
    if not next(identifiers) then
        identifiers = { license = key }
    end

    return findBan(identifiers)
end

--- Gets everything the menu shows about a player, online or not.
---@param key string The player's key.
---@return table? record Nil when the player was never seen.
local function getRecordView(key)
    local record = AdminServer.data.players[key]
    if not record then return nil end

    local online = findOnline(key)
    local ban = findBanByKey(key)
    local playSeconds = record.playSeconds or 0
    if online then
        playSeconds = playSeconds + AdminServer.GetSessionSeconds(online)
    end

    return {
        key = key,
        name = record.name,
        serverId = online,
        identifiers = record.identifiers,
        firstSeen = record.firstSeen,
        firstSeenText = record.firstSeen and os.date("!%Y-%m-%d %H:%M UTC", record.firstSeen) or "Unknown",
        lastSeen = online and os.time() or record.lastSeen,
        playSeconds = playSeconds,
        pastSeconds = record.playSeconds or 0,
        history = record.history,
        counts = AdminServer.CountHistory(key),
        ban = ban and {
            id = ban.id,
            reason = ban.reason,
            admin = ban.admin,
            expiry = formatExpiry(ban),
        } or nil,
        madeAdmin = AdminServer.data.admins[key] ~= nil,
        whitelisted = AdminServer.data.whitelist.allowed[key] ~= nil,
    }
end

--- Gets a player's record as the menu's store keeps it.
---@param key string The player's key.
---@return table patch { records = { [key] = record or false }, now }
local function getRecordPatch(key)
    return { records = { [key] = getRecordView(key) or false }, now = os.time() }
end

--- Gets every ban in force, newest first, removing bans that ran out.
---@return table[] bans
local function getBans()
    local bans = {}
    for id, ban in pairs(AdminServer.data.bans) do
        if ban.expires ~= 0 and ban.expires <= os.time() then
            AdminServer.data.bans[id] = nil
            AdminServer.Save()
        else
            bans[#bans + 1] = {
                id = ban.id,
                key = ban.key,
                name = ban.name,
                reason = ban.reason,
                admin = ban.admin,
                time = ban.time,
                expiry = formatExpiry(ban),
            }
        end
    end

    table.sort(bans, function(first, second)
        return first.time > second.time
    end)

    return bans
end

registerRead("record", function(_, key)
    if type(key) ~= "string" then return false end

    return true, getRecordPatch(key)
end)

registerAction("warn", function(admin, target, reason)
    local ok, problem = AdminServer.CheckTarget(admin, target)
    if not ok then return false, problem end

    reason = cleanReason(reason)
    local key = AdminServer.GetPlayerKey(target)
    if not reason or not key then return false end

    addHistory(key, "warn", admin, reason)
    TriggerClientEvent(ExampleAdminMenu.NAME .. ":warned", target, AdminServer.GetName(admin), reason)
    return true, NativeShop.GetText("players.done.warned"), getRecordPatch(key)
end)

registerAction("kick", function(admin, target, reason)
    local ok, problem = AdminServer.CheckTarget(admin, target, true)
    if not ok then return false, problem end

    reason = cleanReason(reason)
    local key = AdminServer.GetPlayerKey(target)
    if not reason or not key then return false end

    addHistory(key, "kick", admin, reason)
    DropPlayer(
        tostring(target),
        AdminServer.Translate("server.kicked", {
            admin = AdminServer.GetName(admin),
            reason = reason,
        })
    )
    return true, NativeShop.GetText("players.done.kicked"), getRecordPatch(key)
end, { count = 5, perMs = 10000 })

-- Bans a player by key, online or not, for a number of hours (0 is permanent)
registerAction("ban", function(admin, key, hours, reason)
    reason = cleanReason(reason)
    if type(key) ~= "string" or type(hours) ~= "number" or hours < 0 or not reason then
        return false
    end
    if not AdminServer.data.players[key] or key == AdminServer.GetPlayerKey(admin) then
        return false
    end

    -- List the identifiers the ban covers
    local record = AdminServer.data.players[key]
    local identifiers = {}
    for _, kind in ipairs(Config.banIdentifiers) do
        if record.identifiers[kind] then
            identifiers[#identifiers + 1] = record.identifiers[kind]
        end
    end

    if #identifiers == 0 then
        identifiers[1] = key
    end

    -- Keep the ban and add it to the player's history
    local expires = hours == 0 and 0 or os.time() + math.floor(hours * 3600)
    local entry = addHistory(key, "ban", admin, reason, { expires = expires })
    local ban = {
        id = entry.id,
        key = key,
        name = record.name,
        identifiers = identifiers,
        reason = reason,
        admin = entry.admin,
        time = entry.time,
        expires = expires,
    }
    AdminServer.data.bans[tostring(ban.id)] = ban
    AdminServer.Save()

    -- Turn them away now when they are on
    local online = findOnline(key)
    if online then
        DropPlayer(tostring(online), getBanMessage(ban))
    end

    return true, NativeShop.GetText("players.moderation.banned"), getRecordPatch(key)
end, { count = 5, perMs = 10000 })

registerAction("unban", function(admin, banId)
    local ban = type(banId) == "number" and AdminServer.data.bans[tostring(banId)]
    if not ban then return false end

    AdminServer.data.bans[tostring(banId)] = nil
    addHistory(
        ban.key,
        "unban",
        admin,
        AdminServer.Translate("server.ban.lifted", {
            number = ban.id,
        })
    )

    local patch = getRecordPatch(ban.key)
    patch.bans = getBans()
    return true, NativeShop.GetText("players.unban.banLifted"), patch
end)

registerAction("note", function(admin, key, text)
    text = cleanReason(text)
    if type(key) ~= "string" or not text or not AdminServer.data.players[key] then return false end

    addHistory(key, "note", admin, text)
    return true, NativeShop.GetText("players.done.noteAdded"), getRecordPatch(key)
end)

registerRead("bans", function()
    return true, { bans = getBans(), now = os.time() }
end)

--- Gives or takes the admin group from a player's identifier for this server
--- session.
---@param key string The player's key.
---@param on boolean Whether they get it.
local function setPrincipal(key, on)
    ExecuteCommand(("%s identifier.%s %s"):format(on and "add_principal" or "remove_principal", key, Config.adminGroup))
end

for key in pairs(AdminServer.data.admins) do
    setPrincipal(key, true)
end

-- Makes a player an admin, or takes it away again. Only players made admin here
-- can lose it here: admins from server.cfg stay admins
registerAction("setAdmin", function(admin, key, on)
    if type(key) ~= "string" or not AdminServer.data.players[key] then return false end
    if key == AdminServer.GetPlayerKey(admin) then return false end

    AdminServer.data.admins[key] = on and {
        by = AdminServer.GetName(admin),
        time = os.time(),
    } or nil
    AdminServer.Save()
    setPrincipal(key, on == true)

    -- Have the player's shop check the permission again, so the menu opens or
    -- closes to them
    local online = findOnline(key)
    if online then
        exports["native-shop"]:CheckPermissions(online)
    end

    return true, on and NativeShop.GetText("players.admin.made") or NativeShop.GetText("players.admin.taken"), getRecordPatch(key)
end)

--- Gets the whitelist and server state the Server menus show.
---@return table state { locked, whitelist { enabled, allowed, requests }, bans }
local function getServerState()
    local whitelist = AdminServer.data.whitelist
    local allowed = {}
    for key, entry in pairs(whitelist.allowed) do
        allowed[#allowed + 1] = { key = key, name = entry.name, by = entry.by, time = entry.time }
    end

    local requests = {}
    for key, entry in pairs(whitelist.requests) do
        requests[#requests + 1] = { key = key, name = entry.name, time = entry.time }
    end

    table.sort(allowed, function(first, second)
        return first.name:lower() < second.name:lower()
    end)
    table.sort(requests, function(first, second)
        return first.time > second.time
    end)

    local bans = 0
    for _ in pairs(AdminServer.data.bans) do
        bans = bans + 1
    end

    return {
        locked = AdminServer.data.locked,
        whitelist = { enabled = whitelist.enabled, allowed = allowed, requests = requests },
        bans = bans,
        players = #GetPlayers(),
        maxPlayers = GetConvarInt("sv_maxclients", 32),
        peak = AdminServer.GetPeak(),
        uptime = os.time() - AdminServer.startedAt,
        name = GetConvar("sv_projectName", GetConvar("sv_hostname", "RedM Server")),
    }
end

registerRead("serverState", function()
    return true, { server = getServerState() }
end)

-- Turns the whitelist on or off, lets a player in or takes them off it
registerAction("whitelist", function(admin, action, key, on)
    local whitelist = AdminServer.data.whitelist
    local result
    if action == "enable" then
        whitelist.enabled = on == true
    elseif action == "allow" and type(key) == "string" then
        local request = whitelist.requests[key] or {}
        local name = request.name or (AdminServer.data.players[key] or {}).name or key
        whitelist.allowed[key] = { name = name, by = AdminServer.GetName(admin), time = os.time() }
        whitelist.requests[key] = nil
        result = NativeShop.GetText("server.whitelist.allowed", { name = name })
    elseif action == "remove" and type(key) == "string" then
        whitelist.allowed[key] = nil
        result = NativeShop.GetText("server.whitelist.removed")
    elseif action == "dismiss" and type(key) == "string" then
        whitelist.requests[key] = nil
        result = NativeShop.GetText("server.whitelist.dismissed")
    else
        return false
    end

    AdminServer.Save()
    local patch = type(key) == "string" and getRecordPatch(key) or {}
    patch.server = getServerState()
    return true, result, patch
end)

-- Closes the server to everyone but admins, or opens it again
registerAction("lock", function(_, on)
    AdminServer.data.locked = on == true
    AdminServer.Save()
    return true, nil, { server = getServerState() }
end)

-- Kicks every player but the admin who asks
registerAction("kickAll", function(admin, reason)
    reason = cleanReason(reason)
    if not reason then return false end

    for _, player in ipairs(GetPlayers()) do
        if tonumber(player) ~= admin then
            DropPlayer(
                player,
                AdminServer.Translate("server.kicked", {
                    admin = AdminServer.GetName(admin),
                    reason = reason,
                })
            )
        end
    end

    return true, NativeShop.GetText("server.kickAll.kickedEveryone")
end, { count = 1, perMs = 10000 })

-- Turns away banned players, everyone but admins while the server is closed,
-- and players not on the whitelist while it is on
AddEventHandler("playerConnecting", function(name, _, deferrals)
    local player = source
    deferrals.defer()
    Wait(0)

    -- Banned players never get in
    local identifiers = AdminServer.GetIdentifiers(player)
    local ban = findBan(identifiers)
    if ban then
        deferrals.done(getBanMessage(ban))
        return
    end

    -- Admins always get in
    if AdminServer.IsAllowed(player) then
        deferrals.done()
        return
    end

    if AdminServer.data.locked then
        deferrals.done(AdminServer.Translate("server.closed"))
        return
    end

    -- On a whitelisted server, ask to join and wait for an admin
    local whitelist = AdminServer.data.whitelist
    local key = AdminServer.GetKey(identifiers)
    if whitelist.enabled and not (key and whitelist.allowed[key]) then
        if key then
            whitelist.requests[key] = { name = name, time = os.time() }
            AdminServer.Save()
            AdminServer.GetRecord(key, name).identifiers = identifiers
            AdminServer.TriggerAdmins(
                ExampleAdminMenu.NAME .. ":notice",
                NativeShop.GetText("server.asksToJoin", {
                    name = name,
                })
            )
        end

        deferrals.done(AdminServer.Translate("server.whitelisted"))
        return
    end

    deferrals.done()
end)
