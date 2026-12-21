-- Integration tests for native-lib's Interrupts in suite resources, run
-- against the mock: the checks that keep a UI from opening or close it, each
-- on, open only, close only or off, their texts, and turning every suite UI
-- off

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- A table of checks over the menu config, as a menu's own over its shop's
local OVERRIDES <const> = {
    crouching = true,
    looting = true,
    apps = { "abilities" },
    bogus = "maybe",
}

TestLibraryInterrupts = {}

function TestLibraryInterrupts:setUp()
    self.mock = Lib.Start()
    self.mock.ticks(1)
end

function TestLibraryInterrupts:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Interrupts.
---@param body function Gets Interrupts.
---@return any ... What body returns.
function TestLibraryInterrupts:CallInterrupts(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Interrupts)
    end)
end

--- Gets the reason a UI can't open, with the config's checks or a table over
--- them.
---@param overrides table? Checks over the config's.
---@return string? reason
function TestLibraryInterrupts:GetReason(overrides)
    return self:CallInterrupts(function(Interrupts)
        return Interrupts.GetReason(1, Interrupts.GetEnabled(nil, overrides))
    end)
end

--- Starts watching with the config's checks.
---@return table watch
function TestLibraryInterrupts:Watch()
    return self:CallInterrupts(function(Interrupts)
        return Interrupts.Watch(Interrupts.GetEnabled())
    end)
end

--- Checks a watch after the watch interval.
---@param watch table
---@return string? reason
function TestLibraryInterrupts:Check(watch)
    self.mock.time = self.mock.time + 200
    return self:CallInterrupts(function(Interrupts)
        return Interrupts.Check(watch)
    end)
end

--- Reads the English text of a reason.
---@param reason string
---@return string? text
function TestLibraryInterrupts:GetReasonText(reason)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        local text = lib.Interrupts.GetReasonText(reason)
        return text and lib.Text.ToString(text)
    end)
end

function TestLibraryInterrupts:test_Check_returns_nil_when_nothing_happened()
    local watch = self:Watch()

    local reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.Check(watch)
    end)

    lu.assertNil(reason)
end

function TestLibraryInterrupts:test_Check_returns_damage_when_player_is_hurt()
    local watch = self:Watch()
    self.mock.ticks(1)

    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", { 1, 0, 0, 0, 0, 0, 0, 0, 0 })
    local reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.Check(watch)
    end)

    lu.assertEquals(reason, "damage")
end

function TestLibraryInterrupts:test_GetReason_returns_dead_when_player_is_dead()
    self.mock.ped.dead = true

    lu.assertEquals(self:GetReason(), "dead")
end

function TestLibraryInterrupts:test_GetReason_returns_nil_when_every_check_is_off()
    self.mock.ped.dead = true

    local reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.GetReason(1, Interrupts.GetEnabled(false))
    end)

    lu.assertNil(reason)
end

function TestLibraryInterrupts:test_GetReason_returns_nil_when_resource_turns_check_off()
    self.mock.ped.dead = true

    lu.assertNil(self:GetReason({ dead = false }))
end

function TestLibraryInterrupts:test_GetEnabled_gives_config_open_only_check()
    local enabled = self:CallInterrupts(function(Interrupts)
        return Interrupts.GetEnabled()
    end)

    lu.assertEquals(enabled.inspecting, "open")
end

function TestLibraryInterrupts:test_GetEnabled_gives_config_close_only_check()
    local enabled = self:CallInterrupts(function(Interrupts)
        return Interrupts.GetEnabled()
    end)

    lu.assertEquals(enabled.fade, "close")
end

function TestLibraryInterrupts:test_GetEnabled_gives_config_check_off()
    local enabled = self:CallInterrupts(function(Interrupts)
        return Interrupts.GetEnabled()
    end)

    lu.assertFalse(enabled.crouching)
end

function TestLibraryInterrupts:test_GetEnabled_turns_check_on_over_config()
    local enabled = self:CallInterrupts(function(Interrupts)
        return Interrupts.GetEnabled(nil, OVERRIDES)
    end)

    lu.assertTrue(enabled.crouching)
    lu.assertTrue(enabled.looting)
end

function TestLibraryInterrupts:test_GetEnabled_leaves_out_unknown_mode()
    local enabled = self:CallInterrupts(function(Interrupts)
        return Interrupts.GetEnabled(nil, OVERRIDES)
    end)

    lu.assertNil(enabled.bogus)
end

function TestLibraryInterrupts:test_GetEnabled_gives_apps_listed()
    local enabled = self:CallInterrupts(function(Interrupts)
        return Interrupts.GetEnabled(nil, OVERRIDES)
    end)

    lu.assertEquals(enabled.apps, { "abilities" })
end

function TestLibraryInterrupts:test_GetReason_returns_crouching_when_check_is_on()
    self.mock.globals.GetPedCrouchMovement = function()
        return true
    end

    lu.assertEquals(self:GetReason(OVERRIDES), "crouching")
end

function TestLibraryInterrupts:test_GetReason_ignores_crouching_when_check_is_off()
    self.mock.globals.GetPedCrouchMovement = function()
        return true
    end

    lu.assertNil(self:GetReason())
end

function TestLibraryInterrupts:test_GetReason_returns_app_when_listed_app_runs()
    self.mock.GetApp("abilities").running = true

    lu.assertEquals(self:GetReason(OVERRIDES), "app")
end

function TestLibraryInterrupts:test_GetReason_ignores_apps_when_none_is_listed()
    self.mock.GetApp("abilities").running = true

    lu.assertNil(self:GetReason())
end

function TestLibraryInterrupts:test_GetReason_returns_restrained_when_hogtied()
    self.mock.globals.IsPedHogtied = function()
        return true
    end

    lu.assertEquals(self:GetReason(), "restrained")
end

function TestLibraryInterrupts:test_GetReason_returns_open_only_check()
    self.mock.globals.IsPedRunningInspectionTask = function()
        return true
    end

    lu.assertEquals(self:GetReason(), "inspecting")
end

function TestLibraryInterrupts:test_Check_never_closes_for_open_only_check()
    local watch = self:Watch()

    self.mock.globals.IsPedRunningInspectionTask = function()
        return true
    end

    lu.assertNil(self:Check(watch))
end

function TestLibraryInterrupts:test_GetReason_ignores_close_only_check()
    self.mock.faded = true

    lu.assertNil(self:GetReason())
end

function TestLibraryInterrupts:test_Check_closes_for_close_only_check()
    local watch = self:Watch()

    self.mock.faded = true

    lu.assertEquals(self:Check(watch), "fade")
end

function TestLibraryInterrupts:test_GetReasonText_returns_reason_text()
    lu.assertEquals(self:GetReasonText("crouching"), "You can't use this while crouching.")
end

function TestLibraryInterrupts:test_GetReasonText_returns_generic_text_for_app()
    lu.assertEquals(self:GetReasonText("app"), "You can't use this right now.")
end

function TestLibraryInterrupts:test_GetReasonText_returns_nil_when_player_cannot_see_reason()
    lu.assertNil(self:GetReasonText("cinematic"))
end

TestLibraryInterruptsOpening = {}

function TestLibraryInterruptsOpening:setUp()
    self.mock = Lib.Start()
    require("mocks.feed").Install(self.mock)
    self.mock.ticks(1)
end

function TestLibraryInterruptsOpening:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Interrupts.
---@param body function Gets Interrupts.
---@return any ... What body returns.
function TestLibraryInterruptsOpening:CallInterrupts(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Interrupts)
    end)
end

--- Gets the notices the player was shown: the text and how long each shows.
---@return table[] notices { text, durationMs }
function TestLibraryInterruptsOpening:GetNotices()
    local notices = {}
    for _, post in ipairs(self.mock.feedPosts) do
        notices[#notices + 1] = { self.mock.varText[post.display[2]], post.data[1] }
    end

    return notices
end

function TestLibraryInterruptsOpening:test_Notify_shows_text_for_4_seconds_by_default()
    self:CallInterrupts(function(Interrupts)
        Interrupts.Notify("Hello")
    end)

    lu.assertEquals(self:GetNotices(), { { "Hello", 4000 } })
end

function TestLibraryInterruptsOpening:test_Notify_takes_duration_given()
    self:CallInterrupts(function(Interrupts)
        Interrupts.Notify("Hello", 1500.0)
    end)

    lu.assertEquals(self:GetNotices(), { { "Hello", 1500 } })
end

function TestLibraryInterruptsOpening:test_ShowReason_tells_player_the_reasons_text()
    self:CallInterrupts(function(Interrupts)
        Interrupts.ShowReason("crouching", 2000)
    end)

    lu.assertEquals(self:GetNotices(), { { "You can't use this while crouching.", 2000 } })
end

function TestLibraryInterruptsOpening:test_ShowReason_tells_nothing_when_player_cannot_see_reason()
    self:CallInterrupts(function(Interrupts)
        Interrupts.ShowReason("cinematic")
    end)

    lu.assertEquals(self:GetNotices(), {})
end

function TestLibraryInterruptsOpening:test_CheckOpen_returns_no_reason_and_checks_when_nothing_holds()
    local reason, enabled = self:CallInterrupts(function(Interrupts)
        return Interrupts.CheckOpen()
    end)

    lu.assertNil(reason)
    lu.assertEquals(enabled.dead, true)
end

function TestLibraryInterruptsOpening:test_CheckOpen_returns_reason_that_holds()
    self.mock.ped.dead = true

    local reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.CheckOpen()
    end)

    lu.assertEquals(reason, "dead")
end

function TestLibraryInterruptsOpening:test_CheckOpen_takes_option_over_config()
    self.mock.ped.dead = true

    local reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.CheckOpen({ dead = false })
    end)

    lu.assertNil(reason)
end

function TestLibraryInterruptsOpening:test_Admit_returns_checks_without_a_watch_when_ui_may_open()
    local enabled, reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.Admit()
    end)

    lu.assertNotNil(enabled.apps)
    lu.assertNil(enabled.enabled)
    lu.assertNil(reason)
end

function TestLibraryInterruptsOpening:test_Admit_tells_player_why_when_a_check_holds()
    self.mock.ped.dead = true

    local enabled, reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.Admit(nil, 3000)
    end)

    lu.assertNil(enabled)
    lu.assertEquals(reason, "dead")
    lu.assertEquals(self:GetNotices()[1][2], 3000)
end

function TestLibraryInterruptsOpening:test_Start_returns_watch_when_ui_may_open()
    local watch, reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.Start()
    end)

    lu.assertNotNil(watch.enabled)
    lu.assertNil(reason)
end

function TestLibraryInterruptsOpening:test_Start_tells_player_why_when_a_check_holds()
    self.mock.ped.dead = true

    local watch, reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.Start(nil, 3000)
    end)

    lu.assertNil(watch)
    lu.assertEquals(reason, "dead")
    lu.assertEquals(#self:GetNotices(), 1)
    lu.assertEquals(self:GetNotices()[1][2], 3000)
end

function TestLibraryInterruptsOpening:test_Start_tells_nothing_when_option_is_false()
    self.mock.ped.dead = true

    local watch = self:CallInterrupts(function(Interrupts)
        return Interrupts.Start(false)
    end)

    lu.assertNotNil(watch)
    lu.assertEquals(self:GetNotices(), {})
end

function TestLibraryInterruptsOpening:test_Start_refuses_with_disabled_and_tells_player_when_uis_are_off()
    Lib.Call(self.mock, "native-hud", function(lib)
        lib.Interrupts.Disable("Cutscene")
    end)

    local watch, reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.Start()
    end)

    lu.assertNil(watch)
    lu.assertEquals(reason, "disabled")
    lu.assertEquals(self:GetNotices()[1][1], "Cutscene")
end

function TestLibraryInterruptsOpening:test_Start_refuses_without_telling_when_uis_are_off_and_option_is_false()
    Lib.Call(self.mock, "native-hud", function(lib)
        lib.Interrupts.Disable("Cutscene")
    end)

    local watch, reason = self:CallInterrupts(function(Interrupts)
        return Interrupts.Start(false)
    end)

    lu.assertNil(watch)
    lu.assertEquals(reason, "disabled")
    lu.assertEquals(self:GetNotices(), {})
end

--- Polls a holder that opened with a watch, after the player died.
---@param holder table The holder, without its watch.
function TestLibraryInterruptsOpening:PollAfterDeath(holder)
    self:CallInterrupts(function(Interrupts)
        holder.watch = Interrupts.Watch(Interrupts.GetEnabled())
    end)
    self.mock.time = self.mock.time + 200
    self.mock.ped.dead = true
    self:CallInterrupts(function(Interrupts)
        Interrupts.Poll(holder)
    end)
end

function TestLibraryInterruptsOpening:test_Poll_keeps_reason_as_close_reason_and_tells_player()
    local holder = { notify = true }

    self:PollAfterDeath(holder)

    lu.assertEquals(holder.closeReason, "dead")
    lu.assertEquals(#self:GetNotices(), 1)
end

function TestLibraryInterruptsOpening:test_Poll_tells_nothing_when_holder_does_not_notify()
    local holder = { notify = false }

    self:PollAfterDeath(holder)

    lu.assertEquals(holder.closeReason, "dead")
    lu.assertEquals(self:GetNotices(), {})
end

function TestLibraryInterruptsOpening:test_Poll_leaves_a_close_reason_already_set()
    local holder = { notify = true, closeReason = "player" }

    self:PollAfterDeath(holder)

    lu.assertEquals(holder.closeReason, "player")
    lu.assertEquals(self:GetNotices(), {})
end

function TestLibraryInterruptsOpening:test_Poll_does_nothing_when_holder_has_no_watch()
    local holder = { notify = true }

    self:CallInterrupts(function(Interrupts)
        Interrupts.Poll(holder)
    end)

    lu.assertNil(holder.closeReason)
end

TestLibraryDisable = {}

function TestLibraryDisable:setUp()
    self.mock = Lib.Start()
    self.disabledWith = {}
    Lib.Call(self.mock, "native-hud", function(lib)
        lib.Interrupts.OnDisable = function(text)
            self.disabledWith[#self.disabledWith + 1] = text
        end
    end)
end

function TestLibraryDisable:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Checks whether the suite's UIs are off, as a resource.
---@param resource string
---@return boolean disabled
---@return string? text
function TestLibraryDisable:IsDisabled(resource)
    return Lib.Call(self.mock, resource, function(lib)
        return lib.Interrupts.IsDisabled()
    end)
end

--- Turns the suite's UIs off as native-emotes.
function TestLibraryDisable:Disable()
    Lib.Call(self.mock, "native-emotes", function(lib)
        lib.Interrupts.Disable("Cutscene")
    end)
end

function TestLibraryDisable:test_Disable_turns_uis_off_for_other_resources()
    self:Disable()

    local disabled, text = self:IsDisabled("native-hud")

    lu.assertTrue(disabled)
    lu.assertEquals(text, "Cutscene")
end

function TestLibraryDisable:test_Disable_runs_OnDisable_with_reason()
    self:Disable()

    lu.assertEquals(self.disabledWith, { "Cutscene" })
end

function TestLibraryDisable:test_Enable_turns_uis_on_again()
    self:Disable()

    Lib.Call(self.mock, "native-emotes", function(lib)
        lib.Interrupts.Enable()
    end)

    lu.assertFalse(self:IsDisabled("native-hud"))
end

function TestLibraryDisable:test_turns_uis_on_when_resource_that_disabled_them_stops()
    Lib.Call(self.mock, "native-hud", function(lib)
        lib.Interrupts.Disable()
    end)

    self.mock.stop("native-hud")

    lu.assertFalse(self:IsDisabled("native-emotes"))
end

os.exit(lu.LuaUnit.run())
