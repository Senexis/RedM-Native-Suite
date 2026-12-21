-- Integration tests for native-lib's formats in suite resources, run against
-- the mock: numbers, timers and durations, the units picked for every
-- resource, and the library's own unit texts in every language

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- The units every locale has a text for
local UNITS <const> = {
    "feet",
    "meters",
    "miles",
    "kilometers",
    "mph",
    "kph",
    "pounds",
    "kilograms",
    "celsius",
    "fahrenheit",
}

-- The locales native-lib has
local LANGUAGES <const> = {
    "en",
    "de",
    "es",
    "es-MX",
    "fr",
    "it",
    "ja",
    "ko",
    "pl",
    "pt-BR",
    "ru",
    "zh-Hans",
    "zh-Hant",
}

-- The game's own unit texts, which read in the game's language only
local GAME_UNIT_KEYS <const> = { "UNITABR_", "UNIT_MPH", "UNIT_KPH", "PMPLAYER_KG" }

TestLibraryFormat = {}

function TestLibraryFormat:setUp()
    self.mock = Lib.Start()
end

function TestLibraryFormat:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Format.
---@param body function Gets Format.
---@return any ... What body returns.
function TestLibraryFormat:CallFormat(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Format)
    end)
end

function TestLibraryFormat:test_Number_groups_thousands()
    local text = self:CallFormat(function(Format)
        return Format.Number(1234.5, 1)
    end)

    lu.assertEquals(text, "1,234.5")
end

function TestLibraryFormat:test_Number_shows_no_negative_zero()
    local text = self:CallFormat(function(Format)
        return Format.Number(-0.01, 1)
    end)

    lu.assertEquals(text, "0.0")
end

function TestLibraryFormat:test_ParseNumber_reads_numbers_in_any_language()
    local numbers = { self:CallFormat(function(Format)
        return Format.ParseNumber("1,500.25"), Format.ParseNumber("1.500,25"), Format.ParseNumber("-2,5"), Format.ParseNumber("12 kg")
    end) }

    lu.assertEquals(numbers, { 1500.25, 1500.25, -2.5, 12 })
end

function TestLibraryFormat:test_ParseNumber_reads_lone_grouped_mark_as_thousands()
    local number = self:CallFormat(function(Format)
        return Format.ParseNumber("12,000")
    end)

    lu.assertEquals(number, 12000)
end

function TestLibraryFormat:test_ParseNumber_gives_nil_for_no_number()
    local none, badMarks, badSign = self:CallFormat(function(Format)
        return Format.ParseNumber("abc"), Format.ParseNumber("1,2,3"), Format.ParseNumber("1-2")
    end)

    lu.assertNil(none)
    lu.assertNil(badMarks)
    lu.assertNil(badSign)
end

function TestLibraryFormat:test_GetDecimalMark_gives_language_mark()
    local mark = self:CallFormat(function(Format)
        return Format.GetDecimalMark()
    end)

    lu.assertEquals(mark, ".")
end

function TestLibraryFormat:test_ToCents_rounds_to_whole_cents()
    local cents = self:CallFormat(function(Format)
        return Format.ToCents(12.345)
    end)

    lu.assertEquals(cents, 1235)
end

function TestLibraryFormat:test_SplitMoney_gives_dollars_and_cents()
    local dollars, cents = self:CallFormat(function(Format)
        return Format.SplitMoney(12.05)
    end)

    lu.assertEquals({ dollars, cents }, { 12, 5 })
end

function TestLibraryFormat:test_SplitMoneyTexts_gives_cents_in_two_digits()
    local dollars, cents = self:CallFormat(function(Format)
        return Format.SplitMoneyTexts(3.5)
    end)

    lu.assertEquals({ dollars, cents }, { "3", "50" })
end

function TestLibraryFormat:test_Timer_shows_minutes_and_seconds()
    local text = self:CallFormat(function(Format)
        return Format.Timer(245)
    end)

    lu.assertEquals(text, "4:05")
end

function TestLibraryFormat:test_Timer_shows_hours_when_an_hour_passed()
    local text = self:CallFormat(function(Format)
        return Format.Timer(3845)
    end)

    lu.assertEquals(text, "1:04:05")
end

function TestLibraryFormat:test_Timer_shows_decimals_given()
    local text = self:CallFormat(function(Format)
        return Format.Timer(245.25, 2)
    end)

    lu.assertEquals(text, "4:05.25")
end

function TestLibraryFormat:test_Timer_rounds_up_to_next_minute()
    local text = self:CallFormat(function(Format)
        return Format.Timer(59.9999, 3)
    end)

    lu.assertEquals(text, "1:00.000")
end

function TestLibraryFormat:test_Timer_shows_zero_when_time_is_negative()
    local text = self:CallFormat(function(Format)
        return Format.Timer(-3)
    end)

    lu.assertEquals(text, "0:00")
end

function TestLibraryFormat:test_Duration_shows_hours_and_minutes()
    local text = self:CallFormat(function(Format)
        return Format.Duration(3700)
    end)

    lu.assertEquals(text, "1 h 1 min")
end

function TestLibraryFormat:test_ToString_formats_value_Create_made()
    local formatted, direct = self:CallFormat(function(Format)
        return Format.ToString(Format.Create("percent", 0.8)), Format.Percent(0.8)
    end)

    lu.assertEquals(formatted, direct)
end

function TestLibraryFormat:test_Create_makes_text_value()
    local isText = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Text.IsTextValue(lib.Format.Create("timer", 5))
    end)

    lu.assertTrue(isText)
end

function TestLibraryFormat:test_IsMetric_follows_game_setting()
    self.mock.metric.measurements = true

    local metric = self:CallFormat(function(Format)
        return Format.IsMetric("measurements")
    end)

    lu.assertTrue(metric)
end

function TestLibraryFormat:test_SetSetting_keeps_pick_in_native_lib_storage()
    self:CallFormat(function(Format)
        Format.SetSetting("measurements", false)
    end)

    lu.assertEquals(self.mock.kvp["native-lib"].units_measurements, "0")
end

function TestLibraryFormat:test_SetSetting_changes_units_of_other_resources()
    self.mock.metric.measurements = true
    self:CallFormat(function(Format)
        Format.SetSetting("measurements", false)
    end)

    local metric = Lib.Call(self.mock, "native-hud", function(lib)
        return lib.Format.IsMetric("measurements")
    end)

    lu.assertFalse(metric)
end

function TestLibraryFormat:test_SetSetting_returns_to_game_setting_when_nil()
    self.mock.metric.measurements = true
    self:CallFormat(function(Format)
        Format.SetSetting("measurements", false)
    end)

    local metric = self:CallFormat(function(Format)
        Format.SetSetting("measurements", nil)
        return Format.IsMetric("measurements")
    end)

    lu.assertTrue(metric)
end

TestLibraryFormatUnits = {}

function TestLibraryFormatUnits:setUp()
    self.mock = Lib.Start()
end

function TestLibraryFormatUnits:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes in Russian, with its Format.
---@param body function Gets Format.
---@return any ... What body returns.
function TestLibraryFormatUnits:CallInRussian(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        lib.Translations.SetLanguage("ru")
        return body(lib.Format)
    end)
end

function TestLibraryFormatUnits:test_Distance_shows_feet_in_picked_language()
    local text = self:CallInRussian(function(Format)
        return Format.Distance(150)
    end)

    lu.assertEquals(text, "492 фт")
end

function TestLibraryFormatUnits:test_Speed_shows_mph_in_picked_language()
    local text = self:CallInRussian(function(Format)
        return Format.Speed(10)
    end)

    lu.assertEquals(text, "22 миль/ч")
end

function TestLibraryFormatUnits:test_Distance_shows_meters_in_picked_language()
    self.mock.metric.measurements = true

    local text = self:CallInRussian(function(Format)
        return Format.Distance(150)
    end)

    lu.assertEquals(text, "150 м")
end

function TestLibraryFormatUnits:test_Speed_shows_kph_in_picked_language()
    self.mock.metric.measurements = true

    local text = self:CallInRussian(function(Format)
        return Format.Speed(10)
    end)

    lu.assertEquals(text, "36 км/ч")
end

function TestLibraryFormatUnits:test_Weight_shows_kilograms_in_picked_language()
    self.mock.metric.weight = true

    local text = self:CallInRussian(function(Format)
        return Format.Weight(2.5)
    end)

    lu.assertEquals(text, "2,5 кг")
end

function TestLibraryFormatUnits:test_Speed_shows_mph_in_english_after_language_resets()
    self:CallInRussian(function() end)

    local text = Lib.Call(self.mock, "native-emotes", function(lib)
        lib.Translations.SetLanguage(nil)
        return lib.Format.Speed(10)
    end)

    lu.assertEquals(text, "22 mph")
end

TestLibraryFormatLocales = {}

function TestLibraryFormatLocales:setUp()
    self.folder = "resources/native-lib/"
end

function TestLibraryFormatLocales:test_every_locale_has_every_unit()
    local missing = {}

    for _, language in ipairs(LANGUAGES) do
        local texts = assert(loadfile(self.folder .. "locales/" .. language .. ".lua"))()
        for _, unit in ipairs(UNITS) do
            local text = texts.format and texts.format[unit]
            if type(text) ~= "string" or text == "" then
                missing[#missing + 1] = language .. " format." .. unit
            end
        end
    end

    lu.assertEquals(missing, {})
end

function TestLibraryFormatLocales:test_format_uses_none_of_game_unit_texts()
    local file = assert(io.open(self.folder .. "client/format.lua"))
    local source = file:read("a")
    file:close()
    local used = {}

    for _, key in ipairs(GAME_UNIT_KEYS) do
        if source:find(key, 1, true) then
            used[#used + 1] = key
        end
    end

    lu.assertEquals(used, {})
end

os.exit(lu.LuaUnit.run())
