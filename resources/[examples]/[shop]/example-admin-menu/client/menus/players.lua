-- Players: everyone on the server and the players seen before, each with their
-- own menu: live stats, info and identifiers, teleports, healing, freezing,
-- spectating, messages, weapons, moderation (warn, kick, ban, notes, history,
-- whitelist, admin) and trolls. The rows read Admin.data, so they follow what the
-- server and the game say while they show

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

-- How close an online player is to count as nearby on the Players menu's Filter
-- row
local NEARBY_M <const> = 100

-- What the Players menu's Filter row shows of the online players
local FILTERS <const> = {
    { id = "admins", label = NativeShop.GetText("players.admins.label") },
    { id = "nearby", label = NativeShop.GetText("players.nearby.label") },
}

-- What the Players menu's Sort row sorts the online players by, after the
-- server id order they joined in
local SORTS <const> = {
    {
        key = "label",
        label = NativeShop.GetText("players.name.label"),
        directions = {
            NativeShop.GetText("players.name.ascending"),
            NativeShop.GetText("players.name.descending"),
        },
    },
    {
        id = "distance",
        label = NativeShop.GetText("players.distance.label"),
        directions = {
            NativeShop.GetText("players.distance.ascending"),
            NativeShop.GetText("players.distance.descending"),
        },
    },
    {
        id = "session",
        label = NativeShop.GetText("players.session.label"),
        descending = true,
        directions = {
            NativeShop.GetText("players.session.ascending"),
            NativeShop.GetText("players.session.descending"),
        },
    },
}

-- The rows that show a player's health, stamina, dead eye, speed and status, with
-- the field of Admin.GetLive() each shows when it is not the id, and how it is
-- written
local STATS <const> = {
    {
        id = "health",
        label = NativeShop.GetText("players.health.label"),
        description = NativeShop.GetText("players.health.description"),
        format = Admin.FormatPercent,
    },
    {
        id = "stamina",
        label = NativeShop.GetText("players.stamina.label"),
        description = NativeShop.GetText("players.stamina.description"),
        format = Admin.FormatPercent,
    },
    {
        id = "dead_eye",
        value = "deadEye",
        label = NativeShop.GetText("players.deadEye.label"),
        description = NativeShop.GetText("players.deadEye.description"),
        format = Admin.FormatPercent,
    },
    {
        id = "speed",
        label = NativeShop.GetText("players.speed.label"),
        description = NativeShop.GetText("players.speed.description"),
        format = Admin.FormatSpeed,
    },
    {
        id = "status",
        label = NativeShop.GetText("players.status.label"),
        description = NativeShop.GetText("players.status.description"),
    },
}

-- The trolls: the server's kind, the label, the description and the prompt
local TROLLS <const> = {
    {
        "drunk",
        NativeShop.GetText("players.makeDrunk"),
        NativeShop.GetText("players.blursTheirScreenAnd", {
            time = NativeShop.FormatDuration(Config.drunkSeconds),
        }),
        NativeShop.GetText("players.drunk"),
    },
    {
        "high",
        NativeShop.GetText("players.makeHigh"),
        NativeShop.GetText("players.swirlsAndColorsTheir", {
            time = NativeShop.FormatDuration(Config.highSeconds),
        }),
        NativeShop.GetText("players.high"),
    },
    {
        "fire",
        NativeShop.GetText("players.setOnFire"),
        NativeShop.GetText("players.setsThemAlightWhere"),
        NativeShop.GetText("players.fire"),
    },
    {
        "lightning",
        NativeShop.GetText("players.lightningStrike"),
        NativeShop.GetText("players.strikesThemWithLightning"),
        NativeShop.GetText("players.strike"),
    },
    {
        "attack",
        NativeShop.GetText("players.wildAttack"),
        NativeShop.GetText("players.aWolfABear"),
        NativeShop.GetText("players.attack"),
    },
    {
        "everyone",
        NativeShop.GetText("players.everyoneAttacks"),
        NativeShop.GetText("players.everyPersonAndAnimal", {
            distance = NativeShop.FormatDistance(Config.attackRangeM),
        }),
        NativeShop.GetText("players.attack"),
    },
    {
        "ragdoll",
        NativeShop.GetText("players.knockDown"),
        NativeShop.GetText("players.makesThemFallOver"),
        NativeShop.GetText("players.knock"),
    },
    {
        "buck",
        NativeShop.GetText("players.buckOff"),
        NativeShop.GetText("players.throwsThemOffTheir"),
        NativeShop.GetText("players.buck"),
    },
    {
        "stamina",
        NativeShop.GetText("players.drainStamina"),
        NativeShop.GetText("players.emptiesTheirStaminaSo"),
        NativeShop.GetText("players.drain"),
    },
    {
        "heaven",
        NativeShop.GetText("players.sendToHeaven"),
        NativeShop.GetText("players.throwsThem200M"),
        NativeShop.GetText("players.send"),
    },
    {
        "cuff",
        NativeShop.GetText("players.handcuff"),
        NativeShop.GetText("players.cuffsTheirHandsOr"),
        NativeShop.GetText("players.cuff"),
    },
    {
        "invisible",
        NativeShop.GetText("players.makeInvisible"),
        NativeShop.GetText("players.hidesThemOrShows"),
        NativeShop.GetText("players.hide"),
    },
    {
        "haunt",
        NativeShop.GetText("players.haunt"),
        NativeShop.GetText("players.shakesTheirViewAnd", {
            time = NativeShop.FormatDuration(Config.hauntSeconds),
        }),
        NativeShop.GetText("players.haunt"),
    },
    {
        "scare",
        NativeShop.GetText("players.jumpScare"),
        NativeShop.GetText("players.aCougarLeapsUp"),
        NativeShop.GetText("players.scare"),
    },
    {
        "bolas",
        NativeShop.GetText("players.bolas"),
        NativeShop.GetText("players.wrapsThemInBolas"),
        NativeShop.GetText("players.throw"),
    },
    {
        "kill",
        NativeShop.GetText("players.kill"),
        NativeShop.GetText("players.killsThemWhereThey"),
        NativeShop.GetText("players.kill"),
    },
}

--- Gets what the menus show about an online player: what the game says about them
--- (see Admin.GetDetails) with the stats their client reported.
---@param serverId integer? The player's server id.
---@return table? live { you, health, stamina, deadEye, speed, status, distance,
--- meters, position, nearby }; nil when they are not on.
function Admin.GetLive(serverId)
    local player = serverId and Admin.FindPlayer(serverId)
    if not player then return nil end

    local live = {}
    for key, value in pairs(Admin.data.details[serverId] or Admin.GetDetails(player)) do
        live[key] = value
    end

    local reported = Admin.GetReportedStats(serverId)
    live.stamina = reported.stamina
    live.deadEye = reported.deadEye
    live.speed = reported.speed
    return live
end

--- Gets the stat rows of a player, each showing its stat while the player is on,
--- and one text when they are not.
---@param getServerId fun(): integer? Gets the player's server id; it may change,
--- as when spectating.
---@param fallback any What every row shows while the player is not known.
---@param gone any? Every row's tooltip while the player is not known.
---@return table[] rows The rows, one per entry of STATS.
function Admin.GetStatRows(getServerId, fallback, gone)
    local rows = {}
    for index, stat in ipairs(STATS) do
        rows[index] = {
            id = stat.id,
            label = stat.label,
            description = stat.description,
            rightText = function()
                local live = Admin.GetLive(getServerId())
                if not live then return fallback end

                local value = live[stat.value or stat.id]
                return stat.format and stat.format(value) or value
            end,
            tooltip = function()
                local live = Admin.GetLive(getServerId())
                if not live then return gone end
                if stat.id == "status" and not live.nearby then
                    return NativeShop.GetText("players.knownOnlyForPlayers")
                end

                return Admin.LIVE_TOOLTIP
            end,
        }
    end

    return rows
end

--- Turns a key into a row id: letters, digits and underscores only.
---@param key string The player's key.
---@return string id
local function getKeyId(key)
    return (key:gsub("[^%w]", "_"))
end

--- Opens a player's menu.
---@param context table { serverId, key, name } of the player; no server id when
--- they are not on.
function Admin.OpenPlayer(context)
    NativeShop.GoTo("admin_player", { context = context })
end

--- Gets the description of an online player's row in the Players menu.
---@param serverId integer The player's server id.
---@return table? description
local function getPlayerDescription(serverId)
    local player = Admin.FindPlayer(serverId)
    local live = Admin.GetLive(serverId)
    if not player or not live then return nil end

    local key = ("players.state.%s%s"):format(live.health and "health" or "noHealth", player.ping and "Ping" or "")
    local description = NativeShop.GetText(key, {
        status = live.status,
        health = live.health,
        ping = player.ping,
    })
    if player.admin then
        description = NativeShop.GetText("players.state.admin", { state = description })
    end

    return description
end

--- Gets the choices of the Players menu's Filter row an online player shows under.
---@param serverId integer The player's server id.
---@return string[] filter
local function getPlayerFilter(serverId)
    local player = Admin.FindPlayer(serverId)
    local live = Admin.GetLive(serverId)
    local filter = {}
    if player and player.admin then
        filter[#filter + 1] = "admins"
    end

    if live and live.meters <= NEARBY_M then
        filter[#filter + 1] = "nearby"
    end

    return filter
end

--- Creates the row of an online player, which opens their menu. Its keys read the
--- store, so it follows the player while the list shows.
---@param player table An entry of the server's list.
---@return table row
local function createOnlineRow(player)
    local serverId = player.serverId
    return {
        id = "player_" .. serverId,
        label = player.name,
        search = tostring(serverId),
        tabs = { "online" },
        rightText = function()
            local live = Admin.GetLive(serverId)
            return live and live.distance or NativeShop.GetText("players.left")
        end,
        filter = function()
            return getPlayerFilter(serverId)
        end,
        sort = function()
            local live = Admin.GetLive(serverId)
            local current = Admin.FindPlayer(serverId)
            return {
                distance = live and live.meters or math.huge,
                session = current and current.session or 0,
            }
        end,
        description = function()
            return getPlayerDescription(serverId)
        end,
        tooltip = function()
            local current = Admin.FindPlayer(serverId)
            if not current then
                return NativeShop.GetText("players.hasLeft", { name = player.name })
            end

            return NativeShop.GetText("players.serverIdOnlineFor", {
                serverId = serverId,
                time = NativeShop.FormatDuration(current.session),
            })
        end,
        prompts = { select = NativeShop.GetText("players.select") },
        onSelect = function()
            Admin.OpenPlayer({ serverId = serverId, key = player.key, name = player.name })
        end,
    }
end

--- Creates the row of a player seen before, which opens their record.
---@param player table An entry of the recent list.
---@return table row
local function createRecentRow(player)
    return {
        id = "recent_" .. getKeyId(player.key),
        label = player.name,
        rightText = function()
            return Admin.FormatAgo(player.lastSeen, Admin.data.now)
        end,
        tabs = { "recent" },
        -- Kept in the order last seen and never filtered, so Recent shows no Sort or
        -- Filter row
        filter = false,
        sort = false,
        description = NativeShop.GetText("players.recent.description"),
        tooltip = NativeShop.GetText("players.recent.tooltip"),
        prompts = { select = NativeShop.GetText("players.select") },
        onSelect = function()
            Admin.OpenPlayer({ key = player.key, name = player.name })
        end,
    }
end

--- Creates the disabled row that says why a tab has no players. It is not sorted,
--- so an empty tab shows no Sort row.
---@param tab string "online" or "recent".
---@return table row
local function createNoPlayersRow(tab)
    return {
        id = "none_" .. tab,
        label = NativeShop.GetText("players.none.label"),
        tabs = { tab },
        filter = false,
        sort = false,
        enabled = false,
        description = NativeShop.GetText("players.none.thePlayerListComes"),
        tooltip = NativeShop.GetText("players.none.tooltip"),
    }
end

--- Gets the Players menu's rows: the online players and the recent ones. The list
--- rebuilds when someone joins or leaves; each row follows its player by itself.
---@return table[] rows The rows.
local function getPlayersRows()
    local _ = Admin.data.roster
    local data = NativeShop.ToPlain(Admin.data)
    local rows = {}

    -- One row per online player, in the order they joined
    local online = {}
    for index, player in ipairs(data.online) do
        online[index] = player
    end

    table.sort(online, function(first, second)
        return first.serverId < second.serverId
    end)

    for _, player in ipairs(online) do
        rows[#rows + 1] = createOnlineRow(player)
    end

    -- One row per player seen before, which opens their record
    for _, player in ipairs(data.recent) do
        rows[#rows + 1] = createRecentRow(player)
    end

    -- Say why there are no players on a tab
    if #online == 0 then
        rows[#rows + 1] = createNoPlayersRow("online")
    end

    if #data.recent == 0 then
        rows[#rows + 1] = createNoPlayersRow("recent")
    end

    return rows
end

NativeShop.CreateMenu({
    id = "admin_players",
    permission = "admin",
    title = NativeShop.GetText("players.adminPlayers.title"),
    scene = "description",
    parent = "admin",
    -- A search or filter that leaves no one reads No Players too, as an empty tab
    search = {
        name = NativeShop.GetText("players.searchName"),
        noResults = { label = NativeShop.GetText("players.none.label") },
    },
    filter = { options = FILTERS },
    sort = { options = SORTS },
    tabs = {
        { id = "online", label = NativeShop.GetText("players.online.label") },
        { id = "recent", label = NativeShop.GetText("players.recent.label") },
    },
    items = getPlayersRows,
})

-- One player's menu, built from the player handed in, with two tabs: Actions
-- (every action when online, moderation for a recent player) and Info (live
-- stats, play time, when they were seen and their identifiers)

-- The tabs of a player's menu
local PLAYER_TABS <const> = {
    { id = "actions", label = NativeShop.GetText("players.actions.label") },
    { id = "info", label = NativeShop.GetText("players.info.label") },
}

--- Checks whether the player in a context is you.
---@param context table { serverId, key, name } of the player.
---@return boolean
function Admin.IsYou(context)
    return context.serverId ~= nil and context.serverId == GetPlayerServerId(PlayerId())
end

--- Shows the name of the player a menu is about as its subtitle, as it is entered.
---@param event table The menu's event.
function Admin.ShowPlayerName(event)
    event.menu:SetSubtitle((event.context or {}).name or NativeShop.GetText("players.adminPlayer.player"))
end

--- Gets a player's play time: what their record says, with this session as it goes
--- on.
---@param context table { serverId, key, name } of the player.
---@return any text
local function getPlayTime(context)
    local record = Admin.GetRecord(context.key)
    if not record then return NativeShop.GetText("players.loading.label") end

    local player = context.serverId and Admin.FindPlayer(context.serverId)
    if player and record.pastSeconds then
        return NativeShop.FormatDuration(record.pastSeconds + player.session)
    end

    return NativeShop.FormatDuration(record.playSeconds)
end

--- Gets the Moderation row, for online and recent players.
---@param context table { serverId, key, name } of the player.
---@return table row
local function getModerationRow(context)
    return {
        id = "moderation",
        label = NativeShop.GetText("players.moderation.label"),
        tabs = { "actions" },
        rightText = function()
            local record = Admin.GetRecord(context.key)
            return record and record.ban and NativeShop.GetText("players.moderation.banned") or ""
        end,
        description = function()
            local record = Admin.GetRecord(context.key)
            local description = NativeShop.GetText("players.moderation.description")
            if not record then return description end

            local counts = record.counts or {}
            return NativeShop.GetText("players.moderation.counts", {
                description = description,
                warnings = NativeShop.GetText("players.counts.warnings", {
                    count = counts.warn or 0,
                }),
                kicks = NativeShop.GetText("players.counts.kicks", { count = counts.kick or 0 }),
                bans = NativeShop.GetText("players.counts.bans", { count = counts.ban or 0 }),
            })
        end,
        tooltip = function()
            local record = Admin.GetRecord(context.key)
            return record and record.ban and NativeShop.GetText("players.moderation.banned2") or NativeShop.GetText("players.moderation.keptBetweenRestarts")
        end,
        onSelect = function()
            NativeShop.GoTo("admin_moderation", { context = context })
        end,
    }
end

--- Creates the row that says a player has no record.
---@return table row
local function createNoRecordRow()
    return {
        id = "no_record",
        label = NativeShop.GetText("players.noRecord.label"),
        enabled = false,
        description = NativeShop.GetText("players.noRecord.description"),
        tooltip = NativeShop.GetText("players.noRecord.tooltip"),
    }
end

--- Gets what a row of when a player was seen shows on the right: a text while the
--- record loads, then how long ago.
---@param record table? Their record.
---@param field string The record's field with the time: "firstSeen" or "lastSeen".
---@return any rightText
local function getSeenText(record, field)
    if not record then return NativeShop.GetText("players.loading.label") end

    return function()
        return Admin.FormatAgo(record[field], Admin.data.now)
    end
end

--- Gets the First Seen row, with the date when the record has it.
---@param record table? Their record.
---@return table row
local function createFirstSeenRow(record)
    return {
        id = "first_seen",
        label = NativeShop.GetText("players.firstSeen.label"),
        rightText = getSeenText(record, "firstSeen"),
        description = record and record.firstSeenText and NativeShop.GetText("players.firstSeen.on", { date = record.firstSeenText }) or NativeShop.GetText("players.firstSeen.theFirstTimeThis"),
        tooltip = NativeShop.GetText("players.moderation.keptBetweenRestarts"),
    }
end

--- Gets the Last Seen row of a player who is not on.
---@param record table? Their record.
---@return table row
local function createLastSeenRow(record)
    return {
        id = "last_seen",
        label = NativeShop.GetText("players.lastSeen.label"),
        rightText = getSeenText(record, "lastSeen"),
        description = NativeShop.GetText("players.lastSeen.description"),
        tooltip = NativeShop.GetText("players.lastSeen.tooltip"),
    }
end

--- Creates the row that shows the ban in force.
---@param ban table The ban of the player's record.
---@return table row
local function createBanInfoRow(ban)
    return {
        id = "ban",
        label = NativeShop.GetText("players.moderation.banned"),
        rightText = ban.expiry,
        description = NativeShop.GetText("players.banBy", {
            id = ban.id,
            admin = ban.admin,
            reason = Admin.EndSentence(ban.reason),
        }),
        tooltip = NativeShop.GetText("players.ban.tooltip"),
    }
end

--- Creates the row that opens a player's identifiers, with how many there are.
---@param context table { serverId, key, name } of the player.
---@param record table? Their record.
---@return table row
local function createIdentifiersRow(context, record)
    local loading = not record and NativeShop.GetText("players.loading.label") or nil
    local count = 0
    for _ in pairs(record and record.identifiers or {}) do
        count = count + 1
    end

    return {
        id = "identifiers",
        label = NativeShop.GetText("players.identifiers.label"),
        rightText = loading,
        number = not loading and count > 0 and count or nil,
        enabled = record ~= nil,
        reason = NativeShop.GetText("players.loading.tooltip"),
        description = NativeShop.GetText("players.identifiers.description"),
        tooltip = NativeShop.GetText("players.identifiers.tooltip"),
        onSelect = function()
            NativeShop.GoTo("admin_player_identifiers", { context = context })
        end,
    }
end

--- Gets the rows of a player's Info tab that come from their record. The tab
--- rebuilds when the record comes in.
---@param context table { serverId, key, name } of the player.
---@return table[] rows
local function getRecordRows(context)
    local record = Admin.GetRecord(context.key)
    if record == false then return { createNoRecordRow() } end

    local rows = {}
    if context.serverId then
        rows[#rows + 1] = {
            id = "server_id",
            label = NativeShop.GetText("players.id.label"),
            rightText = tostring(context.serverId),
            description = NativeShop.GetText("players.serverId.description"),
            tooltip = NativeShop.GetText("players.serverId.tooltip"),
        }
    end

    rows[#rows + 1] = {
        id = "play_time",
        label = NativeShop.GetText("players.playTime.label"),
        rightText = function()
            return getPlayTime(context)
        end,
        description = NativeShop.GetText("players.playTime.description"),
        tooltip = NativeShop.GetText("players.playTime.tooltip"),
    }
    rows[#rows + 1] = createFirstSeenRow(record)
    if not context.serverId then
        rows[#rows + 1] = createLastSeenRow(record)
    end

    if record and record.ban then
        rows[#rows + 1] = createBanInfoRow(record.ban)
    end

    rows[#rows + 1] = createIdentifiersRow(context, record)
    return rows
end

--- Creates the Freeze toggle, which follows whether the server froze the player.
---@param serverId integer The player's server id.
---@return table row
local function createFreezeRow(serverId)
    return {
        id = "freeze",
        label = NativeShop.GetText("players.freeze.label"),
        description = NativeShop.GetText("players.freeze.description"),
        tooltip = NativeShop.GetText("players.freeze.tooltip"),
        toggle = true,
        value = function()
            local player = Admin.FindPlayer(serverId)
            return player ~= nil and player.frozen == true
        end,
        onChange = function(event)
            return Admin.Run("freeze", serverId, event.value)
        end,
    }
end

--- Creates the Message row, which asks for a text and sends it to the player.
---@param context table { serverId, key, name } of the player.
---@return table row
local function createMessageRow(context)
    return {
        id = "message",
        label = NativeShop.GetText("players.message.label"),
        description = NativeShop.GetText("players.message.description"),
        tooltip = Admin.KEYBOARD_TOOLTIP,
        prompts = { select = NativeShop.GetText("players.send") },
        onSelect = function()
            local message = Admin.AskText({
                title = NativeShop.GetText("players.messageTo", { name = context.name }),
                maxLength = 200,
            })
            if not message then return end

            return Admin.Run("message", context.serverId, message)
        end,
    }
end

--- Makes a row of the Actions tab that does something to the player work only
--- while they are on the server.
---@param row table The row; one that opens a menu is left as it is.
---@param context table { serverId, key, name } of the player.
local function requireOnline(row, context)
    if not (row.serverAction or row.toggle or row.prompts) then return end

    row.enabled = function()
        return Admin.FindPlayer(context.serverId) ~= nil
    end
    row.reason = function()
        if Admin.FindPlayer(context.serverId) then return nil end

        return NativeShop.GetText("players.hasLeft", { name = context.name })
    end
end

--- Gets the rows of an online player's Actions tab. Teleporting, freezing,
--- spectating and messages do not work on yourself.
---@param context table { serverId, key, name } of the player.
---@return table[] rows
local function getActionRows(context)
    local serverId = context.serverId
    local you = Admin.IsYou(context)
    local rows = {}
    for _, row in ipairs({
        not you and {
            id = "teleport",
            label = NativeShop.GetText("players.teleport.label"),
            description = NativeShop.GetText("players.teleport.description"),
            tooltip = NativeShop.GetText("players.teleport.tooltip"),
            onSelect = function()
                NativeShop.GoTo("admin_player_teleport", { context = context })
            end,
        },
        {
            id = "heal",
            label = NativeShop.GetText("players.heal.label"),
            description = NativeShop.GetText("players.heal.description"),
            tooltip = NativeShop.GetText("players.heal.tooltip"),
            prompts = { select = NativeShop.GetText("players.heal.label") },
            serverAction = "heal",
            serverArgs = { serverId },
        },
        not you and createFreezeRow(serverId),
        not you and {
            id = "spectate",
            label = NativeShop.GetText("players.spectate.label"),
            description = NativeShop.GetText("players.spectate.description"),
            tooltip = NativeShop.GetText("players.spectate.tooltip"),
            prompts = { select = NativeShop.GetText("players.spectate.label") },
            serverAction = "spectate",
            serverArgs = { serverId },
        },
        not you and createMessageRow(context),
        {
            id = "weapons",
            label = NativeShop.GetText("players.weapons.label"),
            description = NativeShop.GetText("players.weapons.description"),
            tooltip = NativeShop.GetText("players.weapons.tooltip"),
            onSelect = function()
                NativeShop.GoTo("admin_weapons", { context = context })
            end,
        },
        getModerationRow(context),
        {
            id = "troll",
            label = NativeShop.GetText("players.troll.label"),
            description = NativeShop.GetText("players.troll.description"),
            tooltip = NativeShop.GetText("players.waysToSpoilTheir", { count = #TROLLS }),
            onSelect = function()
                NativeShop.GoTo("admin_troll", { context = context })
            end,
        },
    }) do
        if row then
            row.tabs = { "actions" }
            requireOnline(row, context)
            rows[#rows + 1] = row
        end
    end

    return rows
end

--- Gets the rows of an online player's Info tab: the stats, distance and session,
--- then what the record says.
---@param context table { serverId, key, name } of the player.
---@return table[] rows
local function getInfoRows(context)
    local serverId = context.serverId
    local gone = NativeShop.GetText("players.hasLeft", { name = context.name })
    local info = Admin.GetStatRows(function()
        return serverId
    end, NativeShop.GetText("players.left"), gone)
    if not Admin.IsYou(context) then
        info[#info + 1] = {
            id = "distance",
            label = NativeShop.GetText("players.distance.label"),
            rightText = function()
                local live = Admin.GetLive(serverId)
                return live and live.distance or NativeShop.GetText("players.left")
            end,
            description = NativeShop.GetText("players.distance.description2"),
            tooltip = function()
                return Admin.GetLive(serverId) and Admin.LIVE_TOOLTIP or gone
            end,
        }
    end

    info[#info + 1] = {
        id = "session",
        label = NativeShop.GetText("players.session.label2"),
        rightText = function()
            local player = Admin.FindPlayer(serverId)
            return player and NativeShop.FormatDuration(player.session) or NativeShop.GetText("players.left")
        end,
        description = NativeShop.GetText("players.session.description2"),
        tooltip = function()
            return Admin.FindPlayer(serverId) and NativeShop.GetText("players.session.tooltip") or gone
        end,
    }
    for _, row in ipairs(getRecordRows(context)) do
        info[#info + 1] = row
    end

    return info
end

--- Gets the rows of an online player's menu.
---@param context table { serverId, key, name } of the player.
---@return table[] rows
local function getOnlineRows(context)
    -- Actions first, then Info
    local rows = getActionRows(context)
    for _, row in ipairs(getInfoRows(context)) do
        row.tabs = { "info" }
        rows[#rows + 1] = row
    end

    return rows
end

--- Gets the rows of a recent player's menu: moderation, and their record.
---@param context table { key, name } of the player.
---@return table[] rows
local function getRecentRows(context)
    local rows = { getModerationRow(context) }
    for _, row in ipairs(getRecordRows(context)) do
        row.tabs = { "info" }
        rows[#rows + 1] = row
    end

    return rows
end

NativeShop.CreateMenu({
    id = "admin_player",
    permission = "admin",
    title = NativeShop.GetText("players.adminPlayer.title"),
    scene = "description",
    parent = "admin_players",
    tabs = PLAYER_TABS,
    items = function(event)
        local context = event.context or {}
        if context.serverId then return getOnlineRows(context) end

        return getRecentRows(context)
    end,
    onEnter = function(event)
        local context = event.context or {}
        event.menu:Set("title", NativeShop.ToString(context.name or NativeShop.GetText("players.adminPlayer.player")):upper())
    end,
})

-- A player's identifiers, each printed on Select

--- Gets the label of an identifier kind, such as "Steam" for "steam".
---@param kind string The identifier's kind.
---@return any label
local function getIdentifierLabel(kind)
    local labels = {
        license = NativeShop.GetText("players.identifiers.license"),
        license2 = NativeShop.GetText("players.identifiers.license2"),
        steam = "Steam",
        discord = "Discord",
        xbl = "Xbox Live",
        live = "Microsoft",
        fivem = "Cfx.re",
    }
    return labels[kind] or kind:sub(1, 1):upper() .. kind:sub(2)
end

--- Creates the row that shows an identifier and prints it on Select.
---@param record table The player's record.
---@param kind string The identifier's kind.
---@param identifier string The identifier.
---@return table row
local function createIdentifierRow(record, kind, identifier)
    return {
        id = "id_" .. kind,
        label = getIdentifierLabel(kind),
        rightText = #identifier > 24 and identifier:sub(1, 21) .. "..." or identifier,
        description = NativeShop.GetText("players.theirIdentifierIs", {
            kind = getIdentifierLabel(kind),
            identifier = identifier,
        }),
        tooltip = Admin.PRINTED_TOOLTIP,
        prompts = { select = NativeShop.GetText("players.id.select") },
        onSelect = function()
            print(("%s: %s"):format(record.name, identifier))
            return true, Admin.PRINTED_TOOLTIP
        end,
    }
end

--- Creates the row that prints every identifier of a player.
---@param record table The player's record.
---@param kinds string[] The identifier kinds, in the order the rows show.
---@param identifiers table<string, string> The identifiers, by kind.
---@return table row
local function createPrintAllRow(record, kinds, identifiers)
    return {
        id = "print_all",
        label = NativeShop.GetText("players.printAll.label"),
        description = NativeShop.GetText("players.printAll.description"),
        tooltip = Admin.PRINTED_TOOLTIP,
        prompts = { select = NativeShop.GetText("players.id.select") },
        onSelect = function()
            print(("%s (%s)"):format(record.name, record.key))
            for _, kind in ipairs(kinds) do
                print(("  %s"):format(identifiers[kind]))
            end

            return true, Admin.PRINTED_TOOLTIP
        end,
    }
end

--- Gets the rows of a player's identifiers: one per identifier, then one that
--- prints them all. A text row shows while the record loads.
---@param context table { serverId, key, name } of the player.
---@return table[] rows
local function getIdentifierRows(context)
    local record = Admin.GetRecord(context.key)
    if not record then
        return {
            {
                id = "loading",
                label = NativeShop.GetText("players.loading.label"),
                enabled = false,
                description = NativeShop.GetText("players.loading.description"),
                tooltip = NativeShop.GetText("players.loading.tooltip"),
            },
        }
    end

    local identifiers = NativeShop.ToPlain(record.identifiers) or {}
    local kinds = {}
    for kind in pairs(identifiers) do
        kinds[#kinds + 1] = kind
    end

    table.sort(kinds)
    local rows = {}
    for _, kind in ipairs(kinds) do
        rows[#rows + 1] = createIdentifierRow(record, kind, identifiers[kind])
    end

    rows[#rows + 1] = createPrintAllRow(record, kinds, identifiers)
    return rows
end

NativeShop.CreateMenu({
    id = "admin_player_identifiers",
    permission = "admin",
    title = NativeShop.GetText("players.adminPlayerIdentifiers.title"),
    scene = "description_no_price",
    parent = "admin_player",
    items = function(event)
        return getIdentifierRows(event.context or {})
    end,
    onEnter = Admin.ShowPlayerName,
})

NativeShop.CreateMenu({
    id = "admin_player_teleport",
    permission = "admin",
    title = NativeShop.GetText("players.adminPlayerTeleport.title"),
    scene = "description_no_price",
    parent = "admin_player",
    items = function(event)
        local context = event.context or {}
        local serverId = context.serverId
        return {
            {
                id = "go_to",
                label = NativeShop.GetText("players.goTo.label"),
                description = NativeShop.GetText("players.goTo.description"),
                tooltip = NativeShop.GetText("players.teleport.tooltip"),
                prompts = { select = NativeShop.GetText("players.goTo.prompt") },
                serverAction = "goTo",
                serverArgs = { serverId },
            },
            {
                id = "bring",
                label = NativeShop.GetText("players.bring.label"),
                description = NativeShop.GetText("players.bring.description"),
                tooltip = NativeShop.GetText("players.bring.tooltip"),
                prompts = { select = NativeShop.GetText("players.bring.prompt") },
                onSelect = function()
                    return Admin.Run("bring", serverId)
                end,
            },
            {
                id = "send_back",
                label = NativeShop.GetText("players.sendBack.label"),
                enabled = function()
                    local player = Admin.FindPlayer(serverId)
                    return player ~= nil and player.brought == true
                end,
                reason = NativeShop.GetText("players.adminPlayerTeleport.tooltip"),
                description = NativeShop.GetText("players.sendBack.description"),
                tooltip = NativeShop.GetText("players.sendBack.tooltip"),
                prompts = { select = NativeShop.GetText("players.send") },
                onSelect = function()
                    return Admin.Run("sendBack", serverId)
                end,
            },
            {
                id = "ride_along",
                label = NativeShop.GetText("players.rideAlong.label"),
                description = NativeShop.GetText("players.rideAlong.description"),
                tooltip = NativeShop.GetText("players.rideAlong.tooltip"),
                prompts = { select = NativeShop.GetText("players.rideAlong.prompt") },
                serverAction = "rideAlong",
                serverArgs = { serverId },
            },
            {
                id = "send_to_waypoint",
                label = NativeShop.GetText("players.sendToWaypoint.label"),
                enabled = Admin.HasWaypoint,
                reason = NativeShop.GetText("players.waypointFirst"),
                description = NativeShop.GetText("players.sendToWaypoint.description"),
                tooltip = NativeShop.GetText("players.tooltip"),
                prompts = { select = NativeShop.GetText("players.send") },
                serverAction = "sendToWaypoint",
                serverArgs = function()
                    local waypoint = GetWaypointCoords()
                    return { serverId, waypoint.x, waypoint.y }
                end,
            },
        }
    end,
    onEnter = Admin.ShowPlayerName,
})

NativeShop.CreateMenu({
    id = "admin_troll",
    permission = "admin",
    title = NativeShop.GetText("players.adminTroll.title"),
    scene = "description_no_price",
    parent = "admin_player",
    items = function(event)
        local context = event.context or {}
        local rows = {}
        for index, troll in ipairs(TROLLS) do
            local kind, label, description, prompt = table.unpack(troll)
            rows[index] = {
                id = kind,
                label = label,
                description = description,
                tooltip = NativeShop.GetText("players.holdToSendIt", { prompt = prompt }),
                prompts = { select = { label = prompt, hold = true } },
                serverAction = "troll",
                serverArgs = { context.serverId, kind },
            }
        end

        return rows
    end,
    onEnter = Admin.ShowPlayerName,
})
