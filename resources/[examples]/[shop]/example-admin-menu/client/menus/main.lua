-- The admin menu's first menu, one row per part of it, and the commands: the
-- menu, Noclip, the aim inspector, reports (for every player) and staff messages

local Admin <const> = ExampleAdminMenu.Admin
local Config <const> = ExampleAdminMenu.Config

-- The parts of the admin menu: the menu each row opens, its label, description
-- and tooltip, and what it shows on the right
local SECTIONS <const> = {
    {
        menu = "admin_players",
        label = NativeShop.GetText("main.players.label"),
        description = NativeShop.GetText("main.players.description"),
        tooltip = NativeShop.GetText("main.players.tooltip"),
        number = function()
            return #Admin.data.online
        end,
    },
    {
        menu = "admin_reports",
        label = NativeShop.GetText("main.reports.label"),
        description = NativeShop.GetText("main.whatPlayersSentWith", {
            command = Config.commands.report,
        }),
        tooltip = NativeShop.GetText("main.reports.tooltip"),
        number = function()
            return Admin.CountOpenReports()
        end,
    },
    {
        menu = "admin_self",
        label = NativeShop.GetText("main.yourself.label"),
        description = NativeShop.GetText("main.yourself.description"),
        tooltip = NativeShop.GetText("main.yourself.tooltip"),
        rightText = function()
            return Admin.state.mode ~= "normal" and Admin.MODE_NAMES[Admin.state.mode] or ""
        end,
    },
    {
        menu = "admin_teleport",
        label = NativeShop.GetText("main.teleport.label"),
        description = NativeShop.GetText("main.teleport.description"),
        tooltip = NativeShop.GetText("main.teleport.tooltip"),
    },
    {
        menu = "admin_vehicle",
        label = NativeShop.GetText("main.horseVehicle.label"),
        description = NativeShop.GetText("main.horseVehicle.description"),
        tooltip = NativeShop.GetText("main.horseVehicle.tooltip"),
    },
    {
        menu = "admin_world",
        label = NativeShop.GetText("main.world.label"),
        description = NativeShop.GetText("main.world.description"),
        tooltip = NativeShop.GetText("main.world.tooltip"),
    },
    {
        menu = "admin_server",
        label = NativeShop.GetText("main.server.label"),
        description = NativeShop.GetText("main.server.description"),
        tooltip = NativeShop.GetText("main.server.tooltip"),
    },
    {
        menu = "admin_developer",
        label = NativeShop.GetText("main.developer.label"),
        description = NativeShop.GetText("main.developer.description"),
        tooltip = NativeShop.GetText("main.developer.tooltip"),
    },
}

local main = NativeShop.CreateMenu({
    id = "admin",
    permission = "admin",
    title = NativeShop.GetText("main.admin.title"),
    subtitle = function()
        return NativeShop.GetText("main.playersOnline", { count = #Admin.data.online })
    end,
    scene = "description_no_price",
    -- Its own teleports don't close it, also when it opens from another menu (see
    -- Admin.GetOpenOptions)
    interrupts = Admin.MENU_INTERRUPTS,
    items = function()
        local rows = {}
        for index, section in ipairs(SECTIONS) do
            rows[index] = {
                id = section.menu,
                label = section.label,
                description = section.description,
                tooltip = section.tooltip,
                rightText = section.rightText,
                number = section.number,
                opens = section.menu,
            }
        end

        return rows
    end,
})

--- Opens the admin menu.
local function openMenu()
    main:Open(Admin.GetOpenOptions())
end

if Config.openControl then
    NativeShop.BindKey(main, {
        control = Config.openControl,
        text = NativeShop.GetText("main.text"),
        options = Admin.GetOpenOptions(),
    })
end

--- Runs a subcommand only admins may use, telling anyone else why not.
---@param run function The subcommand.
---@return function run
local function adminsOnly(run)
    return function(arguments)
        if not NativeShop.IsAllowed("admin") then
            NativeShop.Notify(Admin.NO_ACCESS)
            return
        end

        run(arguments)
    end
end

-- /admin_menu opens the menu; its subcommands turn Noclip, Freecam and the aim
-- inspector on or off
NativeShop.RegisterCommand(Config.commands.menu, {
    help = NativeShop.GetText("main.commands.menu"),
    run = openMenu,
    subcommands = {
        noclip = {
            help = NativeShop.GetText("main.commands.noclip"),
            run = adminsOnly(function()
                Admin.ToggleFlying("noclip")
            end),
        },
        freecam = {
            help = NativeShop.GetText("main.commands.freecam"),
            run = adminsOnly(function()
                Admin.ToggleFlying("freecam")
            end),
        },
        inspect = {
            help = NativeShop.GetText("main.commands.inspect"),
            run = adminsOnly(function()
                local on = not Admin.state.inspecting
                Admin.SetInspecting(on)
                NativeShop.Notify(on and Admin.GetInspectorTip() or NativeShop.GetText("main.aimInspectorOff"), on and 5000 or nil)
            end),
        },
    },
})

-- Any player may report, about another player when they give a server id. The
-- server takes one report every Config.reportCooldownSeconds from each player
NativeShop.RegisterCommand(Config.commands.report, {
    help = NativeShop.GetText("main.commands.report"),
    args = {
        {
            name = "server id",
            help = NativeShop.GetText("main.commands.reportTarget"),
            optional = true,
        },
    },
    run = function(arguments)
        local message = Admin.AskText({
            title = NativeShop.GetText("main.yourReportTo.title"),
            maxLength = 200,
        })
        if not message then return end

        local ok, text = NativeShop.Request("report", message, tonumber(arguments[1]))
        NativeShop.Notify(ok and text or ("~COLOR_RED~" .. NativeShop.ToString(text)))
    end,
})

-- A message to every admin on the server, typed after the command or on the
-- keyboard
NativeShop.RegisterCommand(Config.commands.staff, {
    help = NativeShop.GetText("main.commands.staff"),
    args = {
        {
            name = "message",
            help = NativeShop.GetText("main.commands.staffMessage"),
            optional = true,
        },
    },
    run = adminsOnly(function(arguments)
        local message = #arguments > 0 and table.concat(arguments, " ") or Admin.AskText({
            title = NativeShop.GetText("main.messageToThe.title"),
            maxLength = 200,
        })
        if not message then return end

        local ok, text = NativeShop.Request("staff", message)
        if not ok then
            NativeShop.Notify("~COLOR_RED~" .. NativeShop.ToString(text))
        end
    end),
})
