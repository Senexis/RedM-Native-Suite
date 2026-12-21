-- Integration tests for example-admin-menu, run against the mock with
-- native-shop and a fake of its server: the main menu, Yourself, Teleport,
-- the player list and a player's menus, moderation, reports, the Server and
-- World menus and Horse & Vehicle

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

-- The main menu's rows
local PLAYERS_ROW <const> = 0
local REPORTS_ROW <const> = 1
local YOURSELF_ROW <const> = 2
local TELEPORT_ROW <const> = 3
local HORSE_ROW <const> = 4
local WORLD_ROW <const> = 5
local SERVER_ROW <const> = 6
local DEVELOPER_ROW <const> = 7

-- Dutch's server id
local DUTCH <const> = 12

-- The footer field of the focused row
local TOOLTIP <const> = "GenericShop.Scene.ItemTooltip"

TestAdminMenu = {}

function TestAdminMenu:setUp()
    World = Examples.Start({ "example-admin-menu" })
    Mock = World.Mock
    self.mock = Mock
end

function TestAdminMenu:tearDown()
    World.Close("example-admin-menu")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Opens the admin menu from its command.
local function openAdmin()
    World.Open("admin_menu")
end

--- Gets a row's stepper text, as the game would show it.
---@param row integer The row, from 0.
---@return string?
local function getStepperText(row)
    return Mock.text(Mock.player.row(row).uiItemStepperText)
end

--- Opens a row's menu from the menu on screen and fails unless it shows the
--- title. It fails too unless every row's description ends a sentence.
---@param row integer The row, from 0.
---@param title string The title the menu should have.
local function enter(row, title)
    World.Focus(row)
    World.Press("select")
    Mock.ticks(10)
    World.CheckMenu()
    lu.assertEquals(Mock.player.title(), title)
    for index = (Mock.shopApp.size or 0) - 1, 0, -1 do
        World.Focus(index)

        local description = tostring(Mock.text(World.Get("Scene.ItemDescription.Text")) or ""):gsub("~[%w_]+~", "")
        lu.assertEvalToTrue(description:find("[%.!?]%s*$"), ("%s, row %d: description '%s' does not end with a period"):format(title, index, description))
    end
end

--- Goes back one menu.
local function back()
    Mock.player.back()
    Mock.ticks(8)
end

--- Switches tabs until the one with a label shows. The mock's tab index can
--- run ahead of the tab shown after the list is rebuilt.
---@param name string The tab's label.
local function toTab(name)
    for _ = 1, 4 do
        if Mock.player.subtitle() ~= name then
            Mock.player.tab(1)
            Mock.ticks(6)
        end
    end
end

--- Opens the admin menu's Toggles under Yourself on the Body tab.
local function openBodyToggles()
    openAdmin()
    enter(YOURSELF_ROW, "YOURSELF")
    enter(2, "TOGGLES")
    toTab("Body")
end

--- Opens Players and steps the Filter row three times, round to every player.
local function openPlayersFilteredRound()
    openAdmin()
    enter(PLAYERS_ROW, "PLAYERS")
    World.Focus(1)
    for _ = 1, 3 do
        Mock.player.adjust(1)
        Mock.ticks(5)
    end
end

--- Opens Dutch's menu from Players.
local function openDutch()
    openPlayersFilteredRound()
    enter(4, "DUTCH")
end

--- Sends a report on Dutch with the report command.
local function sendReport()
    Mock.run("example-admin-menu", Mock.commands.report.handler, 0, { tostring(DUTCH) })
    Mock.ticks(30)
end

function TestAdminMenu.test_grays_out_rows_and_says_why_without_permission()
    Mock.aces.adminmenu = false

    openAdmin()

    lu.assertFalse(Mock.player.row(PLAYERS_ROW).itemEnabled)
    lu.assertStrContains(World.GetTooltip(), "adminmenu permission")
end

function TestAdminMenu.test_main_menu_shows_title_players_online_and_rows()
    openAdmin()

    lu.assertEquals(Mock.player.title(), "ADMIN MENU")
    lu.assertEquals(Mock.player.subtitle(), "3 Players Online")
    lu.assertEquals(Mock.shopApp.size, 8)
    lu.assertEquals(World.GetBadge(Mock.player.row(PLAYERS_ROW)), 3)
end

function TestAdminMenu.test_yourself_lists_its_rows()
    openAdmin()

    enter(YOURSELF_ROW, "YOURSELF")

    lu.assertEquals(Mock.shopApp.size, 7)
end

function TestAdminMenu.test_god_mode_makes_player_invincible()
    openAdmin()
    enter(YOURSELF_ROW, "YOURSELF")
    World.Focus(0)
    Mock.player.adjust(3)
    Mock.ticks(4)

    World.Press("select")

    lu.assertNotNil(Mock.player.row(0).uiItemStepperText)
    lu.assertTrue(World.player.invincible)
    lu.assertStrContains(World.GetTooltip(), "God Mode")
end

function TestAdminMenu.test_normal_mode_ends_god_mode()
    openAdmin()
    enter(YOURSELF_ROW, "YOURSELF")
    World.Focus(0)
    Mock.player.adjust(3)
    Mock.ticks(4)
    World.Press("select")
    Mock.player.adjust(-3)
    Mock.ticks(4)

    World.Press("select")

    lu.assertFalse(World.player.invincible)
end

function TestAdminMenu.test_golden_cores_toggle_turns_on()
    openBodyToggles()
    World.Focus(0)
    local before = getStepperText(0)

    World.Press("select")
    Mock.ticks(4)

    lu.assertEquals(Mock.shopApp.size, 8)
    lu.assertEquals(before, "Off")
    lu.assertEquals(getStepperText(0), "On")
end

function TestAdminMenu.test_toggles_split_into_weapons_and_others_tabs()
    openBodyToggles()

    toTab("Weapons")
    local weapons = Mock.shopApp.size
    toTab("Others")

    lu.assertEquals(weapons, 4)
    lu.assertEquals(Mock.shopApp.size, 6)
end

function TestAdminMenu.test_invisible_hides_player_and_shows_again()
    openBodyToggles()
    toTab("Others")
    World.Focus(0)

    World.Press("select")
    local hidden = World.player.visible
    World.Press("select")

    lu.assertFalse(hidden)
    lu.assertTrue(World.player.visible)
end

function TestAdminMenu.test_toggles_row_badges_toggles_on_right_after_back()
    openBodyToggles()
    World.Focus(0)
    World.Press("select")
    Mock.ticks(4)

    back()

    lu.assertEquals(Mock.player.title(), "YOURSELF")
    lu.assertEquals(World.GetBadge(Mock.player.row(2)), 1)
end

function TestAdminMenu.test_stays_open_on_damage_when_golden_cores_turn_off()
    openBodyToggles()
    World.Focus(0)
    World.Press("select")
    Mock.ticks(4)
    back()
    enter(2, "TOGGLES")
    toTab("Body")
    World.Focus(0)
    World.Press("select")

    Mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", { 1, 2, 0, 0, 0, 0, 0, 0, 0 })
    Mock.ticks(6)

    lu.assertEquals(Mock.player.title(), "TOGGLES")
    back()
    lu.assertNil(World.GetBadge(Mock.player.row(2)))
end

function TestAdminMenu.test_golden_cores_off_takes_overpower_off_after_its_loop()
    openBodyToggles()
    World.Focus(0)
    World.Press("select")
    Mock.ticks(70)
    local overpowers = {}
    Mock.globals.EnableAttributeCoreOverpower = function(_, _, amount, on)
        overpowers[#overpowers + 1] = { amount = amount, on = on }
    end

    World.Press("select")
    Mock.ticks(70)

    lu.assertTrue(#overpowers > 0)
    lu.assertEquals(overpowers[#overpowers], { amount = 0.0, on = false })
end

function TestAdminMenu.test_golden_cores_turn_on_again_after_their_loop_ended()
    openBodyToggles()
    World.Focus(0)
    World.Press("select")
    Mock.ticks(70)
    World.Press("select")
    Mock.ticks(70)
    local overpowers = {}
    Mock.globals.EnableAttributeCoreOverpower = function(_, _, amount, on)
        overpowers[#overpowers + 1] = { amount = amount, on = on }
    end

    World.Press("select")
    Mock.ticks(4)

    lu.assertEquals(getStepperText(0), "On")
    lu.assertEquals(overpowers[#overpowers], { amount = 5000.0, on = true })
end

--- Opens World and applies the weather option after Natural on its first row.
local function setWeather()
    openAdmin()
    enter(WORLD_ROW, "WORLD")
    World.Focus(0)
    Mock.player.adjust(1)
    Mock.ticks(4)
    World.Press("select")
    Mock.ticks(10)
end

function TestAdminMenu.test_weather_applies_through_server()
    setWeather()

    lu.assertEquals(World.server.world.weather, "SUNNY")
end

function TestAdminMenu.test_set_weather_applies_again_after_game_resets_it()
    setWeather()
    local weathers = {}
    Mock.globals.SetWeatherType = function(weather)
        weathers[#weathers + 1] = weather
    end

    -- The example applies a set weather again every 60 s
    Mock.ticks(3800)

    lu.assertEquals(weathers[#weathers], Mock.joaat("SUNNY"))
end

function TestAdminMenu.test_weather_row_remembers_option_on_reopening()
    setWeather()
    back()

    enter(WORLD_ROW, "WORLD")

    lu.assertEquals(Mock.text(Mock.player.row(0).uiItemStepperText), "Sunny")
end

function TestAdminMenu.test_weather_row_restores_remembered_option_after_restart()
    setWeather()
    Mock.ticks(60)
    World.Close("example-admin-menu")
    Mock.stop("example-admin-menu")
    local folder = Mock.GetFolder("example-admin-menu")
    World.environments["example-admin-menu"] = Mock.start("example-admin-menu", Fixture.GetScriptFiles(folder, "client"))
    Mock.ticks(10)

    openAdmin()
    enter(WORLD_ROW, "WORLD")

    lu.assertEquals(Mock.text(Mock.player.row(0).uiItemStepperText), "Sunny")
end

function TestAdminMenu.test_waypoint_is_grayed_out_without_waypoint()
    openAdmin()
    enter(TELEPORT_ROW, "TELEPORT")

    World.Focus(0)

    lu.assertFalse(Mock.player.prompt("select").enabled)
    lu.assertStrContains(World.GetTooltip(), "COLOR_RED")
    lu.assertStrContains(World.GetTooltip(), "waypoint")
end

--- Focuses Guarma on Teleport while the screen still shows, so the teleport's
--- black screen starts with the menu open.
local function focusGuarma()
    openAdmin()
    enter(TELEPORT_ROW, "TELEPORT")
    World.Focus(3)
    local isScreenFadedOut = Mock.globals.IsScreenFadedOut
    Mock.globals.IsScreenFadedOut = function()
        return 0
    end
    Mock.ticks(4)
    Mock.globals.IsScreenFadedOut = isScreenFadedOut
end

function TestAdminMenu.test_guarma_teleports_there_and_stays_open()
    focusGuarma()

    World.Press("select")
    Mock.ticks(10)

    lu.assertEquals(Mock.player.title(), "TELEPORT")
    lu.assertTrue(World.player.pos.y < -5000.0)
    lu.assertStrContains(World.GetTooltip(), "Guarma")
end

function TestAdminMenu.test_guarma_again_brings_player_back()
    focusGuarma()
    World.Press("select")
    Mock.ticks(10)

    World.Press("select")
    Mock.ticks(10)

    lu.assertAlmostEquals(World.player.pos.y, 630.0, 1.0)
end

function TestAdminMenu.test_towns_and_saved_places_open()
    openAdmin()
    enter(TELEPORT_ROW, "TELEPORT")

    enter(4, "TOWNS")
    back()
    enter(5, "SAVED PLACES")

    lu.assertEquals(Mock.player.title(), "SAVED PLACES")
end

function TestAdminMenu.test_players_lists_everyone_online_after_core_rows()
    openAdmin()

    enter(PLAYERS_ROW, "PLAYERS")

    lu.assertEquals(Mock.player.subtitle(), "Online")
    lu.assertEquals(Mock.shopApp.size, 6)
    lu.assertEquals(Mock.player.row(3).rightRawText, "You")
    lu.assertEquals(Mock.player.rowLabel(1), "Filter")
    lu.assertEquals(Mock.player.rowLabel(2), "Sort")
end

function TestAdminMenu.test_admins_filter_shows_no_players_with_no_admins_online()
    openAdmin()
    enter(PLAYERS_ROW, "PLAYERS")
    World.Focus(1)

    Mock.player.adjust(1)
    Mock.ticks(5)

    lu.assertEquals(Mock.player.rowLabel(2), "No Players")
end

function TestAdminMenu.test_nearby_filter_lists_players_nearby()
    openAdmin()
    enter(PLAYERS_ROW, "PLAYERS")
    World.Focus(1)

    for _ = 1, 2 do
        Mock.player.adjust(1)
        Mock.ticks(5)
    end

    lu.assertEquals(Mock.shopApp.size, 5)
    lu.assertEquals(Mock.player.rowLabel(4), "Dutch")
end

function TestAdminMenu.test_player_menu_opens_on_actions()
    openDutch()

    lu.assertEquals(Mock.player.subtitle(), "Actions")
    lu.assertEquals(Mock.shopApp.size, 8)
end

function TestAdminMenu.test_player_info_shows_live_stats_and_play_time()
    openDutch()

    toTab("Info")

    lu.assertEquals(Mock.shopApp.size, 11)
    lu.assertEquals(Mock.player.row(0).rightRawText, "80%")
    lu.assertEquals(Mock.player.row(1).rightRawText, "60%")
    lu.assertEquals(Mock.player.row(2).rightRawText, "40%")
    lu.assertEquals(Mock.player.row(3).rightRawText, "11 mph")
    lu.assertEquals(Mock.player.row(6).rightRawText, "1 h 6 min")
    lu.assertEquals(Mock.player.row(8).rightRawText, "2 h")
end

function TestAdminMenu.test_player_identifiers_list_each_one()
    openDutch()
    toTab("Info")

    enter(10, "IDENTIFIERS")

    lu.assertEquals(Mock.shopApp.size, 3)
end

--- Opens Teleport on Dutch's menu.
local function openDutchTeleport()
    openDutch()
    toTab("Info")
    enter(10, "IDENTIFIERS")
    back()
    toTab("Actions")
    enter(0, "TELEPORT")
end

function TestAdminMenu.test_go_to_player_asks_server()
    openDutchTeleport()
    World.Focus(0)

    World.Press("select")

    local goTo = World.lastRequest("goTo")
    lu.assertNotNil(goTo)
    lu.assertEquals(goTo.args[1], DUTCH)
end

function TestAdminMenu.test_send_back_is_grayed_out_before_bring()
    openDutchTeleport()
    World.Focus(0)
    World.Press("select")
    Mock.ticks(30)

    World.Focus(2)

    lu.assertFalse(Mock.player.prompt("select").enabled)
    lu.assertStrContains(World.GetTooltip(), "Bring them first")
end

--- Opens Moderation on Dutch's menu.
local function openDutchModeration()
    openDutch()
    enter(6, "MODERATION")
end

function TestAdminMenu.test_moderation_lists_its_rows()
    openDutchModeration()

    lu.assertEquals(Mock.shopApp.size, 7)
end

function TestAdminMenu.test_warning_sends_reason_typed()
    openDutchModeration()
    World.Focus(0)

    World.Press("select")
    Mock.ticks(30)

    local warn = World.lastRequest("warn")
    lu.assertNotNil(warn)
    lu.assertEquals(warn.args[1], DUTCH)
    lu.assertEquals(warn.args[2], "Hello")
end

function TestAdminMenu.test_warning_lands_in_history()
    openDutchModeration()
    World.Focus(0)
    World.Press("select")
    Mock.ticks(30)

    enter(4, "HISTORY")

    lu.assertEquals(Mock.shopApp.size, 1)
end

--- Focuses the row of the menu on screen with a label and selects it.
---@param label string
local function selectLabel(label)
    for index = 0, (Mock.shopApp.size or 0) - 1 do
        if Mock.player.rowLabel(index) == label then
            World.Focus(index)
            World.Press("select")
            Mock.ticks(30)
            return
        end
    end

    lu.fail(("no row %s"):format(label))
end

--- Fails unless a confirmation with the question shows its footer on both rows.
---@param question string
---@param footer string
local function assertConfirm(question, footer)
    lu.assertEquals(Mock.player.subtitle(), question)
    for _, row in ipairs({ 0, 1 }) do
        World.Focus(row)
        lu.assertEquals(Mock.get(TOOLTIP), footer)
    end
end

function TestAdminMenu.test_kick_confirmation_has_its_footer()
    openDutchModeration()

    selectLabel("Kick")

    assertConfirm("Kick Dutch?", "They can join again")
end

function TestAdminMenu.test_troll_lists_every_troll()
    openDutch()

    enter(7, "TROLL")

    lu.assertEquals(Mock.shopApp.size, 16)
end

--- Opens your own menu from Players.
local function openYourself()
    openPlayersFilteredRound()
    enter(3, "ARTHUR")
end

function TestAdminMenu.test_own_menu_leaves_out_actions_on_yourself()
    openYourself()

    toTab("Actions")

    lu.assertEquals(Mock.shopApp.size, 4)
end

function TestAdminMenu.test_own_moderation_leaves_out_rows_on_yourself()
    openYourself()
    toTab("Actions")

    enter(2, "MODERATION")

    lu.assertEquals(Mock.shopApp.size, 4)
end

function TestAdminMenu.test_own_info_leaves_out_rows_on_yourself()
    openYourself()

    toTab("Info")

    lu.assertEquals(Mock.shopApp.size, 10)
    lu.assertEquals(Mock.player.row(3).rightRawText, "11 mph")
end

function TestAdminMenu.test_recent_lists_players_seen_before()
    openPlayersFilteredRound()

    toTab("Recent")

    lu.assertEquals(Mock.player.subtitle(), "Recent")
    lu.assertEquals(Mock.shopApp.size, 2)
end

function TestAdminMenu.test_recent_player_menu_shows_offline_actions_and_info()
    openPlayersFilteredRound()
    toTab("Recent")
    enter(1, "MICAH")

    toTab("Actions")
    local actions = Mock.shopApp.size
    toTab("Info")

    lu.assertEquals(actions, 1)
    lu.assertEquals(Mock.shopApp.size, 4)
    lu.assertEquals(Mock.player.row(0).rightRawText, "2 h")
end

function TestAdminMenu.test_report_command_sends_message_typed_and_player()
    sendReport()

    local report = World.lastRequest("report")
    lu.assertNotNil(report)
    lu.assertEquals(report.args[1], "Hello")
    lu.assertEquals(report.args[2], DUTCH)
end

function TestAdminMenu.test_reports_row_badges_open_reports()
    sendReport()

    openAdmin()

    lu.assertEquals(World.GetBadge(Mock.player.row(REPORTS_ROW)), 1)
end

function TestAdminMenu.test_reports_list_open_report_with_its_rows()
    sendReport()
    openAdmin()

    enter(REPORTS_ROW, "REPORTS")
    local reports = Mock.shopApp.size
    enter(0, "REPORT")

    lu.assertEquals(reports, 1)
    lu.assertEquals(Mock.shopApp.size, 8)
end

function TestAdminMenu.test_claim_claims_report()
    sendReport()
    openAdmin()
    enter(REPORTS_ROW, "REPORTS")
    enter(0, "REPORT")
    World.Focus(4)

    World.Press("select")
    Mock.ticks(4)

    lu.assertEquals(Mock.player.row(4).rightRawText, "Arthur")
end

function TestAdminMenu.test_delete_report_confirmation_has_its_footer()
    sendReport()
    openAdmin()
    enter(REPORTS_ROW, "REPORTS")
    enter(0, "REPORT")

    selectLabel("Delete")

    lu.assertStrContains(Mock.player.subtitle(), "Delete Report #")
    World.Focus(0)
    lu.assertEquals(Mock.get(TOOLTIP), "Gone for every admin")
end

--- Opens the Server menu.
local function openServer()
    openAdmin()
    enter(SERVER_ROW, "SERVER")
end

function TestAdminMenu.test_kick_everyone_confirmation_has_its_footer()
    openServer()

    selectLabel("Kick Everyone")

    assertConfirm("Kick Everyone?", "Everyone but you leaves")
end

function TestAdminMenu.test_server_shows_its_state()
    openServer()

    lu.assertEquals(Mock.shopApp.size, 9)
    lu.assertEquals(Mock.player.row(0).rightRawText, "3 / 32")
end

function TestAdminMenu.test_closing_server_shows_on()
    openServer()
    World.Focus(5)

    World.Press("select")
    Mock.ticks(4)

    lu.assertEquals(getStepperText(5), "On")
end

function TestAdminMenu.test_announcement_sends_text_typed_once()
    openServer()
    World.Focus(2)

    World.Press("select")
    Mock.ticks(30)

    local announce = World.lastRequest("announce")
    lu.assertNotNil(announce)
    lu.assertEquals(announce.args[1], "Hello")
    lu.assertEquals(#World.requestsNamed("announce"), 1)
end

function TestAdminMenu.test_whitelist_lists_requests()
    openServer()

    enter(6, "WHITELIST")

    lu.assertEquals(Mock.shopApp.size, 2)
end

function TestAdminMenu.test_resources_list_server_resources()
    openServer()
    enter(7, "BANS")
    back()

    enter(8, "RESOURCES")

    lu.assertEquals(Mock.shopApp.size, 4)
end

--- Opens Clear Area under World.
local function openClearArea()
    openAdmin()
    enter(WORLD_ROW, "WORLD")
    enter(4, "CLEAR AREA")
end

function TestAdminMenu.test_clear_area_lists_its_rows()
    openClearArea()

    lu.assertEquals(Mock.shopApp.size, 5)
end

function TestAdminMenu.test_clear_area_vehicles_deletes_empty_wagons_nearby()
    openClearArea()
    World.Focus(2)

    World.Press("select")
    Mock.ticks(30)

    lu.assertStrContains(World.GetTooltip(), "Removed 2 within")
    local delete = World.lastRequest("delete")
    lu.assertNotNil(delete)
    lu.assertEquals(#delete.args[1], 2)
    lu.assertEquals(delete.args[1][1], 1501)
end

function TestAdminMenu.test_developer_opens()
    openAdmin()

    enter(DEVELOPER_ROW, "DEVELOPER")

    lu.assertEquals(Mock.player.title(), "DEVELOPER")
end

--- Opens Horse & Vehicle.
local function openHorseAndVehicle()
    openAdmin()
    enter(HORSE_ROW, "HORSE & VEHICLE")
end

function TestAdminMenu.test_horse_and_vehicle_lists_its_rows()
    openHorseAndVehicle()

    lu.assertEquals(Mock.shopApp.size, 8)
end

function TestAdminMenu.test_bring_horse_without_horse_says_why()
    openHorseAndVehicle()
    World.Focus(1)

    World.Press("select")
    Mock.ticks(4)

    lu.assertStrMatches(World.GetTooltip(), "^~COLOR_RED~.*")
end

function TestAdminMenu.test_horse_and_vehicle_toggles_split_into_tabs()
    openHorseAndVehicle()
    enter(7, "TOGGLES")

    toTab("Horse")
    local horse = Mock.shopApp.size
    toTab("Vehicle")

    lu.assertEquals(horse, 9)
    lu.assertEquals(Mock.shopApp.size, 4)
end

function TestAdminMenu.test_vehicle_picker_lists_groups()
    openHorseAndVehicle()

    enter(3, "VEHICLES")

    lu.assertStrContains(Mock.player.subtitle(), "to Pick From")
    lu.assertTrue(Mock.shopApp.size >= 5)
end

function TestAdminMenu.test_vehicle_search_finds_models()
    openHorseAndVehicle()
    enter(3, "VEHICLES")
    World.keyboard.text = "wagon"
    World.Focus(0)

    World.Press("select")
    Mock.ticks(10)

    lu.assertTrue(Mock.shopApp.size > 3)
end

function TestAdminMenu.test_empty_vehicle_search_shows_groups_again()
    openHorseAndVehicle()
    enter(3, "VEHICLES")
    local groups = Mock.shopApp.size
    World.keyboard.text = "wagon"
    World.Focus(0)
    World.Press("select")
    Mock.ticks(10)
    World.keyboard.text = ""
    World.Focus(0)

    World.Press("select")
    Mock.ticks(10)

    lu.assertEquals(Mock.shopApp.size, groups)
    enter(1, "VEHICLES")
end

function TestAdminMenu.test_show_position_draws_text_every_frame()
    local admin = World.environments["example-admin-menu"].ExampleAdminMenu.Admin
    local texts = World.gameWorld.texts

    Mock.run("example-admin-menu", function()
        admin.SetOverlay("coords", true)
    end)
    Mock.ticks(3)

    lu.assertTrue(World.gameWorld.texts > texts)
    Mock.run("example-admin-menu", function()
        admin.SetOverlay("coords", false)
    end)
    Mock.ticks(2)
end

os.exit(lu.LuaUnit.run())
