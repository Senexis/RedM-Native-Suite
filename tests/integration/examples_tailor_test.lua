-- Integration tests for example-tailor, run against the mock with native-shop:
-- hats and shirts, where a style each opens a grid of swatch tiles; a color
-- bought is worn and ticked, and the tick moves to the next one worn

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

TestTailor = {}

function TestTailor:setUp()
    World = Examples.Start({ "example-tailor" })
    Mock = World.Mock
    self.mock = Mock
    World.Open("tailor")
end

function TestTailor:tearDown()
    World.Close("example-tailor")
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Checks whether the game was asked to draw an item's swatch.
---@param name string The item's name.
---@return boolean
local function swatched(name)
    for _, swatch in pairs(Mock.swatches) do
        if swatch.hash == Mock.joaat(name) then return true end
    end

    return false
end

--- Checks whether a name or hash field holds a name.
---@param value string|integer?
---@param name string
---@return boolean
local function isName(value, name)
    return value == name or value ~= nil and (value & 0xFFFFFFFF) == (Mock.joaat(name) & 0xFFFFFFFF)
end

--- Focuses a row and opens it.
---@param row integer
local function openRow(row)
    World.Focus(row)
    World.Press("select")
    Mock.ticks(10)
end

--- Goes back one menu.
local function back()
    Mock.player.back()
    Mock.ticks(10)
end

--- Opens the hats' styles.
local function openHats()
    openRow(0)
    World.CheckMenu()
end

--- Opens the first hat style's colors.
local function openFirstHatColors()
    openHats()
    World.Focus(1)
    openRow(0)
    World.CheckMenu()
end

--- Buys the first hat style's second color.
local function buySecondColor()
    openFirstHatColors()
    World.Focus(1)
    World.Press("select")
    Mock.ticks(10)
end

--- Buys the second color, then the third, then wears the second again.
local function wearSecondAgain()
    buySecondColor()
    openRow(2)
    World.Focus(1)
    World.Press("select")
    Mock.ticks(10)
end

--- Wears the second hat style's first color after the first style's.
local function wearOtherStyle()
    wearSecondAgain()
    back()
    openRow(1)
    World.Focus(0)
    World.Press("select")
    Mock.ticks(10)
end

function TestTailor.test_lists_two_clothing_rows()
    lu.assertEquals(Mock.shopApp.size, 2)
end

function TestTailor.test_hats_list_two_styles_with_upgrade_icon()
    openHats()

    lu.assertEquals(Mock.shopApp.size, 2)
    lu.assertEquals(Mock.player.rowLabel(1), "clothing_style_m_hat_001")
    lu.assertTrue(Mock.player.row(1).addIconVisible)
    lu.assertTrue(isName(Mock.player.row(1).addIconTexture, "itemtype_upgrades"))
end

function TestTailor.test_style_opens_grid_of_color_swatches()
    openFirstHatColors()

    lu.assertEquals(Mock.shopApp.size, 8)
    lu.assertEquals(Mock.player.subtitle(), "clothing_style_m_hat_000")
    lu.assertTrue(swatched("CLOTHING_ITEM_M_HAT_000_TINT_001"))
    lu.assertTrue(swatched("CLOTHING_ITEM_M_HAT_000_TINT_008"))
    lu.assertTrue(isName(Mock.player.row(0).textureDictionary, "SwatchTxd"))
end

function TestTailor.test_color_shows_price_and_buy()
    openFirstHatColors()

    World.Focus(1)

    lu.assertEquals(World.GetCents(), 400)
    lu.assertEquals(World.GetPromptLabel("select"), "Buy")
end

function TestTailor.test_buying_color_wears_and_ticks_it()
    buySecondColor()

    lu.assertEquals(World.player.worn[#World.player.worn], Mock.joaat("CLOTHING_ITEM_M_HAT_000_TINT_002"))
    lu.assertEquals(World.GetPriceText(), "Owned")
    lu.assertTrue(Mock.player.row(1).equipped)
    lu.assertTrue(Mock.player.row(1).rightImageVisible)
    lu.assertNotEquals(Mock.player.row(3).rightImageVisible, true)
    lu.assertNil(Mock.player.prompt("select"))
    lu.assertEquals(World.GetTooltip(), "Bought")
end

function TestTailor.test_buying_another_color_moves_tick()
    buySecondColor()

    openRow(2)

    lu.assertTrue(Mock.player.row(2).equipped)
    lu.assertNotEquals(Mock.player.row(1).equipped, true)
end

function TestTailor.test_bought_color_not_worn_offers_wear()
    buySecondColor()
    openRow(2)

    World.Focus(1)

    lu.assertEquals(World.GetPromptLabel("select"), "Wear")
end

function TestTailor.test_wearing_bought_color_shows_result()
    wearSecondAgain()

    lu.assertEquals(World.GetTooltip(), "Wearing")
end

function TestTailor.test_other_style_shows_its_colors_without_tick()
    wearSecondAgain()
    back()

    openRow(1)

    lu.assertEquals(Mock.player.subtitle(), "clothing_style_m_hat_001")
    lu.assertNotEquals(Mock.player.row(0).equipped, true)
    lu.assertNotEquals(Mock.player.row(2).equipped, true)
end

function TestTailor.test_buying_other_style_wears_it()
    wearOtherStyle()

    lu.assertEquals(World.player.worn[#World.player.worn], Mock.joaat("CLOTHING_ITEM_M_HAT_001_TINT_001"))
end

function TestTailor.test_first_style_loses_tick_when_other_style_worn()
    wearOtherStyle()
    back()

    openRow(0)
    local ticked = Mock.player.row(2).equipped
    World.Focus(2)

    lu.assertNotEquals(ticked, true)
    lu.assertEquals(World.GetPromptLabel("select"), "Wear")
end

function TestTailor.test_shirts_show_their_swatches()
    wearOtherStyle()
    back()
    openRow(0)
    World.Focus(2)
    back()
    back()

    openRow(1)
    local subtitle = Mock.player.subtitle()
    openRow(0)

    lu.assertEquals(subtitle, "Shirts")
    lu.assertEquals(Mock.shopApp.size, 8)
    lu.assertTrue(swatched("CLOTHING_ITEM_M_SHIRT_000_TINT_001"))
end

os.exit(lu.LuaUnit.run())
