-- Integration tests for example-crafting's /crafting_example command, run
-- against the mock with native-crafting and a listening resource: the
-- campfire's tabs, rows and prompts, batches, variants, maxes, effects, the
-- crafts the example answers, refused crafts, no fire and closing

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CraftingMenu = require("support.crafting")

local CORE <const> = "resources/native-crafting"
local EXAMPLE <const> = "resources/[examples]/example-crafting"
local API <const> = "resources/native-crafting/client/api.lua"

-- The events the listening resource hears from every resource
local EVENTS <const> = { "open", "close", "category", "focus", "variant", "crafted" }

-- The game's Provisions tab title, known only by hash
local PROVISIONS_TITLE <const> = 0x6B08D2D2

--- Starts native-lib, native-crafting, example-crafting with crafts of 100 ms
--- and "other", which records every crafting event.
---@return table Mock
---@return table heard The events by name, in order.
local function startCrafting()
    local Mock = Fixture.NewMock()
    require("mocks.crafting").Install(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    local example = Fixture.StartResource(Mock, EXAMPLE)
    Mock.start("other", { API })
    -- config.lua's setting, in the example's environment as config.lua sets it
    example.ExampleCrafting.Config.craftMs = 100
    Mock.ticks(2)

    local heard = {}
    for _, name in ipairs(EVENTS) do
        heard[name] = {}
    end

    Fixture.CallApi(Mock, "other", "NativeCrafting", function(api)
        for _, name in ipairs(EVENTS) do
            api.AddEventHandler(name, function(event)
                table.insert(heard[name], event)
            end, { allResources = true })
        end
    end)
    Mock.ticks(2)
    return Mock, heard
end

--- Calls body as example-crafting, with its NativeCrafting.
---@param Mock table The mock.
---@param body function Gets NativeCrafting.
---@return any ... What body returns.
local function callExample(Mock, body)
    return Fixture.CallApi(Mock, "example-crafting", "NativeCrafting", body)
end

--- Checks whether the crafting menu is open, as the listening resource sees it.
---@param Mock table The mock.
---@return boolean
local function isOpen(Mock)
    return Fixture.CallApi(Mock, "other", "NativeCrafting", function(api)
        return api.IsOpen()
    end)
end

TestCraftingCommand = {}

function TestCraftingCommand:setUp()
    self.mock, self.heard = startCrafting()
end

function TestCraftingCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /crafting_example with arguments, then ten frames.
---@param ... string Its arguments.
function TestCraftingCommand:RunCrafting(...)
    Fixture.RunCommand(self.mock, "crafting_example", { ... }, 10)
end

--- Reads a field of the crafting datastore.
---@param path string
---@return any
function TestCraftingCommand:Read(path)
    return CraftingMenu.Read(self.mock, path)
end

--- Gets one of the menu's prompts.
---@param name string
---@return table
function TestCraftingCommand:Prompt(name)
    return CraftingMenu.GetPrompt(self.mock, name)
end

function TestCraftingCommand:test_launches_crafting_app()
    self:RunCrafting()

    lu.assertTrue(self.mock.GetApp("CRAFTING").running)
end

function TestCraftingCommand:test_opens_menu()
    self:RunCrafting()

    lu.assertTrue(isOpen(self.mock))
end

function TestCraftingCommand:test_shows_example_title()
    self:RunCrafting()

    lu.assertEquals(self.mock.text(self:Read("headerText")), "Campfire")
end

function TestCraftingCommand:test_shows_only_tabs_with_recipes()
    self:RunCrafting()

    lu.assertEquals(self:Read("filterCount"), 4)
end

function TestCraftingCommand:test_shows_provisions_tab_title_by_hash()
    self:RunCrafting()

    lu.assertEquals(self.mock.u32(self:Read("filter")), PROVISIONS_TITLE)
end

function TestCraftingCommand:test_shows_provisions_in_order()
    self:RunCrafting()

    lu.assertEquals(CraftingMenu.GetRowLabels(self.mock), "Cooked Prime Beef,Cooked Game,Coffee")
end

function TestCraftingCommand:test_row_is_enabled_when_recipe_is_craftable()
    self:RunCrafting()

    lu.assertEquals(CraftingMenu.ReadRow(self.mock, "Cooked Prime Beef", "enabled"), 1)
end

function TestCraftingCommand:test_row_shows_item_database_icon()
    self:RunCrafting()

    lu.assertEquals(CraftingMenu.ReadRow(self.mock, "Cooked Prime Beef", "texture"), "consumable_prime_beef_cooked")
    lu.assertEquals(CraftingMenu.ReadRow(self.mock, "Cooked Prime Beef", "textureDictionary"), "inventory_items")
end

function TestCraftingCommand:test_row_shows_effect_icons()
    self:RunCrafting()

    lu.assertEquals(CraftingMenu.ReadRow(self.mock, "Cooked Prime Beef", "health"), 2)
end

function TestCraftingCommand:test_open_event_is_heard_once()
    self:RunCrafting()

    lu.assertEquals(#self.heard.open, 1)
end

function TestCraftingCommand:test_shows_leave_craft_and_filter_prompts()
    self:RunCrafting()

    lu.assertTrue(self:Prompt("leave").visible)
    lu.assertTrue(self:Prompt("craft").visible)
    lu.assertTrue(self:Prompt("filter").visible)
end

function TestCraftingCommand:test_SetFilterPrompt_hides_filter_prompt_when_false()
    self:RunCrafting()

    callExample(self.mock, function(api)
        api.GetMenu():SetFilterPrompt(false)
    end)
    self.mock.ticks(1)

    lu.assertFalse(self:Prompt("filter").visible)
end

function TestCraftingCommand:test_Set_shows_filter_prompt_again_when_nil()
    self:RunCrafting()
    callExample(self.mock, function(api)
        api.GetMenu():SetFilterPrompt(false)
    end)
    self.mock.ticks(1)

    callExample(self.mock, function(api)
        api.GetMenu():Set("filterPrompt", nil)
    end)
    self.mock.ticks(1)

    lu.assertTrue(self:Prompt("filter").visible)
end

function TestCraftingCommand:test_focus_shows_ingredient_line()
    self:RunCrafting()

    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")

    lu.assertEquals(self:Read("tip0.Text"), "Prime Beef x 1")
    lu.assertEquals(self:Read("tip0.Enabled"), 1)
end

function TestCraftingCommand:test_focus_shows_ingredient_icons_with_counts_held()
    self:RunCrafting()

    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")

    lu.assertEquals(self:Read("ingredient0.count"), 4)
    lu.assertTrue(self:Read("ingredient0.inUse"))
    lu.assertFalse(self:Read("ingredient1.inUse"))
end

function TestCraftingCommand:test_focus_shows_cook_tip_and_prompt()
    self:RunCrafting()

    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")

    lu.assertEquals(self:Read("tipText"), "You can cook 4 of this item")
    lu.assertEquals(CraftingMenu.GetPromptLabel(self.mock, "craft"), "Cook")
    lu.assertTrue(self:Prompt("craft").enabled)
end

function TestCraftingCommand:test_focus_shows_prompts_recipe_has()
    self:RunCrafting()

    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")

    lu.assertTrue(self:Prompt("quantity").visible)
    lu.assertFalse(self:Prompt("variants").visible)
    lu.assertTrue(self:Prompt("effects").visible)
end

function TestCraftingCommand:test_focus_event_is_heard_with_recipe()
    self:RunCrafting()

    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")

    lu.assertEquals(self.heard.focus[#self.heard.focus].recipe, "prime_beef_cooked")
end

function TestCraftingCommand:test_quantity_sets_batch_on_prompt_and_line()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")

    CraftingMenu.Press(self.mock, "quantity")

    lu.assertEquals(CraftingMenu.GetPromptLabel(self.mock, "craft"), "Cook x3")
    lu.assertEquals(self:Read("tip0.Text"), "Prime Beef x 3")
end

function TestCraftingCommand:test_craft_hides_menu_and_prompts_while_it_plays()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")
    local from = #CraftingMenu.GetTransitions(self.mock)

    CraftingMenu.Press(self.mock, "craft")

    lu.assertEquals(CraftingMenu.GetTransitions(self.mock)[from + 1], self.mock.u32(self.mock.joaat("FOCUS_CAMERA")))
    lu.assertFalse(self:Prompt("craft").visible)
end

function TestCraftingCommand:test_craft_brings_menu_back_when_done()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")

    CraftingMenu.Press(self.mock, "craft")
    CraftingMenu.FinishCraft(self.mock)

    local transitions = CraftingMenu.GetTransitions(self.mock)
    lu.assertEquals(transitions[#transitions], self.mock.u32(self.mock.joaat("RESTORE_MENU")))
end

function TestCraftingCommand:test_batch_craft_shows_counts_example_sets_after()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")
    CraftingMenu.Press(self.mock, "quantity")

    CraftingMenu.Press(self.mock, "craft")
    CraftingMenu.FinishCraft(self.mock)

    lu.assertEquals(self:Read("ingredient0.count"), 1)
    lu.assertEquals(self:Read("tipText"), "You can cook 1 of this item")
end

function TestCraftingCommand:test_batch_ends_when_one_craft_is_left()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")
    CraftingMenu.Press(self.mock, "quantity")

    CraftingMenu.Press(self.mock, "craft")
    CraftingMenu.FinishCraft(self.mock)

    lu.assertEquals(CraftingMenu.GetPromptLabel(self.mock, "craft"), "Cook")
    lu.assertFalse(self:Prompt("quantity").visible)
end

function TestCraftingCommand:test_crafted_event_is_heard_with_count()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")
    CraftingMenu.Press(self.mock, "quantity")

    CraftingMenu.Press(self.mock, "craft")
    CraftingMenu.FinishCraft(self.mock)

    lu.assertEquals(self.heard.crafted[#self.heard.crafted].count, 3)
end

function TestCraftingCommand:test_focus_shows_variant_counter_when_recipe_has_two()
    self:RunCrafting()

    CraftingMenu.Focus(self.mock, "Cooked Game")

    lu.assertTrue(self:Prompt("variants").visible)
    lu.assertTrue(self:Read("variantVisible"))
    lu.assertEquals(self:Read("variantIndex"), 1)
    lu.assertEquals(self:Read("variantCount"), 2)
end

function TestCraftingCommand:test_variants_wraps_left_to_second_variant()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Game")

    CraftingMenu.Press(self.mock, "variants")

    lu.assertEquals(self:Read("variantIndex"), 2)
    lu.assertEquals(self:Read("tip0.Text"), "Gamey Bird x 2")
    lu.assertEquals(self:Read("ingredient0.count"), 3)
end

function TestCraftingCommand:test_variants_shows_crafts_example_sets_for_variant()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Game")

    CraftingMenu.Press(self.mock, "variants")

    lu.assertEquals(self:Read("tipText"), "You can cook 1 of this item")
end

function TestCraftingCommand:test_variant_event_is_heard_with_variant()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Game")

    CraftingMenu.Press(self.mock, "variants")

    lu.assertEquals(self.heard.variant[#self.heard.variant].variant, 2)
end

function TestCraftingCommand:test_focus_shows_single_pot_tip_when_one_pot_fits()
    self:RunCrafting()

    CraftingMenu.Focus(self.mock, "Coffee")

    lu.assertEquals(self:Read("tipText"), "You can brew 1 pot of this item")
end

function TestCraftingCommand:test_craft_sets_carrying_when_max_is_reached()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Coffee")

    CraftingMenu.Press(self.mock, "craft")
    CraftingMenu.FinishCraft(self.mock)

    local carrying = callExample(self.mock, function(api)
        return api.GetRecipe("coffee"):GetCarrying()
    end)
    lu.assertEquals(carrying, 5)
end

function TestCraftingCommand:test_craft_shows_max_tip_and_disables_when_max_is_reached()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Coffee")

    CraftingMenu.Press(self.mock, "craft")
    CraftingMenu.FinishCraft(self.mock)

    lu.assertEquals(self:Read("tipText"), "Carrying ~e~5 of 5~s~ Coffee")
    lu.assertEquals(CraftingMenu.ReadRow(self.mock, "Coffee", "enabled"), 0)
    lu.assertFalse(self:Prompt("craft").enabled)
end

function TestCraftingCommand:test_tab_keeps_effects_prompt_until_recipe_is_focused()
    self:RunCrafting()
    CraftingMenu.Focus(self.mock, "Cooked Prime Beef")

    CraftingMenu.GoToTab(self.mock, 2)

    lu.assertTrue(self:Prompt("effects").visible)
end

function TestCraftingCommand:test_tab_shows_its_recipes()
    self:RunCrafting()

    CraftingMenu.GoToTab(self.mock, 2)

    lu.assertEquals(CraftingMenu.GetRowLabels(self.mock), "Special Tonic,Special Horse Stimulant,Special Snake Oil")
end

function TestCraftingCommand:test_category_event_is_heard_with_tab()
    self:RunCrafting()

    CraftingMenu.GoToTab(self.mock, 2)

    lu.assertEquals(self.heard.category[#self.heard.category].category, "tonics")
end

function TestCraftingCommand:test_row_shows_lock_and_gold_tint()
    self:RunCrafting()

    CraftingMenu.GoToTab(self.mock, 2)

    lu.assertTrue(CraftingMenu.ReadRow(self.mock, "Special Snake Oil", "lockVisible"))
    lu.assertTrue(CraftingMenu.ReadRow(self.mock, "Special Tonic", "overpower"))
end

function TestCraftingCommand:test_focus_shows_locked_tip_and_disables_craft()
    self:RunCrafting()
    CraftingMenu.GoToTab(self.mock, 2)

    CraftingMenu.Focus(self.mock, "Special Snake Oil")

    lu.assertEquals(self:Read("tipText"), "Recipe not known")
    lu.assertFalse(self:Prompt("craft").enabled)
end

function TestCraftingCommand:test_effects_shows_effects_page_with_player_cores()
    self:RunCrafting()
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")

    CraftingMenu.Press(self.mock, "effects")

    lu.assertTrue(self:Read("ShowRpgDescription"))
    lu.assertFalse(self:Read("ShowIngredients"))
    lu.assertEquals(self.mock.text(self:Read("RPGDescription")), "Special Tonic description")
    lu.assertTrue(self:Read("ShowRpgPlayer"))
end

function TestCraftingCommand:test_effects_starts_player_preview_and_renames_prompt()
    self:RunCrafting()
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")

    CraftingMenu.Press(self.mock, "effects")

    lu.assertEquals(self.mock.previews[#self.mock.previews].kind, 1)
    lu.assertEquals(CraftingMenu.GetPromptLabel(self.mock, "effects"), "Ingredients")
end

function TestCraftingCommand:test_effects_page_shows_horse_cores_for_horse_recipe()
    self:RunCrafting()
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")
    CraftingMenu.Press(self.mock, "effects")

    CraftingMenu.Focus(self.mock, "Special Horse Stimulant")

    lu.assertTrue(self:Read("ShowRpgHorse"))
    lu.assertEquals(self.mock.previews[#self.mock.previews].kind, 2)
end

function TestCraftingCommand:test_effects_again_shows_ingredients_and_stops_preview()
    self:RunCrafting()
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")
    CraftingMenu.Press(self.mock, "effects")

    CraftingMenu.Press(self.mock, "effects")

    lu.assertTrue(self:Read("ShowIngredients"))
    lu.assertTrue(self.mock.previews[#self.mock.previews].stop)
end

function TestCraftingCommand:test_filter_hides_recipes_that_cannot_be_crafted()
    self:RunCrafting()
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")

    CraftingMenu.Press(self.mock, "filter")

    lu.assertEquals(CraftingMenu.GetRowLabels(self.mock), "Special Tonic,Special Horse Stimulant")
    lu.assertEquals(CraftingMenu.GetPromptLabel(self.mock, "filter"), "Show All")
end

function TestCraftingCommand:test_filter_again_shows_every_recipe()
    self:RunCrafting()
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")
    CraftingMenu.Press(self.mock, "filter")

    CraftingMenu.Press(self.mock, "filter")

    lu.assertEquals(CraftingMenu.GetRowLabels(self.mock), "Special Tonic,Special Horse Stimulant,Special Snake Oil")
end

function TestCraftingCommand:test_fail_shows_reason_in_tip()
    self:RunCrafting()
    self:RunCrafting("fail")
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")

    CraftingMenu.Press(self.mock, "craft")
    CraftingMenu.FinishCraft(self.mock)

    lu.assertStrContains(self:Read("tipText"), "The fire went out.")
end

function TestCraftingCommand:test_fail_takes_no_ingredient()
    self:RunCrafting()
    self:RunCrafting("fail")
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")

    CraftingMenu.Press(self.mock, "craft")
    CraftingMenu.FinishCraft(self.mock)

    lu.assertEquals(self:Read("ingredient0.count"), 1)
end

function TestCraftingCommand:test_row_accept_crafts_recipe()
    self:RunCrafting()
    CraftingMenu.GoToTab(self.mock, 2)
    CraftingMenu.Focus(self.mock, "Special Tonic")
    local _, row = CraftingMenu.FindRow(self.mock, "Special Tonic")

    CraftingMenu.Send(self.mock, "ITEM_SELECTED", {
        datastore = row.handle,
        hash = "CRAFTING_MENU_ITEM_EVENT",
    })
    CraftingMenu.FinishCraft(self.mock)
    CraftingMenu.Focus(self.mock, "Special Tonic")

    lu.assertEquals(self:Read("ingredient0.count"), 0)
    lu.assertEquals(CraftingMenu.ReadRow(self.mock, "Special Tonic", "enabled"), 0)
end

function TestCraftingCommand:test_nofire_while_open_keeps_menu_open()
    self:RunCrafting()
    local from = #self.mock.log

    self:RunCrafting("nofire")

    lu.assertTrue(isOpen(self.mock))
    lu.assertNotStrContains(Fixture.GetLogSince(self.mock, from), "didn't open")
end

function TestCraftingCommand:test_nofire_while_open_disables_fire_arrows()
    self:RunCrafting()

    self:RunCrafting("nofire")

    local disabled = callExample(self.mock, function(api)
        return api.GetRecipe("fire_arrow"):GetDisabled()
    end)
    lu.assertNotNil(disabled)
end

function TestCraftingCommand:test_leave_closes_menu_and_app()
    self:RunCrafting()

    CraftingMenu.Press(self.mock, "leave")
    self.mock.ticks(2)
    self.mock.GetApp("CRAFTING").running = false
    self.mock.ticks(2)

    lu.assertFalse(isOpen(self.mock))
    lu.assertFalse(self.mock.GetApp("CRAFTING").running)
end

function TestCraftingCommand:test_leave_is_heard_as_back_and_removes_datastore()
    self:RunCrafting()

    CraftingMenu.Press(self.mock, "leave")
    self.mock.ticks(2)
    self.mock.GetApp("CRAFTING").running = false
    self.mock.ticks(2)

    lu.assertEquals(self.heard.close[#self.heard.close].reason, "back")
    lu.assertNil(self:Read("tipText"))
end

function TestCraftingCommand:test_nofire_shows_fire_tip_and_disables_craft()
    self:RunCrafting("nofire")
    CraftingMenu.GoToTab(self.mock, 3)

    CraftingMenu.Focus(self.mock, "Fire Arrow")

    lu.assertEquals(self:Read("tipText"), "~e~Requires a camp fire to craft")
    lu.assertFalse(self:Prompt("craft").enabled)
end

function TestCraftingCommand:test_row_shows_amount_when_recipe_makes_several()
    self:RunCrafting("nofire")
    CraftingMenu.GoToTab(self.mock, 3)

    CraftingMenu.Focus(self.mock, "Arrow")

    lu.assertTrue(CraftingMenu.ReadRow(self.mock, "Arrow", "visible"))
    lu.assertEquals(CraftingMenu.ReadRow(self.mock, "Arrow", "count"), "5")
end

os.exit(lu.LuaUnit.run())
