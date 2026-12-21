-- Integration tests for native-shop's texts: rows and menus filled by textKey,
-- plural forms in English and Russian, the Format* helpers in the units the
-- game, the server or the player picks

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local CONSUMER <const> = "conv"
local TOOLTIP <const> = "GenericShop.Scene.ItemTooltip"

-- The consumer's locale files
local LOCALES <const> = {
    ["locales/en.lua"] = [[return {
        store = { title = "STORE", subtitle = "Goods" },
        beans = { label = "Beans", description = "{count} cans left.", tooltip = "Canned" },
        rope = { label = "Rope" },
        players = { zero = "No players", one = "{count} player", other = "{count} players" },
        left = { one = "{count} can", other = "{count} cans" },
    }]],
    ["locales/ru.lua"] = [[return {
        left = { one = "{count} банка", few = "{count} банки", many = "{count} банок", other = "{count} банки" },
    }]],
}

--- Starts the core and the consumer with its locale files.
---@return table Mock
---@return table env The consumer's globals.
local function startConsumer()
    local Mock = Shop.Start()
    Mock.files[CONSUMER] = LOCALES
    local env = Shop.StartConsumer(Mock, CONSUMER)
    return Mock, env
end

--- Calls body as the consumer, with its NativeShop.
---@param test table The test, with mock and env.
---@param body function Gets NativeShop.
---@return any ... What body returns.
local function call(test, body)
    return test.mock.run(CONSUMER, body, test.env.NativeShop)
end

--- Opens the store menu, whose rows take their texts by textKey.
---@param test table The test, with mock and env.
local function openStore(test)
    call(test, function(api)
        test.env.menu = api.CreateMenu({
            id = "store",
            textKey = "store",
            items = {
                { id = "beans", textKey = "beans", textValues = { count = 3 } },
                { id = "rope", textKey = "rope", tooltip = "Own tooltip" },
                { id = "typo", textKey = "nothing", label = "Typo" },
            },
        })
        test.env.menu:Open()
    end)
    test.mock.ticks(6)
end

--- Updates a row of the store with a patch.
---@param test table The test, with mock and env.
---@param id string The row's id.
---@param patch function Gets NativeShop, returns the patch.
local function updateRow(test, id, patch)
    call(test, function(api)
        test.env.menu:GetItem(id):Update(patch(api))
    end)
    test.mock.ticks(6)
end

--- Translates a key as the consumer.
---@param test table The test, with mock and env.
---@param key string
---@param values table?
---@return string
local function translate(test, key, values)
    return call(test, function(api)
        return api.Translate(key, values)
    end)
end

--- Reads a text a Format* or GetText call made, as a string.
---@param test table The test, with mock and env.
---@param make function Gets NativeShop, returns the text.
---@return string
local function read(test, make)
    return call(test, function(api)
        return api.ToString(make(api))
    end)
end

--- Sets the consumer's language.
---@param test table The test, with mock and env.
---@param language string? nil for the game's.
---@return boolean ok
local function setLanguage(test, language)
    local ok = call(test, function(api)
        return api.SetLanguage(language)
    end)
    test.mock.ticks(6)
    return ok
end

-- ===================================================================
-- Texts by textKey
-- ===================================================================

TestShopTextKey = {}

function TestShopTextKey:setUp()
    self.mock, self.env = startConsumer()
    openStore(self)
end

function TestShopTextKey:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopTextKey:test_textKey_fills_menu_title_and_subtitle()
    lu.assertEquals(self.mock.player.title(), "STORE")
    lu.assertEquals(self.mock.player.subtitle(), "Goods")
end

function TestShopTextKey:test_textKey_fills_row_labels()
    lu.assertEquals(self.mock.player.rowLabel(0), "Beans")
    lu.assertEquals(self.mock.player.rowLabel(1), "Rope")
end

function TestShopTextKey:test_textValues_fill_description_placeholders()
    local text = self.mock.text(self.mock.get("GenericShop.Scene.ItemDescription.Text"))

    lu.assertEquals(text, "3 cans left.")
end

function TestShopTextKey:test_textKey_fills_tooltip()
    lu.assertEquals(self.mock.get(TOOLTIP), "Canned")
end

function TestShopTextKey:test_Own_tooltip_wins_over_textKey()
    self.mock.player.focus(1)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.get(TOOLTIP), "Own tooltip")
end

function TestShopTextKey:test_textKey_without_texts_warns()
    lu.assertTrue(Shop.HasLog(self.mock, "The textKey 'nothing' has no texts"))
end

function TestShopTextKey:test_Update_label_wins_over_textKey()
    updateRow(self, "rope", function()
        return { label = "Hemp" }
    end)

    lu.assertEquals(self.mock.player.rowLabel(1), "Hemp")
end

function TestShopTextKey:test_Update_unset_label_brings_text_back()
    updateRow(self, "rope", function()
        return { label = "Hemp" }
    end)

    updateRow(self, "rope", function(api)
        return { label = api.unset }
    end)

    lu.assertEquals(self.mock.player.rowLabel(1), "Rope")
end

function TestShopTextKey:test_Update_textKey_refills_row()
    updateRow(self, "rope", function()
        return { textKey = "beans" }
    end)

    lu.assertEquals(self.mock.player.rowLabel(1), "Beans")
end

function TestShopTextKey:test_Format_as_field_shows_its_text()
    updateRow(self, "beans", function(api)
        return { tooltip = api.FormatDistance(5000) }
    end)

    lu.assertEquals(self.mock.get(TOOLTIP), "3.1 mi")
end

-- ===================================================================
-- Plurals
-- ===================================================================

TestShopPlurals = {}

function TestShopPlurals:setUp()
    self.mock, self.env = startConsumer()
end

function TestShopPlurals:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopPlurals:test_Translate_picks_zero_form_when_group_has_it()
    lu.assertEquals(translate(self, "players", { count = 0 }), "No players")
end

function TestShopPlurals:test_Translate_picks_one_and_other_forms()
    lu.assertEquals(translate(self, "players", { count = 1 }), "1 player")
    lu.assertEquals(translate(self, "players", { count = 5 }), "5 players")
end

function TestShopPlurals:test_Translate_without_zero_form_takes_other()
    lu.assertEquals(translate(self, "left", { count = 0 }), "0 cans")
end

function TestShopPlurals:test_Translate_fraction_takes_other()
    lu.assertEquals(translate(self, "left", { count = 1.5 }), "1.5 cans")
end

function TestShopPlurals:test_GetText_picks_a_form()
    lu.assertEquals(
        read(self, function(api)
            return api.GetText("left", { count = 1 })
        end),
        "1 can"
    )
end

function TestShopPlurals:test_SetLanguage_accepts_Russian()
    lu.assertTrue(setLanguage(self, "ru"))
end

function TestShopPlurals:test_Russian_one_form_takes_1_and_21()
    setLanguage(self, "ru")

    lu.assertEquals(translate(self, "left", { count = 1 }), "1 банка")
    lu.assertEquals(translate(self, "left", { count = 21 }), "21 банка")
end

function TestShopPlurals:test_Russian_few_form_takes_3()
    setLanguage(self, "ru")

    lu.assertEquals(translate(self, "left", { count = 3 }), "3 банки")
end

function TestShopPlurals:test_Russian_many_form_takes_11_and_25()
    setLanguage(self, "ru")

    lu.assertEquals(translate(self, "left", { count = 11 }), "11 банок")
    lu.assertEquals(translate(self, "left", { count = 25 }), "25 банок")
end

function TestShopPlurals:test_Russian_core_duration_takes_plural()
    setLanguage(self, "ru")

    lu.assertEquals(
        read(self, function(api)
            return api.FormatDuration(3 * 86400)
        end),
        "3 дня"
    )
end

function TestShopPlurals:test_Russian_number_groups_with_space_and_comma()
    setLanguage(self, "ru")

    lu.assertEquals(
        read(self, function(api)
            return api.FormatNumber(1234.5, 1)
        end),
        "1 234,5"
    )
end

function TestShopPlurals:test_Russian_kilometers_use_comma()
    setLanguage(self, "ru")
    self.mock.metric = { measurements = true }

    lu.assertEquals(
        read(self, function(api)
            return api.FormatDistance(12400)
        end),
        "12,4 км"
    )
end

function TestShopPlurals:test_SetLanguage_nil_goes_back_to_game_language()
    setLanguage(self, "ru")

    setLanguage(self, nil)

    lu.assertEquals(translate(self, "left", { count = 1 }), "1 can")
end

-- ===================================================================
-- Formats in English
-- ===================================================================

TestShopFormats = {}

function TestShopFormats:setUp()
    self.mock, self.env = startConsumer()
end

function TestShopFormats:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Formats as the consumer and reads the text.
---@param test table The test, with mock and env.
---@param name string The Format* function's name, without "Format".
---@param ... any Its arguments.
---@return string
local function format(test, name, ...)
    local arguments = table.pack(...)
    return read(test, function(api)
        return api["Format" .. name](table.unpack(arguments, 1, arguments.n))
    end)
end

function TestShopFormats:test_FormatNumber_groups_and_rounds()
    lu.assertEquals(format(self, "Number", 1234567.891, 2), "1,234,567.89")
end

function TestShopFormats:test_FormatNumber_shows_no_minus_zero()
    lu.assertEquals(format(self, "Number", -0.2), "0")
end

function TestShopFormats:test_FormatMoney_uses_cash_string()
    lu.assertEquals(format(self, "Money", 1250.5), "$1250.50")
end

function TestShopFormats:test_FormatPercent()
    lu.assertEquals(format(self, "Percent", 0.8), "80%")
end

function TestShopFormats:test_FormatDistance_imperial_feet_and_miles()
    lu.assertEquals(format(self, "Distance", 100), "328 ft")
    lu.assertEquals(format(self, "Distance", 5000), "3.1 mi")
end

function TestShopFormats:test_FormatSpeed_imperial_mph()
    lu.assertEquals(format(self, "Speed", 10), "22 mph")
end

function TestShopFormats:test_FormatWeight_imperial_pounds()
    lu.assertEquals(format(self, "Weight", 2.5), "5.5 lb")
end

function TestShopFormats:test_FormatTemperature_Fahrenheit()
    lu.assertEquals(format(self, "Temperature", 21), "70 °F")
end

function TestShopFormats:test_FormatTime_12_hour_clock()
    lu.assertEquals(format(self, "Time", 15, 5), "3:05 PM")
    lu.assertEquals(format(self, "Time", 0), "12:00 AM")
end

function TestShopFormats:test_FormatDuration_seconds_and_minutes()
    lu.assertEquals(format(self, "Duration", 45), "45 s")
    lu.assertEquals(format(self, "Duration", 330), "5 min 30 s")
end

function TestShopFormats:test_FormatDuration_hours_and_days()
    lu.assertEquals(format(self, "Duration", 7800), "2 h 10 min")
    lu.assertEquals(format(self, "Duration", 3 * 86400 + 4 * 3600), "3 days 4 h")
end

function TestShopFormats:test_FormatDuration_leaves_out_zero_part_below()
    lu.assertEquals(format(self, "Duration", 86400 + 300), "1 day")
end

function TestShopFormats:test_FormatAgo()
    lu.assertEquals(format(self, "Ago", 30), "just now")
    lu.assertEquals(format(self, "Ago", 7800), "2 h ago")
    lu.assertEquals(format(self, "Ago", 86400), "1 day ago")
end

function TestShopFormats:test_Format_as_placeholder_value()
    local text = call(self, function(api)
        return api.Translate("beans.description", { count = api.FormatNumber(1500) })
    end)

    lu.assertEquals(text, "1,500 cans left.")
end

function TestShopFormats:test_Measurements_setting_gives_km_and_kph_only()
    self.mock.metric = { measurements = true }

    lu.assertEquals(format(self, "Distance", 5000), "5.0 km")
    lu.assertEquals(format(self, "Speed", 10), "36 kph")
    lu.assertEquals(format(self, "Weight", 2.5), "5.5 lb")
end

function TestShopFormats:test_Weight_temperature_clock_settings_each_apply()
    self.mock.metric = { weight = true, temperature = true, clock = true }

    lu.assertEquals(format(self, "Weight", 2.5), "2.5 kg")
    lu.assertEquals(format(self, "Temperature", 21), "21 °C")
    lu.assertEquals(format(self, "Time", 15, 5), "15:05")
    lu.assertEquals(format(self, "Distance", 100), "328 ft")
end

-- ===================================================================
-- Units the server and the player pick
-- ===================================================================

TestShopUnits = {}

function TestShopUnits:setUp()
    self.mock, self.env = startConsumer()
    self.core = Shop.GetCore(self.mock)
    self.core.NativeLib.SetUnit("measurements", true)
end

function TestShopUnits:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Gets where a units setting comes from.
---@param test table The test, with mock and env.
---@param setting string
---@return string source "game", "server" or "player".
local function getUnitsSource(test, setting)
    return select(
        2,
        call(test, function(api)
            return api.GetUnits(setting)
        end)
    )
end

--- Sets a units setting as the player.
---@param test table The test, with mock and env.
---@param setting string
---@param metric any
---@return boolean ok
local function setUnits(test, setting, metric)
    local ok = call(test, function(api)
        return api.SetUnits(setting, metric)
    end)
    test.mock.ticks(6)
    return ok
end

function TestShopUnits:test_Server_units_win_over_game()
    lu.assertEquals(format(self, "Distance", 100), "100 m")
    lu.assertEquals(getUnitsSource(self, "measurements"), "server")
end

function TestShopUnits:test_Player_pick_wins_over_server()
    lu.assertTrue(setUnits(self, "measurements", false))

    lu.assertEquals(format(self, "Distance", 100), "328 ft")
    lu.assertEquals(getUnitsSource(self, "measurements"), "player")
end

function TestShopUnits:test_Player_pick_is_saved()
    setUnits(self, "measurements", false)

    lu.assertEquals(self.mock.kvp["native-lib"].units_measurements, "0")
end

function TestShopUnits:test_Player_pick_sends_units_event()
    local units = {}
    call(self, function(api)
        api.AddEventHandler("units", function(event)
            units[#units + 1] = event
        end)
    end)

    setUnits(self, "measurements", false)

    lu.assertEquals(units[#units].setting, "measurements")
    lu.assertFalse(units[#units].metric)
end

function TestShopUnits:test_Player_pick_redraws_open_menu()
    openStore(self)
    updateRow(self, "beans", function(api)
        return { tooltip = api.FormatDistance(5000) }
    end)
    local before = self.mock.get(TOOLTIP)

    setUnits(self, "measurements", false)

    lu.assertEquals(before, "5.0 km")
    lu.assertEquals(self.mock.get(TOOLTIP), "3.1 mi")
end

function TestShopUnits:test_Player_picks_24_hour_clock()
    lu.assertTrue(setUnits(self, "clock", true))

    lu.assertEquals(format(self, "Time", 15, 5), "15:05")
end

function TestShopUnits:test_SetUnits_refuses_unknown_setting()
    lu.assertFalse(setUnits(self, "furlongs", true))
end

function TestShopUnits:test_SetUnits_refuses_value_not_boolean_or_nil()
    lu.assertFalse(setUnits(self, "clock", "yes"))
end

function TestShopUnits:test_SetUnits_nil_forgets_pick()
    setUnits(self, "measurements", false)
    setUnits(self, "clock", true)

    setUnits(self, "measurements", nil)
    setUnits(self, "clock", nil)

    lu.assertNil((self.mock.kvp["native-lib"] or {}).units_measurements)
    lu.assertEquals(format(self, "Distance", 100), "100 m")
end

function TestShopUnits:test_Server_unset_goes_back_to_game_units()
    self.core.NativeLib.SetUnit("measurements", nil)

    lu.assertEquals(format(self, "Distance", 100), "328 ft")
    lu.assertEquals(getUnitsSource(self, "measurements"), "game")
end

os.exit(lu.LuaUnit.run())
