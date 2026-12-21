-- Server: messages to everyone or to the admins, kicking everyone, closing the
-- server to new players, the whitelist, the bans and the resources

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

--- Asks for a text and calls an action with it.
---@param title any The keyboard's title.
---@param action string The action callback's name.
---@return boolean? ok
---@return any text
local function sendText(title, action)
    local text = Admin.AskText({ title = title, maxLength = 200 })
    if not text then return end

    return Admin.Run(action, text)
end

--- Gets the server state, or nil while it loads.
---@return table? state
local function getState()
    return Admin.data.server or nil
end

--- Checks whether the server state came in, for the rows that change it.
---@return boolean
local function isLoaded()
    return Admin.data.server ~= false
end

NativeShop.CreateMenu({
    id = "admin_server",
    permission = "admin",
    title = NativeShop.GetText("server.adminServer.title"),
    subtitle = NativeShop.GetText("server.adminServer.subtitle"),
    scene = "description_no_price",
    parent = "admin",
    store = Admin.data,
    items = {
        {
            id = "players",
            label = NativeShop.GetText("server.players.label"),
            rightText = function()
                local state = getState()
                if not state then return "" end

                return NativeShop.GetText("server.players.count", {
                    players = NativeShop.FormatNumber(state.players),
                    max = NativeShop.FormatNumber(state.maxPlayers),
                })
            end,
            description = function()
                local state = getState()
                if not state then
                    return NativeShop.GetText("server.players.loadingTheServerState")
                end

                return NativeShop.GetText("server.atMostPlayersWere", {
                    name = state.name,
                    peak = NativeShop.GetText("server.players.peak", { count = state.peak }),
                })
            end,
            tooltip = Admin.LIVE_TOOLTIP,
        },
        {
            id = "uptime",
            label = NativeShop.GetText("server.uptime.label"),
            rightText = function()
                local state = getState()
                return state and NativeShop.FormatDuration(state.uptime) or ""
            end,
            description = NativeShop.GetText("server.uptime.description"),
            tooltip = NativeShop.GetText("server.uptime.tooltip"),
        },
        {
            id = "announce",
            label = NativeShop.GetText("server.announce.label"),
            description = NativeShop.GetText("server.announce.description"),
            tooltip = Admin.KEYBOARD_TOOLTIP,
            prompts = { select = NativeShop.GetText("server.announce.select") },
            onSelect = function()
                return sendText(NativeShop.GetText("server.announce.label"), "announce")
            end,
        },
        {
            id = "staff",
            label = NativeShop.GetText("server.staff.label"),
            description = NativeShop.GetText("server.sendsYourMessageTo", {
                command = Config.commands.staff,
            }),
            tooltip = Admin.KEYBOARD_TOOLTIP,
            prompts = { select = NativeShop.GetText("server.staff.select") },
            onSelect = function()
                return sendText(NativeShop.GetText("server.staff.messageToTheAdmins"), "staff")
            end,
        },
        {
            id = "kick_all",
            label = NativeShop.GetText("server.kickAll.label"),
            description = NativeShop.GetText("server.kickAll.description"),
            tooltip = NativeShop.GetText("server.kickAll.tooltip"),
            prompts = { select = NativeShop.GetText("server.kickAll.kick.label") },
            onSelect = function()
                local reason = Admin.AskText({
                    title = NativeShop.GetText("server.kickAll.reasonForTheKick"),
                    maxLength = 200,
                })
                if not reason then return end

                local question = NativeShop.GetText("server.kickAll.confirm")
                if not NativeShop.Confirm(question, {
                    description = Admin.EndSentence(reason),
                    tooltip = NativeShop.GetText("server.kickAll.confirmTooltip"),
                    confirm = NativeShop.GetText("server.kickAll.kick.label"),
                    focus = "cancel",
                }) then
                    return
                end

                return Admin.Run("kickAll", reason)
            end,
        },
        {
            id = "lock",
            label = NativeShop.GetText("server.lock.label"),
            toggle = true,
            bind = "server.locked",
            enabled = isLoaded,
            reason = NativeShop.GetText("server.players.loadingTheServerState"),
            description = NativeShop.GetText("server.lock.description"),
            tooltip = NativeShop.GetText("server.lock.tooltip"),
            onChange = function(event)
                local ok, text = Admin.Run("lock", event.value)
                if not ok then
                    Admin.data.server.locked = event.previous
                end

                return ok, text
            end,
        },
        {
            id = "whitelist",
            label = NativeShop.GetText("server.whitelist.label"),
            rightText = function()
                local state = getState()
                if not state then return "" end

                return state.whitelist.enabled and NativeShop.GetText("server.lock.on") or NativeShop.GetText("server.lock.off")
            end,
            description = function()
                local state = getState()
                return NativeShop.GetText("server.letsInOnlyThe", {
                    asked = NativeShop.GetText("server.whitelist.asked", {
                        count = state and #state.whitelist.requests or 0,
                    }),
                })
            end,
            tooltip = NativeShop.GetText("server.whitelist.tooltip"),
            opens = "admin_whitelist",
        },
        {
            id = "bans",
            label = NativeShop.GetText("server.bans.label"),
            number = function()
                local state = getState()
                return state and state.bans or 0
            end,
            description = NativeShop.GetText("server.bans.description"),
            tooltip = NativeShop.GetText("server.bans.tooltip"),
            opens = "admin_bans",
        },
        {
            id = "resources",
            label = NativeShop.GetText("server.resources.label"),
            description = NativeShop.GetText("server.resources.description"),
            tooltip = NativeShop.GetText("server.resources.tooltip"),
            opens = "admin_resources",
        },
    },
})

-- The whitelist: turning it on or off, the players who asked to join while it
-- was on, and the players allowed

--- Gets the Whitelist menu's rows, rebuilt when the server state changes.
---@return table[] rows
local function getWhitelistRows()
    local state = Admin.data.server
    local whitelist = state and NativeShop.ToPlain(state.whitelist) or {
        enabled = false,
        requests = {},
        allowed = {},
    }
    local rows = {
        {
            id = "enabled",
            label = NativeShop.GetText("server.whitelist.label"),
            toggle = true,
            store = Admin.data,
            bind = "server.whitelist.enabled",
            enabled = isLoaded,
            reason = NativeShop.GetText("server.players.loadingTheServerState"),
            description = NativeShop.GetText("server.enabled.description"),
            tooltip = NativeShop.GetText("server.lock.tooltip"),
            onChange = function(event)
                local ok, text = Admin.Run("whitelist", "enable", nil, event.value)
                if not ok then
                    Admin.data.server.whitelist.enabled = event.previous
                end

                return ok, text
            end,
        },
    }

    -- The players who asked to join, newest first
    for index, request in ipairs(whitelist.requests) do
        rows[#rows + 1] = {
            id = "request_" .. index,
            label = request.name,
            rightText = function()
                return Admin.FormatAgo(request.time, Admin.data.now)
            end,
            tabs = { "requests" },
            description = NativeShop.GetText("server.request.description"),
            tooltip = NativeShop.GetText("server.request.tooltip"),
            prompts = {
                select = NativeShop.GetText("server.request.select"),
                option = {
                    label = NativeShop.GetText("server.request.dismiss.label"),
                    hold = true,
                },
            },
            onSelect = function()
                return Admin.Run("whitelist", "allow", request.key)
            end,
            onOption = function()
                return Admin.Run("whitelist", "dismiss", request.key)
            end,
        }
    end

    -- The players allowed, by name
    for index, allowed in ipairs(whitelist.allowed) do
        rows[#rows + 1] = {
            id = "allowed_" .. index,
            label = allowed.name,
            tabs = { "allowed" },
            description = (allowed.by and NativeShop.GetText("server.allowedByRemovingThem", { name = allowed.by }) or NativeShop.GetText("server.allowedRemovingThem")),
            tooltip = NativeShop.GetText("server.allowed.tooltip"),
            prompts = {
                select = { label = NativeShop.GetText("server.allowed.remove.label"), hold = true },
            },
            onSelect = function()
                return Admin.Run("whitelist", "remove", allowed.key)
            end,
        }
    end

    -- Say why a tab is empty
    if #whitelist.requests == 0 then
        rows[#rows + 1] = {
            id = "no_requests",
            label = NativeShop.GetText("server.noRequests.label"),
            tabs = { "requests" },
            enabled = false,
            description = NativeShop.GetText("server.noRequests.description"),
            tooltip = NativeShop.GetText("server.noRequests.tooltip"),
        }
    end

    if #whitelist.allowed == 0 then
        rows[#rows + 1] = {
            id = "no_allowed",
            label = NativeShop.GetText("server.noAllowed.label"),
            tabs = { "allowed" },
            enabled = false,
            description = NativeShop.GetText("server.noAllowed.description"),
            tooltip = NativeShop.GetText("server.noAllowed.tooltip"),
        }
    end

    return rows
end

NativeShop.CreateMenu({
    id = "admin_whitelist",
    permission = "admin",
    title = NativeShop.GetText("server.adminWhitelist.title"),
    subtitle = NativeShop.GetText("server.adminWhitelist.subtitle"),
    scene = "description",
    parent = "admin_server",
    tabs = {
        { id = "requests", label = NativeShop.GetText("server.requests.label") },
        { id = "allowed", label = NativeShop.GetText("server.allowed.label") },
    },
    items = getWhitelistRows,
})

-- The bans in force, each lifted by holding

NativeShop.CreateMenu({
    id = "admin_bans",
    permission = "admin",
    title = NativeShop.GetText("server.adminBans.title"),
    subtitle = NativeShop.GetText("server.adminBans.subtitle"),
    scene = "description_no_price",
    parent = "admin_server",
    items = function()
        local rows = {}
        for _, ban in ipairs(Admin.data.bans) do
            rows[#rows + 1] = {
                id = "ban_" .. ban.id,
                label = ban.name,
                rightText = ban.expiry,
                description = NativeShop.GetText("server.banBy", {
                    id = ban.id,
                    admin = ban.admin,
                    time = Admin.FormatAgo(ban.time, NativeShop.ToPlain(Admin.data).now),
                    reason = Admin.EndSentence(ban.reason),
                }),
                tooltip = NativeShop.GetText("server.ban.tooltip"),
                prompts = {
                    select = { label = NativeShop.GetText("server.ban.lift.label"), hold = true },
                    option = NativeShop.GetText("server.ban.option"),
                },
                onSelect = function()
                    return Admin.Run("unban", ban.id)
                end,
                onOption = function()
                    Admin.OpenPlayer({ key = ban.key, name = ban.name })
                end,
            }
        end

        if #rows == 0 then
            rows[1] = {
                id = "none",
                label = NativeShop.GetText("server.none.label"),
                enabled = false,
                description = NativeShop.GetText("server.none.description"),
                tooltip = NativeShop.GetText("server.none.tooltip"),
            }
        end

        return rows
    end,
})

-- The server's resources: started ones restart or stop, stopped ones start

-- What each resource state is called
local STATES <const> = {
    started = NativeShop.GetText("server.resourceStates.started"),
    starting = NativeShop.GetText("server.resourceStates.starting"),
    stopped = NativeShop.GetText("server.resourceStates.stopped"),
    stopping = NativeShop.GetText("server.resourceStates.stopping"),
    uninitialized = NativeShop.GetText("server.resourceStates.uninitialized"),
}

--- Creates the row of a resource.
---@param resource table { name, state, description, protected }
---@return table row
local function createResourceRow(resource)
    local started = resource.state == "started"
    local row = {
        id = "resource_" .. resource.name:gsub("[^%w]", "_"),
        label = resource.name,
        rightText = STATES[resource.state] or resource.state,
        description = resource.description ~= "" and Admin.EndSentence(resource.description) or NativeShop.GetText("server.resource.thisResourceHasNo"),
        tooltip = NativeShop.GetText("server.resource.tooltip"),
        prompts = {
            select = { label = NativeShop.GetText("server.resource.restart.label"), hold = true },
            option = { label = NativeShop.GetText("server.resource.stop.label"), hold = true },
        },
        onSelect = function()
            return Admin.Run("resource", resource.name, "restart")
        end,
        onOption = function()
            return Admin.Run("resource", resource.name, "stop")
        end,
    }

    if not started then
        row.tooltip = NativeShop.GetText("server.tooltip")
        row.prompts = { select = NativeShop.GetText("server.select") }
        row.onSelect = function()
            return Admin.Run("resource", resource.name, "start")
        end
        row.onOption = nil
    elseif resource.protected then
        row.tooltip = NativeShop.GetText("server.tooltip2")
        row.prompts = {}
        row.onSelect = nil
        row.onOption = nil
    end

    return row
end

NativeShop.CreateMenu({
    id = "admin_resources",
    permission = "admin",
    title = NativeShop.GetText("server.adminResources.title"),
    subtitle = NativeShop.GetText("server.adminResources.subtitle"),
    scene = "description_no_price",
    parent = "admin_server",
    search = { name = NativeShop.GetText("server.searchName") },
    items = function()
        local rows = {}
        for _, resource in ipairs(Admin.data.resources) do
            rows[#rows + 1] = createResourceRow(resource)
        end

        if #rows == 0 then
            rows[1] = {
                id = "none",
                label = NativeShop.GetText("server.none.label2"),
                enabled = false,
                description = NativeShop.GetText("server.none.theListComesFrom"),
                tooltip = NativeShop.GetText("server.none.tooltip2"),
            }
        end

        return rows
    end,
})
