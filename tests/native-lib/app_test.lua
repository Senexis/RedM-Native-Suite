-- Integration tests for native-lib's App and AppSession in a resource, run
-- against the mock: launches the game decides on, and sessions with their
-- open loop, close reasons and the game's own launches

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

TestLibraryApp = {}

function TestLibraryApp:setUp()
    self.mock = Lib.Start()
    self.state = self.mock.GetApp("hud_quick_select")
end

function TestLibraryApp:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Launches hud_quick_select in a thread of native-emotes.
---@return table result launched and result once the launch answers.
function TestLibraryApp:Launch()
    local result = {}
    self.mock.spawn("native-emotes", function()
        result.launched, result.result = Lib.Get(self.mock, "native-emotes").App.Launch("hud_quick_select", "entry")
    end)
    return result
end

function TestLibraryApp:test_Launch_waits_while_app_is_closing()
    self.state.closing = 5

    local result = self:Launch()
    self.mock.ticks(3)

    lu.assertNil(result.launched)
end

function TestLibraryApp:test_Launch_launches_once_app_can()
    self.state.closing = 5

    local result = self:Launch()
    self.mock.ticks(8)

    lu.assertEquals(result, { launched = true, result = 0 })
end

function TestLibraryApp:test_IsRunning_returns_true_when_launched()
    self:Launch()
    self.mock.ticks(2)

    local running = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.App.IsRunning("hud_quick_select")
    end)

    lu.assertTrue(running)
end

function TestLibraryApp:test_Close_closes_app()
    self:Launch()
    self.mock.ticks(2)

    local running = Lib.Call(self.mock, "native-emotes", function(lib)
        lib.App.Close("hud_quick_select")
        return lib.App.IsRunning("hud_quick_select")
    end)

    lu.assertFalse(running)
end

function TestLibraryApp:test_Launch_answers_at_once_when_launch_fails()
    self.state.launchResult = 2

    local result = self:Launch()
    self.mock.ticks(2)

    lu.assertEquals(result, { launched = false, result = 2 })
end

function TestLibraryApp:test_Launch_gives_up_after_launchWaitMs_when_blocked()
    self.state.launchResult = 1

    local result = self:Launch()
    self.mock.ticks(250)

    lu.assertEquals(result, { launched = false, result = 1 })
end

function TestLibraryApp:test_IsAnyRunning_returns_false_when_nothing_launched()
    local running = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.App.IsAnyRunning()
    end)

    lu.assertFalse(running)
end

function TestLibraryApp:test_IsAnyRunning_returns_true_when_launched()
    self:Launch()
    self.mock.ticks(2)

    local running = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.App.IsAnyRunning()
    end)

    lu.assertTrue(running)
end

function TestLibraryApp:test_IsAnyActive_follows_launched_app()
    self:Launch()
    self.mock.ticks(2)
    local before = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.App.IsAnyActive()
    end)

    self.state.active = false
    local after = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.App.IsAnyActive()
    end)

    lu.assertTrue(before)
    lu.assertFalse(after)
end

function TestLibraryApp:test_GetCurrentActivity_returns_unsigned_hash_of_page()
    self.state.activity = self.mock.joaat("ABILITIES_MENU_LOADOUT")

    local activity = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.App.GetCurrentActivity("hud_quick_select")
    end)

    lu.assertEquals(activity, self.mock.u32(self.mock.joaat("ABILITIES_MENU_LOADOUT")))
end

function TestLibraryApp:test_GetCurrentActivity_returns_0_when_app_has_no_page()
    local activity = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.App.GetCurrentActivity("hud_quick_select")
    end)

    lu.assertEquals(activity, 0)
end

TestLibraryAppSession = {}

function TestLibraryAppSession:setUp()
    self.mock = Lib.Start()
    self.state = self.mock.GetApp("stats_menu")
    self.finished = {}
    self.frames = 0
    self.worldFrames = 0
    self.adopted = 0
    self.lib = Lib.Get(self.mock, "native-emotes")
    self.session = Lib.Call(self.mock, "native-emotes", function(lib)
        local session
        session = lib.AppSession.Create({
            name = "test session",
            app = "stats_menu",
            onFrame = function()
                self.frames = self.frames + 1
            end,
            onWorldFrame = function(held)
                self.worldFrames = self.worldFrames + 1
                self.held = held
            end,
            onFinish = function(reason)
                self.finished[#self.finished + 1] = reason
            end,
            adopt = function()
                self.adopted = self.adopted + 1
                session:Begin(lib.Interrupts.GetEnabled(false))
            end,
        })
        return session
    end)
end

function TestLibraryAppSession:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Launches stats_menu and begins the session in a thread, then runs frames.
---@param body function? Runs in the thread after Begin.
---@param frames integer? The frames to run; 3 when nil.
function TestLibraryAppSession:Open(body, frames)
    self.mock.spawn("native-emotes", function()
        self.lib.App.Launch("stats_menu")
        self.session:Begin(self.lib.Interrupts.GetEnabled(false))
        if body then
            body()
        end
    end)
    self.mock.ticks(frames or 3)
end

--- Calls a method of the session as native-emotes.
---@param method string
---@param ... any Its arguments.
---@return any ... What it returns.
function TestLibraryAppSession:CallSession(method, ...)
    local arguments = table.pack(...)
    return Lib.Call(self.mock, "native-emotes", function()
        return self.session[method](self.session, table.unpack(arguments, 1, arguments.n))
    end)
end

function TestLibraryAppSession:test_Begin_opens_session()
    self:Open()

    lu.assertTrue(self:CallSession("IsOpen"))
end

function TestLibraryAppSession:test_Begin_runs_onFrame_each_frame()
    self:Open()

    lu.assertTrue(self.frames > 0)
end

function TestLibraryAppSession:test_Close_returns_true_when_open()
    self:Open()

    lu.assertTrue(self:CallSession("Close", "first"))
end

function TestLibraryAppSession:test_GetCloseReason_returns_first_reason()
    self:Open()

    self:CallSession("Close", "first")
    self:CallSession("Close", "second")

    lu.assertEquals(self:CallSession("GetCloseReason"), "first")
end

function TestLibraryAppSession:test_Close_runs_onFinish_with_reason()
    self:Open()

    self:CallSession("Close", "first")
    self.mock.ticks(2)

    lu.assertEquals(self.finished, { "first" })
end

function TestLibraryAppSession:test_Close_closes_app()
    self:Open()

    self:CallSession("Close", "first")
    self.mock.ticks(2)

    lu.assertFalse(self.state.running)
end

function TestLibraryAppSession:test_Close_returns_false_when_nothing_is_open()
    self:Open()
    self:CallSession("Close", "first")
    self.mock.ticks(2)

    lu.assertFalse(self:CallSession("Close", "late"))
end

function TestLibraryAppSession:test_finishes_with_back_when_app_stops_running()
    self:Open()

    self.state.running = false
    self.mock.ticks(2)

    lu.assertEquals(self.finished, { "back" })
end

function TestLibraryAppSession:test_finishes_with_disabled_when_suite_uis_go_off()
    self:Open(function()
        self.lib.Interrupts.Disable()
    end, 4)

    lu.assertEquals(self.finished, { "disabled" })
end

function TestLibraryAppSession:test_adopts_app_game_launched_once()
    self.mock.ticks(10)

    self.state.running = true
    self.mock.ticks(10)

    lu.assertEquals(self.adopted, 1)
end

function TestLibraryAppSession:test_opens_session_for_adopted_app()
    self.mock.ticks(10)

    self.state.running = true
    self.mock.ticks(10)

    lu.assertTrue(self:CallSession("IsOpen"))
end

function TestLibraryAppSession:test_CloseNow_finishes_with_stopped_at_once()
    self:Open()

    self:CallSession("CloseNow")

    lu.assertEquals(self.finished, { "stopped" })
end

function TestLibraryAppSession:test_CloseNow_closes_app()
    self:Open()

    self:CallSession("CloseNow")

    lu.assertFalse(self.state.running)
end

--- Stops the app under another app that took the screen: not running, still active.
function TestLibraryAppSession:TakeOver()
    self.state.running = false
    self.state.takenOver = true
end

function TestLibraryAppSession:test_stays_open_while_app_is_taken_over()
    self:Open()

    self:TakeOver()
    self.mock.ticks(120)

    lu.assertTrue(self:CallSession("IsOpen"))
    lu.assertEquals(self.finished, {})
end

function TestLibraryAppSession:test_drives_app_again_after_takeover()
    self:Open()
    self:TakeOver()
    self.mock.ticks(120)

    self.state.takenOver = nil
    self.state.running = true
    self.mock.ticks(2)
    local frames = self.frames
    self.mock.ticks(5)

    lu.assertTrue(self:CallSession("IsOpen"))
    lu.assertEquals(self.frames, frames + 5)
    lu.assertEquals(self.finished, {})
end

function TestLibraryAppSession:test_finishes_with_back_when_game_closes_taken_over_app()
    self:Open()
    self:TakeOver()
    self.mock.ticks(20)

    self.state.takenOver = nil
    self.mock.ticks(2)

    lu.assertEquals(self.finished, { "back" })
end

function TestLibraryAppSession:test_finishes_when_app_stops_running_and_is_not_active()
    self:Open()

    self.state.running = false
    self.state.active = false
    self.mock.ticks(2)

    lu.assertEquals(self.finished, { "back" })
end

function TestLibraryAppSession:test_close_asked_during_takeover_closes_app_when_it_returns()
    self:Open()
    self:TakeOver()
    self.mock.ticks(20)

    self:CallSession("Close", "script")
    self.mock.ticks(2)
    self.state.takenOver = nil
    self.state.running = true
    self.state.active = true
    self.mock.ticks(80)

    lu.assertEquals(self.finished, { "script" })
    lu.assertFalse(self.state.running)
end

function TestLibraryAppSession:test_skips_onFrame_during_takeover()
    self:Open()
    self:TakeOver()
    self.mock.ticks(2)
    local frames = self.frames

    self.mock.ticks(10)

    lu.assertEquals(self.frames, frames)
end

function TestLibraryAppSession:test_runs_onWorldFrame_during_takeover()
    self:Open()
    self:TakeOver()
    self.mock.ticks(2)
    local frames = self.worldFrames

    self.mock.ticks(10)

    lu.assertEquals(self.worldFrames, frames + 10)
    lu.assertTrue(self.held)
end

function TestLibraryAppSession:test_runs_onWorldFrame_while_app_runs()
    self:Open()
    local frames = self.worldFrames

    self.mock.ticks(5)

    lu.assertEquals(self.worldFrames, frames + 5)
    lu.assertFalse(self.held)
end

-- The app and channel of the stale event tests
local STALE_APP <const> = "FAST_TRAVEL_MENU"
local STALE_CHANNEL <const> = "FAST_TRAVEL_MENU"

TestLibraryStaleEvents = {}

function TestLibraryStaleEvents:setUp()
    self.mock = Lib.Start()
    self.state = self.mock.GetApp(STALE_APP)
    self.lib = Lib.Get(self.mock, "native-emotes")
    self.events = {}
    self.finished = {}
    self.session = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.AppSession.Create({
            name = "stale test",
            app = STALE_APP,
            channel = STALE_CHANNEL,
            onEvent = function(event)
                self.events[#self.events + 1] = event.hash
            end,
            onFinish = function(reason)
                self.finished[#self.finished + 1] = reason
            end,
        })
    end)
end

function TestLibraryStaleEvents:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Posts a travel event to the channel.
function TestLibraryStaleEvents:PostTravel()
    self.mock.PostUiEvent(STALE_CHANNEL, { event = "ITEM_SELECTED", hash = "travel" })
end

--- Counts the events waiting on the channel.
---@return integer
function TestLibraryStaleEvents:Pending()
    return #(self.mock.uiChannels[self.mock.globals.joaat(STALE_CHANNEL)] or {})
end

--- Launches the app and begins the session in a thread, then runs frames.
function TestLibraryStaleEvents:Open()
    self.mock.spawn("native-emotes", function()
        self.lib.App.Launch(STALE_APP)
        self.session:Begin(self.lib.Interrupts.GetEnabled(false))
    end)
    self.mock.ticks(3)
end

function TestLibraryStaleEvents:test_Clear_drops_every_pending_event()
    self:PostTravel()
    self:PostTravel()

    local count = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.UiEvents.Clear(STALE_CHANNEL)
    end)

    lu.assertEquals(count, 2)
    lu.assertEquals(self:Pending(), 0)
end

function TestLibraryStaleEvents:test_Launch_clears_channel_named_for_app()
    self:PostTravel()

    self:Open()

    lu.assertEquals(self:Pending(), 0)
end

function TestLibraryStaleEvents:test_session_does_not_act_on_event_queued_before_open()
    self:PostTravel()

    self:Open()

    lu.assertEquals(self.events, {})
end

function TestLibraryStaleEvents:test_session_acts_on_event_posted_while_open()
    self:Open()

    self:PostTravel()
    self.mock.ticks(2)

    lu.assertEquals(#self.events, 1)
end

function TestLibraryStaleEvents:test_ClearEvents_leaves_other_apps_channels()
    self.mock.PostUiEvent("OTHER_CHANNEL", { event = "ITEM_SELECTED", hash = "travel" })

    Lib.Call(self.mock, "native-emotes", function(lib)
        lib.App.ClearEvents(STALE_APP)
    end)

    lu.assertEquals(#self.mock.uiChannels[self.mock.globals.joaat("OTHER_CHANNEL")], 1)
end

function TestLibraryStaleEvents:test_drops_events_of_app_closed_from_outside()
    self:Open()

    self.state.running = false
    self:PostTravel()
    self.mock.ticks(2)

    lu.assertEquals(self.events, {})
    lu.assertEquals(self.finished, { "back" })
end

function TestLibraryStaleEvents:test_next_open_does_not_act_on_event_of_app_closed_from_outside()
    self:Open()
    self.state.running = false
    self.mock.ticks(2)
    -- The app runs on unseen and posts an event, then is closed from outside
    self:PostTravel()
    self.mock.ticks(80)

    self:Open()
    self.mock.ticks(2)

    lu.assertEquals(self.events, {})
end

function TestLibraryStaleEvents:test_drops_events_during_takeover_and_acts_on_events_after_resume()
    self:Open()
    self.state.running = false
    self.state.takenOver = true
    self:PostTravel()
    self.mock.ticks(20)

    lu.assertEquals(self.events, {})

    self.state.takenOver = nil
    self.state.running = true
    self.mock.ticks(2)
    self:PostTravel()
    self.mock.ticks(2)

    lu.assertEquals(#self.events, 1)
    lu.assertTrue(self:CallSession("IsOpen"))
end

function TestLibraryStaleEvents:test_reopened_session_keeps_its_app()
    self:Open()
    self.state.running = false
    self.mock.ticks(2)

    self:Open()
    self.mock.ticks(100)

    lu.assertTrue(self.state.running)
    lu.assertTrue(self:CallSession("IsOpen"))
end

--- Calls a method of the session as native-emotes.
---@param method string
---@return any result
function TestLibraryStaleEvents:CallSession(method)
    return Lib.Call(self.mock, "native-emotes", function()
        return self.session[method](self.session)
    end)
end

os.exit(lu.LuaUnit.run())
