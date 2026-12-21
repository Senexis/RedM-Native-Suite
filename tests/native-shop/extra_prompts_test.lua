-- Integration tests for native-shop's extra prompts: a menu's own prompts
-- beside the seven, items relabeling, hiding, graying and adding them, holds,
-- and changes while the menu shows

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The rows of the "extra" menu, 0-based
local RELABEL <const> = 1
local NONE <const> = 2
local GRAY <const> = 3
local OWN <const> = 4
local NO_CONTROL <const> = 5

--- Makes and opens the "extra" menu with two extra prompts, whose presses
--- are logged by onPrompt and the prompt event.
---@param Mock table The mock.
---@return table calls { extra = string[], lastPrompt = string? }
local function openExtraMenu(Mock)
    local calls = { extra = {} }
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "extra",
            title = "Extra",
            prompts = {
                gold = { label = "Use Gold", control = "INPUT_SHOP_CHANGE_CURRENCY" },
                offers = { label = "Offers", control = "INPUT_GAME_MENU_LS", order = -1 },
            },
            onPrompt = function(event)
                calls.extra[#calls.extra + 1] = event.prompt .. ":" .. tostring(event.item and event.item.id)
            end,
            items = {
                { id = "plain", label = "Plain" },
                { id = "relabel", label = "Relabel", prompts = { gold = "Pay in Gold" } },
                { id = "none", label = "None", prompts = { gold = false } },
                {
                    id = "gray",
                    label = "Gray",
                    prompts = { gold = { label = "Use Gold", enabled = false } },
                },
                {
                    id = "own",
                    label = "Own",
                    prompts = {
                        spin = { label = "Spin", control = "INPUT_INTERACT_OPTION1", hold = true },
                    },
                    onPrompt = function(event)
                        calls.extra[#calls.extra + 1] = "own:" .. event.prompt
                    end,
                },
                { id = "nocontrol", label = "No Control", prompts = { lost = "Lost" } },
            },
        })
        api.AddEventHandler("prompt", function(event)
            calls.lastPrompt = event.prompt
        end)
        api.GetMenu("extra"):Open()
    end)
    Mock.ticks(6)
    return calls
end

--- Gets the extra prompts on screen, in the order they were made.
---@param Mock table The mock.
---@return table[] prompts { control, text, mode, enabled, visible, completed }
local function getExtras(Mock)
    local list = {}
    for _, prompt in ipairs(Mock.prompts) do
        if not prompt.deleted and prompt.mode then
            list[#list + 1] = prompt
        end
    end

    return list
end

--- Gets the text of an extra prompt.
---@param Mock table The mock.
---@param prompt table?
---@return string?
local function getText(Mock, prompt)
    return prompt and Mock.varText[prompt.text]
end

--- Completes a prompt for two frames, then lets it go.
---@param Mock table The mock.
---@param prompt table
local function complete(Mock, prompt)
    prompt.completed = true
    Mock.ticks(2)
    prompt.completed = false
    Mock.ticks(2)
end

--- Focuses a row of the menu and lets it show.
---@param Mock table The mock.
---@param index integer 0-based.
local function focus(Mock, index)
    Mock.player.focus(index)
    Mock.ticks(6)
end

--- Gets the unsigned hash of INPUT_SHOP_CHANGE_CURRENCY.
---@param Mock table The mock.
---@return integer
local function getCurrencyControl(Mock)
    return Mock.u32(Mock.joaat("INPUT_SHOP_CHANGE_CURRENCY"))
end

TestExtraPrompts = {}

function TestExtraPrompts:setUp()
    self.mock = Shop.Start()
    self.calls = openExtraMenu(self.mock)
end

function TestExtraPrompts:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestExtraPrompts:test_menu_shows_its_two_extra_prompts()
    lu.assertEquals(#getExtras(self.mock), 2)
end

function TestExtraPrompts:test_order_puts_prompt_first()
    lu.assertEquals(getText(self.mock, getExtras(self.mock)[1]), "Offers")
end

function TestExtraPrompts:test_extra_prompt_gets_its_control()
    lu.assertEquals(getExtras(self.mock)[2].control, getCurrencyControl(self.mock))
end

function TestExtraPrompts:test_extra_prompt_is_pressed_by_default()
    lu.assertEquals(getExtras(self.mock)[2].mode, "press")
end

function TestExtraPrompts:test_extra_prompt_is_visible()
    lu.assertTrue(getExtras(self.mock)[2].visible)
end

function TestExtraPrompts:test_seven_prompts_are_unchanged()
    lu.assertNil(self.mock.player.prompt("select"))
end

function TestExtraPrompts:test_press_calls_onPrompt_once_with_prompt_name()
    complete(self.mock, getExtras(self.mock)[2])

    lu.assertEquals(self.calls.extra, { "gold:plain" })
end

function TestExtraPrompts:test_press_sends_prompt_event()
    complete(self.mock, getExtras(self.mock)[2])

    lu.assertEquals(self.calls.lastPrompt, "gold")
end

function TestExtraPrompts:test_press_plays_select_sound()
    self.mock.sounds = {}
    complete(self.mock, getExtras(self.mock)[2])

    lu.assertEquals(self.mock.sounds, { "SELECT@HUD_SHOP_SOUNDSET" })
end

function TestExtraPrompts:test_grayed_prompt_plays_no_sound()
    focus(self.mock, GRAY)
    self.mock.sounds = {}

    complete(self.mock, getExtras(self.mock)[2])

    lu.assertEquals(self.mock.sounds, {})
end

function TestExtraPrompts:test_item_relabels_menu_prompt()
    focus(self.mock, RELABEL)

    lu.assertEquals(getText(self.mock, getExtras(self.mock)[2]), "Pay in Gold")
end

function TestExtraPrompts:test_relabeled_prompt_keeps_its_control()
    focus(self.mock, RELABEL)

    lu.assertEquals(getExtras(self.mock)[2].control, getCurrencyControl(self.mock))
end

function TestExtraPrompts:test_item_hides_menu_prompt()
    focus(self.mock, NONE)

    lu.assertEquals(#getExtras(self.mock), 1)
end

function TestExtraPrompts:test_item_grays_menu_prompt()
    focus(self.mock, GRAY)

    lu.assertFalse(getExtras(self.mock)[2].enabled)
end

function TestExtraPrompts:test_grayed_prompt_does_nothing_when_completed()
    focus(self.mock, GRAY)

    complete(self.mock, getExtras(self.mock)[2])

    lu.assertEquals(#self.calls.extra, 0)
end

function TestExtraPrompts:test_item_adds_its_own_prompt()
    focus(self.mock, OWN)

    local shown = getExtras(self.mock)
    lu.assertEquals(#shown, 3)
    lu.assertEquals(getText(self.mock, shown[3]), "Spin")
end

function TestExtraPrompts:test_item_prompt_with_hold_is_hold_prompt()
    focus(self.mock, OWN)

    lu.assertEquals(getExtras(self.mock)[3].mode, "hold")
end

function TestExtraPrompts:test_completed_item_prompt_runs_item_onPrompt()
    focus(self.mock, OWN)

    complete(self.mock, getExtras(self.mock)[3])

    lu.assertEquals(self.calls.extra, { "own:spin" })
end

function TestExtraPrompts:test_completed_hold_deletes_its_prompt()
    focus(self.mock, OWN)
    local spin = getExtras(self.mock)[3]

    spin.completed = true
    self.mock.ticks(2)

    lu.assertTrue(spin.deleted)
end

function TestExtraPrompts:test_completed_hold_makes_its_prompt_again()
    focus(self.mock, OWN)
    local spin = getExtras(self.mock)[3]

    spin.completed = true
    self.mock.ticks(8)

    lu.assertEquals(#getExtras(self.mock), 3)
end

function TestExtraPrompts:test_prompt_without_control_is_left_out()
    focus(self.mock, NO_CONTROL)

    lu.assertEquals(#getExtras(self.mock), 2)
end

function TestExtraPrompts:test_SetPrompts_removes_prompts_while_shown()
    Shop.Call(self.mock, function(api)
        api.GetMenu("extra"):SetPrompts({ gold = false, offers = false })
    end)
    self.mock.ticks(6)

    lu.assertEquals(#getExtras(self.mock), 0)
end

function TestExtraPrompts:test_Update_adds_prompt_while_shown()
    Shop.Call(self.mock, function(api)
        api.GetMenu("extra"):SetPrompts({ gold = false, offers = false })
    end)
    self.mock.ticks(6)

    Shop.Call(self.mock, function(api)
        api.GetMenu("extra"):Update({
            prompts = { gold = { label = "Use Gold", control = "INPUT_SHOP_CHANGE_CURRENCY" } },
        })
    end)
    self.mock.ticks(6)

    lu.assertEquals(#getExtras(self.mock), 1)
end

function TestExtraPrompts:test_closing_removes_extra_prompts()
    local gold = getExtras(self.mock)[2]

    Shop.Close(self.mock)

    lu.assertTrue(gold.deleted)
end

os.exit(lu.LuaUnit.run())
