-- Integration tests for native-shop's key prompts: script prompts on the fixed
-- controls the seven leave free, their checks, relabeling and hiding by an item,
-- holds and presses

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The key prompts and their controls
local KEYS <const> = {
    secondaryLeft = "INPUT_GAME_MENU_TAB_LEFT_SECONDARY",
    secondaryRight = "INPUT_GAME_MENU_TAB_RIGHT_SECONDARY",
    stick = "INPUT_GAME_MENU_LS",
}

-- The rows of the "keys" menu, 0-based
local RELABEL <const> = 1
local NONE <const> = 2
local GRAY <const> = 3

--- Makes and opens the "keys" menu with every key prompt in order, whose presses
--- are logged by onPrompt and the prompt event.
---@param Mock table The mock.
---@return table calls { pressed = string[], lastPrompt = string? }
local function openKeysMenu(Mock)
    local calls = { pressed = {} }
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "keys",
            title = "Keys",
            prompts = {
                secondaryLeft = { label = "Zoom Out", order = 1 },
                secondaryRight = { label = "Zoom In", order = 2 },
                stick = { label = "Offers", hold = true, order = 3 },
            },
            onPrompt = function(event)
                calls.pressed[#calls.pressed + 1] = event.prompt .. ":" .. tostring(event.item and event.item.id)
            end,
            items = {
                { id = "plain", label = "Plain" },
                { id = "relabel", label = "Relabel", prompts = { stick = "Rewards" } },
                { id = "none", label = "None", prompts = { secondaryLeft = false } },
                {
                    id = "gray",
                    label = "Gray",
                    prompts = { secondaryRight = { label = "Zoom In", enabled = false } },
                },
            },
        })
        api.AddEventHandler("prompt", function(event)
            calls.lastPrompt = event.prompt
        end)
        api.GetMenu("keys"):Open()
    end)
    Mock.ticks(6)
    return calls
end

--- Gets the script prompts on screen, in the order they were made.
---@param Mock table The mock.
---@return table[] prompts
local function getShown(Mock)
    local list = {}
    for _, prompt in ipairs(Mock.prompts) do
        if not prompt.deleted and prompt.mode then
            list[#list + 1] = prompt
        end
    end

    return list
end

--- Gets the shown prompt on a control.
---@param Mock table The mock.
---@param control string The control's name.
---@return table? prompt
local function findOn(Mock, control)
    local hash = Mock.u32(Mock.joaat(control))
    for _, prompt in ipairs(getShown(Mock)) do
        if prompt.control == hash then return prompt end
    end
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

--- Creates a menu with these prompts and counts the warnings that its prompts
--- are invalid.
---@param Mock table The mock.
---@param prompts table The menu's prompts.
---@return integer count
local function countInvalid(Mock, prompts)
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "checked",
            title = "Checked",
            prompts = prompts,
            items = { { label = "Row" } },
        })
    end)
    Mock.ticks(2)
    return Fixture.TakeLogLines(Mock, "Key 'prompts' has an invalid value")
end

TestKeyPrompts = {}

function TestKeyPrompts:setUp()
    self.mock = Shop.Start()
    self.calls = openKeysMenu(self.mock)
end

function TestKeyPrompts:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestKeyPrompts:test_menu_shows_every_key_prompt()
    lu.assertEquals(#getShown(self.mock), 3)
end

function TestKeyPrompts:test_each_key_prompt_is_on_its_fixed_control()
    for name, control in pairs(KEYS) do
        lu.assertNotNil(findOn(self.mock, control), name)
    end
end

function TestKeyPrompts:test_key_prompts_show_in_order()
    local labels = {}
    for _, prompt in ipairs(getShown(self.mock)) do
        labels[#labels + 1] = self.mock.varText[prompt.text]
    end

    lu.assertEquals(labels, { "Zoom Out", "Zoom In", "Offers" })
end

function TestKeyPrompts:test_key_prompt_with_hold_is_hold_prompt()
    lu.assertEquals(findOn(self.mock, KEYS.stick).mode, "hold")
end

function TestKeyPrompts:test_key_prompt_without_hold_is_pressed()
    lu.assertEquals(findOn(self.mock, KEYS.secondaryLeft).mode, "press")
end

function TestKeyPrompts:test_press_runs_onPrompt_with_its_name()
    complete(self.mock, findOn(self.mock, KEYS.secondaryRight))

    lu.assertEquals(self.calls.pressed, { "secondaryRight:plain" })
end

function TestKeyPrompts:test_press_sends_prompt_event()
    complete(self.mock, findOn(self.mock, KEYS.secondaryLeft))

    lu.assertEquals(self.calls.lastPrompt, "secondaryLeft")
end

function TestKeyPrompts:test_press_plays_select_sound()
    self.mock.sounds = {}
    complete(self.mock, findOn(self.mock, KEYS.secondaryRight))

    lu.assertEquals(self.mock.sounds, { "SELECT@HUD_SHOP_SOUNDSET" })
end

function TestKeyPrompts:test_completed_hold_plays_select_sound()
    self.mock.sounds = {}
    complete(self.mock, findOn(self.mock, KEYS.stick))

    lu.assertEquals(self.mock.sounds, { "SELECT@HUD_SHOP_SOUNDSET" })
end

function TestKeyPrompts:test_grayed_key_prompt_plays_no_sound()
    self.mock.player.focus(GRAY)
    self.mock.ticks(6)
    self.mock.sounds = {}
    complete(self.mock, findOn(self.mock, KEYS.secondaryRight))

    lu.assertEquals(self.mock.sounds, {})
    lu.assertEquals(self.calls.pressed, {})
end

function TestKeyPrompts:test_item_relabels_key_prompt_on_its_control()
    self.mock.player.focus(RELABEL)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.varText[findOn(self.mock, KEYS.stick).text], "Rewards")
end

function TestKeyPrompts:test_item_hides_key_prompt()
    self.mock.player.focus(NONE)
    self.mock.ticks(6)

    lu.assertNil(findOn(self.mock, KEYS.secondaryLeft))
end

function TestKeyPrompts:test_key_prompt_takes_a_label()
    lu.assertEquals(countInvalid(self.mock, { secondaryLeft = "Zoom Out" }), 0)
end

function TestKeyPrompts:test_key_prompt_takes_its_table()
    lu.assertEquals(
        countInvalid(self.mock, {
            stick = { label = "Offers", hold = true, order = 2, enabled = false },
        }),
        0
    )
end

function TestKeyPrompts:test_key_prompt_takes_no_control()
    lu.assertEquals(
        countInvalid(self.mock, {
            secondaryLeft = { label = "Zoom Out", control = "INPUT_JUMP" },
        }),
        1
    )
end

function TestKeyPrompts:test_removed_key_names_are_extra_prompts()
    lu.assertEquals(
        countInvalid(self.mock, {
            currency = { label = "Use Gold", control = "INPUT_SHOP_CHANGE_CURRENCY" },
            inspect = { label = "View", control = "INPUT_INSPECT_ZOOM" },
        }),
        0
    )
end

function TestKeyPrompts:test_extra_prompt_still_takes_a_control()
    lu.assertEquals(
        countInvalid(self.mock, {
            whistle = { label = "Whistle", control = "INPUT_WHISTLE" },
        }),
        0
    )
end

os.exit(lu.LuaUnit.run())
