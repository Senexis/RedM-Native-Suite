-- Integration tests for native-objectives' objective line, run against the
-- mock with two consumer resources: the line it posts, the breadcrumbs' fields,
-- steps and the failed flash, timed lines, sound and fade, and ownership

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Objectives = require("support.objectives")

local CORE <const> = "resources/native-objectives"
local API <const> = "resources/native-objectives/client/api.lua"

--- Starts native-lib, native-objectives in debug mode and the consumers
--- "first" and "second", with a fake objective channel.
---@return table Mock
---@return table feed
local function startObjectives()
    local Mock = Fixture.NewMock()
    Mock.convars.native_objectives_debug = "1"
    local feed = Objectives.InstallFeed(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { "resources/native-lib/client/init.lua", API })
    Mock.start("second", { API })
    return Mock, feed
end

--- Calls body as a consumer, with its NativeObjectives.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeObjectives.
---@return any ... What body returns.
local function callObjectives(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeObjectives", body)
end

--- Gets the core's config, as config.lua sets it.
---@param Mock table The mock.
---@return table Config
local function getConfig(Mock)
    return Mock.resources["native-objectives"].env.NativeObjectives.Config
end

--- Creates a test class with a fresh mock and an objective "first" shows.
---@param definition table? The objective's keys; none shown when nil.
---@return table class
local function newClass(definition)
    local class = {}

    function class:setUp()
        self.mock, self.feed = startObjectives()
        if definition then
            self.objective = self:Show(definition)
            self.mock.ticks(2)
        end
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Shows an objective as "first".
    ---@param keys table The objective's keys.
    ---@return table objective
    function class:Show(keys)
        return callObjectives(self.mock, "first", function(api)
            return api.Show(keys)
        end)
    end

    --- Calls body as "first", with its objective and NativeObjectives.
    ---@param body function Gets the objective and NativeObjectives.
    ---@return any ... What body returns.
    function class:CallOnObjective(body)
        return callObjectives(self.mock, "first", function(api)
            return body(self.objective, api)
        end)
    end

    --- Gets the text of the line on screen, or nil.
    ---@return string?
    function class:GetLineText()
        return self.feed.line and self.feed.line.text
    end

    --- Gets the breadcrumbs' marks.
    ---@return string
    function class:GetMarks()
        return Objectives.GetMarks(self.mock)
    end

    --- Checks whether the objective shows, as "first".
    ---@return boolean
    function class:IsShown()
        return self:CallOnObjective(function(objective)
            return objective:IsShown()
        end)
    end

    return class
end

TestObjectiveLine = newClass({ text = "Ride to ~o~Valentine~s~" })

function TestObjectiveLine:test_Show_returns_objective()
    lu.assertNotNil(self.objective)
end

function TestObjectiveLine:test_Show_posts_text()
    lu.assertEquals(self:GetLineText(), "Ride to ~o~Valentine~s~")
end

function TestObjectiveLine:test_Show_posts_line_until_cleared_when_untimed()
    lu.assertEquals(self.feed.line.durationMs, -1)
end

function TestObjectiveLine:test_Show_posts_struct_with_thirteen_slots()
    lu.assertEquals(self.feed.dataBytes, 13 * 8)
end

function TestObjectiveLine:test_Show_posts_sound_and_normal_fade_by_default()
    lu.assertEquals(self.feed.line.flags, 0)
end

function TestObjectiveLine:test_Show_adds_no_breadcrumbs_when_no_steps()
    lu.assertEquals(#Objectives.GetItems(self.mock), 0)
    lu.assertFalse(self.mock.get("ObjectiveSequence.Enabled"))
end

function TestObjectiveLine:test_IsShown_returns_true_on_api_and_objective()
    local shown = self:CallOnObjective(function(objective, api)
        return api.IsShown() and objective:IsShown()
    end)

    lu.assertTrue(shown)
end

function TestObjectiveLine:test_Show_prints_no_warning_when_line_is_plain()
    Fixture.AssertNoWarnings(self.mock)
end

function TestObjectiveLine:test_SetText_posts_nothing_when_text_is_same()
    local posts = #self.feed.posts

    self:CallOnObjective(function(objective)
        objective:SetText("Ride to ~o~Valentine~s~")
    end)

    lu.assertEquals(#self.feed.posts, posts)
end

function TestObjectiveLine:test_SetText_posts_again_when_text_changes()
    local posts = #self.feed.posts

    self:CallOnObjective(function(objective)
        objective:SetText("Talk to the ~o~Sheriff~s~")
    end)

    lu.assertEquals(#self.feed.posts, posts + 1)
    lu.assertEquals(self:GetLineText(), "Talk to the ~o~Sheriff~s~")
end

function TestObjectiveLine:test_Hide_clears_line()
    self:CallOnObjective(function(objective)
        objective:Hide()
    end)

    lu.assertNil(self.feed.line)
end

function TestObjectiveLine:test_IsShown_returns_false_when_hidden()
    self:CallOnObjective(function(objective)
        objective:Hide()
    end)

    lu.assertFalse(self:IsShown())
end

function TestObjectiveLine:test_hidden_objective_refuses_calls()
    self:CallOnObjective(function(objective)
        objective:Hide()
    end)

    local ok = self:CallOnObjective(function(objective)
        return objective:SetText("Late")
    end)

    lu.assertFalse(ok)
end

TestObjectiveSteps = newClass({ text = "Steps", steps = 4 })

--- Calls a method on the objective, as "first".
---@param method string The method's name.
---@param ... any Its arguments.
---@return any ... What it returns.
function TestObjectiveSteps:CallMethod(method, ...)
    local arguments = table.pack(...)
    return self:CallOnObjective(function(objective)
        return objective[method](objective, table.unpack(arguments, 1, arguments.n))
    end)
end

function TestObjectiveSteps:test_Show_adds_breadcrumb_for_each_step()
    lu.assertEquals(#Objectives.GetItems(self.mock), 4)
end

function TestObjectiveSteps:test_Show_uses_game_breadcrumb_template()
    lu.assertEquals(Objectives.GetItems(self.mock)[1].template, "objective_breadcrumb")
end

function TestObjectiveSteps:test_Show_enables_breadcrumbs_when_steps_given()
    lu.assertTrue(self.mock.get("ObjectiveSequence.Enabled"))
end

function TestObjectiveSteps:test_Show_makes_first_step_current()
    lu.assertEquals(self:GetMarks(), "c...")
end

function TestObjectiveSteps:test_Next_moves_to_next_step()
    self:CallMethod("Next")

    lu.assertEquals(self:GetMarks(), ".c..")
end

function TestObjectiveSteps:test_SetStep_jumps_ahead_without_flash()
    self:CallMethod("SetStep", 4)

    lu.assertEquals(self:GetMarks(), "...c")
end

function TestObjectiveSteps:test_Back_flashes_step_it_returns_to()
    self:CallMethod("SetStep", 4)

    self:CallMethod("Back")

    lu.assertEquals(self:GetMarks(), "..f.")
end

function TestObjectiveSteps:test_Next_ends_flash()
    self:CallMethod("SetStep", 4)
    self:CallMethod("Back")

    self:CallMethod("Next")

    lu.assertEquals(self:GetMarks(), "...c")
end

function TestObjectiveSteps:test_SetStep_goes_back_without_flash_when_failed_is_false()
    self:CallMethod("SetStep", 4)

    self:CallMethod("SetStep", 2, false)

    lu.assertEquals(self:GetMarks(), ".c..")
end

function TestObjectiveSteps:test_SetStep_flashes_step_forward_when_failed_is_true()
    self:CallMethod("SetStep", 2)

    self:CallMethod("SetStep", 3, true)

    lu.assertEquals(self:GetMarks(), "..f.")
end

function TestObjectiveSteps:test_GetStep_returns_step_and_count()
    self:CallMethod("SetStep", 3)

    local step, count = self:CallMethod("GetStep")

    lu.assertEquals(step, 3)
    lu.assertEquals(count, 4)
end

function TestObjectiveSteps:test_SetStep_refuses_step_past_last()
    self:CallMethod("SetStep", 3, true)

    local ok = self:CallMethod("SetStep", 5)

    lu.assertFalse(ok)
    lu.assertEquals(self:GetMarks(), "..f.")
end

function TestObjectiveSteps:test_SetStep_warns_when_step_is_past_last()
    local from = #self.mock.log

    self:CallMethod("SetStep", 5)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "no such step")
end

function TestObjectiveSteps:test_Next_refuses_when_on_last_step()
    self:CallMethod("SetStep", 4)

    local ok = self:CallMethod("Next")

    lu.assertFalse(ok)
end

function TestObjectiveSteps:test_Back_refuses_when_on_first_step()
    local ok = self:CallMethod("Back")

    lu.assertFalse(ok)
end

function TestObjectiveSteps:test_SetSteps_replaces_breadcrumbs_and_sets_step()
    self:CallMethod("SetSteps", 2, 2)

    lu.assertEquals(#Objectives.GetItems(self.mock), 2)
    lu.assertEquals(self:GetMarks(), ".c")
end

function TestObjectiveSteps:test_SetSteps_removes_breadcrumbs_past_new_count()
    self:CallMethod("SetSteps", 2, 2)

    lu.assertNil(self.mock.get("ObjectiveSequence.Objective2"))
end

function TestObjectiveSteps:test_SetSteps_removes_breadcrumbs_when_false()
    self:CallMethod("SetSteps", false)

    lu.assertEquals(#Objectives.GetItems(self.mock), 0)
    lu.assertFalse(self.mock.get("ObjectiveSequence.Enabled"))
end

function TestObjectiveSteps:test_Set_sets_steps_then_step_when_given_table()
    self:CallMethod("Set", { steps = 3, step = 2 })

    lu.assertEquals(#Objectives.GetItems(self.mock), 3)
    lu.assertEquals(self:GetMarks(), ".c.")
end

function TestObjectiveSteps:test_Set_sets_key_and_flashes_when_step_goes_back()
    self:CallMethod("SetStep", 3)

    self:CallMethod("Set", "step", 1)

    lu.assertEquals(self:GetMarks(), "f...")
end

function TestObjectiveSteps:test_GetSteps_returns_count()
    local steps = self:CallMethod("GetSteps")

    lu.assertEquals(steps, 4)
end

function TestObjectiveSteps:test_Get_returns_key()
    self:CallMethod("SetStep", 2)

    local step = self:CallMethod("Get", "step")

    lu.assertEquals(step, 2)
end

function TestObjectiveSteps:test_Set_refuses_unknown_key()
    local ok = self:CallMethod("Set", "colour", 1)

    lu.assertFalse(ok)
end

function TestObjectiveSteps:test_Update_sets_keys()
    self:CallMethod("Update", { steps = false })

    lu.assertEquals(#Objectives.GetItems(self.mock), 0)
end

TestObjectiveStepTexts = newClass({
    steps = { "Get on the wagon", "Drive to the drop off", "Unload" },
    step = 2,
})

function TestObjectiveStepTexts:test_Show_posts_current_step_text()
    lu.assertEquals(self:GetLineText(), "Drive to the drop off")
end

function TestObjectiveStepTexts:test_Show_makes_definition_step_current()
    lu.assertEquals(self:GetMarks(), ".c.")
end

function TestObjectiveStepTexts:test_Next_posts_step_text()
    self:CallOnObjective(function(objective)
        objective:Next()
    end)

    lu.assertEquals(self:GetLineText(), "Unload")
end

function TestObjectiveStepTexts:test_SetText_stays_over_step_texts()
    self:CallOnObjective(function(objective)
        objective:Next()
        objective:SetText("Find the crates")
        objective:Back()
    end)

    lu.assertEquals(self:GetLineText(), "Find the crates")
end

function TestObjectiveStepTexts:test_SetText_nil_goes_back_to_step_text()
    self:CallOnObjective(function(objective)
        objective:SetText("Find the crates")
    end)

    self:CallOnObjective(function(objective)
        objective:SetText(nil)
    end)

    lu.assertEquals(self:GetLineText(), "Drive to the drop off")
end

TestObjectiveDefinition = newClass()

function TestObjectiveDefinition:test_Show_leaves_out_steps_past_max()
    self:Show({ text = "Many", steps = 10, step = 9 })

    lu.assertEquals(#Objectives.GetItems(self.mock), getConfig(self.mock).maxSteps)
end

function TestObjectiveDefinition:test_Show_makes_last_step_current_when_step_is_past_max()
    self:Show({ text = "Many", steps = 10, step = 9 })

    lu.assertEquals(self:GetMarks(), ".....c")
end

function TestObjectiveDefinition:test_Show_warns_when_steps_are_past_max()
    self:Show({ text = "Many", steps = 10 })

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "more steps than")
end

function TestObjectiveDefinition:test_Show_warns_when_key_is_unknown()
    self:Show({ text = "Many", colour = true })

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "doesn't take")
end

function TestObjectiveDefinition:test_Show_warns_when_steps_have_no_text()
    self:Show({ steps = 3 })

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "has no text")
end

function TestObjectiveDefinition:test_Show_posts_no_line_when_there_is_no_text()
    self:Show({ steps = 3 })

    lu.assertNil(self.feed.line)
end

function TestObjectiveDefinition:test_Show_returns_objective_when_text_is_bad()
    local objective = self:Show({ text = {} })

    lu.assertNotNil(objective)
end

function TestObjectiveDefinition:test_Show_posts_no_line_when_text_is_bad()
    self:Show({ text = {} })

    lu.assertNil(self.feed.line)
end

function TestObjectiveDefinition:test_Show_warns_when_text_is_bad()
    self:Show({ text = {} })

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "isn't a string")
end

function TestObjectiveDefinition:test_Show_warns_when_duration_is_bad()
    self:Show({ text = "Bad", durationMs = -5 })

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "durationMs isn't a number")
end

TestObjectiveTimed = newClass()

function TestObjectiveTimed:setUp()
    self.mock, self.feed = startObjectives()
    self.expired = 0
    self.events = {}
    self.mock.run("first", function()
        for _, name in ipairs({ "hidden", "expired" }) do
            self.mock.globals.AddEventHandler("native-objectives:" .. name, function()
                self.events[name] = (self.events[name] or 0) + 1
            end)
        end
    end)
end

--- Shows a line of five seconds with two steps and an onExpire that counts.
function TestObjectiveTimed:ShowFiveSeconds()
    self.objective = self:Show({
        text = "Five seconds",
        steps = 2,
        durationMs = 5000,
        onExpire = function()
            self.expired = self.expired + 1
        end,
    })
end

--- Runs frames past the core's next check.
function TestObjectiveTimed:RunCheck()
    Objectives.RunFor(self.mock, getConfig(self.mock).checkIntervalMs, 2)
end

--- Shows the five-second line and runs it until the feed is done with it.
function TestObjectiveTimed:ExpireFiveSeconds()
    self:ShowFiveSeconds()
    Objectives.RunFor(self.mock, 5000)
    self.feed.states[self.feed.line.id] = 5
    self:RunCheck()
end

function TestObjectiveTimed:test_Show_posts_duration()
    self:ShowFiveSeconds()

    lu.assertEquals(self.feed.line.durationMs, 5000)
end

function TestObjectiveTimed:test_shows_while_feed_shows_line()
    self:ShowFiveSeconds()

    Objectives.RunFor(self.mock, 5000)

    lu.assertTrue(self:IsShown())
end

function TestObjectiveTimed:test_shows_while_line_state_is_four()
    self:ShowFiveSeconds()
    Objectives.RunFor(self.mock, 5000)

    self.feed.states[self.feed.line.id] = 4
    self:RunCheck()

    lu.assertTrue(self:IsShown())
end

function TestObjectiveTimed:test_ends_when_feed_is_done_with_line()
    self:ExpireFiveSeconds()

    lu.assertFalse(self:IsShown())
end

function TestObjectiveTimed:test_runs_onExpire_once_when_it_ends()
    self:ExpireFiveSeconds()
    self:RunCheck()

    lu.assertEquals(self.expired, 1)
end

function TestObjectiveTimed:test_raises_expired_and_hidden_when_it_ends()
    self:ExpireFiveSeconds()

    lu.assertEquals(self.events.expired, 1)
    lu.assertEquals(self.events.hidden, 1)
end

function TestObjectiveTimed:test_removes_breadcrumbs_when_it_ends()
    self:ExpireFiveSeconds()

    lu.assertEquals(#Objectives.GetItems(self.mock), 0)
end

function TestObjectiveTimed:test_shows_through_duration_when_feed_never_ends_line()
    self.objective = self:Show({ text = "Two seconds", durationMs = 2000 })

    Objectives.RunFor(self.mock, 2000)

    lu.assertTrue(self:IsShown())
end

function TestObjectiveTimed:test_ends_after_duration_and_grace_when_feed_never_ends_line()
    self.objective = self:Show({ text = "Two seconds", durationMs = 2000 })
    Objectives.RunFor(self.mock, 2000)

    local config = getConfig(self.mock)
    Objectives.RunFor(self.mock, config.expireGraceMs + config.checkIntervalMs, 2)

    lu.assertFalse(self:IsShown())
end

function TestObjectiveTimed:test_SetText_restarts_duration()
    self.objective = self:Show({ text = "Three seconds", durationMs = 3000 })
    Objectives.RunFor(self.mock, 2000)

    self:CallOnObjective(function(objective)
        objective:SetText("Three more seconds")
    end)
    Objectives.RunFor(self.mock, 2000 + getConfig(self.mock).checkIntervalMs)

    lu.assertTrue(self:IsShown())
end

TestObjectiveSound = newClass({ text = "No sound", sound = false, fastFade = true })

function TestObjectiveSound:test_Show_sets_both_flags_when_quiet_and_fast()
    lu.assertEquals(self.feed.line.flags, 3)
end

function TestObjectiveSound:test_GetSound_returns_key()
    local sound = self:CallOnObjective(function(objective)
        return objective:GetSound()
    end)

    lu.assertFalse(sound)
end

function TestObjectiveSound:test_SetFastFade_applies_from_next_text()
    self:CallOnObjective(function(objective)
        objective:SetFastFade(false)
        objective:SetText("Still no sound")
    end)
    self.mock.ticks(2)

    lu.assertEquals(self.feed.line.flags, 2)
end

function TestObjectiveSound:test_SetSound_refuses_value_that_is_not_boolean()
    local ok = self:CallOnObjective(function(objective)
        return objective:SetSound("loud")
    end)

    lu.assertFalse(ok)
end

TestObjectivePauseMenu = newClass({ text = "Ride to ~o~Valentine~s~", pauseMenu = true })

function TestObjectivePauseMenu:test_Show_sets_cached_objective()
    lu.assertEquals(self.feed.cache.text, "Ride to ~o~Valentine~s~")
end

function TestObjectivePauseMenu:test_Show_stores_the_cached_objective_as_a_plain_string()
    lu.assertEquals(type(self.feed.cache.rawText), "string")
end

function TestObjectivePauseMenu:test_Show_marks_cached_objective_as_displayed()
    lu.assertTrue(self.feed.cache.displayed)
end

function TestObjectivePauseMenu:test_GetPauseMenu_returns_true()
    local value = self:CallOnObjective(function(objective)
        return objective:GetPauseMenu()
    end)

    lu.assertTrue(value)
end

function TestObjectivePauseMenu:test_SetText_follows_cache()
    self:CallOnObjective(function(objective)
        objective:SetText("Talk to the ~o~Sheriff~s~")
    end)

    lu.assertEquals(self.feed.cache.text, "Talk to the ~o~Sheriff~s~")
end

function TestObjectivePauseMenu:test_SetText_nil_clears_cache()
    self:CallOnObjective(function(objective)
        objective:SetText(nil)
    end)

    lu.assertNil(self.feed.cache.text)
end

function TestObjectivePauseMenu:test_SetPauseMenu_false_clears_cache()
    self:CallOnObjective(function(objective)
        objective:SetPauseMenu(false)
    end)

    lu.assertNil(self.feed.cache.text)
end

function TestObjectivePauseMenu:test_Update_false_clears_cache()
    self:CallOnObjective(function(objective)
        objective:Update({ pauseMenu = false })
    end)

    lu.assertEquals(self.feed.cache.clears, 1)
end

function TestObjectivePauseMenu:test_SetPauseMenu_refuses_value_that_is_not_boolean()
    local ok = self:CallOnObjective(function(objective)
        return objective:SetPauseMenu("yes")
    end)

    lu.assertFalse(ok)
    lu.assertEquals(self.feed.cache.text, "Ride to ~o~Valentine~s~")
end

function TestObjectivePauseMenu:test_Hide_clears_cache()
    self:CallOnObjective(function(objective)
        objective:Hide()
    end)

    lu.assertNil(self.feed.cache.text)
end

function TestObjectivePauseMenu:test_replacing_objective_clears_cache()
    callObjectives(self.mock, "second", function(api)
        api.Show({ text = "Another line" })
    end)

    lu.assertNil(self.feed.cache.text)
end

function TestObjectivePauseMenu:test_clears_cache_when_owner_stops()
    self.mock.stop("first")

    lu.assertNil(self.feed.cache.text)
end

function TestObjectivePauseMenu:test_clears_cache_when_timed_line_ends()
    self:CallOnObjective(function(objective)
        objective:SetDurationMs(1000)
    end)
    self.feed.states[self.feed.line.id] = 5
    Objectives.RunFor(self.mock, getConfig(self.mock).checkIntervalMs, 2)

    lu.assertNil(self.feed.cache.text)
end

TestObjectivePauseMenuOff = newClass({ text = "No cache" })

function TestObjectivePauseMenuOff:test_Show_leaves_cache_alone_by_default()
    lu.assertEquals(self.feed.cache.sets, 0)
end

function TestObjectivePauseMenuOff:test_Hide_leaves_cache_alone_when_not_set_by_us()
    self:CallOnObjective(function(objective)
        objective:Hide()
    end)

    lu.assertEquals(self.feed.cache.clears, 0)
end

function TestObjectivePauseMenuOff:test_SetPauseMenu_true_sets_cache_at_once()
    self:CallOnObjective(function(objective)
        objective:SetPauseMenu(true)
    end)

    lu.assertEquals(self.feed.cache.text, "No cache")
end

function TestObjectivePauseMenuOff:test_state_command_prints_cached_objective()
    self:CallOnObjective(function(objective)
        objective:SetPauseMenu(true)
    end)
    local before = #self.mock.log

    Fixture.RunCommand(self.mock, "native_objectives", { "state" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "Cached objective: No cache")
end

TestObjectiveOwnership = newClass()

function TestObjectiveOwnership:setUp()
    self.mock, self.feed = startObjectives()
    self.replaced = {}
    self.mock.run("first", function()
        self.mock.globals.AddEventHandler("native-objectives:replaced", function(previous, owner)
            self.replaced[#self.replaced + 1] = previous .. ">" .. owner
        end)
    end)

    self.objective = self:Show({ text = "First", steps = 2 })
    self.theirs = callObjectives(self.mock, "second", function(api)
        return api.Show({ text = "Second" })
    end)
end

function TestObjectiveOwnership:test_Show_fires_replaced_event_naming_both_owners()
    lu.assertEquals(self.replaced, { "first>second" })
end

function TestObjectiveOwnership:test_Show_posts_line_of_new_owner()
    lu.assertEquals(self:GetLineText(), "Second")
end

function TestObjectiveOwnership:test_Show_removes_breadcrumbs_of_replaced_objective()
    lu.assertEquals(#Objectives.GetItems(self.mock), 0)
end

function TestObjectiveOwnership:test_replaced_objective_is_not_shown()
    lu.assertFalse(self:IsShown())
end

function TestObjectiveOwnership:test_new_owner_objective_is_shown()
    local shown = callObjectives(self.mock, "second", function()
        return self.theirs:IsShown()
    end)

    lu.assertTrue(shown)
end

function TestObjectiveOwnership:test_Hide_leaves_objective_of_another_resource()
    local ok = self:CallOnObjective(function(_, api)
        return api.Hide()
    end)

    lu.assertFalse(ok)
    lu.assertEquals(self:GetLineText(), "Second")
end

function TestObjectiveOwnership:test_replaced_objective_refuses_calls()
    local ok = self:CallOnObjective(function(objective)
        return objective:SetStep(2)
    end)

    lu.assertFalse(ok)
end

function TestObjectiveOwnership:test_replaced_objective_warns_when_called()
    local from = #self.mock.log

    self:CallOnObjective(function(objective)
        objective:SetStep(2)
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "hidden or replaced")
end

function TestObjectiveOwnership:test_clears_line_when_owner_stops()
    self.mock.stop("second")

    lu.assertNil(self.feed.line)
end

function TestObjectiveOwnership:test_IsShown_returns_false_when_owner_stopped()
    self.mock.stop("second")

    local shown = self:CallOnObjective(function(_, api)
        return api.IsShown()
    end)

    lu.assertFalse(shown)
end

os.exit(lu.LuaUnit.run())
