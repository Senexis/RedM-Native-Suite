-- Integration tests for example-emotes, run against the mock with
-- native-emotes: playing and equipping its kit emotes, keeping favorites, the
-- people around answering emotes, and gun spinning with the guns in hand

local lu = require("luaunit")
local Fixture = require("support.fixture")
local EmoteWheel = require("support.emotes")

local EXAMPLE <const> = "resources/[examples]/example-emotes"
local API <const> = "resources/native-emotes/client/api.lua"

-- The example's storage keys
local FAVORITES_KVP <const> = "example_emotes:favorites"
local TRICKS_KVP <const> = "example_emotes:spin_tricks"
local OFF_KVP <const> = "example_emotes:spin_off"

-- The emote types the game equips kit emotes for
local TAUNTS <const> = 2
local GREETS <const> = 3

-- The playback modes TaskPlayEmoteWithHash takes
local UPPER_BODY <const> = 0
local FULL_BODY <const> = 2

-- The people around the player, who faces +Y: in front 4 m away, behind, and
-- another player
local IN_FRONT <const> = 201
local BEHIND <const> = 202
local PLAYER <const> = 203

-- How long the example waits between a ped's answers, and how long it
-- remembers a ped, in ms, with some to spare
local COOLDOWN_MS <const> = 3000
local FORGET_MS <const> = 31000

-- The guns in hand
local REVOLVER <const> = 101
local PISTOL <const> = 102

--- Starts native-lib, native-shop, native-emotes and example-emotes, with what
--- the example keeps in its storage when given.
---@param stored table<string, string>? The example's storage.
---@return table Mock
---@return table game The game table of tests/mocks/emotes.lua.
local function startExample(stored)
    local Mock = Fixture.NewMock()
    local game = require("mocks.emotes").Install(Mock)
    require("mocks.native_shop").Install(Mock)
    Mock.kvp["example-emotes"] = stored
    Fixture.StartLibrary(Mock)
    local shopFiles = {}
    for _, path in ipairs(Fixture.GetClientFiles("resources/native-shop")) do
        -- The manifest's globs list data files the client reads on demand
        if not path:find("*", 1, true) then
            shopFiles[#shopFiles + 1] = path
        end
    end

    Mock.start("native-shop", shopFiles)
    Fixture.StartResource(Mock, "resources/native-emotes")
    Mock.ticks(3)
    Fixture.StartResource(Mock, EXAMPLE)
    Mock.ticks(2)
    return Mock, game
end

--- Gets the unsigned hash of a name.
---@param Mock table The mock.
---@param name string
---@return integer
local function hash(Mock, name)
    return Mock.u32(Mock.joaat(name))
end

--- Presses a slot button, then runs three frames.
---@param Mock table The mock.
---@param control string
local function pressButton(Mock, control)
    EmoteWheel.Press(Mock, control)
    Mock.ticks(3)
end

--- Gets the example's config.
---@param Mock table The mock.
---@return table Config
local function getConfig(Mock)
    return Mock.resources["example-emotes"].env.ExampleEmotes.Config
end

TestEmotesExamplePlay = {}

function TestEmotesExamplePlay:setUp()
    self.mock, self.game = startExample()
end

function TestEmotesExamplePlay:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Opens the wheel on the game's prompt, focuses a slot and lets go.
---@param slot integer
function TestEmotesExamplePlay:UseSlot(slot)
    EmoteWheel.PressPrompt(self.mock)
    self.mock.tick()
    EmoteWheel.Send(self.mock, "ITEM_FOCUSED", "EMOTES_MENU_SLOT", slot)
    EmoteWheel.ReleaseControls(self.mock)
    self.mock.ticks(3)
end

function TestEmotesExamplePlay:test_adds_every_kit_emote_and_Sit_Down()
    local count = Fixture.CallApi(self.mock, "example-emotes", "NativeEmotes", function(api)
        return #api.GetEmotes()
    end)

    lu.assertEquals(count, 119)
end

function TestEmotesExamplePlay:test_equips_each_slot_shown_kit_emote()
    lu.assertEquals(EmoteWheel.GetEquipped(self.mock, TAUNTS), hash(self.mock, "KIT_EMOTE_TAUNT_BEST_SHOT_1"))
end

function TestEmotesExamplePlay:test_equips_another_resource_shown_emote_too()
    self.mock.start("consumer", { API })
    Fixture.CallApi(self.mock, "consumer", "NativeEmotes", function(api)
        return api.AddEmote({
            id = "hat_tip",
            category = "greets",
            emote = "KIT_EMOTE_GREET_HAT_TIP_1",
            order = 1,
        })
    end)

    EmoteWheel.PressPrompt(self.mock)
    self.mock.ticks(2)

    lu.assertEquals(EmoteWheel.GetEquipped(self.mock, GREETS), hash(self.mock, "KIT_EMOTE_GREET_HAT_TIP_1"))
end

function TestEmotesExamplePlay:test_letting_go_plays_focused_taunt_on_whole_body()
    self:UseSlot(1)

    local last = self.game.plays[#self.game.plays]
    lu.assertEquals(last.emote, hash(self.mock, "KIT_EMOTE_TAUNT_BEST_SHOT_1"))
    lu.assertEquals(last.emoteType, TAUNTS)
    lu.assertEquals(last.mode, FULL_BODY)
    lu.assertTrue(last.canBreakOut)
end

function TestEmotesExamplePlay:test_game_plays_equipped_emote_from_its_button()
    pressButton(self.mock, "INPUT_EMOTE_TAUNT")

    lu.assertEquals(#self.game.plays, 0)
end

--- Turns the game's buttons off and takes the taunt the example equipped off,
--- so the example plays what a button uses.
function TestEmotesExamplePlay:TurnGameButtonsOff()
    getConfig(self.mock).gameButtons = false
    Fixture.CallApi(self.mock, "example-emotes", "NativeEmotes", function(api)
        return api.Equip("taunts", nil)
    end)
end

function TestEmotesExamplePlay:test_plays_button_emote_itself_without_game_buttons()
    self:TurnGameButtonsOff()

    pressButton(self.mock, "INPUT_EMOTE_TAUNT")

    lu.assertEquals(#self.game.plays, 1)
end

function TestEmotesExamplePlay:test_auto_plays_on_upper_body_while_moving()
    self:TurnGameButtonsOff()
    self.mock.ped.speed = 1.4

    pressButton(self.mock, "INPUT_EMOTE_TAUNT")

    lu.assertEquals(self.game.plays[#self.game.plays].mode, UPPER_BODY)
    lu.assertTrue(self.game.plays[#self.game.plays].secondary)
end

function TestEmotesExamplePlay:test_auto_plays_on_upper_body_while_riding()
    self:TurnGameButtonsOff()
    self.mock.ped.mounted = true

    pressButton(self.mock, "INPUT_EMOTE_TAUNT")

    lu.assertEquals(self.game.plays[#self.game.plays].mode, UPPER_BODY)
end

function TestEmotesExamplePlay:test_playback_set_in_config_wins_over_moving()
    self:TurnGameButtonsOff()
    getConfig(self.mock).playback = "fullBody"
    self.mock.ped.speed = 1.4

    pressButton(self.mock, "INPUT_EMOTE_TAUNT")

    lu.assertEquals(self.game.plays[#self.game.plays].mode, FULL_BODY)
end

function TestEmotesExamplePlay:test_equips_slots_again_when_native_emotes_restarts()
    self.mock.stop("native-emotes")

    Fixture.StartResource(self.mock, "resources/native-emotes")
    self.mock.ticks(5)

    lu.assertEquals(EmoteWheel.GetEquipped(self.mock, TAUNTS), hash(self.mock, "KIT_EMOTE_TAUNT_BEST_SHOT_1"))
end

TestEmotesExampleFavorites = {}

function TestEmotesExampleFavorites:setUp()
    self.mock, self.game = startExample()
    EmoteWheel.PressPrompt(self.mock)
    self.mock.tick()
    EmoteWheel.Send(self.mock, "ITEM_FOCUSED", "EMOTES_MENU_SLOT", 1)
    EmoteWheel.Send(self.mock, "ITEM_SELECTED", "EMOTE_SLOT_CYCLE_NEXT_REQUEST")
    self.mock.tick()
end

function TestEmotesExampleFavorites:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Uses the Favor prompt on the focused slot.
function TestEmotesExampleFavorites:Favor()
    EmoteWheel.Send(self.mock, "ITEM_SELECTED", "EMOTE_SLOT_FAVORITED")
    self.mock.tick()
end

--- Gets what the example keeps as favorites.
---@return string?
function TestEmotesExampleFavorites:GetStored()
    return (self.mock.kvp["example-emotes"] or {})[FAVORITES_KVP]
end

function TestEmotesExampleFavorites:test_cycling_equips_shown_emote()
    lu.assertEquals(EmoteWheel.GetEquipped(self.mock, TAUNTS), hash(self.mock, "KIT_EMOTE_TAUNT_BOOHOO_1"))
end

function TestEmotesExampleFavorites:test_Favor_favors_emote_and_keeps_it()
    self:Favor()

    lu.assertTrue(EmoteWheel.Read(self.mock, "slot1.favoredIcon_Visible"))
    lu.assertStrContains(self:GetStored(), "taunts=boohoo")
end

function TestEmotesExampleFavorites:test_wheel_starts_on_favorite()
    self:Favor()
    EmoteWheel.ReleaseControls(self.mock)
    self.mock.ticks(3)

    EmoteWheel.PressPrompt(self.mock)
    self.mock.tick()

    local id = Fixture.CallApi(self.mock, "example-emotes", "NativeEmotes", function(api)
        return api.GetShown("taunts").id
    end)
    lu.assertEquals(id, "boohoo")
end

function TestEmotesExampleFavorites:test_Favor_again_unfavors()
    self:Favor()

    self:Favor()

    lu.assertFalse(EmoteWheel.Read(self.mock, "slot1.favoredIcon_Visible"))
    lu.assertNotStrContains(self:GetStored(), "taunts=")
end

TestEmotesExampleReactions = {}

--- Starts the example with favorites and the people around, and hands out a
--- number for each speech line the game is given.
---@param favorites string? What the example keeps as favorites.
function TestEmotesExampleReactions:Start(favorites)
    self.mock, self.game = startExample(favorites and { [FAVORITES_KVP] = favorites })
    local vector3 = self.mock.globals.vector3
    self.mock.peds[IN_FRONT] = { coords = vector3(0.0, 4.0, 0.0) }
    self.mock.peds[BEHIND] = { coords = vector3(0.0, -2.0, 0.0) }
    self.mock.peds[PLAYER] = { coords = vector3(0.0, 2.0, 0.0), player = true }

    self.lines = {}
    self.mock.globals.VarString = function(_, _, text)
        self.lines[#self.lines + 1] = text
        return #self.lines
    end

    self.reactions = getConfig(self.mock).reactions
    self:Later(FORGET_MS)
end

function TestEmotesExampleReactions:setUp()
    self:Start()
end

function TestEmotesExampleReactions:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Moves the clock on.
---@param durationMs integer
function TestEmotesExampleReactions:Later(durationMs)
    self.mock.time = self.mock.time + durationMs
end

--- Gets the speech line and listener of the last speech a ped was told to say.
---@return string? line
---@return integer? listener
function TestEmotesExampleReactions:GetLastSpeech()
    local said = self.mock.speech[#self.mock.speech]
    if not said then return nil end

    local view = self.mock.DataView.Wrap(said.buffer)
    return self.lines[view:GetInt64(0)], view:GetInt32(32)
end

--- Uses a slot's shown emote with its button, a cooldown after the last.
---@param control string
function TestEmotesExampleReactions:Use(control)
    self:Later(COOLDOWN_MS)
    pressButton(self.mock, control)
end

--- Greets with the greets slot's shown emote.
function TestEmotesExampleReactions:Greet()
    self:Use("INPUT_EMOTE_GREET")
end

--- Taunts with the taunts slot's shown emote.
function TestEmotesExampleReactions:Taunt()
    self:Use("INPUT_EMOTE_TAUNT")
end

function TestEmotesExampleReactions:test_nearest_person_in_front_looks_and_greets_stranger()
    local lookAts = #self.mock.lookAts

    self:Greet()

    local line, listener = self:GetLastSpeech()
    lu.assertEquals(#self.mock.lookAts, lookAts + 1)
    lu.assertEquals(self.mock.lookAts[#self.mock.lookAts].ped, IN_FRONT)
    lu.assertEquals(line, "GREET_GENERAL_STRANGER")
    lu.assertEquals(listener, 1)
end

function TestEmotesExampleReactions:test_person_does_not_answer_again_right_away()
    self:Greet()
    local count = #self.mock.speech

    pressButton(self.mock, "INPUT_EMOTE_GREET")

    lu.assertEquals(#self.mock.speech, count)
end

function TestEmotesExampleReactions:test_second_greet_is_familiar()
    self:Greet()

    self:Greet()

    lu.assertEquals(self:GetLastSpeech(), "GREET_GENERAL_FAMILIAR")
end

function TestEmotesExampleReactions:test_third_greet_gets_next_line_voice_has_and_turn()
    self:Greet()
    self:Greet()
    self.mock.canSay = function(said)
        return self.lines[self.mock.DataView.Wrap(said.buffer):GetInt64(0)] ~= "PLAYER_ACTING_WEIRD"
    end
    local turns = #self.mock.turns

    self:Greet()

    lu.assertEquals(self:GetLastSpeech(), "WHATS_YOUR_PROBLEM")
    lu.assertEquals(#self.mock.turns, turns + 1)
end

function TestEmotesExampleReactions:test_fourth_greet_is_enough_and_person_walks_off()
    for _ = 1, 3 do
        self:Greet()
    end

    self:Greet()

    lu.assertEquals(self:GetLastSpeech(), "CUT_THAT_OUT")
    lu.assertEquals(self.mock.leaves[#self.mock.leaves].speed, 1.0)
end

function TestEmotesExampleReactions:test_person_stays_done_with_it()
    for _ = 1, 4 do
        self:Greet()
    end
    local leaves = #self.mock.leaves

    self:Greet()

    lu.assertEquals(self:GetLastSpeech(), "CUT_THAT_OUT")
    lu.assertEquals(#self.mock.leaves, leaves + 1)
end

function TestEmotesExampleReactions:test_person_forgets_after_a_while()
    self:Greet()
    self:Greet()

    self:Later(FORGET_MS)
    self:Greet()

    lu.assertEquals(self:GetLastSpeech(), "GREET_GENERAL_STRANGER")
end

function TestEmotesExampleReactions:test_escalateWithinMs_zero_makes_every_greet_first()
    self.reactions.escalateWithinMs = 0
    self:Greet()

    self:Greet()

    lu.assertEquals(self:GetLastSpeech(), "GREET_GENERAL_STRANGER")
end

function TestEmotesExampleReactions:test_leave_false_keeps_person_there()
    self.reactions.leave = false
    local leaves = #self.mock.leaves

    for _ = 1, 5 do
        self:Greet()
    end

    lu.assertEquals(#self.mock.leaves, leaves)
end

function TestEmotesExampleReactions:test_nobody_answers_when_off_in_config()
    self.reactions.enabled = false

    self:Greet()

    lu.assertEquals(#self.mock.speech, 0)
end

function TestEmotesExampleReactions:test_greet_with_gun_in_hand_sees_gun()
    self.mock.armed = true

    self:Greet()

    lu.assertEquals(self:GetLastSpeech(), "PLAYER_WEAPON_EQUIPPED")
end

function TestEmotesExampleReactions:test_scared_person_wants_no_trouble()
    self.reactions.threats = { scared = 1 }

    self:Taunt()

    lu.assertEquals(self:GetLastSpeech(), "DONT_WANT_TROUBLE")
end

function TestEmotesExampleReactions:test_scared_person_takes_threats_same_way_and_runs_far()
    self.reactions.threats = { scared = 1 }
    self:Taunt()
    self.reactions.threats = { brawl = 1 }

    self:Taunt()

    local flee = self.mock.leaves[#self.mock.leaves]
    lu.assertEquals(self:GetLastSpeech(), "GET_AWAY_FROM_ME")
    lu.assertEquals(flee.speed, 3.0)
    lu.assertEquals(flee.durationMs, -1)
    lu.assertEquals(flee.distance, 45.0)
    lu.assertTrue(self.mock.keepTasks[IN_FRONT])
end

function TestEmotesExampleReactions:test_person_that_fled_never_comes_back_to_chat()
    self.reactions.threats = { scared = 1 }
    self:Taunt()
    self:Taunt()
    local count = #self.mock.speech

    self:Greet()
    self:Later(FORGET_MS)
    self:Greet()

    lu.assertEquals(#self.mock.speech, count)
end

function TestEmotesExampleReactions:test_cursing_person_curses_back_then_warns()
    self.reactions.threats = { curse = 1 }
    self:Taunt()
    lu.assertEquals(self:GetLastSpeech(), "INSULT_RESPONSE")

    self:Taunt()

    lu.assertEquals(self:GetLastSpeech(), "FINAL_WARNING")
end

function TestEmotesExampleReactions:test_cursing_person_then_fights_player_with_fists()
    self.reactions.threats = { curse = 1 }
    self:Taunt()
    self:Taunt()

    self:Taunt()

    lu.assertEquals(self.mock.fights[#self.mock.fights].target, 1)
    lu.assertEquals(self.mock.weaponsSet[IN_FRONT], self.mock.joaat("WEAPON_UNARMED"))
end

function TestEmotesExampleReactions:test_fighting_person_does_not_stop_to_chat()
    self.reactions.threats = { curse = 1 }
    for _ = 1, 3 do
        self:Taunt()
    end
    local count = #self.mock.speech

    self:Taunt()

    lu.assertEquals(#self.mock.speech, count)
end

function TestEmotesExampleReactions:test_brawler_squares_up_first()
    self.reactions.threats = { brawl = 1 }

    self:Taunt()

    lu.assertEquals(#self.mock.fights, 0)
    lu.assertEquals(self:GetLastSpeech(), "FINAL_WARNING")
end

function TestEmotesExampleReactions:test_brawler_then_fights_without_its_weapons()
    self.reactions.threats = { brawl = 1 }
    self:Taunt()

    self:Taunt()

    lu.assertEquals(#self.mock.fights, 1)
    lu.assertTrue(self.mock.weaponsRemoved[IN_FRONT])
end

function TestEmotesExampleReactions:test_resource_ped_walks_off_instead_of_fighting()
    self.reactions.threats = { brawl = 1 }
    self.mock.peds[IN_FRONT].mission = true
    self:Taunt()

    self:Taunt()

    lu.assertEquals(#self.mock.fights, 0)
    lu.assertEquals(self:GetLastSpeech(), "GOOD_RIDDANCE")
end

function TestEmotesExampleReactions:test_brawl_false_starts_no_fights()
    self.reactions.threats = { brawl = 1 }
    self.reactions.brawl = false
    self:Taunt()

    self:Taunt()

    lu.assertEquals(#self.mock.fights, 0)
end

function TestEmotesExampleReactions:test_nobody_squares_up_to_gun_in_hand()
    self.reactions.threats = { brawl = 1 }
    self.mock.armed = true

    self:Taunt()

    lu.assertEquals(self:GetLastSpeech(), "DONT_WANT_TROUBLE")
end

function TestEmotesExampleReactions:test_all_threat_weights_zero_scares()
    self.reactions.threats = { scared = 0, curse = 0, brawl = 0 }

    self:Taunt()

    lu.assertEquals(self:GetLastSpeech(), "DONT_WANT_TROUBLE")
end

function TestEmotesExampleReactions:test_reaction_false_makes_nobody_answer()
    self:Start("actions=sit")
    getConfig(self.mock).gameButtons = false

    self:Use("INPUT_EMOTE_DANCE")

    lu.assertEquals(#self.mock.lookAts, 0)
end

TestEmotesExampleTaunts = {}

function TestEmotesExampleTaunts:setUp()
    TestEmotesExampleReactions.Start(self, "taunts=boohoo,actions=coin_flip")
end

function TestEmotesExampleTaunts:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

TestEmotesExampleTaunts.Later = TestEmotesExampleReactions.Later
TestEmotesExampleTaunts.GetLastSpeech = TestEmotesExampleReactions.GetLastSpeech
TestEmotesExampleTaunts.Use = TestEmotesExampleReactions.Use
TestEmotesExampleTaunts.Taunt = TestEmotesExampleReactions.Taunt

function TestEmotesExampleTaunts:test_locked_on_person_answers_taunt_with_insult()
    self.mock.lockedOn = BEHIND

    self:Taunt()

    lu.assertEquals(self.mock.lookAts[#self.mock.lookAts].ped, BEHIND)
    lu.assertEquals(self:GetLastSpeech(), "GENERIC_INSULT_MED_NEUTRAL")
end

function TestEmotesExampleTaunts:test_taunts_get_angrier_up_to_shouted_warning()
    self:Taunt()
    self:Taunt()
    lu.assertEquals(self:GetLastSpeech(), "GENERIC_INSULT_HIGH_NEUTRAL")

    self:Taunt()

    local speechParams = self.mock.DataView.Wrap(self.mock.speech[#self.mock.speech].buffer):GetInt32(24)
    lu.assertEquals(self:GetLastSpeech(), "FINAL_WARNING")
    lu.assertEquals(speechParams, self.mock.joaat("SPEECH_PARAMS_BEAT_SHOUTED_CLEAR"))
end

function TestEmotesExampleTaunts:test_taunt_with_gun_in_hand_is_threat()
    self.mock.armed = true
    getConfig(self.mock).reactions.threats = { scared = 1 }

    self:Taunt()

    lu.assertEquals(self:GetLastSpeech(), "DONT_WANT_TROUBLE")
end

function TestEmotesExampleTaunts:test_odd_action_gets_look_and_no_words()
    local lookAts = #self.mock.lookAts

    self:Use("INPUT_EMOTE_DANCE")

    lu.assertEquals(#self.mock.lookAts, lookAts + 1)
    lu.assertEquals(#self.mock.speech, 0)
end

TestEmotesExampleSpins = {}

function TestEmotesExampleSpins:setUp()
    self.mock, self.game = startExample()
    self.game.twirlable = { [REVOLVER] = true, [PISTOL] = true }
    self.config = getConfig(self.mock).gunSpinning
end

function TestEmotesExampleSpins:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Runs frames until the example looked at the guns in hand again.
function TestEmotesExampleSpins:Look()
    self.mock.ticks(35)
end

--- Gets the twirl kit last equipped, 0 for none.
---@return integer
function TestEmotesExampleSpins:GetKit()
    return self.game.spinKits[#self.game.spinKits] or 0
end

function TestEmotesExampleSpins:test_equips_no_kit_with_nothing_in_hand()
    self:Look()

    lu.assertEquals(self:GetKit(), 0)
end

function TestEmotesExampleSpins:test_equips_one_gun_kit_with_its_tricks()
    self.game.weapons[0] = REVOLVER

    self:Look()

    local kit = self.mock.joaat("KIT_EMOTE_TWIRL_GUN")
    lu.assertEquals(self:GetKit(), kit)
    lu.assertEquals(self.game.spinTricks[0], kit + 0)
    lu.assertEquals(self.game.spinTricks[3], kit + 3)
end

function TestEmotesExampleSpins:test_puts_kit_in_inventory_through_native_emotes()
    self.game.weapons[0] = REVOLVER

    self:Look()

    local added = false
    for _, call in ipairs(self.mock.natives or {}) do
        if call.hash == 0xCB5D11F9508A928D and self.mock.u32(call.args[4]) == hash(self.mock, "KIT_EMOTE_TWIRL_GUN") then -- _INVENTORY_ADD_ITEM_WITH_GUID
            added = true
        end
    end

    lu.assertTrue(added)
end

function TestEmotesExampleSpins:test_equips_nothing_again_for_same_guns()
    self.game.weapons[0] = REVOLVER
    self:Look()
    local equips = #self.game.spinKits

    self:Look()

    lu.assertEquals(#self.game.spinKits, equips)
end

function TestEmotesExampleSpins:test_equips_dual_kit_with_two_guns()
    self.game.weapons[0] = REVOLVER
    self.game.weapons[1] = PISTOL

    self:Look()

    lu.assertEquals(self:GetKit(), self.mock.joaat("KIT_EMOTE_TWIRL_GUN_DUAL"))
end

function TestEmotesExampleSpins:test_dual_off_equips_one_gun_kit()
    self.config.dual = false
    self.game.weapons[0] = REVOLVER
    self.game.weapons[1] = PISTOL

    self:Look()

    lu.assertEquals(self:GetKit(), self.mock.joaat("KIT_EMOTE_TWIRL_GUN"))
end

function TestEmotesExampleSpins:test_equips_left_holster_kit_for_gun_from_left_holster()
    self.game.weapons[0] = REVOLVER
    self.game.rightAttach = 3

    self:Look()

    lu.assertEquals(self:GetKit(), self.mock.joaat("KIT_EMOTE_TWIRL_GUN_LEFT_HOLSTER"))
end

function TestEmotesExampleSpins:test_configured_tricks_and_minus_one_for_empty_slot()
    self.config.tricks = { 5, -1, 4, 2 }
    self.game.weapons[0] = REVOLVER

    self:Look()

    lu.assertEquals(self.game.spinTricks[0], self.mock.joaat("KIT_EMOTE_TWIRL_GUN") + 5)
    lu.assertEquals(self.game.spinTricks[1], -1)
end

function TestEmotesExampleSpins:test_equips_no_kit_for_gun_that_cannot_be_spun()
    self.game.weapons[0] = 999

    self:Look()

    lu.assertEquals(self:GetKit(), 0)
end

function TestEmotesExampleSpins:test_equips_no_kit_when_off_in_config()
    self.config.enabled = false
    self.game.weapons[0] = REVOLVER

    self:Look()

    lu.assertEquals(self:GetKit(), 0)
end

function TestEmotesExampleSpins:test_takes_kit_off_when_example_stops()
    self.game.weapons[0] = REVOLVER
    self:Look()

    self.mock.stop("example-emotes")

    lu.assertEquals(self.game.spinKits[#self.game.spinKits], 0)
end

TestEmotesExampleStoredSpins = {}

function TestEmotesExampleStoredSpins:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Starts the example with what it keeps, a revolver in hand, and looks.
---@param stored table<string, string>
function TestEmotesExampleStoredSpins:Start(stored)
    self.mock, self.game = startExample(stored)
    self.game.twirlable = { [REVOLVER] = true }
    self.game.weapons[0] = REVOLVER
    self.mock.ticks(35)
end

function TestEmotesExampleStoredSpins:test_reads_tricks_back_from_storage()
    self:Start({ [TRICKS_KVP] = "[5,4,-1,1]" })

    local kit = self.mock.joaat("KIT_EMOTE_TWIRL_GUN")
    lu.assertEquals(self.game.spinTricks[0], kit + 5)
    lu.assertEquals(self.game.spinTricks[1], kit + 4)
    lu.assertEquals(self.game.spinTricks[2], -1)
end

function TestEmotesExampleStoredSpins:test_ignores_stored_tricks_that_are_not_four()
    self:Start({ [TRICKS_KVP] = "[1,2]" })

    lu.assertEquals(self.game.spinTricks[0], self.mock.joaat("KIT_EMOTE_TWIRL_GUN") + 0)
end

function TestEmotesExampleStoredSpins:test_stays_off_when_player_turned_it_off()
    self:Start({ [OFF_KVP] = "1" })

    lu.assertEquals(self.game.spinKits[#self.game.spinKits] or 0, 0)
end

os.exit(lu.LuaUnit.run())
