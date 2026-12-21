-- Integration tests for native-crafting's menu, run against the mock with two
-- consumer resources: the recipe and menu handles, opens without onCraft,
-- answers that change nothing, refused opens and only the opener changing it

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CraftingMenu = require("support.crafting")

local CORE <const> = "resources/native-crafting"
local API <const> = "resources/native-crafting/client/api.lua"

-- A stimulant made of two burdock roots, with crafts set
local STIMULANT <const> = {
    id = "stimulant",
    itemDatabase = "CONSUMABLE_SPECIAL_HORSE_STIMULANT_CRAFTED",
    crafts = 1,
    craftable = true,
    ingredients = {
        { item = "burdock", count = 2, itemDatabase = "CONSUMABLE_HERB_BURDOCK_ROOT", have = 2 },
    },
}

-- Bait that two crafts are set for, with the sage it takes
local BAIT <const> = {
    id = "bait",
    itemDatabase = "CONSUMABLE_HERBIVORE_BAIT",
    crafts = 2,
    ingredients = { { item = "sage", count = 1, have = 2 } },
}

--- Starts native-lib, native-crafting and the consumers "first" and "second",
--- with "second" recording each crafted event.
---@return table Mock
---@return table[] crafted The crafted events, in order.
local function startCrafting()
    local Mock = Fixture.NewMock()
    require("mocks.crafting").Install(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)

    local crafted = {}
    Fixture.CallApi(Mock, "second", "NativeCrafting", function(api)
        api.AddEventHandler("crafted", function(event)
            crafted[#crafted + 1] = event
        end, { allResources = true })
    end)
    Mock.ticks(2)
    return Mock, crafted
end

--- Calls body as a consumer, with its NativeCrafting.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeCrafting.
---@return any ... What body returns.
local function callCrafting(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeCrafting", body)
end

--- Opens the menu as a consumer, from a thread as Open needs, then runs ten
--- frames.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param options table Open's options.
---@return table results What Open returned, packed.
local function open(Mock, resource, options)
    local results
    Mock.spawn(resource, function()
        results = table.pack(Mock.resources[resource].env.NativeCrafting.Open(options))
    end)
    Mock.ticks(10)
    return results
end

--- Crafts the focused recipe and waits for the menu to come back.
---@param Mock table The mock.
local function craft(Mock)
    CraftingMenu.Press(Mock, "craft")
    CraftingMenu.FinishCraft(Mock)
end

TestCraftingConfig = {}

function TestCraftingConfig:setUp()
    self.mock = startCrafting()
end

function TestCraftingConfig:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCraftingConfig:test_config_names_only_settings_library_has()
    local log = Fixture.GetLogSince(self.mock)

    lu.assertNotStrContains(log, "NativeLib.Set")
end

TestCraftingRecipeHandles = {}

function TestCraftingRecipeHandles:setUp()
    self.mock = startCrafting()
    open(self.mock, "first", {
        recipes = { STIMULANT, BAIT },
        onCraft = function()
            return true
        end,
    })
    CraftingMenu.Focus(self.mock, "Special Horse Stimulant")
end

function TestCraftingRecipeHandles:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as "first", with its NativeCrafting and the stimulant's handle.
---@param body function Gets the handle and NativeCrafting.
---@return any ... What body returns.
function TestCraftingRecipeHandles:CallOnStimulant(body)
    return callCrafting(self.mock, "first", function(api)
        return body(api.GetRecipe("stimulant"), api)
    end)
end

--- Reads a field of the stimulant's row.
---@param name string
---@return any
function TestCraftingRecipeHandles:ReadRow(name)
    return CraftingMenu.ReadRow(self.mock, "Special Horse Stimulant", name)
end

function TestCraftingRecipeHandles:test_SetCraftable_returns_true()
    local ok = self:CallOnStimulant(function(recipe)
        return recipe:SetCraftable(false)
    end)

    lu.assertTrue(ok)
end

function TestCraftingRecipeHandles:test_SetCraftable_dims_row_and_craft_prompt_when_false()
    self:CallOnStimulant(function(recipe)
        recipe:SetCraftable(false)
    end)

    lu.assertEquals(self:ReadRow("enabled"), 0)
    lu.assertFalse(CraftingMenu.GetPrompt(self.mock, "craft").enabled)
end

function TestCraftingRecipeHandles:test_Set_sets_tip_when_given_key_and_value()
    self:CallOnStimulant(function(recipe)
        recipe:Set("tip", "Own tip")
    end)

    lu.assertEquals(CraftingMenu.Read(self.mock, "tipText"), "Own tip")
end

function TestCraftingRecipeHandles:test_Update_shows_need_tip_when_tip_is_unset_and_crafts_is_zero()
    self:CallOnStimulant(function(recipe)
        recipe:Set("tip", "Own tip")
    end)

    self:CallOnStimulant(function(recipe, api)
        recipe:Update({ tip = api.unset, crafts = 0 })
    end)

    lu.assertEquals(CraftingMenu.Read(self.mock, "tipText"), "~e~You do not have enough ingredients")
end

function TestCraftingRecipeHandles:test_Set_shows_no_tip_when_crafts_is_unset()
    self:CallOnStimulant(function(recipe, api)
        recipe:Set({ crafts = api.unset })
    end)

    lu.assertEquals(CraftingMenu.Read(self.mock, "tipText"), "")
end

function TestCraftingRecipeHandles:test_Set_sets_several_keys_when_given_table()
    self:CallOnStimulant(function(recipe)
        recipe:SetCraftable(false)
    end)

    self:CallOnStimulant(function(recipe, api)
        recipe:Set({ crafts = api.unset, craftable = true })
    end)

    lu.assertEquals(self:ReadRow("enabled"), 1)
end

function TestCraftingRecipeHandles:test_GetCraftable_returns_key_set()
    local craftable = self:CallOnStimulant(function(recipe)
        recipe:SetCraftable(true)
        return recipe:GetCraftable()
    end)

    lu.assertTrue(craftable)
end

function TestCraftingRecipeHandles:test_SetIngredients_shows_have_as_icon_count()
    self:CallOnStimulant(function(recipe)
        recipe:SetIngredients({
            {
                item = "burdock",
                count = 2,
                itemDatabase = "CONSUMABLE_HERB_BURDOCK_ROOT",
                have = 7,
                enough = false,
            },
        })
    end)

    lu.assertEquals(CraftingMenu.Read(self.mock, "ingredient0.count"), 7)
end

function TestCraftingRecipeHandles:test_SetIngredients_dims_line_when_not_enough()
    self:CallOnStimulant(function(recipe)
        recipe:SetIngredients({
            {
                item = "burdock",
                count = 2,
                itemDatabase = "CONSUMABLE_HERB_BURDOCK_ROOT",
                have = 7,
                enough = false,
            },
        })
    end)

    lu.assertEquals(CraftingMenu.Read(self.mock, "tip0.Enabled"), 0)
end

function TestCraftingRecipeHandles:test_SetAmountVisible_shows_badge_for_one_when_true()
    self:CallOnStimulant(function(recipe)
        recipe:SetAmountVisible(true)
    end)

    lu.assertTrue(self:ReadRow("visible"))
end

function TestCraftingRecipeHandles:test_SetAmountVisible_hides_badge_when_false()
    self:CallOnStimulant(function(recipe)
        recipe:SetAmountVisible(true)
    end)

    self:CallOnStimulant(function(recipe)
        recipe:SetAmountVisible(false)
    end)

    lu.assertFalse(self:ReadRow("visible"))
end

function TestCraftingRecipeHandles:test_Update_shows_variant_counter_and_ingredient_text()
    self:CallOnStimulant(function(recipe)
        recipe:Update({
            variantVisible = true,
            variantText = "Mix 1",
            ingredients = { { item = "burdock", count = 2, text = "Two roots" } },
        })
    end)

    lu.assertTrue(CraftingMenu.Read(self.mock, "variantVisible"))
    lu.assertEquals(CraftingMenu.Read(self.mock, "variantText"), "Mix 1")
    lu.assertEquals(CraftingMenu.Read(self.mock, "tip0.Text"), "Two roots")
end

function TestCraftingRecipeHandles:test_Set_refuses_to_change_id()
    local ok = self:CallOnStimulant(function(recipe)
        return recipe:Set("id", "x")
    end)

    lu.assertFalse(ok)
end

function TestCraftingRecipeHandles:test_GetRecipe_returns_nil_when_recipe_is_unknown()
    local recipe = callCrafting(self.mock, "first", function(api)
        return api.GetRecipe("nothing")
    end)

    lu.assertNil(recipe)
end

function TestCraftingRecipeHandles:test_GetRecipes_returns_every_recipe()
    local count = callCrafting(self.mock, "first", function(api)
        return #api.GetRecipes()
    end)

    lu.assertEquals(count, 2)
end

function TestCraftingRecipeHandles:test_SetTitle_shows_title()
    callCrafting(self.mock, "first", function(api)
        api.GetMenu():SetTitle("Cookfire")
    end)

    lu.assertEquals(self.mock.text(CraftingMenu.Read(self.mock, "headerText")), "Cookfire")
end

function TestCraftingRecipeHandles:test_Set_shows_game_title_when_title_is_nil()
    callCrafting(self.mock, "first", function(api)
        api.GetMenu():SetTitle("Cookfire")
    end)

    callCrafting(self.mock, "first", function(api)
        api.GetMenu():Set("title", nil)
    end)

    lu.assertEquals(self.mock.text(CraftingMenu.Read(self.mock, "headerText")), "Crafting")
end

function TestCraftingRecipeHandles:test_GetEmptyTip_returns_empty_tip_set()
    local tip = callCrafting(self.mock, "first", function(api)
        api.GetMenu():SetEmptyTip("Learn a recipe first")
        return api.GetMenu():GetEmptyTip()
    end)

    lu.assertEquals(tip, "Learn a recipe first")
end

function TestCraftingRecipeHandles:test_SetRecipes_shows_empty_tip_when_no_recipe_shows()
    callCrafting(self.mock, "first", function(api)
        api.GetMenu():SetEmptyTip("Learn a recipe first")
    end)

    callCrafting(self.mock, "first", function(api)
        api.SetRecipes({})
    end)

    lu.assertEquals(CraftingMenu.Read(self.mock, "tipText"), "Learn a recipe first")
end

function TestCraftingRecipeHandles:test_SetRecipes_empties_ingredients_list_when_no_recipe_shows()
    callCrafting(self.mock, "first", function(api)
        api.SetRecipes({})
    end)

    lu.assertEquals(#CraftingMenu.Read(self.mock, "ingredients").items, 0)
end

function TestCraftingRecipeHandles:test_focused_recipe_fills_ingredients_list()
    self:CallOnStimulant(function(recipe)
        recipe:SetIngredients({ { item = "burdock", count = 2 } })
    end)

    lu.assertEquals(#CraftingMenu.Read(self.mock, "ingredients").items, 1)
end

TestCraftingOpen = {}

function TestCraftingOpen:setUp()
    self.mock, self.crafted = startCrafting()
end

function TestCraftingOpen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCraftingOpen:test_SetRecipes_is_refused_when_another_resource_opened_menu()
    open(self.mock, "first", { recipes = { STIMULANT } })

    local ok = callCrafting(self.mock, "second", function(api)
        return api.SetRecipes({ { id = "x", itemDatabase = "CONSUMABLE_HERBIVORE_BAIT" } })
    end)

    lu.assertFalse(ok)
    lu.assertEquals(CraftingMenu.GetRowLabels(self.mock), "Special Horse Stimulant")
end

function TestCraftingOpen:test_Open_opens_without_onCraft()
    local results = open(self.mock, "second", { recipes = { BAIT } })

    lu.assertTrue(results[1])
end

function TestCraftingOpen:test_Open_shows_game_title_when_title_is_left_out()
    open(self.mock, "second", { recipes = { BAIT } })

    lu.assertEquals(self.mock.text(CraftingMenu.Read(self.mock, "headerText")), "Crafting")
end

function TestCraftingOpen:test_craft_makes_nothing_when_menu_has_no_onCraft()
    open(self.mock, "second", { recipes = { BAIT } })
    CraftingMenu.Focus(self.mock, "Herbivore Bait")

    craft(self.mock)

    lu.assertEquals(#self.crafted, 0)
end

function TestCraftingOpen:test_craft_keeps_counts_set_when_onCraft_accepts()
    open(self.mock, "second", {
        recipes = { BAIT },
        onCraft = function()
            return true
        end,
    })
    CraftingMenu.Focus(self.mock, "Herbivore Bait")

    craft(self.mock)

    lu.assertEquals(CraftingMenu.Read(self.mock, "ingredient0.count"), 2)
    lu.assertEquals(CraftingMenu.Read(self.mock, "tipText"), "You can craft 2 of this item")
end

function TestCraftingOpen:test_leave_fires_close_for_opener_as_back()
    local closes = {}
    callCrafting(self.mock, "second", function(api)
        api.AddEventHandler("close", function(event)
            closes[#closes + 1] = event.reason
        end)
    end)
    open(self.mock, "second", { recipes = { BAIT } })

    CraftingMenu.Press(self.mock, "leave")
    self.mock.ticks(2)

    lu.assertEquals(closes, { "back" })
end

function TestCraftingOpen:test_Open_returns_empty_when_given_no_recipes()
    local results = open(self.mock, "second", { recipes = {} })

    lu.assertFalse(results[1])
    lu.assertEquals(results[2], "empty")
end

os.exit(lu.LuaUnit.run())
