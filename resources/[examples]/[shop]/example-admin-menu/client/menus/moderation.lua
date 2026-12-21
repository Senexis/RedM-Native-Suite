-- Moderation: one player's menu of warn, kick, ban or unban, notes, the whitelist
-- and admin access, and the history of what was done to them. It works on a player
-- online or not, since the record is kept by key

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

-- What each kind of history entry is called
local HISTORY_KINDS <const> = {
    warn = NativeShop.GetText("players.history.warn"),
    kick = NativeShop.GetText("players.history.kick"),
    ban = NativeShop.GetText("players.history.ban"),
    unban = NativeShop.GetText("players.history.unban"),
    note = NativeShop.GetText("players.history.note"),
}

--- Asks the player to confirm an action when its row has a question to ask.
---@param definition table The row's definition (see createReasonRow).
---@param reason string The reason the player typed.
---@return boolean confirmed True when there is nothing to confirm or the player
--- did.
local function isConfirmed(definition, reason)
    if not definition.confirm then return true end

    return NativeShop.Confirm(definition.confirm, {
        description = Admin.EndSentence(reason),
        tooltip = definition.confirmTooltip,
        confirm = definition.prompt,
    })
end

--- Creates a row of the moderation menu that asks for a reason and calls an action
--- with it.
---@param context table { serverId, key, name } of the player.
---@param definition table The row: id, label, description, tooltip, prompt, title,
--- online (needs them on), confirm (the question, or nil), confirmTooltip (its
--- footer), action, target.
---@return table row
local function createReasonRow(context, definition)
    local offline = definition.online and not context.serverId
    return {
        id = definition.id,
        label = definition.label,
        description = definition.description,
        enabled = not offline,
        reason = NativeShop.GetText("players.theyAreNotOn"),
        tooltip = definition.tooltip or Admin.KEYBOARD_TOOLTIP,
        prompts = { select = definition.prompt },
        onSelect = function()
            local reason = Admin.AskText({ title = definition.title, maxLength = 200 })
            if not reason then return end
            if not isConfirmed(definition, reason) then return end

            return Admin.Run(definition.action, definition.target, reason)
        end,
    }
end

-- The ban lengths of the Ban row, each with what it does
local BAN_LENGTHS <const> = {}
for index, hours in ipairs(Config.banHours) do
    BAN_LENGTHS[index] = {
        label = Admin.FormatHours(hours),
        description = hours == 0 and NativeShop.GetText("players.bansThemForGood") or NativeShop.GetText("players.bansThemForOn", { time = Admin.FormatHours(hours) }),
    }
end

--- Gets the Admin row: whether the player is an admin, given here or by the
--- server's config, which the menu can't take away.
---@param context table { serverId, key, name } of the player.
---@param record table? Their record.
---@return table row
local function getAdminRow(context, record)
    -- Read the list without following it, so the menu does not rebuild every time it
    -- comes in
    local player = nil
    for _, entry in ipairs(NativeShop.ToPlain(Admin.data).online) do
        if entry.serverId == context.serverId then
            player = entry
        end
    end

    local fromConfig = player and player.admin and not (record and record.madeAdmin)
    return {
        id = "admin",
        label = NativeShop.GetText("players.admin.label"),
        toggle = {
            on = NativeShop.GetText("players.admin.yes"),
            off = NativeShop.GetText("players.admin.no"),
        },
        store = Admin.data,
        bind = record and ("records.%s.madeAdmin"):format(context.key) or nil,
        value = not record and fromConfig or nil,
        enabled = record ~= nil and not fromConfig,
        reason = fromConfig and NativeShop.GetText("players.admin.anAdminFromThe") or NativeShop.GetText("players.adminModeration.tooltip"),
        description = NativeShop.GetText("players.givesThemThisMenu", {
            group = Config.adminGroup,
        }),
        tooltip = NativeShop.GetText("players.admin.tooltip"),
        onChange = function(event)
            local ok, text = Admin.Run("setAdmin", context.key, event.value)
            if not ok then
                Admin.data.records[context.key].madeAdmin = event.previous
            end

            return ok, text
        end,
    }
end

--- Creates the Kick row, which asks for a reason and confirms.
---@param context table { serverId, key, name } of the player.
---@return table row
local function createKickRow(context)
    return createReasonRow(context, {
        id = "kick",
        label = NativeShop.GetText("players.kick.label"),
        description = NativeShop.GetText("players.kick.description"),
        prompt = NativeShop.GetText("players.kick.label"),
        title = NativeShop.GetText("players.kick.title"),
        confirm = NativeShop.GetText("players.kick.confirm", { name = context.name }),
        confirmTooltip = NativeShop.GetText("players.kick.confirmTooltip"),
        online = true,
        action = "kick",
        target = context.serverId,
    })
end

--- Creates the row that lifts the ban in force.
---@param ban table The ban of the player's record.
---@return table row
local function createUnbanRow(ban)
    return {
        id = "unban",
        label = NativeShop.GetText("players.unban.label"),
        rightText = ban.expiry,
        description = NativeShop.GetText("players.banBy", {
            id = ban.id,
            admin = ban.admin,
            reason = Admin.EndSentence(ban.reason),
        }),
        tooltip = NativeShop.GetText("players.unban.tooltip"),
        prompts = {
            select = {
                label = NativeShop.GetText("players.unban.lift.label"),
                hold = true,
            },
        },
        onSelect = function()
            return Admin.Run("unban", ban.id)
        end,
    }
end

--- Asks for a reason and a confirmation, then bans the player for the length
--- picked.
---@param context table { serverId, key, name } of the player.
---@param banEvent table The Ban row's select event; banEvent.value is the length's
--- index.
---@return boolean? ok
---@return any text
local function banPlayer(context, banEvent)
    local reason = Admin.AskText({
        title = NativeShop.GetText("players.banLength.reasonForThe.title"),
        maxLength = 200,
    })
    if not reason then return end

    local hours = Config.banHours[banEvent.value]
    local question = NativeShop.GetText(hours == 0 and "players.banLength.confirmForGood" or "players.banLength.confirm", {
        name = context.name,
        time = Admin.FormatHours(hours),
    })
    local confirmed = NativeShop.Confirm(question, {
        description = Admin.EndSentence(reason),
        tooltip = NativeShop.GetText(hours == 0 and "players.banLength.confirmForGoodTooltip" or "players.banLength.confirmTooltip"),
        confirm = NativeShop.GetText("players.banLength.label"),
    })
    if not confirmed then return end

    return Admin.Run("ban", context.key, hours, reason)
end

--- Creates the Ban row, whose options are the lengths of the ban.
---@param context table { serverId, key, name } of the player.
---@param record table? Their record.
---@return table row
local function createBanRow(context, record)
    return {
        id = "ban_length",
        label = NativeShop.GetText("players.banLength.label"),
        options = BAN_LENGTHS,
        remember = true,
        enabled = record ~= nil,
        reason = NativeShop.GetText("players.adminModeration.tooltip"),
        tooltip = NativeShop.GetText("players.banLength.tooltip"),
        prompts = { select = NativeShop.GetText("players.banLength.label") },
        onSelect = function(banEvent)
            return banPlayer(context, banEvent)
        end,
    }
end

--- Creates the History row, which opens what was done to the player.
---@param context table { serverId, key, name } of the player.
---@param record table? Their record.
---@return table row
local function createHistoryRow(context, record)
    local counts = record and record.counts or {}
    return {
        id = "history",
        label = NativeShop.GetText("players.history.label"),
        number = record and #record.history > 0 and #record.history or nil,
        description = NativeShop.GetText("players.everyWarningKickBan", {
            warnings = NativeShop.GetText("players.counts.warnings", {
                count = counts.warn or 0,
            }),
            kicks = NativeShop.GetText("players.counts.kicks", { count = counts.kick or 0 }),
            bans = NativeShop.GetText("players.counts.bans", { count = counts.ban or 0 }),
            notes = NativeShop.GetText("players.counts.notes", { count = counts.note or 0 }),
        }),
        tooltip = NativeShop.GetText("players.history.tooltip"),
        onSelect = function()
            NativeShop.GoTo("admin_history", { context = context })
        end,
    }
end

--- Creates the Whitelist toggle, bound to the player's record.
---@param context table { serverId, key, name } of the player.
---@param record table? Their record.
---@return table row
local function createWhitelistRow(context, record)
    return {
        id = "whitelist",
        label = NativeShop.GetText("players.whitelist.label"),
        toggle = true,
        store = Admin.data,
        bind = record and ("records.%s.whitelisted"):format(context.key) or nil,
        enabled = record ~= nil,
        reason = NativeShop.GetText("players.adminModeration.tooltip"),
        description = NativeShop.GetText("players.whitelist.description"),
        tooltip = NativeShop.GetText("players.whitelist.tooltip"),
        onChange = function(changeEvent)
            local ok, text = Admin.Run("whitelist", changeEvent.value and "allow" or "remove", context.key)
            if not ok then
                Admin.data.records[context.key].whitelisted = changeEvent.previous
            end

            return ok, text
        end,
    }
end

--- Gets the ban row of a player: lifting the ban in force, or banning for a length.
--- Nobody bans themselves, so you get none.
---@param context table { serverId, key, name } of the player.
---@param record table? Their record.
---@return table? row
local function getBanRow(context, record)
    if record and record.ban then return createUnbanRow(record.ban) end
    if Admin.IsYou(context) then return nil end

    return createBanRow(context, record)
end

--- Gets the rows of a player's moderation menu.
---@param context table { serverId, key, name } of the player.
---@return table[] rows
local function getModerationRows(context)
    local record = Admin.GetRecord(context.key)
    local you = Admin.IsYou(context)

    -- Warn, and kick when it is not you
    local rows = {
        createReasonRow(context, {
            id = "warn",
            label = NativeShop.GetText("players.warn.label"),
            description = NativeShop.GetText("players.warn.description"),
            prompt = NativeShop.GetText("players.warn.label"),
            title = NativeShop.GetText("players.warn.title"),
            online = true,
            action = "warn",
            target = context.serverId,
        }),
    }
    if not you then
        rows[#rows + 1] = createKickRow(context)
    end

    -- Ban for a length, or lift the ban in force
    rows[#rows + 1] = getBanRow(context, record)

    -- Notes, history and the whitelist
    rows[#rows + 1] = createReasonRow(context, {
        id = "note",
        label = NativeShop.GetText("players.note.label"),
        description = NativeShop.GetText("players.note.description"),
        tooltip = NativeShop.GetText("players.note.tooltip"),
        prompt = NativeShop.GetText("players.note.prompt"),
        title = NativeShop.GetText("players.note.title"),
        action = "note",
        target = context.key,
    })
    rows[#rows + 1] = createHistoryRow(context, record)
    rows[#rows + 1] = createWhitelistRow(context, record)

    -- Admin access, but not your own
    if not you then
        rows[#rows + 1] = getAdminRow(context, record)
    end

    return rows
end

NativeShop.CreateMenu({
    id = "admin_moderation",
    permission = "admin",
    title = NativeShop.GetText("players.adminModeration.title"),
    scene = "description_no_price",
    parent = "admin_player",
    items = function(event)
        return getModerationRows(event.context or {})
    end,
    onEnter = Admin.ShowPlayerName,
})

--- Gets what a history entry says: who did it and why, and for how long when it is
--- a ban.
---@param entry table An entry of the record's history.
---@return any description
local function getHistoryDescription(entry)
    local reason = Admin.EndSentence(entry.reason)
    if entry.kind ~= "ban" then
        return NativeShop.GetText("players.history.by", {
            admin = entry.admin,
            reason = reason,
        })
    end

    if entry.expires == 0 then
        return NativeShop.GetText("players.history.byPermanent", {
            admin = entry.admin,
            reason = reason,
        })
    end

    return NativeShop.GetText("players.history.byFor", {
        admin = entry.admin,
        time = NativeShop.FormatDuration(entry.expires - entry.time),
        reason = reason,
    })
end

--- Creates the row of a history entry.
---@param entry table An entry of the record's history.
---@return table row
local function createHistoryEntryRow(entry)
    return {
        id = "entry_" .. entry.id,
        label = NativeShop.GetText("players.history.entry", {
            kind = HISTORY_KINDS[entry.kind] or entry.kind,
            number = entry.id,
        }),
        rightText = function()
            return Admin.FormatAgo(entry.time, Admin.data.now)
        end,
        description = getHistoryDescription(entry),
        tooltip = NativeShop.GetText("players.history.byName", { admin = entry.admin }),
    }
end

--- Gets the rows of a player's history, the newest first.
---@param context table { serverId, key, name } of the player.
---@return table[] rows
local function getHistoryRows(context)
    local record = Admin.GetRecord(context.key)
    local history = record and NativeShop.ToPlain(record.history) or {}
    local rows = {}
    for index = #history, 1, -1 do
        rows[#rows + 1] = createHistoryEntryRow(history[index])
    end

    if #rows == 0 then
        rows[1] = {
            id = "empty",
            label = NativeShop.GetText("players.empty.label"),
            enabled = false,
            description = NativeShop.GetText("players.empty.description"),
            tooltip = record and NativeShop.GetText("players.empty.aCleanRecord") or NativeShop.GetText("players.adminModeration.tooltip"),
        }
    end

    return rows
end

NativeShop.CreateMenu({
    id = "admin_history",
    permission = "admin",
    title = NativeShop.GetText("players.adminHistory.title"),
    scene = "description_no_price",
    parent = "admin_moderation",
    items = function(event)
        return getHistoryRows(event.context or {})
    end,
    onEnter = Admin.ShowPlayerName,
})
