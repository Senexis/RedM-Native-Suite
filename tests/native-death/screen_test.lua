-- Integration tests for native-death, run against the mock with two consumer
-- resources: the flow block's loading and its fallback name, the screen's
-- handle (every setter form, refusals, the fields each key writes, the freeze
-- frame native), the prompts (modes, the group, the control context, events
-- carrying the screen, a hold made again, waiting for the screen), owners
-- stopping and the core restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Death = require("support.death")

local CORE <const> = "resources/native-death"
local API <const> = "resources/native-death/client/api.lua"

-- The prompts' controls
local RESPAWN <const> = "INPUT_MULTIPLAYER_DEAD_RESPAWN"
local SWITCH <const> = "INPUT_MULTIPLAYER_DEAD_SWITCH_RESPAWN"
local PARLEY <const> = "INPUT_MULTIPLAYER_DEAD_PARLEY"
local PRESS_CHARGES <const> = "INPUT_MULTIPLAYER_DEAD_PRESS_CHARGES"

-- The game's death prompt group
local PROMPT_GROUP <const> = 2072763408

-- The screen's state machine
local MACHINE <const> = -2083910058 & 0xFFFFFFFF

--- Starts native-lib, native-death and the consumers "first" and "second" on
--- the game's side, and runs frames until the flow block is entered.
---@param flowNeverLoads boolean? Whether the flow block's first name never
--- loads, so the core falls back to the bare name.
---@return table Mock
---@return table game The game's side, from Death.InstallGame.
local function startDeath(flowNeverLoads)
    local Mock = Fixture.NewMock()
    local game = Death.InstallGame(Mock)
    if flowNeverLoads then
        Mock.flows[Mock.joaat("mp_hud/mp_death_screen_flow")] = {
            handle = 999,
            loadsIn = math.huge,
        }
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    if not flowNeverLoads then
        Mock.ticks(10)
    end

    return Mock, game
end

--- Calls body as a consumer, with its NativeDeath.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeDeath.
---@return any ... What body returns.
local function callDeath(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeDeath", body)
end

--- Calls body as a consumer, with its screen and NativeDeath.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets the screen and NativeDeath.
---@return any ... What body returns.
local function callScreen(Mock, resource, body)
    return callDeath(Mock, resource, function(api)
        return body(api.GetScreen(), api)
    end)
end

--- Calls body as a consumer, with a prompt and NativeDeath.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param name string The prompt's name.
---@param body function Gets the prompt and NativeDeath.
---@return any ... What body returns.
local function callPrompt(Mock, resource, name, body)
    return callDeath(Mock, resource, function(api)
        return body(api.GetPrompt(name), api)
    end)
end

--- Makes a test class whose tests start native-death fresh, with setup run on
--- the mock and the game.
---@param setup function? Gets the test, the mock and the game.
---@return table class
local function newClass(setup)
    local class = {}
    function class:setUp()
        self.mock, self.game = startDeath()
        if setup then
            setup(self, self.mock, self.game)
        end
    end
    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end
    return class
end

-- ===================================================================
-- Starting
-- ===================================================================

TestDeathLoading = {}

function TestDeathLoading:setUp()
    self.mock, self.game = startDeath(true)
end

function TestDeathLoading:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestDeathLoading:test_container_waits_for_flow_block()
    lu.assertNil(self.mock.get("mpDeathScreen"))
end

function TestDeathLoading:test_GetState_returns_loading_while_flow_block_loads()
    local state = callDeath(self.mock, "first", function(api)
        return api.GetState()
    end)

    lu.assertEquals(state, "loading")
end

function TestDeathLoading:test_requests_prompts_text_blocks()
    lu.assertTrue(self.game.textBlocks.PLYST)
    lu.assertTrue(self.game.textBlocks.GFMP)
end

function TestDeathLoading:test_falls_back_to_bare_flow_name()
    Death.RunFor(self.mock, 5100)

    local flow = self.mock.flows[self.mock.joaat("mp_death_screen_flow")]
    lu.assertNotNil(flow)
    lu.assertEquals(flow.entered & 0xFFFFFFFF, self.mock.u32(self.mock.joaat("mp_death_screen")))
end

function TestDeathLoading:test_GetState_returns_ready_after_fallback()
    Death.RunFor(self.mock, 5100)

    local state = callDeath(self.mock, "first", function(api)
        return api.GetState()
    end)
    lu.assertEquals(state, "ready")
end

TestDeathStart = newClass()

function TestDeathStart:test_makes_container_once_flow_block_is_entered()
    lu.assertNotNil(self.mock.get("mpDeathScreen"))
end

function TestDeathStart:test_enters_flow_block_at_death_screen()
    local flow = self.mock.flows[self.mock.joaat("mp_hud/mp_death_screen_flow")]

    lu.assertEquals(flow.entered & 0xFFFFFFFF, self.mock.u32(self.mock.joaat("mp_death_screen")))
end

function TestDeathStart:test_hides_screen_at_start()
    lu.assertFalse(Death.ReadField(self.mock, "showScreen"))
end

function TestDeathStart:test_action_is_game_killed_by()
    lu.assertEquals(Death.ReadField(self.mock, "labelAction"), "Killed by")
end

function TestDeathStart:test_shows_opponent_lines_by_default()
    lu.assertTrue(Death.ReadField(self.mock, "showOpponentLines"))
end

function TestDeathStart:test_kills_start_at_zero()
    lu.assertEquals(Death.ReadField(self.mock, "labelPlayerKills"), 0)
end

function TestDeathStart:test_creates_game_state_machine()
    lu.assertNotNil(self.mock.machines[MACHINE])
end

function TestDeathStart:test_GetState_returns_ready()
    local state = callDeath(self.mock, "first", function(api)
        return api.GetState()
    end)

    lu.assertEquals(state, "ready")
end

function TestDeathStart:test_runs_no_thread_while_no_prompt_shows()
    lu.assertEquals(self.mock.liveThreads("native-death"), 0)
end

-- ===================================================================
-- The screen's handle
-- ===================================================================

TestDeathScreen = newClass()

--- Sets one key as "first".
---@param key string
---@param value any
---@return boolean ok
function TestDeathScreen:Set(key, value)
    return callScreen(self.mock, "first", function(screen)
        return screen:Set(key, value)
    end)
end

function TestDeathScreen:test_GetScreen_returns_one_handle()
    local same = callDeath(self.mock, "first", function(api)
        return api.GetScreen() == api.GetScreen()
    end)

    lu.assertTrue(same)
end

function TestDeathScreen:test_SetVisible_writes_showScreen()
    local ok = callScreen(self.mock, "first", function(screen)
        return screen:SetVisible(true)
    end)

    lu.assertTrue(ok)
    lu.assertTrue(Death.ReadField(self.mock, "showScreen"))
end

function TestDeathScreen:test_runs_freeze_frame_native_every_frame_while_shown()
    self:Set("visible", true)

    self.mock.ticks(2)

    lu.assertTrue(self.game.freezeFrame.on)
    lu.assertTrue(self.game.freezeFrame.calls >= 2)
end

function TestDeathScreen:test_opponent_writes_labelOpponent()
    self:Set("opponent", "Rival")

    lu.assertEquals(Death.ReadField(self.mock, "labelOpponent"), "Rival")
end

function TestDeathScreen:test_Set_with_table_writes_each_key()
    callScreen(self.mock, "first", function(screen)
        return screen:Set({ posse = "The Gang", cause = "Shot", kills = 2, deaths = 3 })
    end)

    lu.assertEquals(Death.ReadField(self.mock, "labelPosse"), "The Gang")
    lu.assertEquals(Death.ReadField(self.mock, "labelDeathCause"), "Shot")
    lu.assertEquals(Death.ReadField(self.mock, "labelPlayerKills"), 2)
    lu.assertEquals(Death.ReadField(self.mock, "labelPlayerDeaths"), 3)
end

function TestDeathScreen:test_ratioVisible_writes_showKillDeathRatio()
    self:Set("ratioVisible", true)

    lu.assertTrue(Death.ReadField(self.mock, "showKillDeathRatio"))
end

function TestDeathScreen:test_helpTextVisible_writes_showHelpTextClone()
    self:Set("helpTextVisible", true)

    lu.assertTrue(Death.ReadField(self.mock, "showHelpTextClone"))
end

function TestDeathScreen:test_causeLines_writes_showDeathCauseLines()
    self:Set("causeLines", false)

    lu.assertFalse(Death.ReadField(self.mock, "showDeathCauseLines"))
end

function TestDeathScreen:test_posseLines_writes_showPosseLines()
    self:Set("posseLines", false)

    lu.assertFalse(Death.ReadField(self.mock, "showPosseLines"))
end

function TestDeathScreen:test_opponentLines_writes_showOpponentLines()
    self:Set("opponentLines", false)

    lu.assertFalse(Death.ReadField(self.mock, "showOpponentLines"))
end

function TestDeathScreen:test_Update_writes_help_text_variation_and_action()
    callScreen(self.mock, "first", function(screen)
        return screen:Update({ helpText = "Hint", variation = 2, action = "Done in by" })
    end)

    lu.assertEquals(Death.ReadField(self.mock, "labelHelpTextClone"), "Hint")
    lu.assertEquals(Death.ReadField(self.mock, "variationId"), 2)
    lu.assertEquals(Death.ReadField(self.mock, "labelAction"), "Done in by")
end

function TestDeathScreen:test_every_resource_reads_keys()
    self:Set("opponent", "Rival")

    local opponent = callScreen(self.mock, "second", function(screen)
        return screen:GetOpponent()
    end)

    lu.assertEquals(opponent, "Rival")
end

function TestDeathScreen:test_refuses_negative_kills()
    local ok = callScreen(self.mock, "first", function(screen)
        return screen:SetKills(-1)
    end)

    lu.assertFalse(ok)
end

function TestDeathScreen:test_refused_value_warns()
    local before = #self.mock.log

    callScreen(self.mock, "first", function(screen)
        return screen:SetKills(-1)
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "A value was refused")
end

function TestDeathScreen:test_refuses_deaths_that_are_not_whole()
    local ok = callScreen(self.mock, "first", function(screen)
        return screen:SetDeaths(1.5)
    end)

    lu.assertFalse(ok)
end

function TestDeathScreen:test_refuses_visible_that_is_not_boolean()
    local ok = callScreen(self.mock, "first", function(screen)
        return screen:SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestDeathScreen:test_refuses_unknown_key()
    lu.assertFalse(self:Set("killer", "x"))
end

function TestDeathScreen:test_refused_value_changes_nothing()
    self:Set("kills", 2)

    self:Set("kills", -1)

    lu.assertEquals(Death.ReadField(self.mock, "labelPlayerKills"), 2)
end

function TestDeathScreen:test_unset_gives_action_back_to_game()
    self:Set("action", "Done in by")

    callScreen(self.mock, "first", function(screen, api)
        return screen:Update({ action = api.unset })
    end)

    lu.assertEquals(Death.ReadField(self.mock, "labelAction"), "Killed by")
end

function TestDeathScreen:test_text_value_reads_as_string()
    callScreen(self.mock, "first", function(screen, api)
        return screen:SetCause(api.GetGameText("DEATH_SCREEN_DEATH_CAUSE_BLEW_UP"))
    end)

    lu.assertEquals(Death.ReadField(self.mock, "labelDeathCause"), "Blew up")
end

-- ===================================================================
-- The prompts
-- ===================================================================

TestDeathPrompts = newClass(function(self, mock)
    -- Prompts wait for the screen to show
    callScreen(mock, "first", function(screen)
        return screen:SetVisible(true)
    end)
    self.events = {}
    callDeath(mock, "first", function(api)
        for _, name in ipairs({ "respawn", "switchRespawn", "parley" }) do
            api.AddEventHandler(name, function(event)
                self.events[#self.events + 1] = event
            end)
        end
    end)
end)

--- Makes a prompt visible as "first" and runs a frame.
---@param name string The prompt's name.
function TestDeathPrompts:Show(name)
    callPrompt(self.mock, "first", name, function(prompt)
        return prompt:SetVisible(true)
    end)
    self.mock.ticks(1)
end

--- Sets the screen's prompt title as "first" and runs two frames.
---@param title string?
function TestDeathPrompts:SetPromptTitle(title)
    callScreen(self.mock, "first", function(screen)
        return screen:SetPromptTitle(title)
    end)
    self.mock.ticks(2)
end

function TestDeathPrompts:test_GetPrompt_returns_nil_for_unknown_prompt()
    local prompt = callDeath(self.mock, "first", function(api)
        return api.GetPrompt("teleport")
    end)

    lu.assertNil(prompt)
end

function TestDeathPrompts:test_visible_prompt_registers_with_game_text()
    self:Show("respawn")

    local prompt = Death.FindPrompt(self.mock, RESPAWN)
    lu.assertNotNil(prompt)
    lu.assertEquals(Death.ReadPromptText(self.mock, prompt), "Respawn")
end

function TestDeathPrompts:test_respawn_fills_in_game_times()
    self:Show("respawn")

    local prompt = Death.FindPrompt(self.mock, RESPAWN)
    lu.assertEquals(prompt.mode, "hold")
    lu.assertEquals(prompt.autoFillMs, 15000)
    lu.assertEquals(prompt.holdMs, 570)
end

function TestDeathPrompts:test_prompt_without_title_is_in_no_group()
    self:Show("respawn")

    lu.assertNil(Death.FindPrompt(self.mock, RESPAWN).group)
    lu.assertEquals(self.game.groupFrames, 0)
end

function TestDeathPrompts:test_prompt_title_puts_prompt_in_game_group()
    self:Show("respawn")

    self:SetPromptTitle("Dead")

    lu.assertEquals(Death.FindPrompt(self.mock, RESPAWN).group, PROMPT_GROUP)
end

function TestDeathPrompts:test_prompt_title_makes_group_active_with_title()
    self:Show("respawn")

    self:SetPromptTitle("Dead")

    lu.assertTrue(self.game.groupFrames > 0)
    lu.assertEquals(self.game.groupTitle, "Dead")
end

function TestDeathPrompts:test_empty_prompt_title_takes_prompt_out_of_group()
    self:Show("respawn")
    self:SetPromptTitle("Dead")

    self:SetPromptTitle(nil)

    lu.assertNil(Death.FindPrompt(self.mock, RESPAWN).group)
end

function TestDeathPrompts:test_empty_prompt_title_stops_making_group_active()
    self:Show("respawn")
    self:SetPromptTitle("Dead")
    self:SetPromptTitle(nil)
    local framesBefore = self.game.groupFrames

    self.mock.ticks(2)

    lu.assertEquals(self.game.groupFrames, framesBefore)
end

function TestDeathPrompts:test_Update_makes_prompt_again_with_new_fill_time_and_text()
    self:Show("respawn")

    callPrompt(self.mock, "first", "respawn", function(prompt)
        return prompt:Update({ autoFillMs = 5000, text = "Get Up" })
    end)

    local prompt = Death.FindPrompt(self.mock, RESPAWN)
    lu.assertEquals(prompt.autoFillMs, 5000)
    lu.assertEquals(Death.ReadPromptText(self.mock, prompt), "Get Up")
end

function TestDeathPrompts:test_refuses_unknown_mode()
    local ok = callPrompt(self.mock, "first", "respawn", function(prompt)
        return prompt:SetMode("tap")
    end)

    lu.assertFalse(ok)
end

function TestDeathPrompts:test_refuses_hold_of_zero()
    local ok = callPrompt(self.mock, "first", "respawn", function(prompt)
        return prompt:SetHoldMs(0)
    end)

    lu.assertFalse(ok)
end

function TestDeathPrompts:test_filled_respawn_sends_one_event_with_screen_and_prompt()
    self:Show("respawn")

    Death.FindPrompt(self.mock, RESPAWN).completed = true
    self.mock.ticks(2)

    lu.assertEquals(#self.events, 1)
    local event = self.events[1]
    lu.assertEquals(event.name, "respawn")
    lu.assertNotNil(event.screen.GetOpponent)
    lu.assertEquals(event.prompt:GetName(), "respawn")
end

function TestDeathPrompts:test_completed_hold_makes_prompt_again()
    self:Show("respawn")
    local prompt = Death.FindPrompt(self.mock, RESPAWN)

    prompt.completed = true
    self.mock.ticks(2)

    lu.assertTrue(prompt.deleted)
    local again = Death.FindPrompt(self.mock, RESPAWN)
    lu.assertNotNil(again)
    lu.assertNotIs(again, prompt)
end

function TestDeathPrompts:test_toggle_respawn_is_press()
    self:Show("switchRespawn")

    lu.assertEquals(Death.FindPrompt(self.mock, SWITCH).mode, "press")
end

function TestDeathPrompts:test_press_sends_event_once_while_pressed()
    self:Show("switchRespawn")

    Death.FindPrompt(self.mock, SWITCH).completed = true
    self.mock.ticks(2)

    lu.assertEquals(#self.events, 1)
    lu.assertEquals(self.events[1].name, "switchRespawn")
end

function TestDeathPrompts:test_parley_is_hold()
    self:Show("parley")

    lu.assertEquals(Death.FindPrompt(self.mock, PARLEY).mode, "hold")
end

function TestDeathPrompts:test_enabled_turns_prompt_off()
    self:Show("parley")

    callPrompt(self.mock, "second", "parley", function(prompt)
        return prompt:SetEnabled(false)
    end)

    lu.assertFalse(Death.FindPrompt(self.mock, PARLEY).enabled)
end

function TestDeathPrompts:test_sets_dead_player_control_context()
    self:Show("respawn")

    lu.assertEquals(self.game.contexts[4], self.mock.joaat("OnlineDeathCamera"))
end

TestDeathTextBlocks = {}

function TestDeathTextBlocks:setUp()
    local Mock = Fixture.NewMock()
    self.mock = Mock
    self.game = Death.InstallGame(Mock)
    self.loaded = false
    Mock.globals.TextBlockIsLoaded = function()
        return self.loaded and 1 or 0
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.ticks(12)
end

function TestDeathTextBlocks:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestDeathTextBlocks:test_shown_prompts_get_texts_again_once_blocks_load()
    callScreen(self.mock, "first", function(screen)
        return screen:SetVisible(true)
    end)
    callPrompt(self.mock, "first", "respawn", function(prompt)
        return prompt:SetVisible(true)
    end)
    self.mock.ticks(1)
    local prompt = Death.FindPrompt(self.mock, RESPAWN)
    local textBefore = prompt.text

    self.loaded = true
    self.mock.ticks(2)

    lu.assertNotEquals(prompt.text, textBefore)
    lu.assertEquals(Death.ReadPromptText(self.mock, prompt), "Respawn")
end

-- ===================================================================
-- Prompts waiting for the screen
-- ===================================================================

TestDeathPromptWait = newClass()

--- Sets the screen's visibility as "first".
---@param visible boolean
function TestDeathPromptWait:SetScreenVisible(visible)
    callScreen(self.mock, "first", function(screen)
        return screen:SetVisible(visible)
    end)
end

--- Updates Press Charges as "first".
---@param patch table|function The keys, or a function of NativeDeath that
--- gives them.
function TestDeathPromptWait:UpdatePressCharges(patch)
    callPrompt(self.mock, "first", "pressCharges", function(prompt, api)
        return prompt:Update(type(patch) == "function" and patch(api) or patch)
    end)
end

function TestDeathPromptWait:test_prompt_waits_while_screen_hides()
    self:UpdatePressCharges({ visible = true })

    Death.RunFor(self.mock, 1000)

    lu.assertNil(Death.FindPrompt(self.mock, PRESS_CHARGES))
end

function TestDeathPromptWait:test_prompt_shows_once_screen_does()
    self:UpdatePressCharges({ visible = true })
    Death.RunFor(self.mock, 1000)

    self:SetScreenVisible(true)
    self.mock.ticks(2)

    lu.assertNotNil(Death.FindPrompt(self.mock, PRESS_CHARGES))
end

function TestDeathPromptWait:test_prompt_waits_up_to_screen_wait()
    self:UpdatePressCharges({ visible = true })

    Death.RunFor(self.mock, 19500)

    lu.assertNil(Death.FindPrompt(self.mock, PRESS_CHARGES))
end

function TestDeathPromptWait:test_prompt_shows_after_game_twenty_seconds()
    self:UpdatePressCharges({ visible = true })

    Death.RunFor(self.mock, 20500)

    lu.assertNotNil(Death.FindPrompt(self.mock, PRESS_CHARGES))
end

function TestDeathPromptWait:test_screen_wait_of_zero_shows_prompt_at_once()
    self:UpdatePressCharges({ screenWaitMs = 0 })

    self:UpdatePressCharges({ visible = true })

    lu.assertNotNil(Death.FindPrompt(self.mock, PRESS_CHARGES))
end

function TestDeathPromptWait:test_refuses_negative_wait()
    local ok = callPrompt(self.mock, "first", "pressCharges", function(prompt)
        return prompt:SetScreenWaitMs(-1)
    end)

    lu.assertFalse(ok)
end

function TestDeathPromptWait:test_waiting_prompt_made_invisible_goes()
    self:UpdatePressCharges({ visible = true })
    Death.RunFor(self.mock, 1000)

    self:UpdatePressCharges(function(api)
        return { visible = false, screenWaitMs = api.unset }
    end)
    self:SetScreenVisible(true)

    lu.assertNil(Death.FindPrompt(self.mock, PRESS_CHARGES))
end

-- ===================================================================
-- Owners
-- ===================================================================

TestDeathOwners = newClass(function(_, mock)
    callScreen(mock, "first", function(screen)
        return screen:Update({ visible = true, opponent = "Rival", posse = "The Gang" })
    end)
    callPrompt(mock, "first", "respawn", function(prompt)
        return prompt:SetVisible(true)
    end)
    callPrompt(mock, "first", "switchRespawn", function(prompt)
        return prompt:SetVisible(true)
    end)
    callPrompt(mock, "first", "parley", function(prompt)
        return prompt:SetVisible(true)
    end)
    callPrompt(mock, "second", "parley", function(prompt)
        return prompt:SetEnabled(false)
    end)
    callScreen(mock, "second", function(screen)
        return screen:SetOpponent("Other")
    end)
    mock.ticks(2)
end)

function TestDeathOwners:test_last_resource_to_set_key_wins()
    lu.assertEquals(Death.ReadField(self.mock, "labelOpponent"), "Other")
end

function TestDeathOwners:test_stopping_resource_gives_its_keys_back()
    self.mock.stop("second")

    lu.assertEquals(Death.ReadField(self.mock, "labelOpponent"), "")
end

function TestDeathOwners:test_stopping_resource_gives_its_prompt_keys_back()
    self.mock.stop("second")

    lu.assertTrue(Death.FindPrompt(self.mock, PARLEY).enabled)
end

function TestDeathOwners:test_keys_of_others_stay_when_resource_stops()
    self.mock.stop("second")

    lu.assertEquals(Death.ReadField(self.mock, "labelPosse"), "The Gang")
end

function TestDeathOwners:test_last_owner_stopping_hides_screen()
    self.mock.stop("second")

    self.mock.stop("first")

    lu.assertFalse(Death.ReadField(self.mock, "showScreen"))
end

function TestDeathOwners:test_last_owner_stopping_stops_freeze_frame_native()
    self.mock.stop("second")

    self.mock.stop("first")

    lu.assertFalse(self.game.freezeFrame.on)
end

function TestDeathOwners:test_last_owner_stopping_removes_prompts()
    self.mock.stop("second")

    self.mock.stop("first")

    lu.assertNil(Death.FindPrompt(self.mock, RESPAWN))
end

function TestDeathOwners:test_prompts_thread_stops_with_prompts()
    self.mock.stop("second")
    self.mock.stop("first")

    Death.RunFor(self.mock, 100)

    lu.assertEquals(self.mock.liveThreads("native-death"), 0)
end

-- ===================================================================
-- The core stopping and restarting
-- ===================================================================

TestDeathRestart = newClass(function(self, mock)
    self.events = {}
    callDeath(mock, "first", function(api)
        api.AddEventHandler("switchRespawn", function(event)
            self.events[#self.events + 1] = event
        end)
    end)
    callScreen(mock, "first", function(screen)
        return screen:Update({ visible = true, posse = "The Gang" })
    end)
    for _, name in ipairs({ "respawn", "switchRespawn" }) do
        callPrompt(mock, "first", name, function(prompt)
            return prompt:SetVisible(true)
        end)
    end
    mock.ticks(2)
    mock.stop("native-death")
end)

--- Starts native-death again and runs frames until the API gives it the keys.
function TestDeathRestart:Restart()
    Fixture.StartResource(self.mock, CORE)
    Death.RunFor(self.mock, 5300)
end

function TestDeathRestart:test_container_goes_when_core_stops()
    lu.assertNil(self.mock.get("mpDeathScreen"))
end

function TestDeathRestart:test_freeze_frame_native_is_told_false_when_core_stops()
    lu.assertFalse(self.game.freezeFrame.on)
end

function TestDeathRestart:test_prompts_go_when_core_stops()
    lu.assertNil(Death.FindPrompt(self.mock, SWITCH))
end

function TestDeathRestart:test_state_machine_goes_when_core_stops()
    lu.assertNil(self.mock.machines[MACHINE])
end

function TestDeathRestart:test_api_gives_keys_again_after_restart()
    self:Restart()

    lu.assertTrue(Death.ReadField(self.mock, "showScreen"))
    lu.assertEquals(Death.ReadField(self.mock, "labelPosse"), "The Gang")
end

function TestDeathRestart:test_api_gives_prompts_again_after_restart()
    self:Restart()

    lu.assertNotNil(Death.FindPrompt(self.mock, RESPAWN))
end

function TestDeathRestart:test_api_listens_to_events_again_after_restart()
    self:Restart()

    Death.FindPrompt(self.mock, SWITCH).completed = true
    self.mock.ticks(2)

    lu.assertEquals(#self.events, 1)
end

os.exit(lu.LuaUnit.run())
