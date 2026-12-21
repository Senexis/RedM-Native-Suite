-- Integration tests for the warnings native-shop's debug mode logs about menu
-- definitions, run against the mock: mixed row heights, details a scene does
-- not show, panels that clash or do not fit, row icons that overlap and extra
-- prompts that may not draw while the player walks

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestDebugWarnings = {}

function TestDebugWarnings:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.SetDebug(true)
    end)
end

function TestDebugWarnings:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Creates a menu as the consumer.
---@param definition table
---@return table menu
function TestDebugWarnings:CreateMenu(definition)
    return Shop.Call(self.mock, function(api)
        return api.CreateMenu(definition)
    end)
end

--- Creates a menu as the consumer, opens it and lets it show.
---@param definition table
---@return table menu
function TestDebugWarnings:OpenMenu(definition)
    local menu = self:CreateMenu(definition)
    Shop.Call(self.mock, function()
        menu:Open()
    end)
    Shop.Settle(self.mock)
    return menu
end

function TestDebugWarnings:test_short_and_tall_rows_together_warn()
    self:CreateMenu({
        id = "mix",
        title = "Mixed",
        items = { { label = "short" }, { label = "tall", style = "hair" } },
    })

    lu.assertTrue(Shop.HasLog(self.mock, "mixes short rows"))
end

function TestDebugWarnings:test_detail_the_scene_does_not_show_warns()
    self:CreateMenu({
        id = "inv",
        title = "Inv",
        style = "inventory",
        scene = "description",
        items = {
            {
                label = "Hat",
                price = { gold = 5 },
                owned = true,
                warmth = 2,
                business = { text = "x" },
            },
        },
    })

    lu.assertTrue(Shop.HasLog(self.mock, "does not show this detail"))
end

function TestDebugWarnings:test_business_panel_with_a_description_warns()
    self:CreateMenu({
        id = "business_clash",
        title = "Clash",
        items = { { label = "b", description = "d", business = { text = "x" } } },
    })

    lu.assertTrue(Shop.HasLog(self.mock, "business panel clashes with the description"))
end

function TestDebugWarnings:test_recipe_with_too_many_entries_warns()
    self:CreateMenu({
        id = "clash",
        title = "Clash",
        scene = "recipes",
        items = {
            {
                label = "r",
                description = "d",
                recipe = {
                    entries = {
                        { name = "a" },
                        { name = "b" },
                        { name = "c" },
                        { name = "d" },
                        { name = "e" },
                    },
                },
            },
        },
    })

    lu.assertTrue(Shop.HasLog(self.mock, "room for 4 entries"))
end

function TestDebugWarnings:test_buy_without_price_warns()
    self:CreateMenu({
        id = "unpriced",
        title = "Unpriced",
        items = { { id = "gun", label = "Gun", prompts = { select = "Buy" } } },
    })

    lu.assertTrue(Shop.HasLog(self.mock, "offers Buy but has no price"))
end

function TestDebugWarnings:test_buy_with_price_or_owned_does_not_warn()
    self:CreateMenu({
        id = "priced",
        title = "Priced",
        items = {
            { id = "gun", label = "Gun", price = { cash = 5 }, prompts = { select = "Buy" } },
            {
                id = "sold",
                label = "Sold",
                price = { text = "Sold Out" },
                prompts = { select = { label = "Buy" } },
            },
            { id = "mine", label = "Mine", owned = true, prompts = { select = "Buy" } },
        },
    })

    lu.assertFalse(Shop.HasLog(self.mock, "offers Buy but has no price"))
end

function TestDebugWarnings:test_warmth_and_climate_together_warn()
    self:OpenMenu({
        id = "weather",
        title = "Weather",
        scene = "description",
        items = { { id = "both", label = "Both", warmth = 3, climate = "cold" } },
    })

    lu.assertTrue(Shop.HasLog(self.mock, "warmth and climate never show together"))
end

function TestDebugWarnings:test_grid_text_panels_that_fit_do_not_warn()
    self:OpenMenu({
        id = "crowded",
        title = "Crowded",
        scene = "grid",
        items = {
            {
                id = "fits",
                label = "Fits",
                description = "Text.",
                info1 = { text = "One" },
                info2 = { text = "Two" },
            },
        },
    })

    lu.assertFalse(Shop.HasLog(self.mock, "has no room for every text panel"))
end

function TestDebugWarnings:test_grid_text_panels_with_a_climate_warn()
    local menu = self:OpenMenu({
        id = "crowded",
        title = "Crowded",
        scene = "grid",
        items = {
            {
                id = "fits",
                label = "Fits",
                description = "Text.",
                info1 = { text = "One" },
                info2 = { text = "Two" },
            },
        },
    })

    Shop.Call(self.mock, function()
        menu:GetItem("fits"):Update({ climate = "cold" })
    end)
    Shop.Settle(self.mock)

    lu.assertTrue(Shop.HasLog(self.mock, "Scene 'grid' has no room for every text panel"))
end

function TestDebugWarnings:test_new_star_and_sale_icon_together_warn()
    self:CreateMenu({ id = "ov", items = { { label = "x", new = true, sale = true } } })

    lu.assertTrue(Shop.HasLog(self.mock, "star and the sale icon"))
end

function TestDebugWarnings:test_SetDebug_false_stops_the_warnings()
    Shop.Call(self.mock, function(api)
        api.SetDebug(false)
    end)

    self:CreateMenu({ id = "ov", items = { { label = "x", new = true, sale = true } } })

    lu.assertFalse(Shop.HasLog(self.mock, "star and the sale icon"))
end

function TestDebugWarnings:test_walking_warns_about_extras_off_z_and_x()
    self:OpenMenu({
        id = "walk",
        title = "Walk",
        allowWalking = true,
        prompts = {
            secondaryLeft = "Zoom Out",
            stick = "Offers",
            whistle = { label = "Whistle", control = "INPUT_WHISTLE" },
        },
        items = { { label = "Row" } },
    })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "(allowWalking): stick, whistle."), 1)
end

function TestDebugWarnings:test_walking_with_z_and_x_only_does_not_warn()
    self:OpenMenu({
        id = "walk",
        title = "Walk",
        allowWalking = true,
        prompts = { secondaryLeft = "Zoom Out", secondaryRight = "Zoom In" },
        items = { { label = "Row" } },
    })

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "while the player can walk"), 0)
end

os.exit(lu.LuaUnit.run())
