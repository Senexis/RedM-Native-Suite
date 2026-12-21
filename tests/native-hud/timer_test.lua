-- Integration tests for native-hud's timer, countdown and pulse, run against
-- the mock: countdowns, pauses, the end callback, count ups, the network
-- clock, and icons whose texture dictionary doesn't exist

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

--- Calls a method of the test's HUD as hud-first.
---@param self table The test class's instance.
---@param method string
---@param ... any Its arguments.
---@return any ... What it returns.
local function callHud(self, method, ...)
    local arguments = table.pack(...)
    return Hud.Call(self.mock, "hud-first", function()
        return self.hud[method](self.hud, table.unpack(arguments, 1, arguments.n))
    end)
end

TestHudCountdown = {}

function TestHudCountdown:setUp()
    self.mock = Hud.Start()
    self.ended = 0
    self.hud = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show({
            layout = "timer",
            timer = { countdownMs = 3000, lowBelowMs = 1000 },
            onTimerEnd = function()
                self.ended = self.ended + 1
            end,
        })
    end)
    self.mock.ticks(1)
end

function TestHudCountdown:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudCountdown.CallHud = callHud

function TestHudCountdown:test_starts_at_full_time()
    lu.assertEquals(Hud.Field(self.mock, "timerString"), "0:03")
end

function TestHudCountdown:test_is_not_low_at_first()
    lu.assertFalse(Hud.Field(self.mock, "isTimerLow"))
end

function TestHudCountdown:test_counts_down()
    self.mock.ticks(70)

    lu.assertEquals(Hud.Field(self.mock, "timerString"), "0:02")
end

function TestHudCountdown:test_counts_down_again()
    self.mock.ticks(140)

    lu.assertEquals(Hud.Field(self.mock, "timerString"), "0:01")
end

function TestHudCountdown:test_turns_low_at_lowBelowMs()
    self.mock.ticks(140)

    lu.assertTrue(Hud.Field(self.mock, "isTimerLow"))
end

function TestHudCountdown:test_PauseTimer_keeps_time()
    self.mock.ticks(70)
    self:CallHud("PauseTimer")
    local paused = self:CallHud("GetTimeMs")

    self.mock.ticks(200)

    lu.assertEquals(self:CallHud("GetTimeMs"), paused)
end

function TestHudCountdown:test_ResumeTimer_counts_down_to_zero()
    self:CallHud("PauseTimer")
    self.mock.ticks(200)

    self:CallHud("ResumeTimer")
    self.mock.ticks(200)

    lu.assertEquals(Hud.Field(self.mock, "timerString"), "0:00")
end

function TestHudCountdown:test_runs_onTimerEnd_once_at_zero()
    self.mock.ticks(200)

    lu.assertEquals(self.ended, 1)
end

function TestHudCountdown:test_runs_onTimerEnd_only_once()
    self.mock.ticks(200)

    self.mock.ticks(120)

    lu.assertEquals(self.ended, 1)
end

function TestHudCountdown:test_SetTimer_shows_hundredths_when_counting_up_with_decimals()
    self:CallHud("SetTimer", { countUp = true, decimals = 2 })
    self.mock.ticks(10)

    lu.assertEquals(Hud.Field(self.mock, "timerString"), "0:00.16")
end

function TestHudCountdown:test_SetTimer_reads_network_clock_when_ending_at_network_time()
    self.mock.networkTime = 50000

    self:CallHud("SetTimer", { endsAt = 50000 + 65000, clock = "network" })
    self.mock.ticks(1)

    lu.assertEquals(Hud.Field(self.mock, "timerString"), "1:05")
end

function TestHudCountdown:test_PlayCountdown_sets_trigger()
    self:CallHud("PlayCountdown")

    lu.assertTrue(Hud.Field(self.mock, "countDownTimer.isVisible"))
end

function TestHudCountdown:test_PlayCountdown_clears_trigger_after_countdownMs()
    local countdownMs = self.mock.resources["native-hud"].env.NativeHud.Config.countdownMs

    self:CallHud("PlayCountdown")
    self.mock.ticks(math.ceil(countdownMs / 16) + 2)

    lu.assertFalse(Hud.Field(self.mock, "countDownTimer.isVisible"))
end

TestHudEffects = {}

function TestHudEffects:setUp()
    self.mock = Hud.Start()
    self.hud = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show({
            layout = "timerOneMeter",
            timer = { text = "LAP 1" },
            meters = { [1] = { value = 1 } },
        })
    end)
    self.mock.ticks(10)
end

function TestHudEffects:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudEffects.CallHud = callHud

function TestHudEffects:test_Pulse_sets_showPulse()
    self:CallHud("Pulse", 1)

    lu.assertTrue(Hud.Field(self.mock, "meter0.showPulse"))
end

function TestHudEffects:test_Pulse_clears_showPulse_next_frame()
    self:CallHud("Pulse", 1)
    self.mock.ticks(3)

    lu.assertFalse(Hud.Field(self.mock, "meter0.showPulse"))
end

function TestHudEffects:test_SetMeter_leaves_icon_empty_when_dictionary_does_not_exist()
    self.mock.unknownDicts["no_such_dict"] = true

    self:CallHud("SetMeter", 1, { icon = { "no_such_dict", "nothing" } })

    lu.assertEquals(Hud.Field(self.mock, "meter0.txd"), "")
end

function TestHudEffects:test_SetMeter_warns_when_dictionary_does_not_exist()
    self.mock.unknownDicts["no_such_dict"] = true
    local from = #self.mock.log

    self:CallHud("SetMeter", 1, { icon = { "no_such_dict", "nothing" } })

    lu.assertTrue(Hud.HasLogged(self.mock, from, "doesn't exist"))
end

os.exit(lu.LuaUnit.run())
