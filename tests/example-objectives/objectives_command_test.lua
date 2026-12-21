-- Integration tests for example-objectives' /objectivesdemo command, run against
-- the mock with native-objectives: the plain line, the delivery and dynamite jobs'
-- steps, the timed line, the pause menu's cached objective and turning it off

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Objectives = require("support.objectives")

-- The time each demo step waits before the next one
local STEP_MS <const> = 3000

TestObjectivesCommand = {}

function TestObjectivesCommand:setUp()
    self.mock = Fixture.NewMock()
    self.feed = Objectives.InstallFeed(self.mock)
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-objectives")
    Fixture.StartResource(self.mock, "resources/[examples]/example-objectives")
end

function TestObjectivesCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /objectivesdemo with arguments, then two frames.
---@param ... string Its arguments.
function TestObjectivesCommand:RunDemo(...)
    Fixture.RunCommand(self.mock, "objectivesdemo", { ... }, 2)
end

--- Runs frames past the next demo step.
function TestObjectivesCommand:RunStep()
    Objectives.RunFor(self.mock, STEP_MS, 2)
end

--- Gets the text of the line on screen, or nil.
---@return string?
function TestObjectivesCommand:GetLineText()
    return self.feed.line and self.feed.line.text
end

function TestObjectivesCommand:test_text_shows_line()
    self:RunDemo("text")

    lu.assertEquals(self:GetLineText(), "Ride to ~o~Valentine~s~")
end

function TestObjectivesCommand:test_delivery_starts_on_first_step()
    self:RunDemo("delivery")

    lu.assertEquals(Objectives.GetMarks(self.mock), "c..")
end

function TestObjectivesCommand:test_delivery_moves_on_and_posts_step_text()
    self:RunDemo("delivery")

    self:RunStep()

    lu.assertEquals(Objectives.GetMarks(self.mock), ".c.")
    lu.assertEquals(self:GetLineText(), "Drive the wagon to the ~o~Drop Off~s~")
end

function TestObjectivesCommand:test_dynamite_steps_back_once_with_flash()
    local seen = {}

    self:RunDemo("dynamite")
    seen[1] = Objectives.GetMarks(self.mock)
    for index = 2, 7 do
        self:RunStep()
        seen[index] = Objectives.GetMarks(self.mock)
    end

    lu.assertEquals(table.concat(seen, " "), "c... .c.. .c.. ..c. .f.. ..c. ...c")
end

function TestObjectivesCommand:test_dynamite_hides_line_at_end()
    self:RunDemo("dynamite")

    for _ = 1, 7 do
        self:RunStep()
    end

    lu.assertNil(self.feed.line)
end

function TestObjectivesCommand:test_timed_shows_line()
    self:RunDemo("timed")

    lu.assertEquals(self:GetLineText(), "Reach the ~o~Camp~s~ before time runs out")
end

function TestObjectivesCommand:test_timed_says_time_ran_out_when_line_ends()
    local config = self.mock.resources["native-objectives"].env.NativeObjectives.Config
    self:RunDemo("timed")

    Objectives.RunFor(self.mock, 10000 + config.expireGraceMs + config.checkIntervalMs, 4)

    lu.assertEquals(self:GetLineText(), "Time ran out")
end

function TestObjectivesCommand:test_pausemenu_sets_cached_objective()
    self:RunDemo("pausemenu")

    lu.assertEquals(self.feed.cache.text, "Open the ~o~Pause Menu~s~ and look at the Log")
end

function TestObjectivesCommand:test_pausemenu_follows_new_text()
    self:RunDemo("pausemenu")

    self:RunStep()

    lu.assertEquals(self.feed.cache.text, "Now ride to ~o~Valentine~s~")
end

function TestObjectivesCommand:test_pausemenu_clears_cache_when_key_is_turned_off()
    self:RunDemo("pausemenu")

    self:RunStep()
    self:RunStep()

    lu.assertNil(self.feed.cache.text)
    lu.assertNotNil(self.feed.line)
end

function TestObjectivesCommand:test_off_hides_objective()
    self:RunDemo("text")

    self:RunDemo("off")

    lu.assertNil(self.feed.line)
end

os.exit(lu.LuaUnit.run())
