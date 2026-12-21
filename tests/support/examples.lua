-- The store examples in resources/[examples]/[shop] run against the mock with
-- the demos, native-translate and native-catalog, debug mode on: the natives
-- they call answered as the game would, the admin menu's server faked, and
-- helpers that drive the shop menu and check what every menu shows

local lu = require("luaunit")
local Fixture = require("support.fixture")

local Examples = {}

-- The store examples, in the order the demos' Examples menu lists them
Examples.NAMES = {
    "example-general-store",
    "example-gunsmith",
    "example-stables",
    "example-tailor",
    "example-train-station",
    "example-moonshiner",
    "example-admin-menu",
    "example-world-states",
    "example-catalog",
}

--- Fails the test unless a condition holds, with a formatted message.
---@param condition any
---@param template string
---@param ... any Format arguments.
local function check(condition, template, ...)
    if not condition then
        lu.fail(template:format(...))
    end
end

--- Starts native-shop and store examples with debug mode on in a fresh mock,
--- and gives back the world they run in, with its helpers.
---@param only string[]? The examples, and "base-demos" for the demos; every
--- example and no demos when nil.
---@return table world
function Examples.Start(only)
    local Mock = Fixture.NewShopMock()
    local globals = Mock.globals

    -- The natives the examples call, as the game would answer them
    local player = {
        pos = { x = -170.0, y = 630.0, z = 114.0 },
        weapons = {},
        ammo = {},
        worn = {},
    }
    local started = {}
    local others = {
        { id = 7, server = 12, name = "Dutch", pos = { x = -160.0, y = 640.0, z = 114.0 } },
        { id = 8, server = 15, name = "Sadie", pos = { x = 2690.0, y = -1440.0, z = 46.0 } },
    }

    --- The local player's index, always 0.
    ---@return integer
    globals.PlayerId = function()
        return 0
    end

    --- The local player and the other players.
    ---@return integer[]
    globals.GetActivePlayers = function()
        local out = { 0 }
        for _, otherPlayer in ipairs(others) do
            out[#out + 1] = otherPlayer.id
        end

        return out
    end

    --- Gets the other player with a player index.
    ---@param playerIndex integer
    ---@return table?
    local function other(playerIndex)
        for _, otherPlayer in ipairs(others) do
            if otherPlayer.id == playerIndex then return otherPlayer end
        end
    end

    --- A player's ped: 1 for the local player, 100 + index for the others.
    ---@param playerIndex integer
    ---@return integer
    globals.GetPlayerPed = function(playerIndex)
        return playerIndex == 0 and 1 or 100 + playerIndex
    end

    --- A player's server id.
    ---@param playerIndex integer
    ---@return integer
    globals.GetPlayerServerId = function(playerIndex)
        return playerIndex == 0 and 3 or other(playerIndex).server
    end

    --- The player index for a server id, or -1.
    ---@param serverId integer
    ---@return integer
    globals.GetPlayerFromServerId = function(serverId)
        if serverId == 3 then return 0 end

        for _, otherPlayer in ipairs(others) do
            if otherPlayer.server == serverId then return otherPlayer.id end
        end

        return -1
    end

    --- A player's name.
    ---@param playerIndex integer
    ---@return string
    globals.GetPlayerName = function(playerIndex)
        return playerIndex == 0 and "Arthur" or other(playerIndex).name
    end

    --- A ped's position.
    ---@param ped integer
    ---@return table
    globals.GetEntityCoords = function(ped)
        local position
        if ped == 1 then
            position = player.pos
        elseif ped > 500 then
            position = { x = player.pos.x + 5.0, y = player.pos.y, z = player.pos.z }
        else
            position = other(ped - 100).pos
        end

        return globals.vector3(position.x, position.y, position.z)
    end

    --- Whether the player rides; never.
    ---@return boolean
    globals.IsPedOnMount = function()
        return false
    end

    --- Whether a resource is started.
    ---@param name string
    ---@return string
    globals.GetResourceState = function(name)
        return started[name] and "started" or "missing"
    end

    -- The client's saved strings, by key
    local kvp = {}

    --- Reads a saved string.
    ---@param key string
    ---@return string?
    globals.GetResourceKvpString = function(key)
        return kvp[key]
    end

    --- Saves a string.
    ---@param key string
    ---@param value string
    globals.SetResourceKvp = function(key, value)
        kvp[key] = value
    end

    --- Reads a saved int, 0 when none.
    ---@param key string
    ---@return integer
    globals.GetResourceKvpInt = function(key)
        return math.tointeger(tonumber(kvp[key])) or 0
    end

    --- Saves an int.
    ---@param key string
    ---@param value integer
    globals.SetResourceKvpInt = function(key, value)
        kvp[key] = tostring(value)
    end

    --- Deletes a saved string.
    ---@param key string
    globals.DeleteResourceKvp = function(key)
        kvp[key] = nil
    end

    --- Whether the player has a weapon.
    ---@param hash integer
    ---@return integer
    globals.HasPedGotWeapon = function(_, hash)
        return player.weapons[hash] and 1 or 0
    end

    --- Gives the player a weapon with some ammo.
    ---@param hash integer
    ---@param ammo integer
    globals.GiveWeaponToPed = function(_, hash, ammo)
        player.weapons[hash] = true
        player.ammo[hash] = ammo
    end

    --- Adds ammo for a weapon.
    ---@param hash integer
    ---@param rounds integer
    globals.AddAmmoToPed = function(_, hash, rounds)
        player.ammo[hash] = (player.ammo[hash] or 0) + rounds
    end

    --- Records a clothing item as worn.
    ---@param hash integer
    globals.ApplyShopItemToPed = function(_, hash)
        player.worn[#player.worn + 1] = hash
    end

    --- Does nothing.
    globals.UpdateShopItemWearableState = function() end

    --- Does nothing.
    globals.UpdatePedVariation = function() end

    --- Does nothing.
    globals.DoScreenFadeOut = function() end

    --- Does nothing.
    globals.DoScreenFadeIn = function() end

    --- Whether the screen is faded out; always.
    ---@return integer
    globals.IsScreenFadedOut = function()
        return 1
    end

    --- Whether the ground around an entity has loaded; always.
    ---@return integer
    globals.HasCollisionLoadedAroundEntity = function()
        return 1
    end

    --- Moves the player.
    ---@param x number
    ---@param y number
    ---@param z number
    globals.SetEntityCoords = function(_, x, y, z)
        player.pos = { x = x, y = y, z = z }
    end

    -- The admin menu's and the world states' ace permissions, which the player has
    Mock.aces.adminmenu = true
    Mock.aces.worldstates = true

    -- The admin menu's server: everyone may use it, and it lists the three players
    local server = {
        requests = {},
        players = {
            {
                serverId = 3,
                key = "license:arthur",
                name = "Arthur",
                position = { x = -170.0, y = 630.0, z = 114.0 },
                health = 100,
                session = 300,
            },
            {
                serverId = 12,
                key = "license:dutch",
                name = "Dutch",
                position = { x = -160.0, y = 640.0, z = 114.0 },
                health = 80,
                session = 4000,
            },
            {
                serverId = 15,
                key = "license:sadie",
                name = "Sadie",
                position = { x = 2690.0, y = -1440.0, z = 46.0 },
                health = 50,
                session = 60,
            },
        },
        recent = {
            { key = "license:micah", name = "Micah", lastSeen = 1000 },
        },
        reports = {},
        world = {},
    }

    --- Gets a player's record, as the admin menu's server sends it.
    ---@param key string The player's key.
    ---@return table record
    local function getRecord(key)
        server.records = server.records or {}
        if not server.records[key] then
            server.records[key] = {
                key = key,
                name = key:match(":(.+)$"),
                identifiers = { license = key, discord = "discord:1234" },
                firstSeen = 100,
                firstSeenText = "2026-10-01 12:00 UTC",
                lastSeen = 1000,
                playSeconds = 7200,
                pastSeconds = 3200,
                history = {},
                counts = {},
            }
        end

        return server.records[key]
    end

    --- Gets the reports, as the admin menu's server sends them.
    ---@return table patch
    local function getReportsPatch()
        return { reports = server.reports, now = 2000 }
    end

    -- The stamina, dead eye and speed every player's client reports
    local STATS = { stamina = 60, deadEye = 40, speed = 5.0 }

    --- Sends the clients' events to the simulated servers.
    ---@param name string
    ---@param ... any The request's arguments.
    globals.TriggerServerEvent = function(name, ...)
        Mock.sendToServer(name, ...)
    end

    -- The admin menu's server side: the core's server api with the menu's callbacks,
    -- answered from the data above. Every call is recorded in server.requests
    local adminServer = Mock.startServer("example-admin-menu", {
        "resources/native-shop/server/api.lua",
    })

    --- Registers one of the admin menu's callbacks on its simulated server.
    ---@param name string The callback's name.
    ---@param handler function Gets the call's arguments and returns ok, ...
    local function answer(name, handler)
        adminServer.NativeShop.RegisterCallback(name, function(_, ...)
            server.requests[#server.requests + 1] = { name = name, args = { ... } }
            return handler(...)
        end, { ace = "adminmenu" })
    end

    --- Gets the server state, as the admin menu's server sends it.
    ---@return table patch
    local function getServerPatch()
        return {
            server = {
                locked = server.locked == true,
                whitelist = {
                    enabled = false,
                    allowed = {},
                    requests = { { key = "license:john", name = "John", time = 1900 } },
                },
                bans = 0,
                players = 3,
                maxPlayers = 32,
                peak = 5,
                uptime = 3700,
                name = "Simulated Server",
            },
        }
    end

    --- Adds a warning or a note to a player's history.
    ---@param kind string "warn" or "note".
    ---@param key string The player's key.
    ---@param text string What the admin typed.
    ---@return boolean ok
    ---@return nil text
    ---@return table patch
    local function addHistory(kind, key, text)
        local record = getRecord(key)
        record.history[#record.history + 1] = {
            id = #record.history + 1,
            kind = kind,
            admin = "Arthur",
            reason = text,
            time = 2000,
        }
        record.counts[kind] = (record.counts[kind] or 0) + 1
        return true, nil, { records = { [key] = record }, now = 2000 }
    end

    answer("players", function()
        return true, { online = server.players, recent = server.recent, now = 2000 }
    end)
    answer("stats", function(target)
        return true, { stats = { [target] = STATS } }
    end)
    answer("record", function(key)
        return true, { records = { [key] = getRecord(key) }, now = 2000 }
    end)
    answer("warn", function(target, text)
        return addHistory("warn", "license:" .. (target == 12 and "dutch" or "sadie"), text)
    end)
    answer("note", function(key, text)
        return addHistory("note", key, text)
    end)
    answer("reports", function()
        return true, getReportsPatch()
    end)
    answer("claimReport", function(id)
        for _, report in ipairs(server.reports) do
            if report.id == id then
                report.claimedBy = report.claimedBy == nil and "Arthur" or nil
            end
        end

        return true, nil, getReportsPatch()
    end)
    answer("closeReport", function(id)
        for _, report in ipairs(server.reports) do
            if report.id == id then
                report.open = not report.open
            end
        end

        return true, nil, getReportsPatch()
    end)
    answer("serverState", function()
        return true, getServerPatch()
    end)
    answer("lock", function(on)
        server.locked = on == true
        return true, nil, getServerPatch()
    end)
    answer("bans", function()
        return true, { bans = {}, now = 2000 }
    end)
    answer("resources", function()
        return true, {
            resources = {
                {
                    name = "example-admin-menu",
                    state = "started",
                    description = "Admin menu",
                    protected = true,
                },
                {
                    name = "example-stables",
                    state = "started",
                    description = "",
                    protected = false,
                },
                { name = "spawnmanager", state = "stopped", description = "", protected = false },
            },
        }
    end)
    answer("places", function()
        return true, { places = {} }
    end)
    answer("world", function()
        return true, server.world
    end)
    answer("setWorld", function(field, value)
        server.world[field] = value ~= "natural" and value or nil
        Mock.trigger("example-admin-menu:world", server.world, field)
        return true
    end)
    answer("goTo", function()
        return true
    end)
    answer("announce", function()
        return true
    end)
    answer("delete", function()
        return true
    end)

    -- Anyone may send a report, as on the server
    adminServer.NativeShop.RegisterCallback("report", function(_, message, target)
        server.requests[#server.requests + 1] = { name = "report", args = { message, target } }
        table.insert(server.reports, 1, {
            id = #server.reports + 1,
            reporterId = 3,
            reporterKey = "license:arthur",
            reporterName = "Arthur",
            targetId = target,
            targetKey = target and "license:dutch",
            targetName = target and "Dutch",
            message = message,
            position = { x = -165.0, y = 635.0, z = 114.0 },
            time = 1990,
            open = true,
            replies = 0,
        })
        return true, adminServer.NativeShop.GetText("server.reportSent", {
            number = #server.reports,
        })
    end)

    --- Gets the last request the admin menu sent with this name.
    ---@param name string
    ---@return table? request { name, args }
    local function lastRequest(name)
        for index = #server.requests, 1, -1 do
            if server.requests[index].name == name then return server.requests[index] end
        end
    end

    --- Gets every request the admin menu sent with this name.
    ---@param name string
    ---@return table[] requests { name, args }
    local function requestsNamed(name)
        local found = {}
        for _, request in ipairs(server.requests) do
            if request.name == name then
                found[#found + 1] = request
            end
        end

        return found
    end

    --- How fast an entity moves; always 5 m/s.
    ---@return number
    globals.GetEntitySpeed = function()
        return 5.0
    end

    --- A ped's heading; always north.
    ---@return number
    globals.GetEntityHeading = function()
        return 0.0
    end

    --- A ped's health; always 80 of 100.
    ---@return integer
    globals.GetEntityHealth = function()
        return 80
    end

    --- A ped's highest health.
    ---@return integer
    globals.GetEntityMaxHealth = function()
        return 100
    end

    --- Whether a ped is dead; never.
    ---@return boolean
    globals.IsEntityDead = function()
        return false
    end

    --- The vehicle a ped is in; none.
    ---@return integer
    globals.GetVehiclePedIsIn = function()
        return 0
    end

    --- Records whether the player is invincible.
    ---@param on boolean
    globals.SetEntityInvincible = function(_, on)
        player.invincible = on
    end

    --- The onscreen keyboard: shows nothing, and the player types keyboard.text for a
    --- few frames.
    local keyboard = { text = "Hello" }
    local keyboardFrames = nil
    globals.DisplayOnscreenKeyboard = function()
        keyboardFrames = 20
    end

    --- The keyboard's state: 3 (not up) before it shows, 0 while the player types, then
    --- 1 (done).
    ---@return integer
    globals.UpdateOnscreenKeyboard = function()
        if not keyboardFrames then return 3 end
        if keyboardFrames == 0 then return 1 end

        keyboardFrames = keyboardFrames - 1
        return 0
    end

    --- What the player typed.
    ---@return string
    globals.GetOnscreenKeyboardResult = function()
        keyboardFrames = nil
        return keyboard.text
    end

    --- Closes the keyboard.
    globals.CancelOnscreenKeyboard = function()
        keyboardFrames = nil
    end

    --- The keyboard's result fonts; nothing to draw.
    globals.NextOnscreenKeyboardResultWillDisplayUsingTheseFonts = function() end

    --- Whether a waypoint is set; never.
    ---@return boolean
    globals.IsWaypointActive = function()
        return false
    end

    --- Whether a ped is in a scenario; never.
    ---@return boolean
    globals.IsPedUsingAnyScenario = function()
        return false
    end

    --- The interior an entity is in; outside.
    ---@return integer
    globals.GetInteriorFromEntity = function()
        return 0
    end

    --- The map zone of a type at a point: Valentine within 400 m of it (towns, type 1);
    --- Guarma south of y -5000 and the mainland otherwise (any other type).
    ---@param position table
    ---@param zoneType integer
    ---@return integer
    globals.GetMapZoneAtCoords = function(position, zoneType)
        if zoneType == 1 then
            local near = (position.x + 280.0) ^ 2 + (position.y - 790.0) ^ 2 < 400.0 ^ 2
            return near and Mock.joaat("valentine") or 0
        end

        return position.y < -5000.0 and Mock.joaat("Guarma") or Mock.joaat("NewHanover")
    end

    --- The entities of a pool: two empty wagons 5 m away, 501 and 502, and no objects.
    ---@param pool string
    ---@return integer[]
    globals.GetGamePool = function(pool)
        return pool == "CVehicle" and { 501, 502 } or {}
    end

    --- Whether an entity is attached to another; none are.
    ---@return boolean
    globals.IsEntityAttached = function()
        return false
    end

    --- The driver of a vehicle; none.
    ---@return integer
    globals.GetPedInVehicleSeat = function()
        return 0
    end

    --- The weapon in a ped's hands: the one the player last held, else none.
    ---@return boolean
    ---@return integer
    globals.GetCurrentPedWeapon = function()
        return true, player.held or Mock.joaat("WEAPON_UNARMED")
    end

    --- Records whether the player is visible.
    ---@param on boolean
    globals.SetEntityVisible = function(_, on)
        player.visible = on
    end

    --- Records whether the radar and HUD show.
    ---@param on boolean
    globals.DisplayRadar = function(on)
        player.radar = on
    end

    globals.DisplayHud = function() end

    --- Whether an entity is networked; always.
    ---@return boolean
    globals.NetworkGetEntityIsNetworked = function()
        return true
    end

    --- An entity's network id: the entity plus 1000.
    ---@param entity integer
    ---@return integer
    globals.NetworkGetNetworkIdFromEntity = function(entity)
        return entity + 1000
    end

    -- Natives whose effect the play-throughs do not check
    for _, name in ipairs({
        "SetEntityCanBeDamaged",
        "SetPlayerInvincible",
        "SetPedConfigFlag",
        "SetPedCanRagdoll",
        "SetPedInfiniteAmmo",
    }) do
        globals[name] = function() end
    end

    --- Whether a texture dictionary is loaded; always.
    ---@return integer
    globals.HasStreamedTxdLoaded = function()
        return 1
    end

    for _, name in ipairs({
        "CONSUMABLE_APPLE",
        "CONSUMABLE_CARROT",
        "CONSUMABLE_PEACHES_CAN",
        "CONSUMABLE_BAKED_BEANS_CAN",
        "CONSUMABLE_COFFEE_GNDS_REG",
        "CONSUMABLE_WHISKEY",
        "CONSUMABLE_HAYCUBE",
        "CONSUMABLE_SUGARCUBE",
        "CONSUMABLE_HORSE_STIMULANT",
        "CONSUMABLE_HORSE_MEDICINE",
        "CONSUMABLE_PEPPERMINT",
        "CONSUMABLE_POTENT_HORSE_STIMULANT",
        "WEAPON_REVOLVER_CATTLEMAN",
        "WEAPON_REVOLVER_SCHOFIELD",
        "WEAPON_REPEATER_WINCHESTER",
        "WEAPON_SHOTGUN_PUMP",
        "WEAPON_BOW_IMPROVED",
        "CONSUMABLE_APRICOTS_CAN",
        "CONSUMABLE_BISCUIT_BOX",
        "CONSUMABLE_BRANDY",
        "CONSUMABLE_BREAD_ROLL",
        "CONSUMABLE_CANDY_BAG",
        "CONSUMABLE_CHEESE_WEDGE",
        "CONSUMABLE_CHOCOLATE_BAR",
        "CONSUMABLE_CORN",
        "CONSUMABLE_CORNEDBEEF_CAN",
        "CONSUMABLE_CRACKERS",
        "CONSUMABLE_GIN",
        "CONSUMABLE_JERKY",
        "CONSUMABLE_KIDNEYBEANS_CAN",
        "CONSUMABLE_OAT_CAKES",
        "CONSUMABLE_OFFAL",
        "CONSUMABLE_PEACH",
        "CONSUMABLE_PEAR",
        "CONSUMABLE_PEAS_CAN",
        "CONSUMABLE_PINEAPPLES_CAN",
        "CONSUMABLE_RUM",
        "CONSUMABLE_SALMON_CAN",
        "CONSUMABLE_STRAWBERRIES_CAN",
        "CONSUMABLE_SWEET_CORN_CAN",
        "PROVISION_MATURE_VENISON",
        "PROVISION_PRIME_BEEF",
        "PROVISION_TENDER_PORK",
        "WEAPON_MELEE_KNIFE",
        "WEAPON_PISTOL_M1899",
        "WEAPON_PISTOL_MAUSER",
        "WEAPON_PISTOL_SEMIAUTO",
        "WEAPON_PISTOL_VOLCANIC",
        "WEAPON_REPEATER_CARBINE",
        "WEAPON_REPEATER_EVANS",
        "WEAPON_REPEATER_HENRY",
        "WEAPON_REVOLVER_DOUBLEACTION",
        "WEAPON_REVOLVER_LEMAT",
        "WEAPON_REVOLVER_NAVY",
        "WEAPON_RIFLE_BOLTACTION",
        "WEAPON_RIFLE_ELEPHANT",
        "WEAPON_RIFLE_SPRINGFIELD",
        "WEAPON_RIFLE_VARMINT",
        "WEAPON_SHOTGUN_DOUBLEBARREL",
        "WEAPON_SHOTGUN_REPEATING",
        "WEAPON_SHOTGUN_SAWEDOFF",
        "WEAPON_SHOTGUN_SEMIAUTO",
        "WEAPON_SNIPERRIFLE_CARCANO",
        "WEAPON_SNIPERRIFLE_ROLLINGBLOCK",
        "CONSUMABLE_BEETS",
        "CONSUMABLE_CELERY",
        "CONSUMABLE_HORSE_REVIVER",
        "CONSUMABLE_POTENT_HORSE_MEDICINE",
    }) do
        Mock.catalogue[name] = {
            label = name:lower(),
            description = "About " .. name:lower(),
            dict = "inventory_items",
            texture = name:lower(),
        }
    end

    -- The tailor's clothing: two styles of hats and shirts, eight colors each
    for _, kind in ipairs({ "HAT", "SHIRT" }) do
        for style = 0, 1 do
            local styleName = ("CLOTHING_STYLE_M_%s_%03d"):format(kind, style)
            Mock.catalogue[styleName] = {
                label = styleName:lower(),
                description = "About " .. styleName:lower(),
            }

            for tint = 1, 8 do
                local name = ("CLOTHING_ITEM_M_%s_%03d_TINT_%03d"):format(kind, style, tint)
                Mock.catalogue[name] = {
                    label = name:lower(),
                    description = "About " .. name:lower(),
                    dict = "inventory_items",
                    texture = "clothing_generic",
                }
            end
        end
    end

    -- The game's weapon customization layouts, as the item database would give them: a
    -- menu of weapons (pages as tabs) under a root menu without a type, each weapon
    -- linking to its own layout of parts (a barrel and a grip page, a grip "None" row)
    -- and metals (a palette). The weapon's layout also starts with a menu without a
    -- type, and keeps its parts and metals in one
    local LAYOUT_MENUS = {
        ST_WEAPON_MOD_STORE = {
            roots = { "SC_CUSTOMIZE" },
            SC_CUSTOMIZE = {
                type = "MENU_TYPE_NONE",
                label = "Customize",
                children = { "MOD_WEAPONS" },
            },
            MOD_WEAPONS = {
                type = "WEAPON_MANAGEMENT",
                label = "Weapons",
                pages = { "MOD_PAGE_REVOLVERS", "MOD_PAGE_MELEE" },
            },
        },
        WEAPON_LAYOUT_CATTLEMAN = {
            roots = { "CATTLEMAN_CUSTOMIZE" },
            CATTLEMAN_CUSTOMIZE = {
                type = "MENU_TYPE_NONE",
                label = "Customize",
                children = { "WEAPON_MOD_MENU" },
            },
            WEAPON_MOD_MENU = {
                type = "MENU_LIST_WEAPON_STATS",
                label = "Cattleman",
                children = { "CATTLEMAN_CLEAN", "CATTLEMAN_FOLDER" },
            },
            CATTLEMAN_CLEAN = { type = "ACTION_CLEAN_WEAPON" },

            CATTLEMAN_FOLDER = {
                type = "MENU_TYPE_NONE",
                label = "Folder",
                children = { "CATTLEMAN_PARTS", "CATTLEMAN_METALS" },
            },
            CATTLEMAN_PARTS = {
                type = "ITEM_LIST_WEAPON_STATS",
                label = "Parts",
                pages = { "CATTLEMAN_PAGE_BARREL", "CATTLEMAN_PAGE_GRIP" },
            },
            CATTLEMAN_METALS = {
                type = "ITEM_LIST_COLOUR_PALETTE",
                label = "Metals",
                pages = { "CATTLEMAN_PAGE_FRAME", "CATTLEMAN_PAGE_CYLINDER" },
            },
        },
    }

    -- Layouts the item database names by hash only, as the gunsmith example lists
    -- them
    local LAYOUT_HASHES = { WEAPON_LAYOUT_CATTLEMAN = 0x8389A880 }

    --- Creates a weapon on the customization menu, linking to the cattleman's parts.
    ---@param name string
    ---@return table
    local function linked(name)
        return { name, menu = "WEAPON_MOD_MENU", layout = "WEAPON_LAYOUT_CATTLEMAN" }
    end

    local LAYOUT_PAGES = {
        MOD_PAGE_REVOLVERS = {
            label = "Revolvers",
            items = { linked("WEAPON_REVOLVER_CATTLEMAN"), linked("WEAPON_REVOLVER_SCHOFIELD") },
        },
        MOD_PAGE_MELEE = { label = "Melee", items = { linked("WEAPON_MELEE_KNIFE") } },
        CATTLEMAN_PAGE_BARREL = {
            label = "Barrel",
            items = { "COMPONENT_CATTLEMAN_BARREL_SHORT", "COMPONENT_CATTLEMAN_BARREL_LONG" },
        },
        CATTLEMAN_PAGE_GRIP = {
            label = "Grip",
            items = { "COMPONENT_CATTLEMAN_GRIP_NONE", "COMPONENT_CATTLEMAN_GRIP_IVORY" },
        },
        CATTLEMAN_PAGE_FRAME = {
            label = "Frame",
            items = { "COMPONENT_CATTLEMAN_FRAME_IRON", "COMPONENT_CATTLEMAN_FRAME_GOLD" },
        },
        CATTLEMAN_PAGE_CYLINDER = {
            label = "Cylinder",
            items = { "COMPONENT_CATTLEMAN_CYLINDER_IRON", "COMPONENT_CATTLEMAN_CYLINDER_GOLD" },
        },
    }
    -- Every weapon the gunsmith example lists, as the item database has it: $50
    -- each, but none for the ones the game has no price for, and none at all for a
    -- weapon neither the game nor the example prices
    local UNPRICED = {
        WEAPON_REVOLVER_CATTLEMAN_MEXICAN = true,
        WEAPON_PISTOL_M1899 = true,
        WEAPON_MELEE_HAMMER = true,
    }
    for line in io.lines("resources/[examples]/[shop]/example-gunsmith/client/main.lua") do
        local name = line:match('^%s*{ "(WEAPON_[%w_]+)"')
        if name and not Mock.catalogue[name] then
            Mock.catalogue[name] = {
                label = name:lower(),
                description = "About " .. name:lower(),
                dict = "inventory_items",
                texture = name:lower(),
            }
        end

        if name and not UNPRICED[name] then
            Mock.catalogue[name].costs = Mock.catalogue[name].costs or {
                COST_SHOP_DEFAULT = { { "CURRENCY_CASH", 5000 } },
            }
        end
    end

    local ITEM_GROUPS = { AMMO_REVOLVER = "AMMO" }
    for name in pairs(Mock.catalogue) do
        if name:find("^WEAPON_") then
            ITEM_GROUPS[name] = "WEAPON"
        end
    end

    for _, name in ipairs({
        "AMMO_REVOLVER",
        "COMPONENT_CATTLEMAN_BARREL_SHORT",
        "COMPONENT_CATTLEMAN_BARREL_LONG",
        "COMPONENT_CATTLEMAN_GRIP_NONE",
        "COMPONENT_CATTLEMAN_GRIP_IVORY",
        "COMPONENT_CATTLEMAN_FRAME_IRON",
        "COMPONENT_CATTLEMAN_FRAME_GOLD",
        "COMPONENT_CATTLEMAN_CYLINDER_IRON",
        "COMPONENT_CATTLEMAN_CYLINDER_GOLD",
    }) do
        Mock.catalogue[name] = {
            label = name:lower(),
            description = "About " .. name:lower(),
            dict = "inventory_items",
            texture = name:lower(),
            costs = { COST_SHOP_DEFAULT = { { "CURRENCY_CASH", 1000 } } },
        }
        ITEM_GROUPS[name] = ITEM_GROUPS[name] or (name:find("FRAME") and "WEAPON_DECORATION" or "WEAPON_MOD")
    end

    Mock.catalogue.COMPONENT_CATTLEMAN_GRIP_NONE.tags = { Mock.joaat("CI_TAG_REMOVE_COMPONENT") }
    for _, menus in pairs(LAYOUT_MENUS) do
        for name, menu in pairs(menus) do
            if name ~= "roots" and menu.label then
                globals.AddTextEntry(name, menu.label)
            end
        end
    end

    for name, page in pairs(LAYOUT_PAGES) do
        globals.AddTextEntry(name, page.label)
    end

    globals.AddTextEntry("ACTION_CLEAN_WEAPON", "Clean Weapon")

    --- Gets the name under a hash in a table keyed by names.
    ---@param names table
    ---@param hash integer
    ---@return string?
    local function nameFor(names, hash)
        for name in pairs(names) do
            if Mock.u32(LAYOUT_HASHES[name] or Mock.joaat(name)) == Mock.u32(hash) then
                return name
            end
        end
    end

    --- Converts to signed 32-bit, as the game's structs hold hashes.
    ---@param value integer
    ---@return integer
    local function i32(value)
        value = value & 0xFFFFFFFF
        if value >= 0x80000000 then
            value = value - 0x100000000
        end

        return value
    end

    --- Writes ints into a struct buffer's 8-byte slots, from slot 0.
    ---@param buffer table
    ---@param ... integer
    local function writeSlots(buffer, ...)
        Mock.fillSlots(buffer, 0, { ... })
    end

    --- Writes a menu's info struct: key, type, 0, flags, 0, page count, child count.
    ---@param layoutName string
    ---@param menuName string
    ---@param buffer table
    ---@return boolean
    local function writeMenu(layoutName, menuName, buffer)
        local menu = LAYOUT_MENUS[layoutName][menuName]
        if not menu then return false end

        writeSlots(buffer, Mock.joaat(menuName), Mock.joaat(menu.type), 0, 0, 0, #(menu.pages or {}), #(menu.children or {}))
        return true
    end

    -- The player's weapon components (weapon hash -> component hash -> true) and ammo
    -- by type
    player.components = {}
    player.ammoTypes = {}
    player.held = nil

    globals.ItemdatabaseIsShopLayoutKeyValid = function(layout)
        return nameFor(LAYOUT_MENUS, layout) ~= nil
    end

    globals.ItemdatabaseIsBundleValid = function()
        return false
    end

    local LAYOUT_NATIVES = {
        [0x66A6D76B6BB999B4] = function(layout, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_INFO
            local name = nameFor(LAYOUT_MENUS, layout)
            if not name then return false end

            writeSlots(buffer, layout, 0, #LAYOUT_MENUS[name].roots)
            return true
        end,
        [0x86FCB565CCA0CFA7] = function(layout, index, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_ROOT_MENU_INFO
            local name = nameFor(LAYOUT_MENUS, layout)
            local root = name and LAYOUT_MENUS[name].roots[index + 1]
            return root ~= nil and writeMenu(name, root, buffer)
        end,
        [0xD66114469978B55B] = function(layout, menu, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_MENU_INFO_BY_ID
            local name = nameFor(LAYOUT_MENUS, layout)
            local menuName = name and nameFor(LAYOUT_MENUS[name], menu)
            return menuName ~= nil and writeMenu(name, menuName, buffer)
        end,
        [0xF04247092F193B75] = function(layout, menu, index, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_MENU_INFO_BY_INDEX
            local name = nameFor(LAYOUT_MENUS, layout)
            local menuName = name and nameFor(LAYOUT_MENUS[name], menu)
            local child = menuName and (LAYOUT_MENUS[name][menuName].children or {})[index + 1]
            return child ~= nil and writeMenu(name, child, buffer)
        end,
        [0x9A60570657A7B635] = function(layout, menu, index) -- _ITEMDATABASE_GET_SHOP_LAYOUT_MENU_PAGE_KEY
            local name = nameFor(LAYOUT_MENUS, layout)
            local menuName = name and nameFor(LAYOUT_MENUS[name], menu)
            local page = menuName and (LAYOUT_MENUS[name][menuName].pages or {})[index + 1]
            if not page then return false, 0 end
            return true, i32(Mock.joaat(page))
        end,
        [0xB347C100DF0C9B7F] = function(_, pageKey, buffer) -- _ITEMDATABASE_GET_SHOP_LAYOUT_PAGE_INFO_BY_KEY
            local name = nameFor(LAYOUT_PAGES, pageKey)
            if not name then return false end

            writeSlots(buffer, pageKey, 0, LAYOUT_PAGES[name].flags or 0, #LAYOUT_PAGES[name].items)
            return true
        end,
        [0xF32BEF578B3DBAE8] = function(_, pageKey, index) -- _ITEMDATABASE_GET_SHOP_LAYOUT_PAGE_ITEM_KEY
            local name = nameFor(LAYOUT_PAGES, pageKey)
            local item = name and LAYOUT_PAGES[name].items[index + 1]
            if not item then return false, 0, 0, 0 end
            if type(item) == "string" then return true, i32(Mock.joaat(item)), -1, -1 end
            return true, i32(Mock.joaat(item[1])), i32(Mock.joaat(item.menu)), i32(LAYOUT_HASHES[item.layout] or Mock.joaat(item.layout))
        end,
        [0xFE90ABBCBFDC13B2] = function(item, buffer) -- ITEMDATABASE_FILLOUT_ITEM_INFO
            local name = nameFor(ITEM_GROUPS, item)
            if not name then return false end

            writeSlots(buffer, item, 0, Mock.joaat(ITEM_GROUPS[name]))
            return true
        end,
        [0x59DE03442B6C9598] = function() -- _GET_WEAPON_COMPONENT_TYPE_MODEL
            return 0
        end,
        [0x3B390A939AF0B5FC] = function() -- GET_CURRENT_PED_WEAPON_ENTITY_INDEX
            return 77
        end,
        [0x106A811C6D3035F3] = function(_, ammoType, amount) -- _ADD_AMMO_TO_PED_BY_TYPE
            player.ammoTypes[Mock.u32(ammoType)] = (player.ammoTypes[Mock.u32(ammoType)] or 0) + amount
        end,
    }
    local invokeNative = globals.Citizen.InvokeNative

    -- The natives that make a volume, which the world states' volumes count
    local VOLUME_CREATES = {
        [0xDF85637F22706891] = true, -- CREATE_VOLUME_BOX
        [0x0522D4774B82E3E6] = true, -- CREATE_VOLUME_CYLINDER
        [0xB3FB80A32BAE3065] = true, -- CREATE_VOLUME_SPHERE
        [0xF68485C7495D848E] = true, -- _CREATE_VOLUME_BOX_WITH_CUSTOM_NAME
        [0xDF1E350EDDF06E59] = true, -- _CREATE_VOLUME_CYLINDER_WITH_CUSTOM_NAME
        [0x10157BC3247FF3BA] = true, -- _CREATE_VOLUME_SPHERE_WITH_CUSTOM_NAME
        [0x59F6F5C1D129F106] = true, -- CREATE_VOLUME_AGGREGATE
        [0x5D580DE6398BB162] = true, -- _CREATE_VOLUME_AGGREGATE_WITH_CUSTOM_NAME
        [0x0EB78C2B156635B1] = true, -- _CREATE_ANTI_GRIEF_VOLUME
    }

    -- The guard zones the world states made, by name, each with its volumes' handles
    local guardZones = {}

    -- The guard zone natives that give a zone a volume
    local GUARD_ZONE_VOLUMES <const> = {
        [0x8C598A930F471938] = true, -- _SET_GUARD_ZONE_VOLUME_REGISTRATION_START
        [0x35815F372D43E1E5] = true, -- _SET_GUARD_ZONE_VOLUME_RESTRICTED
        [0xAD3E07C37A7C1ADC] = true, -- _SET_GUARD_ZONE_VOLUME_WARNING
        [0xA1B0E6301E2E02A6] = true, -- _SET_GUARD_ZONE_VOLUME_THREAT
        [0xA8A74AA79FB67159] = true, -- _SET_GUARD_ZONE_VOLUME_REGISTRATION_END
    }

    -- Volumes deleted while a guard zone still had them, which crashes the game
    local deletedInZones = {}

    -- The volumes the world states made by hash and have not deleted, by handle
    local liveVolumes = {}

    -- The handle the next volume gets
    local nextVolume = 1000

    --- Answers the shop layout and weapon component natives, and counts volumes and
    --- guard zones; every other call goes to the mock.
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        local mock = LAYOUT_NATIVES[nativeHash]
        if mock then return mock(...) end

        if VOLUME_CREATES[nativeHash] then
            nextVolume = nextVolume + 1
            liveVolumes[nextVolume] = true
            return nextVolume
        elseif nativeHash == 0x8F9DE75680275C9F then -- _CREATE_GUARD_ZONE
            guardZones[...] = {}
        elseif GUARD_ZONE_VOLUMES[nativeHash] then
            local zone, volume = ...
            if guardZones[zone] then
                guardZones[zone][volume] = true
            end
        elseif nativeHash == 0x67EBDD958835956C then -- _REMOVE_GUARD_ZONE
            guardZones[...] = nil
        elseif nativeHash == 0xFCD5C8E06E502F5A then -- ADD_NAVMESH_BLOCKING_OBJECT
            return globals.AddNavmeshBlockingObject(...)
        elseif nativeHash == 0x0EAEB0DB4B132399 then -- DOES_NAVMESH_BLOCKING_OBJECT_EXIST
            return 1
        end

        return invokeNative(nativeHash, ...)
    end

    --- Puts a component on a weapon the player has.
    globals.GiveWeaponComponentToEntity = function(_, component, weapon)
        player.components[weapon] = player.components[weapon] or {}
        player.components[weapon][Mock.u32(component)] = true
    end

    --- Takes a component off a weapon the player has.
    globals.RemoveWeaponComponentFromPed = function(_, component, weapon)
        if player.components[weapon] then
            player.components[weapon][Mock.u32(component)] = nil
        end
    end

    --- Cleaning a weapon starts with its degradation: remember which object was
    --- cleaned.
    globals.SetWeaponDegradation = function(object)
        player.cleaned = object
    end

    --- Whether a weapon is a melee weapon: the knife.
    ---@param weapon integer
    ---@return boolean
    globals.IsWeaponMeleeWeapon = function(weapon)
        return Mock.u32(weapon) == Mock.u32(Mock.joaat("WEAPON_MELEE_KNIFE"))
    end

    --- Records the weapon the player holds.
    ---@param weapon integer
    globals.SetCurrentPedWeapon = function(_, weapon)
        player.held = weapon
    end

    -- The game world the world states change: map pieces loaded, door states and
    -- blockers
    local gameWorld = { ipls = {}, doors = {}, blockers = 0, lines = 0, texts = 0 }

    --- A vector2 as CfxLua has it.
    ---@param x number
    ---@param y number
    ---@return table
    globals.vector2 = function(x, y)
        return { x = x, y = y }
    end

    --- A vector4 as CfxLua has it.
    ---@param x number
    ---@param y number
    ---@param z number
    ---@param w number
    ---@return table
    globals.vector4 = function(x, y, z, w)
        return { x = x, y = y, z = z, w = w }
    end

    globals.IsIplActiveHash = function(hash)
        return gameWorld.ipls[hash] == true
    end

    globals.RequestIplHash = function(hash)
        gameWorld.ipls[hash] = true
    end

    globals.RemoveIplHash = function(hash)
        gameWorld.ipls[hash] = false
    end

    globals.IsDoorRegisteredWithSystem = function(door)
        return gameWorld.doors[door] ~= nil
    end

    globals.DoorSystemSetDoorState = function(door, state)
        gameWorld.doors[door] = state
    end

    globals.DoorSystemGetDoorState = function(door)
        return gameWorld.doors[door]
    end

    globals.RemoveDoorFromSystem = function(door)
        gameWorld.doors[door] = nil
    end

    --- Creates a blocker or volume and counts it.
    ---@return integer handle
    local function createBlocker()
        gameWorld.blockers = gameWorld.blockers + 1
        return gameWorld.blockers
    end

    globals.AddNavmeshBlockingObject = createBlocker

    globals.DeleteVolume = function(handle)
        liveVolumes[handle] = nil
        for zone, volumes in pairs(guardZones) do
            if volumes[handle] then
                deletedInZones[#deletedInZones + 1] = zone
            end
        end
    end

    --- Counts the lines the inspector draws.
    globals.DrawLine = function()
        gameWorld.lines = gameWorld.lines + 1
    end

    -- The text the inspector and the admin menu draw
    for _, nativeName in ipairs({ "BgSetTextScale", "BgSetTextColor", "SetTextCentre" }) do
        globals[nativeName] = function() end
    end

    -- DisplayText and SetTextColor do nothing since build 1436, so drawing with them
    -- is a bug
    for _, nativeName in ipairs({ "DisplayText", "SetTextColor" }) do
        globals[nativeName] = function()
            error(nativeName .. " draws nothing since build 1436; use its _BG_ version")
        end
    end

    --- Counts the text lines drawn.
    globals.BgDisplayText = function()
        Mock.CheckRenderId("BgDisplayText")
        gameWorld.texts = gameWorld.texts + 1
    end

    --- Every point shows on screen, in the middle.
    ---@return boolean onScreen
    ---@return number x
    ---@return number y
    globals.GetScreenCoordFromWorldCoord = function()
        return true, 0.5, 0.5
    end
    globals.FreezeEntityPosition = function() end
    globals.RequestCollisionAtCoord = function() end
    globals.PinInteriorInMemory = function() end
    globals.UnpinInterior = function() end

    --- The ground under a point: always at 50 m.
    ---@return boolean found
    ---@return number z
    globals.GetGroundZAndNormalFor_3dCoord = function()
        return true, 50.0
    end

    --- Turns the player.
    ---@param heading number
    globals.SetEntityHeading = function(_, heading)
        player.heading = heading
    end
    globals.CreateVolumeCylinder = createBlocker
    globals.AddScenarioBlockingArea = createBlocker

    -- Interiors never load in the mock, so no entity set switches
    for _, nativeName in ipairs({
        "GetInteriorAtCoords",
        "GetInteriorAtCoordsWithTypehash",
        "IsValidInterior",
        "IsInteriorReady",
        "IsInteriorEntitySetActive",
        "IsScenarioGroupEnabled",
        "IsLoadSceneActive",
    }) do
        globals[nativeName] = function()
            return false
        end
    end

    -- The admin menu's world sync and overlays do nothing in the mock
    for _, nativeName in ipairs({
        "SetWindSpeed",
        "BlipAddForCoords",
        "SetBlipSprite",
        "SetBlipScale",
        "SetBlipCoords",
        "RemoveBlip",
    }) do
        globals[nativeName] = function() end
    end

    for _, nativeName in ipairs({
        "ActivateInteriorEntitySet",
        "DeactivateInteriorEntitySet",
        "SetScenarioGroupEnabled",
        "SetAmbientZoneStatePersistent",
        "ClearAmbientZoneState",
        "SetAmbientZoneListStatePersistent",
        "ClearAmbientZoneListState",
        "SetStaticEmitterEnabled",
        "SetMapdatacullboxEnabled",
        "DoorSystemSetOpenRatio",
        "DoorSystemSetAutomaticRate",
        "RemoveScenarioBlockingArea",
    }) do
        globals[nativeName] = function() end
    end

    -- Which of the examples start, by name
    local starting = {}
    for _, name in ipairs(only or Examples.NAMES) do
        starting[name] = true
    end

    Mock.start("native-shop", Fixture.GetScriptFiles("resources/native-shop", "client"))
    started["native-shop"] = true
    -- The catalog's book app; the catalog example only defines its catalog
    -- here, the catalog's own tests play the book
    globals.IsUiappRunningByHash = function()
        return 0
    end

    Mock.start("native-translate", Fixture.GetScriptFiles("resources/native-translate", "client"))
    started["native-translate"] = true
    if starting["example-catalog"] then
        Mock.start("native-catalog", Fixture.GetScriptFiles("resources/native-catalog", "client"))
        started["native-catalog"] = true
    end

    local demos = nil
    if starting["base-demos"] then
        demos = Mock.start("base-demos", Fixture.GetScriptFiles("resources/[examples]/[shop]/base-demos", "client"))
    end

    -- The world states' own server, which the client asks through server
    -- callbacks
    if starting["example-world-states"] then
        local folder = "resources/[examples]/[shop]/example-world-states"
        Mock.startServer("example-world-states", Fixture.GetScriptFiles(folder, "server"))
    end

    local environments = {}
    for _, name in ipairs(Examples.NAMES) do
        if starting[name] then
            environments[name] = Mock.start(name, Fixture.GetScriptFiles(Mock.GetFolder(name), "client"))
            started[name] = true
            Mock.run(name, function()
                environments[name].NativeShop.SetDebug(true)
            end)
        end
    end

    local world = {
        Mock = Mock,
        player = player,
        started = started,
        kvp = kvp,
        server = server,
        keyboard = keyboard,
        gameWorld = gameWorld,
        guardZones = guardZones,
        deletedInZones = deletedInZones,
        liveVolumes = liveVolumes,
        environments = environments,
        demos = demos,
        lastRequest = lastRequest,
        requestsNamed = requestsNamed,
    }

    --- Gets the number a text row's badge shows, or nil when it shows none.
    ---@param row table The row's fields.
    ---@return integer?
    function world.GetBadge(row)
        if not row.addIconVisible then return nil end

        local texture = row.addIconTexture & 0xFFFFFFFF
        for number = 1, 99 do
            if texture == Mock.joaat(tostring(number)) & 0xFFFFFFFF then return number end
        end
    end

    --- Gets a UI field under GenericShop.
    ---@param path string The field path after "GenericShop.".
    ---@return any
    function world.Get(path)
        return Mock.get("GenericShop." .. path)
    end

    --- Gets the price footer's text, such as "Owned".
    ---@return string?
    function world.GetPriceText()
        return world.Get("Scene.price_details.rightPriceRawText")
    end

    --- Gets the price footer's amount, in cents.
    ---@return integer?
    function world.GetCents()
        return world.Get("Scene.price_details.purchasePrice")
    end

    --- Checks whether the price footer shows.
    ---@return boolean
    function world.IsPriceShown()
        return world.Get("Scene.price_details.visible") == true
    end

    --- Gets the focused row's tooltip.
    ---@return string
    function world.GetTooltip()
        return tostring(world.Get("Scene.ItemTooltip"))
    end

    --- Fails unless the menu shows an uppercase title and a subtitle (the tab's
    --- label on menus with tabs).
    function world.CheckMenu()
        local title = tostring(Mock.player.title())
        check(title == title:upper() and not title:find("_"), "%s: title is not uppercase", title)
        check((Mock.player.subtitle() or "") ~= "", "%s: no subtitle", title)
    end

    --- Opens a store from its command and lets it settle; fails unless every
    --- row has a tooltip.
    ---@param command string
    function world.Open(command)
        Mock.run(Mock.commands[command].resource, Mock.commands[command].handler, 0, {})
        Mock.ticks(10)
        world.CheckMenu()

        for row = (Mock.shopApp.size or 0) - 1, 0, -1 do
            Mock.player.focus(row)
            Mock.ticks(3)
            check(world.Get("Scene.ItemTooltipVisible") == true, "%s, row %d: no tooltip", tostring(Mock.player.title()), row)
        end
    end

    --- Closes a resource's menu and lets it settle.
    ---@param resource string The resource name.
    function world.Close(resource)
        Mock.run(resource, function()
            environments[resource].NativeShop.Close()
        end)
        Mock.ticks(5)
    end

    --- Focuses a row and lets it settle; fails unless the menu shows its title,
    --- the row its tooltip and every prompt a label of at most two words.
    ---@param row integer The row, from 0.
    function world.Focus(row)
        Mock.player.focus(row)
        Mock.ticks(4)
        world.CheckMenu()
        check(world.Get("Scene.ItemTooltipVisible") == true, "%s, row %d: no tooltip", tostring(Mock.player.title()), row)

        for _, name in ipairs({ "select", "option", "toggle", "info", "modify", "adjust" }) do
            local prompt = Mock.player.prompt(name)
            local words = prompt and select(2, tostring(prompt.label):gsub("%S+", "")) or 0
            check(words <= 2, "%s, row %d: prompt %s is long", tostring(Mock.player.title()), row, prompt and tostring(prompt.label))
        end
    end

    --- Presses a prompt and lets it settle.
    ---@param name string The prompt, such as "select".
    function world.Press(name)
        Mock.player.press(name)
        Mock.ticks(4)
    end

    --- Gets a prompt's label, or nil when the prompt doesn't show.
    ---@param name string The prompt, such as "select".
    ---@return string?
    function world.GetPromptLabel(name)
        local prompt = Mock.player.prompt(name)
        return prompt and prompt.label
    end

    return world
end

--- Fails the test on a thread error or a warning, debug warning or error line,
--- but for debug mode's reports of what the item database gave.
---@param Mock table The mock.
function Examples.AssertClean(Mock)
    for _, line in ipairs(Mock.log) do
        local report = line:find("The game gave this data for item", 1, true)
        if (line:find("Warning:") or line:find("Error:") or line:find("Debug:")) and not report then
            lu.fail("A problem was logged:\n" .. line)
        end
    end

    if Mock.errors and #Mock.errors > 0 then
        lu.fail("A thread raised an error:\n" .. table.concat(Mock.errors, "\n"))
    end
end

return Examples
