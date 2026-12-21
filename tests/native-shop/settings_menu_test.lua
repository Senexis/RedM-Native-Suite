-- Integration tests for native-shop's own settings menu: the language list and
-- its picks, units, hold to close in the shops it applies to, resources'
-- settings rows and the server hiding rows

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local TOOLTIP <const> = "GenericShop.Scene.ItemTooltip"
local DESCRIPTION <const> = "GenericShop.Scene.ItemDescription.Text"

-- The rows of the core's own settings
local LANGUAGE_ROW <const> = 0
local UNITS_ROW <const> = 1
local HOLD_ROW <const> = 2

--- Gets the labels of the rows shown, joined by commas.
---@param Mock table The mock.
---@return string
local function getLabels(Mock)
    local labels = {}
    local index = 0
    while Mock.player.row(index) do
        labels[#labels + 1] = Mock.player.rowLabel(index)
        index = index + 1
    end

    return table.concat(labels, ", ")
end

--- Gets a value the core keeps in KVP.
---@param Mock table The mock.
---@param resource string "native-shop" or "native-lib".
---@param key string
---@return string?
local function getKvp(Mock, resource, key)
    return (Mock.kvp[resource] or {})[key]
end

--- Opens the settings as the consumer and runs frames.
---@param Mock table The mock.
---@return boolean opened What OpenSettings returns.
local function openSettings(Mock)
    local opened = Shop.Call(Mock, function(api)
        return api.OpenSettings()
    end)
    Mock.ticks(6)
    return opened
end

--- Focuses a row and selects it.
---@param Mock table The mock.
---@param index integer The row, from 0.
---@param frames integer? The frames to run after; 6 when nil.
local function selectRow(Mock, index, frames)
    Mock.player.focus(index)
    Mock.ticks(6)
    Mock.player.press("select")
    Mock.ticks(frames or 6)
end

--- Gets the language the consumer's NativeShop reports, and whether the
--- player picked it.
---@param Mock table The mock.
---@return string language
---@return boolean picked
local function getLanguage(Mock)
    return Shop.Call(Mock, function(api)
        return api.GetLanguage()
    end)
end

--- Gets whether the open shop holds Back to close, from the core's session.
---@param Mock table The mock.
---@return boolean?
local function getSessionHoldToClose(Mock)
    return Shop.GetCore(Mock).NativeShop.Nav.session.options.holdToClose
end

-- ===================================================================
-- Language
-- ===================================================================

TestShopSettingsLanguage = {}

function TestShopSettingsLanguage:setUp()
    self.mock = Shop.Start()
end

function TestShopSettingsLanguage:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Picks French in the language list and runs frames until the settings show.
---@param Mock table The mock.
local function pickFrench(Mock)
    openSettings(Mock)
    selectRow(Mock, LANGUAGE_ROW)
    selectRow(Mock, 2, 10)
end

function TestShopSettingsLanguage:test_OpenSettings_opens_shop_on_settings()
    lu.assertTrue(openSettings(self.mock))
    lu.assertEquals(self.mock.player.title(), "SETTINGS")
end

function TestShopSettingsLanguage:test_Settings_list_core_settings()
    openSettings(self.mock)

    lu.assertEquals(getLabels(self.mock), "Language, Units, Hold to Close")
end

function TestShopSettingsLanguage:test_Language_row_names_game_language()
    openSettings(self.mock)

    lu.assertEquals(self.mock.get(TOOLTIP), "English, the game's language")
end

function TestShopSettingsLanguage:test_Language_list_starts_with_Game_Language()
    openSettings(self.mock)

    selectRow(self.mock, LANGUAGE_ROW)

    lu.assertEquals(self.mock.player.rowLabel(0), "Game Language")
    lu.assertEquals(self.mock.get(TOOLTIP), "English, the game's language")
end

function TestShopSettingsLanguage:test_Language_list_names_languages_in_their_own_names()
    openSettings(self.mock)

    selectRow(self.mock, LANGUAGE_ROW)

    lu.assertEquals(self.mock.player.rowLabel(2), "Français")
end

function TestShopSettingsLanguage:test_Language_list_writes_CJK_names_in_Latin_letters()
    openSettings(self.mock)

    selectRow(self.mock, LANGUAGE_ROW)

    lu.assertEquals(self.mock.player.rowLabel(10), "Chinese (Traditional)")
    lu.assertEquals(self.mock.player.rowLabel(11), "Japanese")
    lu.assertEquals(self.mock.player.rowLabel(13), "Chinese (Simplified)")
end

function TestShopSettingsLanguage:test_Language_list_writes_CJK_names_in_own_letters_when_game_is_Japanese()
    self.mock.globals.GetCurrentLanguage = function()
        return 10
    end
    openSettings(self.mock)

    selectRow(self.mock, LANGUAGE_ROW)

    lu.assertEquals(self.mock.player.rowLabel(10), "繁體中文")
    lu.assertEquals(self.mock.player.rowLabel(11), "日本語")
    lu.assertEquals(self.mock.player.rowLabel(13), "简体中文")
end

function TestShopSettingsLanguage:test_State_command_counts_events_and_says_loop_runs()
    openSettings(self.mock)
    selectRow(self.mock, LANGUAGE_ROW)
    self.mock.log = {}

    self.mock.run("native-shop", self.mock.commands.native_shop.handler, 0, { "state" })

    lu.assertTrue(Shop.HasLog(self.mock, "Events Read: [1-9]%d* %(last %d+ ms ago%)"))
    lu.assertTrue(Shop.HasLog(self.mock, "Loop: running"))
end

function TestShopSettingsLanguage:test_Picking_language_sets_it_once_settings_show_again()
    local core = Shop.GetCore(self.mock)
    local setLanguage = core.NativeLib.Translations.SetLanguage
    local shownWhenSet
    core.NativeLib.Translations.SetLanguage = function(...)
        shownWhenSet = core.NativeShop.Nav.GetCurrentKey()
        return setLanguage(...)
    end

    pickFrench(self.mock)

    core.NativeLib.Translations.SetLanguage = setLanguage
    lu.assertEquals(shownWhenSet, "native-shop:settings")
end

function TestShopSettingsLanguage:test_Picking_French_uses_it_and_goes_back()
    pickFrench(self.mock)

    lu.assertEquals(getLanguage(self.mock), "fr")
    lu.assertEquals(self.mock.player.title(), "SETTINGS")
end

function TestShopSettingsLanguage:test_Picking_French_shows_settings_in_French()
    pickFrench(self.mock)

    lu.assertEquals(self.mock.player.rowLabel(1), "Unités")
    lu.assertEquals(self.mock.get(TOOLTIP), "Français, votre choix")
    lu.assertEquals(self.mock.text(self.mock.get(DESCRIPTION)), "La langue des textes propres aux menus. Les textes du jeu restent dans la langue du jeu.")
end

function TestShopSettingsLanguage:test_Picking_French_writes_Latin_names_in_French()
    pickFrench(self.mock)

    selectRow(self.mock, LANGUAGE_ROW)

    lu.assertEquals(self.mock.player.rowLabel(9), "Coréen")
    lu.assertEquals(self.mock.player.rowLabel(13), "Chinois (simplifié)")
end

function TestShopSettingsLanguage:test_Game_Language_forgets_the_pick()
    pickFrench(self.mock)
    selectRow(self.mock, LANGUAGE_ROW)

    selectRow(self.mock, 0, 10)

    local _, picked = getLanguage(self.mock)
    lu.assertFalse(picked)
end

-- ===================================================================
-- Units
-- ===================================================================

TestShopSettingsUnits = {}

function TestShopSettingsUnits:setUp()
    local Mock = Shop.Start()
    Mock.metric.measurements = true
    openSettings(Mock)
    self.mock = Mock
end

function TestShopSettingsUnits:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the units settings and picks Imperial for distances.
---@param Mock table The mock.
local function pickImperial(Mock)
    selectRow(Mock, UNITS_ROW)
    Mock.player.adjust(-1)
    Mock.ticks(10)
end

function TestShopSettingsUnits:test_Units_row_says_Default_with_no_pick()
    self.mock.player.focus(UNITS_ROW)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.get(TOOLTIP), "Default")
end

function TestShopSettingsUnits:test_Units_list_four_settings()
    selectRow(self.mock, UNITS_ROW)

    lu.assertEquals(getLabels(self.mock), "Distances & Speeds, Weight, Temperature, Clock")
end

function TestShopSettingsUnits:test_Default_names_game_units()
    selectRow(self.mock, UNITS_ROW)

    lu.assertEquals(self.mock.get(TOOLTIP), "Metric, from your game settings")
end

function TestShopSettingsUnits:test_Units_pick_updates_menu_in_place()
    local nav = Shop.GetCore(self.mock).NativeShop.Nav
    local rebuild = nav.Rebuild
    local rebuilt = 0
    selectRow(self.mock, UNITS_ROW)
    nav.Rebuild = function(...)
        rebuilt = rebuilt + 1
        return rebuild(...)
    end

    self.mock.player.adjust(-1)
    self.mock.ticks(10)

    nav.Rebuild = rebuild
    lu.assertEquals(rebuilt, 0)
end

function TestShopSettingsUnits:test_Units_pick_is_kept_and_named_as_the_pick()
    pickImperial(self.mock)

    lu.assertEquals(getKvp(self.mock, "native-lib", "units_measurements"), "0")
    lu.assertEquals(self.mock.get(TOOLTIP), "Imperial, your pick")
end

function TestShopSettingsUnits:test_Units_row_counts_picks()
    pickImperial(self.mock)

    self.mock.player.back()
    self.mock.ticks(10)

    lu.assertEquals(self.mock.get(TOOLTIP), "1 of 4 picked")
end

function TestShopSettingsUnits:test_Default_forgets_units_pick()
    pickImperial(self.mock)
    self.mock.player.back()
    self.mock.ticks(10)
    self.mock.player.press("select")
    self.mock.ticks(6)

    self.mock.player.adjust(1)
    self.mock.ticks(10)

    lu.assertNil(getKvp(self.mock, "native-lib", "units_measurements"))
end

-- ===================================================================
-- Hold to close
-- ===================================================================

TestShopSettingsHoldToClose = {}

function TestShopSettingsHoldToClose:setUp()
    local Mock = Shop.Start()
    Shop.Call(Mock, function(api)
        api.CreateMenu({ id = "settingsShop", title = "Shop", items = { { label = "Row" } } })
        api.CreateMenu({
            id = "settingsNoBack",
            title = "Shop",
            prompts = { back = false },
            items = { { label = "Row" } },
        })
        api.CreateMenu({
            id = "settingsGrayedBack",
            title = "Shop",
            prompts = { back = { label = "Back", enabled = false } },
            items = { { label = "Row" } },
        })
        api.CreateMenu({
            id = "settingsOwnWay",
            title = "Shop",
            prompts = { back = false },
            holdToClose = false,
            items = { { label = "Row" } },
        })
    end)
    openSettings(Mock)
    selectRow(Mock, HOLD_ROW)
    self.mock = Mock
    self.cancel = Mock.u32(Mock.joaat("INPUT_GAME_MENU_CANCEL"))
end

function TestShopSettingsHoldToClose:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens a menu of the consumer and runs frames.
---@param Mock table The mock.
---@param id string The menu's id.
---@param options table? The open options.
local function openMenu(Mock, id, options)
    Shop.Call(Mock, function(api)
        api.Open(id, options)
    end)
    Mock.ticks(6)
end

--- Closes the settings, opens a menu, holds Back for a while and tells whether
--- the shop is still open.
---@param test table The test, with mock and cancel.
---@param id string The menu's id.
---@param options table? The open options.
---@return boolean open
local function holdBackOn(test, id, options)
    Shop.Close(test.mock)
    openMenu(test.mock, id, options)
    test.mock.pressed[test.cancel] = true
    test.mock.ticks(120)
    test.mock.pressed[test.cancel] = nil
    local open = Shop.IsOpen(test.mock)
    Shop.Close(test.mock)
    return open
end

function TestShopSettingsHoldToClose:test_Turning_off_is_kept_and_holds_at_once()
    lu.assertEquals(getKvp(self.mock, "native-shop", "player_holdToClose"), "0")
    lu.assertFalse(getSessionHoldToClose(self.mock))
end

function TestShopSettingsHoldToClose:test_Shop_that_does_not_say_takes_the_pick()
    Shop.Close(self.mock)

    openMenu(self.mock, "settingsShop")

    lu.assertFalse(getSessionHoldToClose(self.mock))
end

function TestShopSettingsHoldToClose:test_Pick_holds_where_Back_works()
    Shop.Close(self.mock)
    openMenu(self.mock, "settingsShop")

    self.mock.pressed[self.cancel] = true
    self.mock.ticks(25)
    local label = (self.mock.player.prompt("back") or {}).label
    self.mock.pressed[self.cancel] = nil

    lu.assertEquals(label, "Exit")
end

function TestShopSettingsHoldToClose:test_Holding_Back_closes_where_Back_is_hidden()
    lu.assertFalse(holdBackOn(self, "settingsNoBack"))
end

function TestShopSettingsHoldToClose:test_Holding_Back_closes_where_Back_is_grayed_out()
    lu.assertFalse(holdBackOn(self, "settingsGrayedBack"))
end

function TestShopSettingsHoldToClose:test_Holding_Back_keeps_menu_that_turns_it_off()
    lu.assertTrue(holdBackOn(self, "settingsOwnWay"))
end

function TestShopSettingsHoldToClose:test_Holding_Back_keeps_shop_that_turns_it_off()
    lu.assertTrue(holdBackOn(self, "settingsNoBack", { holdToClose = false }))
end

function TestShopSettingsHoldToClose:test_Shop_that_sets_it_wins_over_pick()
    Shop.Close(self.mock)

    openMenu(self.mock, "settingsShop", { holdToClose = true })

    lu.assertTrue(getSessionHoldToClose(self.mock))
end

function TestShopSettingsHoldToClose:test_Default_forgets_pick_and_keeps_shop_that_set_it()
    Shop.Close(self.mock)
    openMenu(self.mock, "settingsShop", { holdToClose = true })
    openSettings(self.mock)

    selectRow(self.mock, HOLD_ROW)

    lu.assertNil(getKvp(self.mock, "native-shop", "player_holdToClose"))
    lu.assertTrue(getSessionHoldToClose(self.mock))
end

function TestShopSettingsHoldToClose:test_Close_from_settings_over_a_shop_closes_both()
    Shop.Close(self.mock)
    openMenu(self.mock, "settingsShop", { holdToClose = true })
    openSettings(self.mock)

    Shop.Close(self.mock)
    self.mock.ticks(2)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertEquals(self.mock.globals.IsUiappRunning("shop_menu"), 0)
end

-- ===================================================================
-- Resources' settings and the server's
-- ===================================================================

TestShopSettingsResources = {}

function TestShopSettingsResources:setUp()
    local Mock = Shop.Start()
    local removers = {}
    for index = 1, 5 do
        local name = "settings" .. index
        local env = Shop.StartConsumer(Mock, name)
        removers[index] = Mock.run(name, function()
            env.NativeShop.CreateMenu({
                id = "mine",
                title = "Mine",
                items = { { id = "on", label = "On", toggle = true, remember = "kvp" } },
            })
            return env.NativeShop.AddSettings("mine", { label = "Resource " .. index })
        end)
    end

    Mock.ticks(6)
    self.mock = Mock
    self.removers = removers
end

function TestShopSettingsResources:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopSettingsResources:test_Resource_rows_move_core_settings_into_General()
    openSettings(self.mock)

    lu.assertEquals(getLabels(self.mock), "General, Resource 1, Resource 2, Resource 3, Resource 4, Resource 5")
end

function TestShopSettingsResources:test_General_has_core_settings()
    openSettings(self.mock)

    selectRow(self.mock, 0)

    lu.assertEquals(getLabels(self.mock), "Language, Units, Hold to Close")
end

function TestShopSettingsResources:test_Resource_row_opens_its_menu()
    openSettings(self.mock)

    selectRow(self.mock, 1)

    lu.assertEquals(self.mock.player.rowLabel(0), "On")
end

function TestShopSettingsResources:test_Removed_and_stopped_resources_rows_go()
    self.mock.run("settings5", self.removers[5])
    self.mock.stop("settings4")
    self.mock.ticks(6)

    openSettings(self.mock)

    lu.assertEquals(getLabels(self.mock), "General, Resource 1, Resource 2, Resource 3")
end

function TestShopSettingsResources:test_Focus_on_a_resource_row_that_goes_falls_back_to_first_row()
    openSettings(self.mock)
    self.mock.player.focus(1)
    self.mock.ticks(6)
    Shop.Close(self.mock)
    for index = 1, 5 do
        self.mock.stop("settings" .. index)
    end
    self.mock.ticks(6)

    openSettings(self.mock)

    lu.assertEquals(self.mock.shopApp.focus, 0)
    lu.assertEquals(self.mock.player.rowLabel(0), "Language")
end

TestShopSettingsMovedRows = {}

function TestShopSettingsMovedRows:setUp()
    self.mock = Shop.Start()
end

function TestShopSettingsMovedRows:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopSettingsMovedRows:test_Focus_on_a_core_row_moved_into_General_falls_back_to_first_row()
    openSettings(self.mock)
    self.mock.player.focus(HOLD_ROW)
    self.mock.ticks(6)
    Shop.Close(self.mock)
    local env = Shop.StartConsumer(self.mock, "settings1")
    self.mock.run("settings1", function()
        env.NativeShop.CreateMenu({
            id = "mine",
            title = "Mine",
            items = { { id = "on", label = "On" } },
        })
        env.NativeShop.AddSettings("mine", { label = "Resource 1" })
    end)
    self.mock.ticks(6)

    openSettings(self.mock)

    lu.assertEquals(self.mock.shopApp.focus, 0)
    lu.assertEquals(self.mock.player.rowLabel(0), "General")
end

TestShopSettingsServerConfig = {}

function TestShopSettingsServerConfig:setUp()
    self.mock = Shop.Start()
end

function TestShopSettingsServerConfig:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopSettingsServerConfig:test_Config_hides_Language_row()
    Shop.GetCore(self.mock).NativeShop.Config.settingsMenu.language = false

    openSettings(self.mock)

    lu.assertEquals(getLabels(self.mock), "Units, Hold to Close")
end

os.exit(lu.LuaUnit.run())
