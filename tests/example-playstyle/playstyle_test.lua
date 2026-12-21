-- Integration tests for example-playstyle, client and server, run against the
-- mock with native-playstyle: the modes, the delays, revoking by hand and by an
-- attack, blocking, remembering, the tickers, sounds, passive flag, state bag
-- and the /playstyle command

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Playstyle = require("support.playstyle")

local CORE <const> = "resources/native-playstyle"
local EXAMPLE <const> = "resources/[examples]/example-playstyle"

-- The time a revoked icon shows before Offensive
local REVOKED_MS <const> = 3000

-- The peds the attacks use: a player and a ped that isn't one
local PLAYER_PED <const> = 50
local OTHER_PED <const> = 60

TestExamplePlaystyle = {}

function TestExamplePlaystyle:setUp()
    self.mock = Fixture.NewMock()
    self.game = Playstyle.InstallGame(self.mock)
    self.mock.peds[PLAYER_PED] = { player = true }
    self.mock.peds[OTHER_PED] = {}
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, CORE)
    self.mock.startServer("example-playstyle", {
        EXAMPLE .. "/namespace.lua",
        EXAMPLE .. "/server/main.lua",
    })
    self:StartExample()

    -- Every change the example made, as "previous>mode:reason"
    self.changes = {}
    self:CallExample(function(playstyle)
        playstyle.OnChange(function(event)
            self.changes[#self.changes + 1] = ("%s>%s:%s"):format(event.previous, event.mode, event.reason)
        end)
    end)
end

function TestExamplePlaystyle:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Starts the example's client side, then runs two frames.
function TestExamplePlaystyle:StartExample()
    Fixture.StartResource(self.mock, EXAMPLE)
    self.mock.ticks(2)
end

--- Calls body as the example, with its ExamplePlaystyle.
---@param body function Gets ExamplePlaystyle.
---@return any ... What body returns.
function TestExamplePlaystyle:CallExample(body)
    return Fixture.CallApi(self.mock, "example-playstyle", "ExamplePlaystyle", body)
end

--- Gets the example's config.
---@return table Config
function TestExamplePlaystyle:GetConfig()
    return self.mock.resources["example-playstyle"].env.ExamplePlaystyle.Config
end

--- Asks the example for Defensive or Offensive.
---@param defensive boolean
---@param options table? SetDefensive's options.
---@return any ... What SetDefensive returns.
function TestExamplePlaystyle:SetDefensive(defensive, options)
    return self:CallExample(function(playstyle)
        return playstyle.SetDefensive(defensive, options)
    end)
end

--- Gets the mode and the time left of its delay.
---@return string mode
---@return integer? msLeft
function TestExamplePlaystyle:GetMode()
    return self:CallExample(function(playstyle)
        return playstyle.GetMode()
    end)
end

--- Reads one of the icon's fields.
---@param name string "isVisible" or "setState".
---@return any
function TestExamplePlaystyle:GetIcon(name)
    return Playstyle.GetIconField(self.mock, name)
end

--- Gets the player's mode in their state bag.
---@return string?
function TestExamplePlaystyle:GetBagMode()
    return (self.game.bags[tostring(self.mock.serverId)] or {}).playstyle
end

--- Gets the mode the example keeps for the next session.
---@return string?
function TestExamplePlaystyle:GetKeptMode()
    return (self.mock.kvp["example-playstyle"] or {})["example_playstyle:mode"]
end

--- Gets the last ticker posted after a count of tickers, or nil.
---@param from integer The ticker count before.
---@return string?
function TestExamplePlaystyle:GetTickerSince(from)
    return Playstyle.GetTickerSince(self.game, from)
end

--- Gets the sounds played after a count of sounds, joined by spaces.
---@param from integer The sound count before.
---@return string
function TestExamplePlaystyle:GetSoundsSince(from)
    return table.concat(self.mock.sounds, " ", from + 1)
end

--- Runs frames for a time, and two more.
---@param durationMs integer The time.
function TestExamplePlaystyle:RunFor(durationMs)
    self.mock.ticks(math.ceil(durationMs / 16) + 2)
end

--- Raises a damage event, then runs two frames.
---@param victim integer The damaged entity.
---@param attacker integer The one that did it.
function TestExamplePlaystyle:Damage(victim, attacker)
    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", { victim, attacker, 0, 0, 0, 0, 0, 0, 0 })
    self.mock.ticks(2)
end

--- Goes Defensive the slow way, through the full delay.
function TestExamplePlaystyle:GoDefensive()
    self:SetDefensive(true)
    self.mock.ticks(2)
    self:RunFor(30000)
end

--- Runs /playstyle with arguments, then two frames.
---@param ... string Its arguments.
function TestExamplePlaystyle:RunPlaystyle(...)
    Fixture.RunCommand(self.mock, "playstyle", { ... }, 2)
end

function TestExamplePlaystyle:test_starts_offensive_with_icon_hidden()
    lu.assertEquals(self:GetMode(), "offensive")
    lu.assertFalse(self:GetIcon("isVisible"))
end

function TestExamplePlaystyle:test_server_keeps_mode_in_state_bag()
    lu.assertEquals(self:GetBagMode(), "offensive")
end

function TestExamplePlaystyle:test_runs_no_thread_while_offensive()
    lu.assertEquals(self.mock.liveThreads("example-playstyle"), 0)
end

function TestExamplePlaystyle:test_default_delay_is_thirty_seconds()
    lu.assertEquals(self:GetConfig().enableDelayMs, 30000)
end

function TestExamplePlaystyle:test_SetDefensive_starts_enabling()
    local ok = self:SetDefensive(true)
    self.mock.ticks(2)

    local mode, msLeft = self:GetMode()
    lu.assertTrue(ok)
    lu.assertEquals(mode, "enabling")
    lu.assertTrue(msLeft > 29000 and msLeft <= 30000)
end

function TestExamplePlaystyle:test_SetDefensive_shows_pending_icon_while_enabling()
    self:SetDefensive(true)
    self.mock.ticks(2)

    lu.assertTrue(self:GetIcon("isVisible"))
    lu.assertEquals(self:GetIcon("setState"), 1)
end

function TestExamplePlaystyle:test_SetDefensive_leaves_passive_flag_off_while_enabling()
    self:SetDefensive(true)
    self.mock.ticks(2)

    lu.assertFalse(self.game.passive)
end

function TestExamplePlaystyle:test_SetDefensive_posts_enabling_ticker()
    self:SetDefensive(true)
    self.mock.ticks(2)

    lu.assertEquals(self:GetTickerSince(0), "Defensive will enable in 30 seconds...")
end

function TestExamplePlaystyle:test_SetDefensive_sets_state_bag_and_tells_request()
    self:SetDefensive(true)
    self.mock.ticks(2)

    lu.assertEquals(self:GetBagMode(), "enabling")
    lu.assertEquals(self.changes[#self.changes], "offensive>enabling:request")
end

function TestExamplePlaystyle:test_SetDefensive_says_already_when_asked_again()
    self:SetDefensive(true)

    local ok, reason = self:SetDefensive(true)

    lu.assertFalse(ok)
    lu.assertEquals(reason, "already")
end

function TestExamplePlaystyle:test_delay_ends_in_defensive()
    self:GoDefensive()

    lu.assertEquals(self:GetMode(), "defensive")
    lu.assertEquals(self:GetIcon("setState"), 2)
    lu.assertTrue(self.game.passive)
end

function TestExamplePlaystyle:test_delay_posts_ticker_and_plays_sound_once()
    self:SetDefensive(true)
    self.mock.ticks(2)
    local tickers = #self.game.tickers

    self:RunFor(30000)

    lu.assertEquals(self:GetTickerSince(tickers), "Defensive enabled")
    lu.assertEquals(self:GetSoundsSince(0), "Defense_Enabled@RDRO_Notoriety_Sounds")
end

function TestExamplePlaystyle:test_delay_tells_timer_and_keeps_defensive()
    self:GoDefensive()

    lu.assertEquals(self.changes[#self.changes], "enabling>defensive:timer")
    lu.assertEquals(self:GetKeptMode(), "defensive")
end

function TestExamplePlaystyle:test_IsDefensive_returns_true_in_defensive()
    self:GoDefensive()

    local defensive = self:CallExample(function(playstyle)
        return playstyle.IsDefensive()
    end)

    lu.assertTrue(defensive)
end

function TestExamplePlaystyle:test_keeps_defensive_when_hurting_ped_that_is_not_player()
    self:GoDefensive()

    self:Damage(OTHER_PED, 1)

    lu.assertEquals(self:GetMode(), "defensive")
end

function TestExamplePlaystyle:test_keeps_defensive_when_hurt_by_player()
    self:GoDefensive()

    self:Damage(1, PLAYER_PED)

    lu.assertEquals(self:GetMode(), "defensive")
end

function TestExamplePlaystyle:test_revokes_with_red_icon_when_hurting_player()
    self:GoDefensive()

    self:Damage(PLAYER_PED, 1)

    lu.assertEquals(self:GetMode(), "revoked")
    lu.assertEquals(self:GetIcon("setState"), 3)
    lu.assertTrue(self:GetIcon("isVisible"))
    lu.assertFalse(self.game.passive)
end

function TestExamplePlaystyle:test_revoke_by_attack_posts_ticker_and_keeps_offensive()
    self:GoDefensive()
    local tickers = #self.game.tickers

    self:Damage(PLAYER_PED, 1)

    lu.assertEquals(self:GetTickerSince(tickers), "~COLOR_ENEMY~Defensive disabled~s~")
    lu.assertEquals(self.changes[#self.changes], "defensive>revoked:attack")
    lu.assertEquals(self:GetKeptMode(), "offensive")
end

function TestExamplePlaystyle:test_revoked_icon_hides_after_three_seconds_without_sound()
    self:GoDefensive()
    local sounds = #self.mock.sounds
    self:Damage(PLAYER_PED, 1)

    self:RunFor(REVOKED_MS)

    lu.assertEquals(self:GetMode(), "offensive")
    lu.assertFalse(self:GetIcon("isVisible"))
    lu.assertEquals(self:GetSoundsSince(sounds), "")
    lu.assertEquals(self.changes[#self.changes], "revoked>offensive:expired")
end

function TestExamplePlaystyle:test_stops_loop_once_offensive_again()
    self:GoDefensive()
    self:Damage(PLAYER_PED, 1)

    self:RunFor(REVOKED_MS)

    lu.assertEquals(self.mock.liveThreads("example-playstyle"), 0)
end

function TestExamplePlaystyle:test_keeps_defensive_after_attack_when_revokeOnAttack_is_false()
    self:GetConfig().revokeOnAttack = false
    self:SetDefensive(true, { instant = true, silent = true })

    self:Damage(PLAYER_PED, 1)

    lu.assertEquals(self:GetMode(), "defensive")
end

function TestExamplePlaystyle:test_SetDefensive_false_starts_disabling()
    self:GoDefensive()

    self:SetDefensive(false)

    lu.assertEquals(self:GetMode(), "disabling")
    lu.assertEquals(self:GetIcon("setState"), 1)
    lu.assertTrue(self.game.passive)
end

function TestExamplePlaystyle:test_SetDefensive_cancels_disabling_without_ticker()
    self:GoDefensive()
    self:SetDefensive(false)
    local tickers = #self.game.tickers

    self:SetDefensive(true)

    lu.assertEquals(self:GetMode(), "defensive")
    lu.assertEquals(#self.game.tickers, tickers)
    lu.assertEquals(self.changes[#self.changes], "disabling>defensive:cancel")
end

function TestExamplePlaystyle:test_disabling_delay_ends_in_offensive()
    self:GoDefensive()
    self:SetDefensive(false)

    self:RunFor(30000)

    lu.assertEquals(self:GetMode(), "offensive")
    lu.assertFalse(self:GetIcon("isVisible"))
    lu.assertFalse(self.game.passive)
end

function TestExamplePlaystyle:test_disabling_delay_posts_ticker_and_plays_sound()
    self:GoDefensive()
    local sounds = #self.mock.sounds
    self:SetDefensive(false)
    local tickers = #self.game.tickers

    self:RunFor(30000)

    lu.assertEquals(self:GetTickerSince(tickers), "Offensive enabled")
    lu.assertEquals(self:GetSoundsSince(sounds), "Defense_Disabled@RDRO_Notoriety_Sounds")
end

function TestExamplePlaystyle:test_SetDefensive_false_cancels_enabling()
    self:SetDefensive(true)

    self:SetDefensive(false)

    lu.assertEquals(self:GetMode(), "offensive")
    lu.assertFalse(self:GetIcon("isVisible"))
end

function TestExamplePlaystyle:test_Revoke_does_nothing_while_offensive()
    local ok = self:CallExample(function(playstyle)
        return playstyle.Revoke()
    end)

    lu.assertFalse(ok)
end

function TestExamplePlaystyle:test_Revoke_shows_red_icon_when_enabling()
    self:SetDefensive(true)

    local ok = self:CallExample(function(playstyle)
        return playstyle.Revoke()
    end)

    lu.assertTrue(ok)
    lu.assertEquals(self:GetMode(), "revoked")
    lu.assertEquals(self.changes[#self.changes], "enabling>revoked:revoke")
end

function TestExamplePlaystyle:test_server_switch_changes_nothing_when_blocked()
    self:CallExample(function(playstyle)
        playstyle.blocked = true
    end)

    self.mock.trigger("example-playstyle:setDefensive", true, { instant = true })

    lu.assertEquals(self:GetMode(), "offensive")
end

function TestExamplePlaystyle:test_server_forced_switch_goes_through_block()
    self:CallExample(function(playstyle)
        playstyle.blocked = true
    end)

    self.mock.trigger("example-playstyle:setDefensive", true, { force = true, instant = true })

    lu.assertEquals(self:GetMode(), "defensive")
    lu.assertEquals(self.changes[#self.changes], "offensive>defensive:server")
end

function TestExamplePlaystyle:test_server_revokes()
    self:SetDefensive(true, { instant = true })

    self.mock.trigger("example-playstyle:revoke")

    lu.assertEquals(self:GetMode(), "revoked")
end

function TestExamplePlaystyle:test_stopping_turns_passive_flag_off_and_hides_icon()
    self:SetDefensive(true, { instant = true })

    self.mock.stop("example-playstyle")

    lu.assertFalse(self.game.passive)
    lu.assertFalse(self:GetIcon("isVisible"))
end

function TestExamplePlaystyle:test_starting_again_puts_defensive_back_without_ticker()
    self:SetDefensive(true, { instant = true })
    local tickers = #self.game.tickers
    self.mock.stop("example-playstyle")

    self:StartExample()

    lu.assertEquals(self:GetMode(), "defensive")
    lu.assertTrue(self.game.passive)
    lu.assertEquals(self:GetIcon("setState"), 2)
    lu.assertTrue(self:GetIcon("isVisible"))
    lu.assertEquals(#self.game.tickers, tickers)
end

function TestExamplePlaystyle:test_core_restart_gives_icon_back_and_keeps_mode()
    self:SetDefensive(true, { instant = true })

    self.mock.stop("native-playstyle")
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)

    lu.assertTrue(self:GetIcon("isVisible"))
    lu.assertEquals(self:GetMode(), "defensive")
end

function TestExamplePlaystyle:test_other_delay_posts_own_number_and_follows_config()
    self:SetDefensive(true, { instant = true })
    self:GetConfig().disableDelayMs = 10000
    local tickers = #self.game.tickers

    self:SetDefensive(false)
    local ticker = self:GetTickerSince(tickers)
    self:RunFor(10000)

    lu.assertEquals(ticker, "Defensive will disable in 10 seconds...")
    lu.assertEquals(self:GetMode(), "offensive")
end

function TestExamplePlaystyle:test_command_defensive_asks_for_defensive()
    self:RunPlaystyle("defensive")

    lu.assertEquals(self:GetMode(), "enabling")
end

function TestExamplePlaystyle:test_command_block_stops_switches()
    self:RunPlaystyle("defensive")
    self:RunPlaystyle("block")

    self:RunPlaystyle("offensive")

    lu.assertEquals(self:GetMode(), "enabling")
end

function TestExamplePlaystyle:test_command_instant_switches_at_once()
    self:RunPlaystyle("instant")

    lu.assertEquals(self:GetMode(), "defensive")
end

function TestExamplePlaystyle:test_command_icon_sets_icon_by_hand()
    self:RunPlaystyle("instant")

    self:RunPlaystyle("icon", "revoked")

    lu.assertEquals(self:GetIcon("setState"), 3)
end

function TestExamplePlaystyle:test_command_icon_off_hides_icon()
    self:RunPlaystyle("instant")

    self:RunPlaystyle("icon", "off")

    lu.assertFalse(self:GetIcon("isVisible"))
end

function TestExamplePlaystyle:test_command_icon_reset_shows_mode_again()
    self:RunPlaystyle("instant")
    self:RunPlaystyle("icon", "revoked")
    self:RunPlaystyle("icon", "off")

    self:RunPlaystyle("icon", "reset")

    lu.assertEquals(self:GetIcon("setState"), 2)
    lu.assertTrue(self:GetIcon("isVisible"))
end

function TestExamplePlaystyle:test_command_revoke_revokes()
    self:RunPlaystyle("instant")

    self:RunPlaystyle("revoke")

    lu.assertEquals(self:GetMode(), "revoked")
end

function TestExamplePlaystyle:test_command_state_prints_mode()
    local from = #self.mock.log

    self:RunPlaystyle("state")

    lu.assertTrue(#self.mock.log > from)
end

os.exit(lu.LuaUnit.run())
