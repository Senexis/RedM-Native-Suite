-- Integration tests for example-fishing's /fish command, run against the mock
-- with native-fishing: the catch's card, its title and text, the Keep and Throw
-- Back prompts, the pause menu, keeping and releasing, random and unknown fish

local lu = require("luaunit")
local Fixture = require("support.fixture")

-- The fishing state machine the card's flow block runs
local MACHINE <const> = -1295789154

TestFishCommand = {}

function TestFishCommand:setUp()
    self.mock = Fixture.NewMock()

    -- Whether the pause menu is open
    self.paused = false
    self.mock.globals.IsPauseMenuActive = function()
        return self.paused
    end

    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-fishing")
    Fixture.StartResource(self.mock, "resources/[examples]/example-fishing")
    self.mock.ticks(2)
end

function TestFishCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /fish with arguments, then three frames.
---@param ... string Its arguments.
function TestFishCommand:RunFish(...)
    Fixture.RunCommand(self.mock, "fish", { ... }, 3)
end

--- Runs the frames of a time.
---@param durationMs integer
function TestFishCommand:RunFor(durationMs)
    self.mock.ticks(math.ceil(durationMs / 16))
end

--- Reads the card's title.
---@return string
function TestFishCommand:ReadTitle()
    return self.mock.get("InfoBox.itemLabel") or ""
end

--- Checks whether the card's flow block is entered at the info card with its
--- state machine.
---@return boolean
function TestFishCommand:IsUp()
    local Mock = self.mock
    local flow = Mock.flows[Mock.u32(Mock.joaat("SHOP_BROWSING_MAIN_FLOW"))]
    if not flow or not flow.requested or Mock.machines[Mock.u32(MACHINE)] == nil then
        return false
    end
    return flow.entered ~= nil and Mock.u32(flow.entered) == Mock.u32(Mock.joaat("INFO_CARD_ENTRY_POINT"))
end

--- Finds the prompt with a text.
---@param text string
---@return table? prompt
function TestFishCommand:FindPrompt(text)
    for _, prompt in pairs(self.mock.prompts) do
        if self.mock.varText[prompt.text] == text and not prompt.deleted then return prompt end
    end
    return nil
end

function TestFishCommand:test_shows_card_for_named_fish()
    self:RunFish("perch")

    lu.assertTrue(self:IsUp())
end

function TestFishCommand:test_titles_card_with_weight_and_fish()
    self:RunFish("perch")

    lu.assertStrMatches(self:ReadTitle(), "%d+%.%d lb Perch")
end

function TestFishCommand:test_weighs_fish_within_its_range()
    self:RunFish("perch")

    local pounds = tonumber(self:ReadTitle():match("^(%d+%.%d)"))
    lu.assertTrue(pounds >= 0.2 and pounds <= 1.4)
end

function TestFishCommand:test_shows_fish_description_as_text()
    self:RunFish("perch")

    lu.assertEquals(self.mock.text(self.mock.get("InfoBox.itemDescription")), "A small striped fish with sweet meat, common in lakes. Worms do well.")
end

function TestFishCommand:test_says_poisoned_in_title_when_catch_is_poisoned()
    self:RunFish("muskie", "poisoned")

    lu.assertStrMatches(self:ReadTitle(), "%d+%.%d lb poisoned Muskie")
end

function TestFishCommand:test_hides_card_while_pause_menu_is_open()
    self:RunFish("muskie", "poisoned")

    self.paused = true
    self:RunFor(300)

    lu.assertFalse(self:IsUp())
end

function TestFishCommand:test_shows_same_catch_when_pause_menu_closes()
    self:RunFish("muskie", "poisoned")
    self.paused = true
    self:RunFor(300)

    self.paused = false
    self:RunFor(300)

    lu.assertTrue(self:IsUp())
    lu.assertStrContains(self:ReadTitle(), "Muskie")
end

function TestFishCommand:test_keep_takes_card_down()
    self:RunFish("perch")

    self:RunFish("keep")

    lu.assertFalse(self:IsUp())
end

function TestFishCommand:test_release_takes_card_down()
    self:RunFish("perch")

    self:RunFish("release")

    lu.assertFalse(self:IsUp())
end

function TestFishCommand:test_shows_keep_and_throw_back_prompts_with_catch()
    self:RunFish("perch")

    lu.assertTrue(self:FindPrompt("Keep").visible)
    lu.assertTrue(self:FindPrompt("Throw Back").visible)
    lu.assertTrue(self:FindPrompt("Keep").enabled)
end

function TestFishCommand:test_hides_prompts_without_catch()
    self.mock.ticks(2)

    lu.assertFalse(self:FindPrompt("Keep").visible)
    lu.assertFalse(self:FindPrompt("Throw Back").visible)
end

-- E and F are also mount and melee: a hidden prompt that is enabled takes them
function TestFishCommand:test_disables_prompts_without_catch()
    self.mock.ticks(2)

    lu.assertFalse(self:FindPrompt("Keep").enabled)
    lu.assertFalse(self:FindPrompt("Throw Back").enabled)
end

function TestFishCommand:test_disables_prompts_after_keep()
    self:RunFish("perch")
    self:FindPrompt("Keep").completed = true
    self.mock.ticks(3)

    lu.assertFalse(self:FindPrompt("Keep").enabled)
    lu.assertFalse(self:FindPrompt("Throw Back").enabled)
end

function TestFishCommand:test_hides_prompts_while_pause_menu_is_open()
    self:RunFish("perch")

    self.paused = true
    self:RunFor(100)

    lu.assertFalse(self:FindPrompt("Keep").visible)
end

function TestFishCommand:test_keep_prompt_takes_card_and_prompts_down()
    self:RunFish("perch")

    self:FindPrompt("Keep").completed = true
    self.mock.ticks(2)

    lu.assertFalse(self:IsUp())
    lu.assertFalse(self:FindPrompt("Keep").visible)
end

function TestFishCommand:test_throw_back_prompt_takes_card_down()
    self:RunFish("perch")

    self:FindPrompt("Throw Back").completed = true
    self.mock.ticks(2)

    lu.assertFalse(self:IsUp())
end

function TestFishCommand:test_prompts_use_configured_controls()
    local Mock = self.mock

    local keep = self:FindPrompt("Keep")
    local release = self:FindPrompt("Throw Back")

    lu.assertEquals(keep.control, Mock.u32(Mock.joaat("INPUT_CONTEXT_Y")))
    lu.assertEquals(release.control, Mock.u32(Mock.joaat("INPUT_CONTEXT_B")))
end

function TestFishCommand:test_catches_titled_random_fish_when_given_no_name()
    self:RunFish()

    lu.assertTrue(self:IsUp())
    lu.assertStrMatches(self:ReadTitle(), "%d+%.%d lb %a.*")
end

function TestFishCommand:test_catches_nothing_when_fish_is_unknown()
    self:RunFish("shark")

    lu.assertFalse(self:IsUp())
end

os.exit(lu.LuaUnit.run())
