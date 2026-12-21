-- Integration tests for native-shop's detail panels, run against the mock:
-- warmth and climate, dimmed warmth, disabled steppers and their icons, the
-- business panel, weapon stat bars and saddle stat rows

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestWarmthAndClimate = {}

function TestWarmthAndClimate:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "weather",
            title = "Weather",
            scene = "description",
            items = {
                { id = "both", label = "Both", warmth = 3, climate = "cold" },
                { id = "outfit", label = "Outfit", climate = "hot" },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestWarmthAndClimate:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestWarmthAndClimate:test_warmth_shows_when_both_are_set()
    lu.assertTrue(self.mock.get("GenericShop.Scene.ItemWeather.Visible"))
end

function TestWarmthAndClimate:test_climate_hides_while_warmth_shows()
    lu.assertFalse(self.mock.get("GenericShop.Scene.OutfitWeather.Visible"))
end

function TestWarmthAndClimate:test_climate_alone_shows_without_warmth()
    self.mock.player.focus(1)
    Shop.Settle(self.mock)

    lu.assertFalse(self.mock.get("GenericShop.Scene.ItemWeather.Visible"))
    lu.assertTrue(self.mock.get("GenericShop.Scene.OutfitWeather.Visible"))
end

TestDimmedWarmthAndSteppers = {}

function TestDimmedWarmthAndSteppers:setUp()
    self.mock = Shop.Start()
    self.menu = Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "panelFixes",
            title = "Panel Fixes",
            scene = "description_no_price",
            items = {
                { id = "warm", label = "Warm", warmth = { level = 3, dimmed = true } },
                {
                    id = "stepper",
                    label = "Stepper",
                    style = "stepper",
                    options = { "Hot", "Cold" },
                    stepperIcon = { { "rpg_textures", "rpg_hot" }, { "rpg_textures", "rpg_cold" } },
                    enabled = false,
                },
            },
        })
        menu:Open()
        return menu
    end)
    Shop.Settle(self.mock)
end

function TestDimmedWarmthAndSteppers:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestDimmedWarmthAndSteppers:test_dimmed_warmth_greys_the_text()
    lu.assertFalse(self.mock.get("GenericShop.Scene.ItemWeather.Enabled"))
end

function TestDimmedWarmthAndSteppers:test_dimmed_warmth_fades_the_icon()
    lu.assertEquals(self.mock.get("GenericShop.Scene.ItemWeather.Opacity"), 0)
end

function TestDimmedWarmthAndSteppers:test_disabled_stepper_greys_its_text()
    lu.assertFalse(self.mock.player.row(1).uiItemStepperEnabled)
end

function TestDimmedWarmthAndSteppers:test_stepper_shows_the_options_icon()
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(1).uiItemTextureStepperTexture, "rpg_hot"))
end

function TestDimmedWarmthAndSteppers:test_stepper_icon_follows_the_value()
    Shop.Call(self.mock, function()
        self.menu:GetItem("stepper"):Set("value", 2)
    end)
    Shop.Settle(self.mock, 2)

    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(1).uiItemTextureStepperTexture, "rpg_cold"))
end

TestBusinessPanel = {}

function TestBusinessPanel:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "business",
            title = "Business",
            scene = "description_no_price",
            items = { { id = "warm", label = "Warm", warmth = 1 } },
        })
        menu:Update({ scene = "menu" })
        menu:SetItems({
            { id = "trade", label = "Trade", business = { text = "Ready to sell" } },
        })
        menu:Open()
    end)
    Shop.Settle(self.mock)
end

function TestBusinessPanel:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestBusinessPanel:test_business_panel_shows()
    lu.assertTrue(self.mock.get("GenericShop.Scene.Business.FooterVisible"))
end

function TestBusinessPanel:test_goods_icon_defaults_to_the_games()
    lu.assertEquals(self.mock.get("GenericShop.Scene.Business.GoodsTexture"), self.mock.joaat("BUTCHER_TABLE_GOODS"))
    lu.assertEquals(self.mock.get("GenericShop.Scene.Business.GoodsTextureDictionary"), self.mock.joaat("toast_mp_roles"))
end

function TestBusinessPanel:test_business_panel_hides_the_scenes_divider()
    lu.assertFalse(self.mock.get("GenericShop.Scene.SplitterVisible"))
end

TestWeaponBars = {}

function TestWeaponBars:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "bars",
            title = "Bars",
            scene = "weapon_menu",
            items = {
                { id = "new", label = "New", weaponStats = { power = 45 } },
                {
                    id = "dirty",
                    label = "Dirty",
                    weaponStats = { power = { value = 45, current = 30 } },
                },
                {
                    id = "better",
                    label = "Better",
                    weaponStats = { power = { value = 40, preview = 60 } },
                },
                {
                    id = "worse",
                    label = "Worse",
                    weaponStats = { power = { value = 60, preview = 40 } },
                },
            },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestWeaponBars:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Focuses a row and reads its power bar's value, new and diff fields.
---@param index integer 0-based.
---@return table bar { value, new, diff }
function TestWeaponBars:ReadBar(index)
    self.mock.player.focus(index)
    Shop.Settle(self.mock)
    return {
        value = self.mock.get("GenericShop.Scene.WeaponPowerValue"),
        new = self.mock.get("GenericShop.Scene.WeaponPowerNew"),
        diff = self.mock.get("GenericShop.Scene.WeaponPowerDiff"),
    }
end

function TestWeaponBars:test_new_weapon_is_white_all_the_way()
    local bar = self:ReadBar(0)

    lu.assertEquals(bar.value, 45)
    lu.assertEquals(bar.new, 45)
end

function TestWeaponBars:test_wear_is_gray_past_the_current_state()
    local bar = self:ReadBar(1)

    lu.assertEquals(bar.value, 45)
    lu.assertEquals(bar.new, 30)
end

function TestWeaponBars:test_gain_is_gray_without_red()
    local bar = self:ReadBar(2)

    lu.assertEquals(bar.new, 40)
    lu.assertEquals(bar.value, 60)
    lu.assertEquals(bar.diff, 0)
end

function TestWeaponBars:test_loss_is_red_without_gray()
    local bar = self:ReadBar(3)

    lu.assertEquals(bar.new, 40)
    lu.assertEquals(bar.value, 40)
    lu.assertEquals(bar.diff, 60)
end

TestSaddleStatRows = {}

function TestSaddleStatRows:setUp()
    self.mock = Shop.Start()
    self.menu = Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "st",
            title = "Saddles",
            scene = "stat_list",
            items = {
                {
                    id = "s1",
                    label = "One",
                    saddleStats = {
                        { label = "Weight", text = "Light", rank = "3" },
                        { label = "Comfort", bar = 60, red = "row" },
                    },
                },
                {
                    id = "s2",
                    label = "Two",
                    saddleStats = { { label = "Weight", text = "Heavy" } },
                },
            },
        })
        menu:Open()
        return menu
    end)
    Shop.Settle(self.mock)
end

function TestSaddleStatRows:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Counts the stat rows shown.
---@return integer
function TestSaddleStatRows:CountStats()
    return #self.mock.get("GenericShop.Scene.SaddleStats").items
end

function TestSaddleStatRows:test_stat_rows_show()
    lu.assertEquals(self:CountStats(), 2)
    lu.assertTrue(self.mock.get("GenericShop.Scene.SaddleStatsVisible"))
end

function TestSaddleStatRows:test_rank_shows_its_badge()
    lu.assertEquals(self.mock.get("GenericShop.Scene.SaddleStats.stat_1.rank"), "3")
    lu.assertTrue(self.mock.get("GenericShop.Scene.SaddleStats.stat_1.rankVisible"))
end

function TestSaddleStatRows:test_row_without_a_rank_hides_the_badge()
    lu.assertFalse(self.mock.get("GenericShop.Scene.SaddleStats.stat_2.rankVisible"))
end

function TestSaddleStatRows:test_unchanged_stat_rows_are_not_rebuilt()
    local first = self.mock.get("GenericShop.Scene.SaddleStats").items[1]

    Shop.Call(self.mock, function()
        self.menu:SetTitle("Saddles!")
    end)
    Shop.Settle(self.mock, 2)

    lu.assertIs(self.mock.get("GenericShop.Scene.SaddleStats").items[1], first)
end

function TestSaddleStatRows:test_stat_rows_follow_the_focus()
    self.mock.player.down()
    Shop.Settle(self.mock)

    lu.assertEquals(self:CountStats(), 1)
end

function TestSaddleStatRows:test_SetSaddleStats_shows_live()
    self.mock.player.down()
    Shop.Settle(self.mock)

    Shop.Call(self.mock, function()
        self.menu:GetItem("s2"):SetSaddleStats({
            { label = "Weight", text = "Medium" },
            { label = "Speed", bar = 20 },
        })
    end)
    Shop.Settle(self.mock, 2)

    lu.assertEquals(self:CountStats(), 2)
end

os.exit(lu.LuaUnit.run())
