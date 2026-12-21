-- Integration tests for example-death, run against the mock with native-death:
-- Red Dead Online's rules for a player's, a stranger's, an animal's and a
-- fall's death, the tally, the kill cam, Toggle Respawn, the killer's prompts,
-- the respawn, the samples /death shows and the late respawn

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Death = require("support.death")

local EXAMPLE <const> = "resources/[examples]/example-death"

-- The prompts' controls
local RESPAWN <const> = "INPUT_MULTIPLAYER_DEAD_RESPAWN"
local SWITCH <const> = "INPUT_MULTIPLAYER_DEAD_SWITCH_RESPAWN"
local PARLEY <const> = "INPUT_MULTIPLAYER_DEAD_PARLEY"
local PRESS_CHARGES <const> = "INPUT_MULTIPLAYER_DEAD_PRESS_CHARGES"
local FEUD <const> = "INPUT_MULTIPLAYER_DEAD_FEUD"

-- The ink effect the screen plays
local INK <const> = "MP_DeathInk_Color00"

-- The bone a headshot hits
local HEAD_BONE <const> = 21030

TestExampleDeath = {}

function TestExampleDeath:setUp()
    local Mock = Fixture.NewMock()
    self.mock = Mock
    self.game = Death.InstallGame(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-death")
    Fixture.StartResource(Mock, EXAMPLE)
    Mock.ticks(12)
end

function TestExampleDeath:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /death with arguments, then a frame.
---@param ... string Its arguments.
function TestExampleDeath:RunDeath(...)
    Fixture.RunCommand(self.mock, "death", { ... }, 1)
end

--- Kills the player and runs the frames the example takes to notice.
---@param killer integer The killer's ped, 0 for none.
---@param weapon string The weapon's name.
function TestExampleDeath:Die(killer, weapon)
    local game = self.game
    game.dead[1] = true
    game.killers[1] = killer
    game.causes[1] = self.mock.u32(self.mock.joaat(weapon))
    self:RunFor(300)
end

--- Runs the frames of a time.
---@param durationMs integer
function TestExampleDeath:RunFor(durationMs)
    Death.RunFor(self.mock, durationMs)
end

--- Reads one of the screen's fields.
---@param name string
---@return any
function TestExampleDeath:Field(name)
    return Death.ReadField(self.mock, name)
end

--- Finds the live game prompt on a control.
---@param control string
---@return table? prompt
function TestExampleDeath:Prompt(control)
    return Death.FindPrompt(self.mock, control)
end

--- Completes the live game prompt on a control and runs the frames of a time.
---@param control string
---@param durationMs integer
function TestExampleDeath:Complete(control, durationMs)
    self:Prompt(control).completed = true
    self:RunFor(durationMs)
end

--- Shows the sample of a player's death on the player's own kill cam.
function TestExampleDeath:ShowPlayerSample()
    self.game.camera.ready = true
    self:RunDeath("show", "player")
    self:RunFor(100)
end

--- Dies to the other player with a headshot, with the kill cam's photo taken.
function TestExampleDeath:DieToRival()
    self.game.bones[1] = HEAD_BONE
    self.game.camera.ready = true
    self:Die(2, "WEAPON_REVOLVER_CATTLEMAN")
    self:RunFor(100)
end

--- Sets the pause menu's state.
---@param active boolean?
function TestExampleDeath:SetPauseMenu(active)
    self.mock.globals.IsPauseMenuActive = function()
        return active == true
    end
end

-- ===================================================================
-- The sample of a player's death
-- ===================================================================

function TestExampleDeath:test_sample_kill_cam_looks_at_player()
    self:ShowPlayerSample()

    lu.assertEquals(self.game.camera.target, 1)
end

function TestExampleDeath:test_show_shows_screen_with_killed_by()
    self:ShowPlayerSample()

    lu.assertTrue(self:Field("showScreen"))
    lu.assertEquals(self:Field("labelAction"), "Killed by")
end

function TestExampleDeath:test_sample_names_killer_and_posse()
    self:ShowPlayerSample()

    lu.assertEquals(self:Field("labelOpponent"), "Wade Barrow")
    lu.assertEquals(self:Field("labelPosse"), "The Barrow Boys")
end

function TestExampleDeath:test_sample_cause_is_shot_with_weapon_text()
    self:ShowPlayerSample()

    lu.assertEquals(self:Field("labelDeathCause"), "Shot with a Cattleman Revolver")
end

function TestExampleDeath:test_sample_shows_tally()
    self:ShowPlayerSample()

    lu.assertEquals(self:Field("labelPlayerKills"), 2)
    lu.assertTrue(self:Field("showKillDeathRatio"))
end

function TestExampleDeath:test_player_killer_offers_parley_press_charges_and_feud()
    self:ShowPlayerSample()

    lu.assertNotNil(self:Prompt(PARLEY))
    lu.assertNotNil(self:Prompt(PRESS_CHARGES))
    lu.assertNotNil(self:Prompt(FEUD))
end

function TestExampleDeath:test_parley_hint_names_killer()
    self:ShowPlayerSample()

    lu.assertTrue(self:Field("showHelpTextClone"))
    lu.assertStrContains(tostring(self:Field("labelHelpTextClone")), "Wade Barrow")
end

function TestExampleDeath:test_hint_hides_under_pause_menu()
    self:ShowPlayerSample()

    self:SetPauseMenu(true)
    self:RunFor(100)

    lu.assertFalse(self:Field("showHelpTextClone"))
end

function TestExampleDeath:test_hint_stays_hidden_as_pause_menu_closes()
    self:ShowPlayerSample()
    self:SetPauseMenu(true)
    self:RunFor(100)

    self:SetPauseMenu(false)
    self:RunFor(50)

    lu.assertFalse(self:Field("showHelpTextClone"))
end

function TestExampleDeath:test_hint_shows_again_after_pause_menu()
    self:ShowPlayerSample()
    self:SetPauseMenu(true)
    self:RunFor(100)
    self:SetPauseMenu(false)

    self:RunFor(450)

    lu.assertTrue(self:Field("showHelpTextClone"))
    lu.assertStrContains(tostring(self:Field("labelHelpTextClone")), "Wade Barrow")
end

function TestExampleDeath:test_hint_hides_after_ten_seconds()
    self:ShowPlayerSample()

    self:RunFor(10100)

    lu.assertFalse(self:Field("showHelpTextClone"))
end

function TestExampleDeath:test_used_killer_prompt_hides_others()
    self:ShowPlayerSample()

    self:Complete(FEUD, 100)

    lu.assertNil(self:Prompt(PARLEY))
end

function TestExampleDeath:test_used_killer_prompt_says_what_happened()
    self:ShowPlayerSample()
    self:RunFor(10100)

    self:Complete(FEUD, 100)

    lu.assertEquals(self:Field("labelHelpTextClone"), "You challenged Wade Barrow to a Feud")
end

function TestExampleDeath:test_respawn_on_sample_only_hides_it()
    self:ShowPlayerSample()

    self:Complete(RESPAWN, 100)

    lu.assertFalse(self:Field("showScreen"))
    lu.assertEquals(#self.game.resurrections, 0)
end

function TestExampleDeath:test_sample_plays_ink()
    self:ShowPlayerSample()

    lu.assertTrue(self.game.effects[INK])
end

function TestExampleDeath:test_stopping_example_stops_sample_ink()
    self:ShowPlayerSample()

    self.mock.stop("example-death")

    lu.assertNil(self.game.effects[INK])
end

function TestExampleDeath:test_starting_example_stops_leftover_ink()
    self.mock.stop("example-death")
    self.game.effects.MP_DeathInk_Color03 = true

    Fixture.StartResource(self.mock, EXAMPLE)
    self.mock.ticks(2)

    lu.assertNil(self.game.effects.MP_DeathInk_Color03)
end

-- ===================================================================
-- Other samples
-- ===================================================================

function TestExampleDeath:test_animal_death_has_no_killed_by_or_lines()
    self:RunDeath("show", "animal")

    lu.assertEquals(self:Field("labelAction"), "")
    lu.assertFalse(self:Field("showOpponentLines"))
end

function TestExampleDeath:test_weapon_without_text_says_it_without_one()
    self:RunDeath("show", "animal")

    lu.assertEquals(self:Field("labelDeathCause"), "Mauled to death")
end

function TestExampleDeath:test_fall_of_player_own_doing_is_fell()
    self:RunDeath("show", "fall")

    lu.assertEquals(self:Field("labelDeathCause"), "Fell")
end

function TestExampleDeath:test_sample_stays_when_cam_is_done()
    self.game.camera.ready = true
    self:RunDeath("show", "fall")
    self.game.camera.done = true

    self:RunFor(100)

    lu.assertTrue(self:Field("showScreen"))
end

function TestExampleDeath:test_hide_hides_screen()
    self:RunDeath("show", "fall")

    self:RunDeath("hide")

    lu.assertFalse(self:Field("showScreen"))
end

function TestExampleDeath:test_death_while_sample_shows_is_real_death()
    self:RunDeath("show", "fall")
    self:RunFor(100)

    self:Die(3, "WEAPON_REPEATER_CARBINE")

    lu.assertEquals(self.game.camera.target, 3)
end

function TestExampleDeath:test_real_death_replacing_sample_respawns()
    self:RunDeath("show", "fall")
    self:RunFor(100)
    self:Die(3, "WEAPON_REPEATER_CARBINE")
    self:RunFor(3100)

    self:Complete(RESPAWN, 3000)

    lu.assertEquals(#self.game.resurrections, 1)
end

-- ===================================================================
-- A death to another player, on the kill cam
-- ===================================================================

function TestExampleDeath:test_kill_cam_looks_at_killer()
    self.game.bones[1] = HEAD_BONE

    self:Die(2, "WEAPON_REVOLVER_CATTLEMAN")

    lu.assertEquals(self.game.camera.target, 2)
end

function TestExampleDeath:test_screen_waits_for_cam_photo()
    self:Die(2, "WEAPON_REVOLVER_CATTLEMAN")

    lu.assertFalse(self:Field("showScreen"))
end

function TestExampleDeath:test_prompts_wait_for_screen()
    self:Die(2, "WEAPON_REVOLVER_CATTLEMAN")

    self:RunFor(1000)

    lu.assertNil(self:Prompt(RESPAWN))
    lu.assertNil(self:Prompt(PARLEY))
end

function TestExampleDeath:test_screen_and_prompts_show_with_photo()
    self:DieToRival()

    lu.assertTrue(self:Field("showScreen"))
    lu.assertNotNil(self:Prompt(RESPAWN))
    lu.assertNotNil(self:Prompt(PARLEY))
end

function TestExampleDeath:test_respawn_fills_in_game_times_from_screen_showing()
    self:Die(2, "WEAPON_REVOLVER_CATTLEMAN")
    self:RunFor(1000)
    self.game.camera.ready = true

    self:RunFor(100)

    local respawn = self:Prompt(RESPAWN)
    lu.assertEquals(respawn.autoFillMs, 15000)
    lu.assertEquals(respawn.holdMs, 570)
end

function TestExampleDeath:test_real_death_plays_ink()
    self:DieToRival()

    lu.assertTrue(self.game.effects[INK])
end

function TestExampleDeath:test_names_killer()
    self:DieToRival()

    lu.assertEquals(self:Field("labelOpponent"), "Rival")
end

function TestExampleDeath:test_shot_to_head_is_headshot()
    self:DieToRival()

    lu.assertEquals(self:Field("labelDeathCause"), "Headshot with a Cattleman Revolver")
end

function TestExampleDeath:test_tally_counts_death()
    self:DieToRival()

    lu.assertEquals(self:Field("labelPlayerDeaths"), 1)
    lu.assertEquals(self:Field("labelPlayerKills"), 0)
end

function TestExampleDeath:test_screen_hides_when_cam_is_done_while_respawn_stays()
    self:DieToRival()
    self.game.camera.done = true

    self:RunFor(100)

    lu.assertFalse(self:Field("showScreen"))
    lu.assertNotNil(self:Prompt(RESPAWN))
end

function TestExampleDeath:test_ink_stops_when_cam_is_done()
    self:DieToRival()
    self.game.camera.done = true

    self:RunFor(100)

    lu.assertNil(self.game.effects[INK])
end

function TestExampleDeath:test_toggle_respawn_switches_to_camp()
    self:DieToRival()

    self:Complete(SWITCH, 100)

    lu.assertEquals(Death.ReadPromptText(self.mock, self:Prompt(RESPAWN)), "Respawn at your Camp")
end

function TestExampleDeath:test_respawn_at_camp_resurrects_player_at_camp()
    self:DieToRival()
    self:Complete(SWITCH, 100)

    self:Complete(RESPAWN, 3000)

    lu.assertEquals(#self.game.resurrections, 1)
    lu.assertAlmostEquals(self.game.resurrections[1].x, -282.8, 0.01)
end

function TestExampleDeath:test_respawn_removes_prompts_behind_fade_that_ends()
    self:DieToRival()

    self:Complete(RESPAWN, 3000)

    lu.assertNil(self:Prompt(RESPAWN))
    lu.assertFalse(self.mock.faded)
end

function TestExampleDeath:test_respawn_brings_player_back_nearby()
    self:DieToRival()

    self:Complete(RESPAWN, 3000)

    lu.assertEquals(self.game.resurrections[1].x, 0.0)
end

function TestExampleDeath:test_tally_counts_kill_and_both_deaths()
    local game = self.game
    self:DieToRival()
    self:Complete(RESPAWN, 3000)
    game.dead[2] = true
    game.killers[2] = 1
    self:RunFor(600)
    game.dead[2] = false
    self:RunFor(300)

    self:Die(2, "WEAPON_UNKNOWN_THING")

    lu.assertEquals(self:Field("labelPlayerKills"), 1)
    lu.assertEquals(self:Field("labelPlayerDeaths"), 2)
end

function TestExampleDeath:test_death_rules_do_not_name_is_random_line()
    self.game.camera.ready = true

    self:Die(2, "WEAPON_UNKNOWN_THING")

    lu.assertEquals(self:Field("labelDeathCause"), "Random")
end

-- ===================================================================
-- A stranger's death, as a woman
-- ===================================================================

--- Dies to a stranger's dynamite as a woman, with no kill cam photo.
function TestExampleDeath:DieToStranger()
    self.game.female = true
    self:Die(3, "WEAPON_THROWN_DYNAMITE")
end

function TestExampleDeath:test_woman_gets_feminine_text()
    self:DieToStranger()

    lu.assertEquals(self:Field("labelAction"), "Killed by (f)")
end

function TestExampleDeath:test_stranger_is_stranger()
    self:DieToStranger()

    lu.assertEquals(self:Field("labelOpponent"), "Stranger")
end

function TestExampleDeath:test_dynamite_blows_up()
    self:DieToStranger()

    lu.assertEquals(self:Field("labelDeathCause"), "Blew up")
end

function TestExampleDeath:test_stranger_offers_no_parley_or_tally()
    self:DieToStranger()

    lu.assertNil(self:Prompt(PARLEY))
    lu.assertFalse(self:Field("showKillDeathRatio"))
end

function TestExampleDeath:test_screen_shows_when_cam_photo_never_comes()
    self:DieToStranger()

    self:RunFor(3100)

    lu.assertTrue(self:Field("showScreen"))
end

function TestExampleDeath:test_living_again_hides_screen_and_prompts()
    self:DieToStranger()
    self:RunFor(3100)

    self.game.dead[1] = false
    self:RunFor(300)

    lu.assertFalse(self:Field("showScreen"))
    lu.assertNil(self:Prompt(RESPAWN))
end

-- ===================================================================
-- The late respawn
-- ===================================================================

function TestExampleDeath:test_late_respawn_counts_from_screen_showing()
    self:Die(0, "WEAPON_FALL")

    self:RunFor(31000)

    lu.assertEquals(#self.game.resurrections, 0)
end

function TestExampleDeath:test_player_still_dead_after_fallback_is_respawned()
    self:Die(0, "WEAPON_FALL")

    self:RunFor(33500)

    lu.assertEquals(#self.game.resurrections, 1)
end

os.exit(lu.LuaUnit.run())
