-- Integration tests for native-lib's Prompts in a resource, run against the mock
-- of the prompt natives: the constructors of each mode, what each reads, the
-- live settings, contexts, groups and tabs, the handlers of the shared loop, and
-- the cleanup when a resource stops

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")
local Joaat = require("support.joaat")

-- The control the tests use, as the mock keeps it (unsigned)
local CONTROL <const> = Joaat.Hash("INPUT_CONTEXT_A") & 0xFFFFFFFF

--- Gets a name's hash as the mock keeps it (unsigned).
---@param name string
---@return integer hash
local function unsigned(name)
    return Joaat.Hash(name) & 0xFFFFFFFF
end

TestLibraryPrompts = {}

function TestLibraryPrompts:setUp()
    self.mock = Lib.Start()
    require("mocks.prompts").Install(self.mock)
end

function TestLibraryPrompts:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Prompts.
---@param body function Gets Prompts and NativeLib.
---@return any ... What body returns.
function TestLibraryPrompts:Call(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Prompts, lib)
    end)
end

--- Makes a prompt with one of the constructors.
---@param constructor string The constructor's name, such as "Hold".
---@param options table? The options.
---@return table prompt The prompt object.
function TestLibraryPrompts:Make(constructor, options)
    return self:Call(function(Prompts)
        return Prompts[constructor]("INPUT_CONTEXT_A", "Open", options)
    end)
end

--- Gets the game's record of a prompt object's prompt.
---@param prompt table The prompt object.
---@return table record
function TestLibraryPrompts:Record(prompt)
    return self.mock.prompts[prompt:GetHandle()]
end

--- Counts the prompts the game made.
---@return integer count
function TestLibraryPrompts:CountMade()
    return #self.mock.prompts
end

-- ===================================================================
-- Press
-- ===================================================================

function TestLibraryPrompts:test_Press_registers_with_the_shop_defaults()
    local prompt = self:Make("Press")

    local record = self:Record(prompt)
    lu.assertEquals(record.control, CONTROL)
    lu.assertEquals(self.mock.varText[record.text], "Open")
    lu.assertEquals(record.mode, "press")
    lu.assertEquals(record.modeArguments, { false })
    lu.assertEquals(record.type, 0)
    lu.assertEquals(record.priority, 3)
    lu.assertEquals(record.transportMode, 0)
    lu.assertEquals(record.attributes, { [18] = true })
    lu.assertIsTrue(record.visible)
    lu.assertIsTrue(record.enabled)
end

function TestLibraryPrompts:test_Press_completes_on_the_release_when_asked()
    local prompt = self:Make("Press", { release = true })

    lu.assertEquals(self:Record(prompt).modeArguments, { true })
end

function TestLibraryPrompts:test_Press_takes_the_options_of_the_prompt()
    local prompt = self:Make("Press", {
        type = 2,
        priority = 1,
        transportMode = 1,
        attributes = { 10, 17 },
    })

    local record = self:Record(prompt)
    lu.assertEquals(record.type, 2)
    lu.assertEquals(record.priority, 1)
    lu.assertEquals(record.transportMode, 1)
    lu.assertEquals(record.attributes, { [10] = true, [17] = true })
end

function TestLibraryPrompts:test_Press_sets_the_late_attributes_after_registering()
    local prompt = self:Make("Press", { lateAttributes = { 10 } })

    lu.assertEquals(self:Record(prompt).attributes, { [18] = true, [10] = true })
end

function TestLibraryPrompts:test_Press_takes_several_controls_of_one_prompt()
    local prompt = self:Call(function(Prompts)
        return Prompts.Press(
            {
                "INPUT_CONTEXT_A",
                "INPUT_CONTEXT_B",
            },
            "Both",
            {
                controls = { "INPUT_CONTEXT_X" },
            }
        )
    end)

    local record = self:Record(prompt)
    lu.assertEquals(record.controls, {
        [unsigned("INPUT_CONTEXT_A")] = true,
        [unsigned("INPUT_CONTEXT_B")] = true,
        [unsigned("INPUT_CONTEXT_X")] = true,
    })
end

function TestLibraryPrompts:test_IsDone_is_true_once_for_each_press()
    local prompt = self:Make("Press")
    local record = self:Record(prompt)

    lu.assertIsFalse(prompt:IsDone())

    record.completed = true
    lu.assertIsTrue(prompt:IsDone())
    lu.assertIsFalse(prompt:IsDone())

    record.completed = false
    lu.assertIsFalse(prompt:IsDone())

    record.completed = true
    lu.assertIsTrue(prompt:IsDone())
end

function TestLibraryPrompts:test_a_press_is_not_restarted_or_made_again()
    local prompt = self:Make("Press")
    local handle = prompt:GetHandle()
    self:Record(prompt).completed = true

    prompt:IsDone()

    lu.assertEquals(prompt:GetHandle(), handle)
    lu.assertIsNil(self:Record(prompt).restarts)
    lu.assertEquals(self:CountMade(), 1)
end

function TestLibraryPrompts:test_GetProgress_is_zero_for_a_press()
    lu.assertEquals(self:Make("Press"):GetProgress(), 0.0)
end

function TestLibraryPrompts:test_IsPressed_reads_the_control()
    local prompt = self:Make("Press")
    lu.assertIsFalse(prompt:IsPressed())

    self:Record(prompt).pressed = true

    lu.assertIsTrue(prompt:IsPressed())
    lu.assertIsTrue(prompt:IsHeld())
end

-- ===================================================================
-- Hold
-- ===================================================================

function TestLibraryPrompts:test_Hold_uses_the_short_standardized_hold_by_default()
    local record = self:Record(self:Make("Hold"))

    lu.assertEquals(record.modeName, "SetStandardizedHoldMode")
    lu.assertEquals(record.modeArguments, { Joaat.Hash("SHORT_TIMED_EVENT") })
end

function TestLibraryPrompts:test_Hold_takes_the_standardized_hold_type_of_the_options()
    local record = self:Record(self:Make("Hold", { holdType = "LONG_TIMED_EVENT" }))

    lu.assertEquals(record.modeArguments, { Joaat.Hash("LONG_TIMED_EVENT") })
end

function TestLibraryPrompts:test_Hold_with_holdMs_holds_for_that_time()
    local record = self:Record(self:Make("Hold", { holdMs = 1200 }))

    lu.assertEquals(record.modeName, "SetHoldMode")
    lu.assertEquals(record.modeArguments, { 1200 })
end

function TestLibraryPrompts:test_Hold_with_autoFillMs_fills_by_itself()
    local record = self:Record(self:Make("Hold", { autoFillMs = 4000 }))

    lu.assertEquals(record.modeName, "SetHoldAutoFillMode")
    lu.assertEquals(record.modeArguments, { 4000, 570 })
end

function TestLibraryPrompts:test_Hold_with_decay_drains_the_auto_fill()
    local record = self:Record(self:Make("Hold", { autoFillMs = 3000, holdMs = 400, decay = true }))

    lu.assertEquals(record.modeName, "SetHoldAutoFillWithDecayMode")
    lu.assertEquals(record.modeArguments, { 3000, 400 })
end

function TestLibraryPrompts:test_HoldIndefinitely_never_completes_and_reads_held_while_running()
    local prompt = self:Make("HoldIndefinitely")
    local record = self:Record(prompt)
    lu.assertEquals(record.mode, "holdIndefinitely")
    lu.assertIsFalse(prompt:IsHeld())

    record.running = true

    lu.assertIsTrue(prompt:IsHeld())
    lu.assertIsFalse(prompt:IsDone())
end

function TestLibraryPrompts:test_GetProgress_reads_the_hold()
    local prompt = self:Make("Hold")
    self:Record(prompt).progress = 0.4

    lu.assertEquals(prompt:GetProgress(), 0.4)
end

function TestLibraryPrompts:test_a_completed_auto_fill_hold_is_made_again_in_recreate_mode()
    self:Call(function(Prompts)
        Prompts.SetRestartMode("recreate")
    end)
    local prompt = self:Make("Hold", { autoFillMs = 4000 })
    local first = prompt:GetHandle()
    self:Record(prompt).completed = true

    lu.assertIsTrue(prompt:IsDone())

    lu.assertNotEquals(prompt:GetHandle(), first)
    lu.assertIsTrue(self.mock.prompts[first].deleted)
    lu.assertEquals(self.mock.varText[self:Record(prompt).text], "Open")
    lu.assertIsFalse(prompt:IsDone())
end

function TestLibraryPrompts:test_a_completed_plain_hold_is_not_restarted()
    local prompt = self:Make("Hold")
    local handle = prompt:GetHandle()
    self:Record(prompt).completed = true

    lu.assertIsTrue(prompt:IsDone())

    lu.assertEquals(prompt:GetHandle(), handle)
    lu.assertNil(self:Record(prompt).restarts)
end

function TestLibraryPrompts:test_a_prompt_made_again_keeps_its_live_settings()
    self:Call(function(Prompts)
        Prompts.SetRestartMode("recreate")
    end)
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Title" })
    end)
    local prompt = self:Make("Hold", {
        autoFillMs = 4000,
        urgent = true,
        tag = "TAG",
        allowedAction = "INPUT_MOVE_UD",
    })
    group:Add(prompt, 2)
    prompt:SetVisible(false)
    prompt:SetEnabled(false)
    prompt:SetText("Changed")
    self:Record(prompt).completed = true

    prompt:IsDone()

    local record = self:Record(prompt)
    lu.assertEquals(self.mock.varText[record.text], "Changed")
    lu.assertIsFalse(record.visible)
    lu.assertIsFalse(record.enabled)
    lu.assertIsTrue(record.urgent)
    lu.assertEquals(record.tag, "TAG")
    lu.assertEquals(record.allowedAction, Joaat.Hash("INPUT_MOVE_UD"))
    lu.assertEquals(record.group, unsigned("PROMPT_TEST_GROUP"))
    lu.assertEquals(record.tab, 2)
end

function TestLibraryPrompts:test_the_native_restart_mode_restarts_a_mash_in_place()
    local prompt = self:Make("Mash")
    local handle = prompt:GetHandle()
    self:Record(prompt).completed = true

    lu.assertIsTrue(prompt:IsDone())

    lu.assertEquals(prompt:GetHandle(), handle)
    lu.assertEquals(self:Record(prompt).restarts, 1)
    lu.assertEquals(self:CountMade(), 1)
    lu.assertIsFalse(prompt:IsDone())
end

function TestLibraryPrompts:test_an_auto_fill_hold_is_made_again_in_the_native_restart_mode()
    local prompt = self:Make("Hold", { autoFillMs = 4000 })
    local first = prompt:GetHandle()
    self:Record(prompt).completed = true

    lu.assertIsTrue(prompt:IsDone())

    lu.assertNotEquals(prompt:GetHandle(), first)
    lu.assertIsTrue(self.mock.prompts[first].deleted)
    lu.assertIsNil(self.mock.prompts[first].restarts)
    lu.assertIsFalse(prompt:IsDone())
    lu.assertIsFalse(prompt:IsDone())
end

function TestLibraryPrompts:test_an_auto_fill_hold_with_decay_is_made_again_in_the_native_restart_mode()
    local prompt = self:Make("Hold", { autoFillMs = 4000, decay = true })
    local first = prompt:GetHandle()
    self:Record(prompt).completed = true

    lu.assertIsTrue(prompt:IsDone())

    lu.assertNotEquals(prompt:GetHandle(), first)
    lu.assertIsFalse(prompt:IsDone())
end

function TestLibraryPrompts:test_Restart_makes_an_auto_fill_hold_again_in_the_native_restart_mode()
    local prompt = self:Make("Hold", { autoFillMs = 4000 })
    local handle = prompt:GetHandle()

    prompt:Restart()

    lu.assertNotEquals(prompt:GetHandle(), handle)
end

function TestLibraryPrompts:test_SetRestartMode_ignores_an_unknown_mode()
    local mode = self:Call(function(Prompts)
        Prompts.SetRestartMode("sideways")
        return Prompts.GetRestartMode()
    end)

    lu.assertEquals(mode, "native")
end

function TestLibraryPrompts:test_Restart_restarts_the_modes_by_hand()
    local prompt = self:Make("Hold")
    local handle = prompt:GetHandle()

    prompt:Restart()

    lu.assertEquals(prompt:GetHandle(), handle)
    lu.assertEquals(self:Record(prompt).restarts, 1)
end

function TestLibraryPrompts:test_Restart_makes_the_prompt_again_in_recreate_mode()
    self:Call(function(Prompts)
        Prompts.SetRestartMode("recreate")
    end)
    local prompt = self:Make("Hold")
    local handle = prompt:GetHandle()

    prompt:Restart()

    lu.assertNotEquals(prompt:GetHandle(), handle)
end

-- ===================================================================
-- Timed press and mash
-- ===================================================================

function TestLibraryPrompts:test_PressedTimed_takes_the_time_and_reports_a_failure_once()
    local prompt = self:Make("PressedTimed", { timeMs = 2500 })
    local record = self:Record(prompt)
    lu.assertEquals(record.modeName, "SetPressedTimedMode")
    lu.assertEquals(record.modeArguments, { 2500 })

    record.failed = true

    lu.assertEquals(prompt:Poll(), "failed")
    lu.assertIsNil(prompt:Poll())
end

function TestLibraryPrompts:test_PressedTimed_defaults_to_a_second()
    lu.assertEquals(self:Record(self:Make("PressedTimed")).modeArguments, { 1000 })
end

-- Each entry: the options, the native the mode uses and its arguments
local MASH_MODES <const> = {
    { {}, "SetMashMode", { 10 } },
    { { mashes = 6 }, "SetMashMode", { 6 } },
    { { mode = "indefinite" }, "SetMashIndefinitelyMode", {} },
    { { mode = "autoFill" }, "SetMashAutoFillMode", { 4000, 10 } },
    { { mode = "autoFill", autoFillMs = 2000, mashes = 5 }, "SetMashAutoFillMode", { 2000, 5 } },
    { { mode = "resistance" }, "SetMashWithResistanceMode", { 10, 4.0, 0.0 } },
    {
        { mode = "resistance", canFail = true, decreaseSpeed = 0.2, startProgress = 0.5 },
        "SetMashWithResistanceCanFailMode",
        { 10, 0.2, 0.5 },
    },
    { { mode = "manual", mashes = 10 }, "SetMashManualMode", { 0.1, 0.15, 0.0, 0 } },
    {
        { mode = "manual", canFail = true, mashes = 10, decreaseSpeed = 0.3 },
        "SetMashManualCanFailMode",
        { 0.1, 0.3, 0.0, 0 },
    },
}

function TestLibraryPrompts:test_Mash_picks_the_native_of_each_mode()
    for _, case in ipairs(MASH_MODES) do
        local options, native, arguments = table.unpack(case)

        local record = self:Record(self:Make("Mash", options))

        lu.assertEquals(record.mode, "mash")
        lu.assertEquals(record.modeName, native)
        lu.assertEquals(record.modeArguments, arguments, native)
    end
end

function TestLibraryPrompts:test_Mash_tunes_a_manual_mash_after_registering()
    local record = self:Record(self:Make("Mash", {
        mode = "manual",
        canFail = true,
        increasePerPress = 0.08,
        decaySpeed = 0.15,
        growthSpeed = 1.0,
    }))

    lu.assertEquals(record.increasePerPress, 0.08)
    lu.assertEquals(record.decaySpeed, 0.15)
    lu.assertEquals(record.growthSpeed, 1.0)
end

function TestLibraryPrompts:test_Mash_leaves_the_tuning_alone_for_other_modes()
    local record = self:Record(self:Make("Mash", { increasePerPress = 0.08 }))

    lu.assertIsNil(record.increasePerPress)
end

function TestLibraryPrompts:test_Mash_reads_the_mash_progress_and_completion()
    local prompt = self:Make("Mash")
    local record = self:Record(prompt)
    record.mashProgress = 0.7
    lu.assertEquals(prompt:GetProgress(), 0.7)

    record.completed = true

    lu.assertEquals(prompt:Poll(), "done")
end

function TestLibraryPrompts:test_a_failed_mash_is_reported_once_and_restarted()
    local prompt = self:Make("Mash", { mode = "resistance", canFail = true })
    local handle = prompt:GetHandle()
    self:Record(prompt).failed = true

    lu.assertEquals(prompt:Poll(), "failed")

    lu.assertEquals(prompt:GetHandle(), handle)
    lu.assertEquals(self:Record(prompt).restarts, 1)
    lu.assertIsNil(prompt:Poll())
end

-- ===================================================================
-- Live settings
-- ===================================================================

function TestLibraryPrompts:test_the_setters_change_the_game_prompt()
    local prompt = self:Make("Press")

    prompt:SetText("New text")
    prompt:SetVisible(false)
    prompt:SetEnabled(false)
    prompt:SetUrgent(true)
    prompt:SetTag("SHOP_BUY_PROMPT_TAG")

    local record = self:Record(prompt)
    lu.assertEquals(self.mock.varText[record.text], "New text")
    lu.assertIsFalse(record.visible)
    lu.assertIsFalse(record.enabled)
    lu.assertIsTrue(record.urgent)
    lu.assertEquals(record.tag, "SHOP_BUY_PROMPT_TAG")
end

function TestLibraryPrompts:test_the_options_set_the_state_at_registration()
    local record = self:Record(self:Make("Press", {
        visible = false,
        enabled = false,
        urgent = true,
        tag = "T",
    }))

    lu.assertIsFalse(record.visible)
    lu.assertIsFalse(record.enabled)
    lu.assertIsTrue(record.urgent)
    lu.assertEquals(record.tag, "T")
end

function TestLibraryPrompts:test_AllowOverShop_gives_new_prompts_the_attributes_that_show_over_a_shop()
    local before = self:Make("Press")
    self:Call(function(Prompts)
        Prompts.AllowOverShop(true)
    end)
    local after = self:Make("Press")

    lu.assertEquals(self:Record(before).attributes, { [18] = true })
    lu.assertEquals(self:Record(after).attributes, { [14] = true, [17] = true, [18] = true })
    lu.assertEquals(self:Record(after).type, 0)
end

-- ===================================================================
-- Context
-- ===================================================================

function TestLibraryPrompts:test_a_point_context_sets_the_point_and_the_radius()
    local record = self:Record(self:Make("Press", {
        point = { x = 1.5, y = 2.5, z = 3.5 },
        radius = 2,
    }))

    lu.assertEquals(record.context, { point = { x = 1.5, y = 2.5, z = 3.5 }, radius = 2.0 })
end

function TestLibraryPrompts:test_a_point_context_takes_a_list()
    local record = self:Record(self:Make("Press", { point = { 4, 5, 6 }, radius = 1 }))

    lu.assertEquals(record.context.point, { x = 4.0, y = 5.0, z = 6.0 })
end

function TestLibraryPrompts:test_an_entity_context_goes_in_the_volume_call_with_a_zero_point()
    local record = self:Record(self:Make("Press", { entity = 77 }))

    lu.assertEquals(record.context, {
        volume = 77,
        point = { x = 0.0, y = 0.0, z = 0.0 },
        radius = 1.6,
    })
end

function TestLibraryPrompts:test_a_volume_context_sets_only_the_volume()
    local record = self:Record(self:Make("Press", { volume = 31 }))

    lu.assertEquals(record.context, { volume = 31 })
end

function TestLibraryPrompts:test_a_volume_the_game_could_not_make_is_raised()
    local made = self:CountMade()

    lu.assertErrorMsgContains("volume -1", function()
        self:Make("Press", { volume = -1 })
    end)

    lu.assertEquals(self:CountMade(), made)
end

function TestLibraryPrompts:test_a_hidden_prompt_is_also_disabled_and_enabled_again_when_shown()
    local prompt = self:Make("Press")

    prompt:SetVisible(false)
    lu.assertIsFalse(self:Record(prompt).enabled)

    prompt:SetVisible(true)
    lu.assertIsTrue(self:Record(prompt).enabled)
end

function TestLibraryPrompts:test_showing_a_prompt_keeps_it_disabled_when_it_was_disabled()
    local prompt = self:Make("Press", { enabled = false })

    prompt:SetVisible(false)
    prompt:SetVisible(true)
    lu.assertIsFalse(self:Record(prompt).enabled)

    prompt:SetVisible(false)
    prompt:SetEnabled(true)
    lu.assertIsFalse(self:Record(prompt).enabled)
end

function TestLibraryPrompts:test_no_context_leaves_the_prompt_to_its_group()
    lu.assertIsNil(self:Record(self:Make("Press")).context)
end

function TestLibraryPrompts:test_a_prompt_of_a_deleted_entity_is_dropped_and_tells_its_handlers_once()
    local prompt = self:Make("Press", { entity = 77 })
    local handle = prompt:GetHandle()
    local gone = 0
    prompt:OnGone(function()
        gone = gone + 1
    end)

    self.mock.entitiesGone[77] = true
    self.mock.ticks(3)

    lu.assertEquals(gone, 1)
    lu.assertIsTrue(self.mock.prompts[handle].deleted)
    lu.assertIsFalse(prompt:IsValid())
    lu.assertIsNil(prompt:GetHandle())
    lu.assertEquals(#self:Call(function(Prompts)
        return Prompts.List()
    end), 0)
end

-- ===================================================================
-- Groups
-- ===================================================================

function TestLibraryPrompts:test_a_shown_group_draws_its_title_every_frame_with_its_tabs()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", {
            title = "Camp",
            tabs = 3,
            defaultTab = 2,
            lockTabs = 4,
        })
    end)
    group:Show(true)

    self.mock.ticks(3)

    lu.assertTrue(#self.mock.promptGroups >= 3)
    local drawn = self.mock.promptGroups[1]
    lu.assertEquals(drawn.group, unsigned("PROMPT_TEST_GROUP"))
    lu.assertEquals(self.mock.varText[drawn.title], "Camp")
    lu.assertEquals(drawn.tabs, 3)
    lu.assertEquals(drawn.defaultTab, 2)
    lu.assertEquals(drawn.lockTabs, 4)
    lu.assertEquals(drawn.prompt, 0)
end

function TestLibraryPrompts:test_a_group_stops_drawing_when_hidden_and_the_loop_ends()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Camp" })
    end)
    group:Show(true)
    self.mock.ticks(2)

    group:Show(false)
    self.mock.promptGroups = {}
    self.mock.ticks(3)

    lu.assertEquals(#self.mock.promptGroups, 0)
end

function TestLibraryPrompts:test_a_group_draws_again_after_it_is_shown_again()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Camp" })
    end)
    group:Show(true)
    self.mock.ticks(2)
    group:Show(false)
    self.mock.ticks(2)
    self.mock.promptGroups = {}

    group:Show(true)
    self.mock.ticks(2)

    lu.assertTrue(#self.mock.promptGroups >= 1)
end

function TestLibraryPrompts:test_a_group_with_no_title_draws_nothing_and_holds_no_prompt()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP")
    end)
    local prompt = self:Make("Press")
    group:Add(prompt, 1)
    group:Show(true)

    self.mock.ticks(3)

    lu.assertEquals(#self.mock.promptGroups, 0)
    lu.assertIsNil(self:Record(prompt).group)
end

function TestLibraryPrompts:test_the_prompts_join_a_group_when_it_gets_a_title_and_leave_when_it_loses_it()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP")
    end)
    local prompt = self:Make("Press")
    group:Add(prompt, 1)

    group:SetTitle("Camp")
    lu.assertEquals(self:Record(prompt).group, unsigned("PROMPT_TEST_GROUP"))
    lu.assertEquals(self:Record(prompt).tab, 1)

    group:SetTitle("")
    lu.assertIsNil(self:Record(prompt).group)
end

function TestLibraryPrompts:test_a_prompt_joins_a_group_given_in_its_options()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Camp" })
    end)

    local prompt = self:Make("Press", { group = group, tab = 2 })

    lu.assertEquals(self:Record(prompt).group, unsigned("PROMPT_TEST_GROUP"))
    lu.assertEquals(self:Record(prompt).tab, 2)
end

function TestLibraryPrompts:test_a_prompt_joins_a_group_by_name_or_id()
    local byName = self:Make("Press", { group = "PROMPT_TEST_GROUP" })
    local byId = self:Make("Press")
    byId:SetGroup(1234, 1)

    lu.assertEquals(self:Record(byName).group, unsigned("PROMPT_TEST_GROUP"))
    lu.assertEquals(self:Record(byId).group, 1234)
    lu.assertEquals(self:Record(byId).tab, 1)
end

function TestLibraryPrompts:test_a_prompt_leaves_its_group()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Camp" })
    end)
    local first = self:Make("Press", { group = group })
    local second = self:Make("Press", { group = group })

    first:RemoveGroup()
    group:Remove(second)

    lu.assertIsNil(self:Record(first).group)
    lu.assertIsNil(self:Record(second).group)
end

function TestLibraryPrompts:test_deleting_a_group_takes_its_prompts_out_of_it()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Camp" })
    end)
    local prompt = self:Make("Press", { group = group })
    group:Show(true)

    group:Delete()
    self.mock.promptGroups = {}
    self.mock.ticks(2)

    lu.assertIsNil(self:Record(prompt).group)
    lu.assertEquals(#self.mock.promptGroups, 0)
end

function TestLibraryPrompts:test_GetTab_reads_the_tab_the_game_shows()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Camp", tabs = 3 })
    end)
    lu.assertEquals(group:GetTab(), 0)

    self.mock.promptTabs[unsigned("PROMPT_TEST_GROUP")] = 2

    lu.assertEquals(group:GetTab(), 2)
end

function TestLibraryPrompts:test_an_entity_group_uses_the_games_id_for_the_entity()
    local group = self:Call(function(Prompts)
        return Prompts.EntityGroup(77, "Shopkeeper")
    end)
    local prompt = self:Make("Press", { group = group })
    group:Show(true)

    self.mock.ticks(2)

    lu.assertEquals(self:Record(prompt).group, 5077)
    local drawn = self.mock.promptGroups[1]
    lu.assertEquals(drawn.group, 5077)
    lu.assertEquals(self.mock.varText[drawn.title], "Shopkeeper")
    lu.assertEquals(drawn.tabs, 1)
end

function TestLibraryPrompts:test_an_entity_group_is_deleted_with_its_entity()
    local group = self:Call(function(Prompts)
        return Prompts.EntityGroup(77, "Shopkeeper")
    end)
    local prompt = self:Make("Press", { group = group })
    group:Show(true)
    self.mock.ticks(2)

    self.mock.entitiesGone[77] = true
    self.mock.promptGroups = {}
    self.mock.ticks(3)

    lu.assertEquals(#self.mock.promptGroups, 0)
    lu.assertIsNil(self:Record(prompt).group)
end

function TestLibraryPrompts:test_an_ambient_group_is_drawn_around_its_entity_every_frame()
    local group = self:Call(function(Prompts)
        return Prompts.Ambient(55, 3, "PROMPT_TEST_AMBIENT", "Around")
    end)
    group:Show(true)

    self.mock.ticks(2)

    local drawn = self.mock.promptGroups[1]
    lu.assertIsTrue(drawn.ambient)
    lu.assertEquals(drawn.entity, 55)
    lu.assertEquals(drawn.radius, 3.0)
    lu.assertEquals(drawn.group, unsigned("PROMPT_TEST_AMBIENT"))
    lu.assertEquals(self.mock.varText[drawn.title], "Around")
    lu.assertEquals(drawn.arguments, { 1, 1, 0 })
end

function TestLibraryPrompts:test_an_ambient_group_takes_the_natives_arguments()
    local group = self:Call(function(Prompts)
        return Prompts.Ambient(55, 3, "PROMPT_TEST_AMBIENT", "Around", { arguments = { 0, 1, 2 } })
    end)
    group:Show(true)

    self.mock.ticks(1)

    lu.assertEquals(self.mock.promptGroups[1].arguments, { 0, 1, 2 })
end

-- ===================================================================
-- Handlers
-- ===================================================================

function TestLibraryPrompts:test_OnDone_is_called_once_for_each_completion_by_the_shared_loop()
    local prompt = self:Make("Hold", { autoFillMs = 4000 })
    local done = 0
    prompt:OnDone(function(given)
        lu.assertIs(given, prompt)
        done = done + 1
    end)

    self.mock.ticks(2)
    lu.assertEquals(done, 0)

    self:Record(prompt).completed = true
    self.mock.ticks(3)
    lu.assertEquals(done, 1)

    self:Record(prompt).completed = true
    self.mock.ticks(3)
    lu.assertEquals(done, 2)
end

function TestLibraryPrompts:test_OnFail_is_called_when_a_mash_fails()
    local prompt = self:Make("Mash", { mode = "resistance", canFail = true })
    local failed = 0
    prompt:OnFail(function()
        failed = failed + 1
    end)

    self:Record(prompt).failed = true
    self.mock.ticks(3)

    lu.assertEquals(failed, 1)
end

function TestLibraryPrompts:test_OnProgress_is_called_when_the_progress_changes()
    local prompt = self:Make("Hold")
    local seen = {}
    prompt:OnProgress(function(_, progress)
        seen[#seen + 1] = progress
    end)

    self.mock.ticks(2)
    self:Record(prompt).progress = 0.5
    self.mock.ticks(2)
    self:Record(prompt).progress = 0.75
    self.mock.ticks(2)

    lu.assertEquals(seen, { 0.0, 0.5, 0.75 })
end

function TestLibraryPrompts:test_a_failing_handler_does_not_stop_the_loop_or_the_other_handlers()
    local prompt = self:Make("Hold", { autoFillMs = 4000 })
    local later = 0
    prompt:OnDone(function()
        error("handler failed")
    end)
    prompt:OnDone(function()
        later = later + 1
    end)

    self:Record(prompt).completed = true
    self.mock.ticks(3)
    self:Record(prompt).completed = true
    self.mock.ticks(3)

    lu.assertEquals(later, 2)
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "A prompt's handler failed"), 2)
end

function TestLibraryPrompts:test_OnGone_is_called_once_when_the_game_deletes_the_prompt()
    local prompt = self:Make("Press")
    local gone = 0
    prompt:OnGone(function(given)
        lu.assertIs(given, prompt)
        gone = gone + 1
    end)
    self.mock.invalidatePrompt(prompt:GetHandle())

    self.mock.ticks(4)

    lu.assertEquals(gone, 1)
    lu.assertIsFalse(prompt:IsValid())
    lu.assertIsNil(prompt:Poll())
    lu.assertIsFalse(prompt:IsDone())
    lu.assertIsFalse(prompt:IsHeld())
    lu.assertIsFalse(prompt:IsPressed())
    lu.assertEquals(prompt:GetProgress(), 0.0)
end

function TestLibraryPrompts:test_a_gone_prompt_ignores_the_setters()
    local prompt = self:Make("Press")
    local handle = prompt:GetHandle()
    self.mock.invalidatePrompt(handle)

    prompt:SetText("x")
    prompt:SetVisible(false)
    prompt:SetEnabled(false)
    prompt:SetUrgent(true)
    prompt:SetTag("T")
    prompt:Restart()

    lu.assertIsNil(self.mock.prompts[handle].tag)
    lu.assertIsNil(self.mock.prompts[handle].urgent)
end

function TestLibraryPrompts:test_the_handlers_are_chained()
    local prompt = self:Make("Hold")

    lu.assertIs(prompt:OnDone(function() end), prompt)
    lu.assertIs(prompt:OnFail(function() end), prompt)
    lu.assertIs(prompt:OnProgress(function() end), prompt)
    lu.assertIs(prompt:OnGone(function() end), prompt)
end

-- ===================================================================
-- Delete and cleanup
-- ===================================================================

function TestLibraryPrompts:test_Delete_removes_the_prompt_without_telling_OnGone()
    local prompt = self:Make("Press")
    local handle = prompt:GetHandle()
    local gone = 0
    prompt:OnGone(function()
        gone = gone + 1
    end)

    prompt:Delete()
    prompt:Delete()
    self.mock.ticks(3)

    lu.assertIsTrue(self.mock.prompts[handle].deleted)
    lu.assertIsNil(prompt:GetHandle())
    lu.assertEquals(gone, 0)
end

function TestLibraryPrompts:test_Prompts_Delete_takes_an_object_a_handle_or_nothing()
    local prompt = self:Make("Press")
    local handle = self:Call(function(Prompts)
        return Prompts.Create("INPUT_CONTEXT_A", "Handle", { press = true })
    end)

    self:Call(function(Prompts)
        Prompts.Delete(prompt)
        Prompts.Delete(handle)
        Prompts.Delete(nil)
    end)

    lu.assertIsTrue(self.mock.prompts[handle].deleted)
    lu.assertIsNil(prompt:GetHandle())
end

function TestLibraryPrompts:test_List_describes_the_prompts_that_exist()
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Camp" })
    end)
    local first = self:Make("Press", { group = group })
    self:Make("Hold", { visible = false })

    local rows = self:Call(function(Prompts)
        return Prompts.List()
    end)

    lu.assertEquals(#rows, 2)
    lu.assertEquals(rows[1].handle, first:GetHandle())
    lu.assertEquals(rows[1].kind, "press")
    lu.assertEquals(rows[1].control, Joaat.Hash("INPUT_CONTEXT_A"))
    lu.assertEquals(rows[1].group, unsigned("PROMPT_TEST_GROUP"))
    lu.assertIsTrue(rows[1].visible)
    lu.assertEquals(rows[2].kind, "hold")
    lu.assertIsFalse(rows[2].visible)
end

function TestLibraryPrompts:test_the_prompts_of_a_resource_are_deleted_when_it_stops()
    self:Make("Hold")
    local group = self:Call(function(Prompts)
        return Prompts.Group("PROMPT_TEST_GROUP", { title = "Camp" })
    end)
    group:Show(true)
    local handle, tracked = self:Call(function(Prompts, lib)
        local created = Prompts.Create("INPUT_CONTEXT_B", "Created", { press = true })
        local direct = lib.Natives.UiPrompt.RegisterBegin()
        lib.Natives.UiPrompt.RegisterEnd(direct)
        return created, Prompts.Track(direct)
    end)

    self.mock.stop("native-emotes")

    lu.assertIsTrue(self.mock.prompts[handle].deleted)
    lu.assertIsTrue(self.mock.prompts[tracked].deleted)
    for _, record in ipairs(self.mock.prompts) do
        lu.assertIsTrue(record.deleted)
    end

    self.mock.promptGroups = {}
    self.mock.ticks(3)
    lu.assertEquals(#self.mock.promptGroups, 0)
end

function TestLibraryPrompts:test_a_deleted_handle_is_not_deleted_again_at_the_stop()
    local handle = self:Call(function(Prompts)
        local created = Prompts.Create("INPUT_CONTEXT_B", "Created", { press = true })
        Prompts.Delete(created)
        return created
    end)
    local deletes = 0
    local delete = self.mock.globals.UiPromptDelete
    self.mock.globals.UiPromptDelete = function(id)
        deletes = deletes + 1
        return delete(id)
    end

    self.mock.stop("native-emotes")

    lu.assertEquals(deletes, 0)
    lu.assertIsTrue(self.mock.prompts[handle].deleted)
end

function TestLibraryPrompts:test_another_resources_prompts_are_left_when_one_stops()
    local other = Lib.Call(self.mock, "native-hud", function(lib)
        return lib.Prompts.Press("INPUT_CONTEXT_A", "Other")
    end)

    self.mock.stop("native-emotes")

    lu.assertIsNil(self.mock.prompts[other:GetHandle()].deleted)
end

-- ===================================================================
-- Create
-- ===================================================================

function TestLibraryPrompts:test_Create_still_applies_its_settings_in_the_game_order()
    local handle = self:Call(function(Prompts)
        return Prompts.Create("INPUT_CONTEXT_A", "Created", {
            type = 0,
            priority = 3,
            transportMode = 0,
            standardizedHold = "SHORT_TIMED_EVENT",
            attributes = { 14, 18 },
            group = "PROMPT_TEST_GROUP",
            groupPage = 1,
            enabled = false,
            visible = false,
        })
    end)

    local record = self.mock.prompts[handle]
    lu.assertEquals(record.control, CONTROL)
    lu.assertEquals(record.mode, "hold")
    lu.assertEquals(record.attributes, { [14] = true, [18] = true })
    lu.assertEquals(record.group, unsigned("PROMPT_TEST_GROUP"))
    lu.assertEquals(record.tab, 1)
    lu.assertIsFalse(record.enabled)
    lu.assertIsFalse(record.visible)
end

function TestLibraryPrompts:test_Create_takes_a_hold_time_and_the_hash_of_a_control()
    local handle = self:Call(function(Prompts)
        return Prompts.Create(Joaat.Hash("INPUT_CONTEXT_A"), "Held", { holdMode = 900 })
    end)

    lu.assertEquals(self.mock.prompts[handle].hold, 900)
    lu.assertEquals(self.mock.prompts[handle].control, CONTROL)
end

function TestLibraryPrompts:test_SetText_and_HasHoldCompleted_work_on_a_handle()
    local handle = self:Call(function(Prompts)
        return Prompts.Create("INPUT_CONTEXT_A", "Held", { standardizedHold = "SHORT_TIMED_EVENT" })
    end)

    local completed = self:Call(function(Prompts)
        Prompts.SetText(handle, "Again")
        return Prompts.HasHoldCompleted(handle)
    end)

    lu.assertEquals(self.mock.varText[self.mock.prompts[handle].text], "Again")
    lu.assertIsFalse(completed)
end

os.exit(lu.LuaUnit.run())
