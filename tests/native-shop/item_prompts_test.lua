-- Integration tests for native-shop's prompts, run against the mock: menu and
-- row prompt labels, held and greyed prompts, disabled rows, Modify, Select
-- and Adjust following what the focused row does, and the footer divider

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestMenuPrompts = {}

function TestMenuPrompts:setUp()
    self.mock = Shop.Start()
    self.log = {}
    self.menu = Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "pr",
            title = "Prompts",
            scene = "menu",
            prompts = {
                option = { label = "Sell", hold = true },
                modify = "Rotate",
                back = "Leave",
            },
            onModify = function(event)
                self.log.modify = event.direction
            end,
            items = {
                {
                    id = "off",
                    label = "Off",
                    enabled = false,
                    onSelect = function()
                        self.log.offSelect = true
                    end,
                },
                {
                    id = "own",
                    label = "Own",
                    prompts = {
                        select = "Buy",
                        option = false,
                        info = { label = "Info", enabled = false },
                    },
                },
            },
        })
        menu:Open({ focus = "off" })
        return menu
    end)
    Shop.Settle(self.mock)
end

function TestMenuPrompts:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Moves the focus to the row with its own prompts.
function TestMenuPrompts:FocusOwn()
    self.mock.player.down()
    Shop.Settle(self.mock)
end

function TestMenuPrompts:test_menu_back_label_shows()
    lu.assertEquals(self.mock.player.prompt("back").label, "Leave")
end

function TestMenuPrompts:test_Select_greys_on_a_disabled_row()
    lu.assertFalse(self.mock.player.prompt("select").enabled)
end

function TestMenuPrompts:test_held_option_shows_as_held()
    lu.assertTrue(self.mock.player.prompt("option").held)
end

function TestMenuPrompts:test_plain_option_hides_while_held()
    lu.assertFalse(self.mock.get("GenericShop.Prompts.OptionVisible"))
end

function TestMenuPrompts:test_disabled_row_greys()
    lu.assertFalse(self.mock.player.row(0).itemEnabled)
end

function TestMenuPrompts:test_disabled_row_does_not_run_onSelect()
    self.mock.player.press("select")
    Shop.Settle(self.mock)

    lu.assertNil(self.log.offSelect)
end

function TestMenuPrompts:test_Modify_gives_its_direction()
    self.mock.player.press("modify", -1)
    Shop.Settle(self.mock)

    lu.assertEquals(self.log.modify, -1)
end

function TestMenuPrompts:test_row_prompt_overrides_the_label()
    self:FocusOwn()

    lu.assertEquals(self.mock.player.prompt("select").label, "Buy")
end

function TestMenuPrompts:test_row_prompt_false_hides_it()
    self:FocusOwn()

    lu.assertNil(self.mock.player.prompt("option"))
end

function TestMenuPrompts:test_row_prompt_can_be_greyed()
    self:FocusOwn()

    lu.assertFalse(self.mock.player.prompt("info").enabled)
end

function TestMenuPrompts:test_menu_Modify_stays_beside_row_prompts()
    self:FocusOwn()

    lu.assertEquals(self.mock.player.prompt("modify").label, "Rotate")
end

function TestMenuPrompts:test_Update_merges_row_prompts_live()
    self:FocusOwn()

    Shop.Call(self.mock, function()
        self.menu:GetItem("own"):Update({ prompts = { select = "Buy now" } })
    end)
    Shop.Settle(self.mock, 2)

    lu.assertEquals(self.mock.player.prompt("select").label, "Buy now")
    lu.assertNil(self.mock.player.prompt("option"))
end

TestModifyOnTabScene = {}

function TestModifyOnTabScene:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "prt",
            title = "Tabbed",
            scene = "description",
            prompts = { modify = "Rotate" },
            tabs = { { id = "a", label = "A" }, { id = "b", label = "B" } },
            items = { { label = "x" } },
        }):Open()
    end)
    Shop.Settle(self.mock)
end

function TestModifyOnTabScene:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestModifyOnTabScene:test_Modify_hides_on_a_scene_with_tabs()
    lu.assertNil(self.mock.player.prompt("modify"))
end

TestPromptStates = {}

-- The rows of the menu after its plain first row, by 0-based index
local LINKED <const>, HANDLER <const>, ADJUST <const>, GREYED <const> = 1, 2, 3, 4

function TestPromptStates:setUp()
    self.mock = Shop.Start()
    self.log = {}
    self.menu = Shop.Call(self.mock, function(api)
        api.CreateMenu({ id = "linked_target", title = "Target", items = { { label = "Row" } } })
        local menu = api.CreateMenu({
            id = "fix",
            title = "Fixes",
            scene = "description",
            items = {
                { id = "plain", label = "Plain" },
                { id = "linked", label = "Linked", opens = "linked_target" },
                {
                    id = "tog",
                    label = "Toggles",
                    onSelect = function()
                        self.log.togSelect = true
                    end,
                },
                {
                    id = "adj",
                    label = "Adjust",
                    onAdjust = function(event)
                        self.log.adjust = event.direction
                    end,
                },
                {
                    id = "greyed",
                    label = "Greyed",
                    options = { "a", "b" },
                    prompts = { adjust = { enabled = false } },
                },
            },
        })
        api.AddEventHandler("prompt", function(event)
            if event.prompt == "adjust" then
                self.log.adjustPrompt = event.direction
            end
        end)
        menu:Open()
        return menu
    end)
    Shop.Settle(self.mock)
end

function TestPromptStates:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Moves the focus to a row.
---@param index integer 0-based.
function TestPromptStates:Focus(index)
    self.mock.player.focus(index)
    Shop.Settle(self.mock)
end

--- Sets whether the handler row is enabled, as the consumer.
---@param enabled boolean
function TestPromptStates:SetHandlerEnabled(enabled)
    Shop.Call(self.mock, function()
        self.menu:GetItem("tog"):SetEnabled(enabled)
    end)
    Shop.Settle(self.mock, 2)
end

--- Steps the focused row as the player.
---@param delta integer
function TestPromptStates:Adjust(delta)
    self.mock.player.adjust(delta)
    Shop.Settle(self.mock)
end

function TestPromptStates:test_no_Select_on_a_row_that_does_nothing()
    lu.assertNil(self.mock.player.prompt("select"))
end

function TestPromptStates:test_no_divider_with_an_empty_footer()
    lu.assertFalse(self.mock.get("GenericShop.Scene.SplitterVisible"))
end

function TestPromptStates:test_divider_shows_with_a_tooltip()
    Shop.Call(self.mock, function()
        self.menu:GetItem("plain"):SetTooltip("Tip")
    end)
    Shop.Settle(self.mock, 2)

    lu.assertTrue(self.mock.get("GenericShop.Scene.SplitterVisible"))
end

function TestPromptStates:test_Select_on_a_row_that_opens_a_menu()
    self:Focus(LINKED)

    lu.assertEquals(self.mock.player.prompt("select").label, "Select")
end

function TestPromptStates:test_Select_on_a_row_with_a_handler()
    self:Focus(HANDLER)

    lu.assertTrue(self.mock.player.prompt("select").enabled)
end

function TestPromptStates:test_Select_greys_when_the_focused_row_is_disabled()
    self:Focus(HANDLER)

    self:SetHandlerEnabled(false)

    lu.assertFalse(self.mock.player.prompt("select").enabled)
end

function TestPromptStates:test_Select_comes_back_when_the_row_is_enabled_again()
    self:Focus(HANDLER)
    self:SetHandlerEnabled(false)

    self:SetHandlerEnabled(true)

    lu.assertTrue(self.mock.player.prompt("select").enabled)
end

function TestPromptStates:test_Adjust_shows_with_onAdjust()
    self:Focus(ADJUST)

    lu.assertEquals(self.mock.player.prompt("adjust").label, "Adjust")
end

function TestPromptStates:test_onAdjust_gets_left()
    self:Focus(ADJUST)

    self:Adjust(-1)

    lu.assertEquals(self.log.adjust, -1)
end

function TestPromptStates:test_onAdjust_gets_right()
    self:Focus(ADJUST)
    self:Adjust(-1)

    self:Adjust(1)

    lu.assertEquals(self.log.adjust, 1)
end

function TestPromptStates:test_adjust_runs_the_prompt_event()
    self:Focus(ADJUST)

    self:Adjust(-1)

    lu.assertEquals(self.log.adjustPrompt, -1)
end

function TestPromptStates:test_Adjust_can_be_greyed()
    self:Focus(GREYED)

    lu.assertFalse(self.mock.player.prompt("adjust").enabled)
end

function TestPromptStates:test_greyed_Adjust_changes_nothing()
    self:Focus(GREYED)

    self:Adjust(1)

    local value = Shop.Call(self.mock, function()
        return self.menu:GetItem("greyed"):GetValue()
    end)
    lu.assertNil(value)
end

os.exit(lu.LuaUnit.run())
