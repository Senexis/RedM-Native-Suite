-- Integration tests for typing a value into native-shop's ranges and long
-- option lists, run against the mock: Type on Select or Option, what it
-- accepts and refuses, percents and the keyboard it opens

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- A list of options long enough to offer Type
local WEATHER <const> = {
    "Sunny",
    "Cloudy",
    "Fog",
    "Rain",
    "Storm",
    "Snow",
    "Blizzard",
    "Hail",
    "Drizzle",
    "Thunder",
    "Overcast",
    "Sandstorm",
}

-- The rows of the menu, by their 0-based index
local SHORT_ROW <const> = 2
local WEATHER_ROW <const> = 4
local PICK_ROW <const> = 5
local SHARE_ROW <const> = 6
local OFF_ROW <const> = 7
local GAIN_ROW <const> = 8

-- The keyboard type DisplayOnscreenKeyboard takes for the default keyboard
local DEFAULT_KEYBOARD <const> = 0

TestShopTypedValues = {}

function TestShopTypedValues:setUp()
    self.mock = ShopTest.Start()
    self.keyboard = ShopTest.InstallKeyboard(self.mock)
    local changes = {}
    self.changes = changes
    self.menu = ShopTest.Call(self.mock, function(shop)
        local menu = shop.CreateMenu({
            id = "repeat",
            title = "Repeat",
            onChange = function(event)
                changes[#changes + 1] = { id = event.item:Get("id"), value = event.value }
            end,
            items = {
                { id = "volume", label = "Volume", range = { min = 0, max = 10 } },
                { id = "big", label = "Big", range = { min = 0, max = 1000 } },
                { id = "short", label = "Short", options = { "One", "Two", "Three" } },
                { id = "still", label = "Still", range = { min = 0, max = 10 } },
                { id = "weather", label = "Weather", options = WEATHER },
                { id = "pick", label = "Pick", options = WEATHER, onSelect = function() end },
                {
                    id = "share",
                    label = "Share",
                    range = { min = 0, max = 1, step = 0.05, format = "percent" },
                },
                { id = "off", label = "Off", range = { min = 0, max = 10 }, typeIn = false },
                { id = "gain", label = "Gain", range = { min = -5, max = 5, step = 0.5 } },
            },
        })
        menu:Open()
        return menu
    end)
    ShopTest.Settle(self.mock)
end

function TestShopTypedValues:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses a row, then lets the screen follow.
---@param index integer
function TestShopTypedValues:Focus(index)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
end

--- Types a text into the keyboard a prompt opens.
---@param text string
---@param prompt string? "select" when nil.
function TestShopTypedValues:Type(text, prompt)
    ShopTest.Type(self.mock, self.keyboard, text, prompt)
end

--- Gets a row's value.
---@param id string
---@return any
function TestShopTypedValues:GetValue(id)
    local menu = self.menu
    return ShopTest.Call(self.mock, function()
        return menu:GetItem(id):Get("value")
    end)
end

function TestShopTypedValues:test_range_row_offers_Type_on_Select()
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Type")
end

function TestShopTypedValues:test_typing_number_moves_range_there_and_runs_onChange()
    self:Type("4")

    lu.assertEquals(self:GetValue("volume"), 4)
    lu.assertEquals(self.changes[#self.changes].value, 4)
end

function TestShopTypedValues:test_text_that_is_no_number_is_refused()
    self:Type("abc")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Enter a number.")
end

function TestShopTypedValues:test_number_outside_range_is_refused_and_value_stays()
    self:Type("4")

    self:Type("12")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Enter a number from 0 to 10.")
    lu.assertEquals(self:GetValue("volume"), 4)
end

function TestShopTypedValues:test_short_options_list_has_no_Type()
    self:Focus(SHORT_ROW)

    lu.assertNil(self.mock.player.prompt("select"))
end

function TestShopTypedValues:test_long_options_list_offers_Type()
    self:Focus(WEATHER_ROW)

    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Type")
end

function TestShopTypedValues:test_whole_name_picks_that_option_first()
    self:Focus(WEATHER_ROW)

    self:Type("storm")

    lu.assertEquals(self:GetValue("weather"), 5)
end

function TestShopTypedValues:test_start_of_name_in_any_case_picks_option()
    self:Focus(WEATHER_ROW)

    self:Type("SAND")

    lu.assertEquals(self:GetValue("weather"), 12)
end

function TestShopTypedValues:test_number_picks_that_position()
    self:Focus(WEATHER_ROW)

    self:Type("3")

    lu.assertEquals(self:GetValue("weather"), 3)
end

function TestShopTypedValues:test_part_of_name_picks_option()
    self:Focus(WEATHER_ROW)

    self:Type("zle")

    lu.assertEquals(self:GetValue("weather"), 9)
end

function TestShopTypedValues:test_text_matching_no_option_is_refused()
    self:Focus(WEATHER_ROW)

    self:Type("zzz")

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~No option matches “zzz”.")
end

function TestShopTypedValues:test_Type_moves_to_Option_when_Select_is_used()
    self:Focus(PICK_ROW)

    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "option"), "Type")
end

function TestShopTypedValues:test_Type_on_Option_picks_option()
    self:Focus(PICK_ROW)

    self:Type("fog", "option")

    lu.assertEquals(self:GetValue("pick"), 3)
end

function TestShopTypedValues:test_percent_is_typed_as_percent_and_snaps_to_step()
    self:Focus(SHARE_ROW)

    self:Type("36")

    lu.assertEquals(self:GetValue("share"), 0.35)
end

function TestShopTypedValues:test_typeIn_false_has_no_Type()
    self:Focus(OFF_ROW)

    lu.assertNil(self.mock.player.prompt("select"))
end

function TestShopTypedValues:test_decimal_comma_reads_as_decimal()
    self:Focus(GAIN_ROW)

    self:Type("-2,5")

    lu.assertEquals(self:GetValue("gain"), -2.5)
end

function TestShopTypedValues:test_negative_range_opens_default_keyboard()
    self:Focus(GAIN_ROW)

    self:Type("-2,5")

    lu.assertEquals(self.keyboard.shown[1], DEFAULT_KEYBOARD)
end

os.exit(lu.LuaUnit.run())
