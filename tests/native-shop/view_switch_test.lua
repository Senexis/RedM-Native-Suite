-- Integration tests for native-shop's views that switch by themselves: the
-- Info prompt between horse stats and info, the recipe scene's lists and
-- description, the info box, and the debug warning for a prompt of its own

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local ALT_STATS <const> = "GenericShop.Scene.AltHorseStats"
local RECIPE_TITLE <const> = "GenericShop.Scene.RecipeTitle"
local FIRST_RECIPE_ROW <const> = "GenericShop.ItemRecipeTextList.txt_1.itemName"

--- Calls body as the views consumer.
---@param Mock table The mock.
---@param body function
---@return any ... What body returns.
local function call(Mock, body)
    return Mock.run("views", body)
end

--- Gets the label of a prompt that shows, or nil.
---@param Mock table The mock.
---@param name string The prompt, such as "info".
---@return string?
local function getPromptLabel(Mock, name)
    local prompt = Mock.player.prompt(name)
    return prompt and prompt.label
end

TestShopViewSwitch = {}

function TestShopViewSwitch:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "views")
    call(Mock, function()
        env.horses = env.NativeShop.CreateMenu({
            id = "horses",
            title = "Horses",
            scene = "horse",
            items = {
                {
                    id = "both",
                    label = "Both",
                    horseStats = { speed = 5 },
                    horseInfo = { breed = "Arabian" },
                },
                { id = "stats", label = "Stats Only", horseStats = { speed = 5 } },
                {
                    id = "own",
                    label = "Own Handler",
                    horseStats = { speed = 5 },
                    horseInfo = { breed = "Arabian" },
                    onInfo = function()
                        env.ownInfo = true
                    end,
                },
            },
        })
        env.recipes = env.NativeShop.CreateMenu({
            id = "recipes",
            title = "Recipes",
            scene = "recipes",
            items = {
                {
                    id = "full",
                    label = "Full",
                    description = "A stew.",
                    recipe = { entries = { { name = "Meat" } }, buyers = { { name = "Trader" } } },
                },
                {
                    id = "titled",
                    label = "Titled",
                    recipe = { entries = { { name = "Meat" } }, title = "info" },
                },
            },
        })
        env.horses:Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
end

function TestShopViewSwitch:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Goes from the horses menu to the recipes menu.
---@param test table The test, with mock and env.
local function goToRecipes(test)
    call(test.mock, function()
        test.env.NativeShop.GoTo(test.env.recipes)
    end)
    test.mock.ticks(8)
end

function TestShopViewSwitch:test_Info_shows_on_item_with_stats_and_info()
    lu.assertEquals(getPromptLabel(self.mock, "info"), "Info")
    lu.assertFalse(self.mock.get(ALT_STATS))
end

function TestShopViewSwitch:test_Info_switches_to_horse_info_and_names_other_view()
    self.mock.player.press("info")
    self.mock.ticks(6)

    lu.assertTrue(self.mock.get(ALT_STATS))
    lu.assertEquals(getPromptLabel(self.mock, "info"), "Stats")
end

function TestShopViewSwitch:test_Info_hides_on_item_with_one_view()
    self.mock.player.press("info")
    self.mock.ticks(6)

    self.mock.player.down()
    self.mock.ticks(6)

    lu.assertNil(self.mock.player.prompt("info"))
end

function TestShopViewSwitch:test_Info_hides_on_item_with_its_own_onInfo()
    self.mock.player.down()
    self.mock.ticks(6)
    self.mock.player.down()
    self.mock.ticks(6)

    lu.assertNil(self.mock.player.prompt("info"))
end

function TestShopViewSwitch:test_Own_onInfo_runs_and_view_stays()
    self.mock.player.down()
    self.mock.ticks(6)
    self.mock.player.down()
    self.mock.ticks(6)
    call(self.mock, function()
        self.env.horses:GetItem("own"):SetPrompts({ info = "Details" })
    end)
    self.mock.ticks(6)

    self.mock.player.press("info")
    self.mock.ticks(6)

    lu.assertTrue(self.env.ownInfo)
    lu.assertFalse(self.mock.get(ALT_STATS))
end

function TestShopViewSwitch:test_autoToggle_false_hides_default_info()
    call(self.mock, function()
        self.env.horses:Set("autoToggle", false)
        self.env.horses:Focus("both")
    end)
    self.mock.ticks(6)

    lu.assertNil(self.mock.player.prompt("info"))
end

function TestShopViewSwitch:test_Recipe_shows_entries_first_without_description()
    goToRecipes(self)

    lu.assertEquals(self.mock.get(RECIPE_TITLE), 0)
    lu.assertTrue(self.mock.get("GenericShop.Scene.RecipeInfoVisible"))
    lu.assertFalse(self.mock.get("GenericShop.Scene.FooterVisible"))
    lu.assertFalse(self.mock.get("GenericShop.Scene.ItemDescription.Visible"))
    lu.assertEquals(self.mock.get(FIRST_RECIPE_ROW), "Meat")
end

function TestShopViewSwitch:test_Recipe_offers_info_and_buyers()
    goToRecipes(self)

    lu.assertEquals(getPromptLabel(self.mock, "info"), "Info")
    lu.assertEquals(getPromptLabel(self.mock, "option"), "Buyers")
end

function TestShopViewSwitch:test_Option_switches_recipe_to_buyers()
    goToRecipes(self)

    self.mock.player.press("option")
    self.mock.ticks(6)

    lu.assertEquals(self.mock.get(RECIPE_TITLE), 2)
    lu.assertEquals(self.mock.get(FIRST_RECIPE_ROW), "Trader")
    lu.assertEquals(getPromptLabel(self.mock, "option"), "Recipe")
end

--- Goes to the recipes, switches to the buyers, then to the info view.
---@param test table The test, with mock and env.
local function showRecipeInfo(test)
    goToRecipes(test)
    test.mock.player.press("option")
    test.mock.ticks(6)
    test.mock.player.press("info")
    test.mock.ticks(6)
end

function TestShopViewSwitch:test_Info_view_hides_lists_and_shows_description()
    showRecipeInfo(self)

    lu.assertFalse(self.mock.get("GenericShop.Scene.RecipeInfoVisible"))
    lu.assertTrue(self.mock.get("GenericShop.Scene.RecipeFooterVisible"))
    lu.assertEquals(self.mock.get(RECIPE_TITLE), 1)
    lu.assertTrue(self.mock.get("GenericShop.Scene.FooterVisible"))
    lu.assertTrue(self.mock.get("GenericShop.Scene.ItemDescription.Visible"))
end

function TestShopViewSwitch:test_Info_view_offers_recipe_back_and_no_list_switch()
    showRecipeInfo(self)

    lu.assertEquals(getPromptLabel(self.mock, "info"), "Recipe")
    lu.assertNil(self.mock.player.prompt("option"))
end

function TestShopViewSwitch:test_Recipe_titled_info_without_description_has_no_switch()
    showRecipeInfo(self)

    self.mock.player.down()
    self.mock.ticks(6)

    lu.assertEquals(self.mock.get(RECIPE_TITLE), 1)
    lu.assertNil(self.mock.player.prompt("info"))
end

--- Goes to an info box menu with horse stats and info.
---@param test table The test, with mock and env.
local function goToInfoBox(test)
    call(test.mock, function()
        local api = test.env.NativeShop
        api.GoTo(api.CreateMenu({
            id = "box",
            title = "Box",
            scene = "horse_infobox",
            details = { horseStats = { speed = 5 }, horseInfo = { breed = "Arabian" } },
            items = {},
        }))
    end)
    test.mock.ticks(8)
end

function TestShopViewSwitch:test_Info_box_with_both_views_offers_info()
    goToInfoBox(self)

    lu.assertEquals(getPromptLabel(self.mock, "info"), "Info")
end

function TestShopViewSwitch:test_Info_switches_info_box()
    goToInfoBox(self)

    self.mock.player.press("info")
    self.mock.ticks(6)

    lu.assertTrue(self.mock.get(ALT_STATS))
end

-- ===================================================================
-- A prompt of a menu's own for a view
-- ===================================================================

TestShopOwnViewPrompt = {}

function TestShopOwnViewPrompt:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "toggles")
    Mock.run("toggles", function()
        env.NativeShop.SetDebug(true)
        env.NativeShop
            .CreateMenu({
                id = "horses",
                title = "Horses",
                scene = "horse",
                prompts = { toggle = "Info" },
                onToggle = function(event)
                    event.menu:ToggleView("horse")
                end,
                items = {
                    {
                        id = "both",
                        label = "Both",
                        horseStats = { speed = 5 },
                        horseInfo = { breed = "Arabian" },
                    },
                },
            })
            :Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
end

function TestShopOwnViewPrompt:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopOwnViewPrompt:test_Own_prompt_for_view_Info_switches_warns_in_debug()
    self.mock.player.press("toggle")
    self.mock.ticks(6)

    lu.assertTrue(Shop.HasLog(self.mock, "The Info prompt already switches the 'horse' view"))
end

os.exit(lu.LuaUnit.run())
