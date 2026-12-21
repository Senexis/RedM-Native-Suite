-- The admin menu's settings, read by both its client and its server side

local Config = {}
ExampleAdminMenu.Config = Config

-- The chat commands: the menu (with the subcommands noclip, freecam and inspect,
-- which turn Noclip, Freecam and the aim inspector on or off), a report to the
-- admins (anyone may use it) and a message to the other admins
Config.commands = {
    menu = "admin_menu",
    report = "report",
    staff = "staff",
}

-- A control that opens the menu when held, such as "INPUT_PHOTO_MODE"; nil for
-- none
Config.openControl = nil

-- The ace permission every command and every request to the server needs
-- Give it with `add_ace group.admin adminmenu allow`
Config.permission = "adminmenu"

-- The group Make Admin puts a player in, which gets the permission above. Make
-- Admin runs add_principal and remove_principal, which need `add_ace
-- resource.example-admin-menu command.add_principal allow` (and the same for
-- remove_principal)
Config.adminGroup = "group.admin"

-- How often a menu that shows the players asks for the list again, in ms
Config.refreshMs = 2000

-- The speeds Noclip and Freecam step through with their Speed control, in
-- meters a second
Config.flySpeedsM = { 2.0, 5.0, 10.0, 25.0, 50.0 }

-- The speed of Config.flySpeedsM that Noclip and Freecam start at
Config.flySpeedIndex = 3

-- How many times faster Noclip and Freecam fly while you hold Sprint
Config.flySprintFactor = 5.0

-- How much faster the player runs with Super Jump, as a factor of normal speed
Config.superJumpRunRate = 1.15

-- How many times harder punches and melee attacks hit with Super Punch
Config.superPunchFactor = 100

-- How hard Super Drive pushes a vehicle forward each frame, as a force
Config.superDriveForce = 2.0

-- How many rounds Give Weapon, Refill Ammo and Fill All Ammo give
Config.ammoRounds = 100

-- How long the Make High troll lasts, in seconds
Config.highSeconds = 15

-- How long the Make Drunk troll lasts, in seconds
Config.drunkSeconds = 30

-- How long the Haunt troll lasts, in seconds
Config.hauntSeconds = 10

-- How far around the player the Everyone Attacks troll turns people, in meters
Config.attackRangeM = 40.0

-- How far from the player the Closest Object tool looks, in meters
Config.objectRangeM = 10.0

-- How far the aim inspector's line reaches from the camera, in meters
Config.inspectRangeM = 60.0

-- The controls that print or delete what the aim inspector shows
Config.inspectPrintControl = "INPUT_INTERACT_OPTION1"
Config.inspectDeleteControl = "INPUT_INTERACT_OPTION2"

-- How far around the player the names over players' heads show, in meters
Config.namesRangeM = 150.0

-- How far under the spectated player the admin waits, hidden, in meters
Config.spectateBelowM = 15.0

-- The furthest coordinate a teleport goes to, in either direction
-- Anything further is refused, as it would put the player off the map
Config.teleportLimit = 10000

-- The radii Clear Area's Range row steps through, in meters: the smallest, the
-- largest and the step
Config.clearRangeM = { min = 25, max = 250, step = 25 }

-- How long a weather change takes to blend in, in seconds
Config.weatherTransitionSeconds = 15.0

-- How long the warning shows on the warned player's screen, in ms
Config.warningMs = 15000

-- How long a direct message shows on the player's screen, in ms
Config.messageMs = 10000

-- The ban lengths the Ban row offers, in hours; 0 is permanent
Config.banHours = { 1, 6, 24, 72, 168, 720, 0 }

-- The identifiers a ban covers: a player who joins with any of them is turned
-- away
Config.banIdentifiers = { "license", "license2", "steam", "discord", "xbl", "live", "fivem" }

-- How many players the Recent tab keeps, who were on the server before
Config.recentLimit = 50

-- How long a player waits between two reports, in seconds
Config.reportCooldownSeconds = 60

-- Resources the Resources menu never stops: the menu itself and the core it needs
Config.protectedResources = { "example-admin-menu", "native-shop" }

-- The places the Places menu teleports to: the train stations of each town
Config.places = {
    { label = "Annesburg", x = 2934.17, y = 1273.33, z = 44.65 },
    { label = "Armadillo", x = -3734.23, y = -2602.26, z = -12.92 },
    { label = "Blackwater", x = -738.6, y = -1252.06, z = 44.73 },
    { label = "Colter", x = -1294.83, y = 2416.53, z = 305.95 },
    { label = "Emerald Ranch", x = 1519.55, y = 431.54, z = 90.68 },
    { label = "Lagras", x = 2108.46, y = -584.87, z = 41.68 },
    { label = "MacFarlane's Ranch", x = -2490.51, y = -2438.06, z = 60.58 },
    { label = "Manzanita Post", x = -1995.51, y = -1610.6, z = 118.12 },
    { label = "Rhodes", x = 1269.28, y = -1297.57, z = 76.96 },
    { label = "Saint Denis", x = 2695.01, y = -1446.75, z = 46.27 },
    { label = "Strawberry", x = -1783.89, y = -430.47, z = 156.47 },
    { label = "Tumbleweed", x = -5425.02, y = -2920.0, z = 0.94 },
    { label = "Valentine", x = -175.07, y = 640.54, z = 114.13 },
    { label = "Van Horn", x = 2892.0, y = 619.93, z = 57.73 },
    { label = "Wapiti", x = 486.88, y = 2209.39, z = 246.88 },
}
