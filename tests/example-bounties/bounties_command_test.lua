-- Integration tests for example-bounties, run against the mock with
-- native-bounties and native-translate: the board at Valentine, walking up,
-- the Bounty Board prompt, picking, reading, changing posters, the legendary
-- bounties, walking away and the /bounties_example command

local lu = require("luaunit")
local Fixture = require("support.fixture")
local BountyBoard = require("support.bounties")

local EXAMPLE <const> = "resources/[examples]/example-bounties"

-- The prompt that opens the board, and the board's own
local USE <const> = "INPUT_CONTEXT_X"
local PICK <const> = "INPUT_GAME_MENU_ACCEPT"
local READ <const> = "INPUT_GAME_MENU_OPTION"
local NEXT <const> = "INPUT_GAME_MENU_RIGHT"
local PREVIOUS <const> = "INPUT_GAME_MENU_LEFT"
local UP <const> = "INPUT_GAME_MENU_UP"
local DOWN <const> = "INPUT_GAME_MENU_DOWN"
local LEGENDARY <const> = "INPUT_GAME_MENU_EXTRA_OPTION"

-- The precision the camera's place is checked to, in metres
local NEAR <const> = 0.001

--- Reads one of the board's fields.
---@param Mock table The mock.
---@param container string Such as "Poster0".
---@param name string The field.
---@return any
local function read(Mock, container, name)
    return BountyBoard.Read(Mock, container, name)
end

TestBountiesExample = {}

function TestBountiesExample:setUp()
    self.mock = Fixture.NewMock()
    self.game = require("mocks.bounties").Install(self.mock)
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-bounties")
    Fixture.StartResource(self.mock, "resources/native-translate")
    Fixture.StartResource(self.mock, EXAMPLE)
    self.mock.ticks(3)
    self.config = self.mock.resources["example-bounties"].env.ExampleBounties.Config
end

function TestBountiesExample:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Moves the player a distance east of the board, then runs frames.
---@param distance number In metres.
---@param frames integer
function TestBountiesExample:StandAt(distance, frames)
    self.game.player.position = self.config.boardPosition + self.mock.globals.vector3(distance, 0.0, 0.0)
    self.mock.ticks(frames)
end

--- Walks up to the board and uses the Bounty Board prompt.
function TestBountiesExample:OpenBoard()
    if self.game.player.position.x ~= self.config.boardPosition.x + 1.0 then
        self:StandAt(1.0, 40)
    end

    BountyBoard.Press(self.mock, USE)
    self.mock.ticks(3)
end

--- Uses a prompt of the board.
---@param control string The control's name.
function TestBountiesExample:Press(control)
    BountyBoard.Press(self.mock, control)
end

--- Calls body as the example, with one of its namespaces.
---@param namespace string "NativeBounties" or "NativeTranslate".
---@param body function Gets the namespace.
---@return any ... What body returns.
function TestBountiesExample:CallExample(namespace, body)
    return Fixture.CallApi(self.mock, "example-bounties", namespace, body)
end

function TestBountiesExample:test_loads_board_map_piece()
    lu.assertTrue(self.game.world.imaps[self.mock.u32(self.mock.joaat("MP007_VALENTINE_BOUNTYBOARD"))])
end

function TestBountiesExample:test_hangs_bounty_in_first_slot()
    lu.assertTrue(read(self.mock, "Poster0", "isVisible"))
    lu.assertEquals(read(self.mock, "Poster0", "name"), "Cyrus Bell")
    lu.assertEquals(read(self.mock, "Poster0", "price"), "REWARD $")
    lu.assertEquals(read(self.mock, "Poster0", "header"), "WANTED")
end

function TestBountiesExample:test_each_bounty_has_its_own_style()
    lu.assertEquals(read(self.mock, "Poster1", "type"), 2)
end

function TestBountiesExample:test_dead_or_alive_bounty_says_so_with_every_key_set()
    lu.assertEquals(read(self.mock, "Poster2", "header"), "DEAD OR ALIVE")
    lu.assertTrue(read(self.mock, "Poster2", "isDiffVisible"))
end

function TestBountiesExample:test_first_poster_shows_game_mugshot()
    lu.assertEquals(read(self.mock, "Poster0", "txd"), self.mock.joaat("bounty_target_03"))
    lu.assertEquals(read(self.mock, "Poster0", "tex"), self.mock.joaat("bounty_target_03"))
end

function TestBountiesExample:test_each_hanging_poster_shows_its_own_picture()
    local pictures = {}
    for slot = 0, 2 do
        pictures[slot + 1] = ("%s/%s"):format(read(self.mock, "Poster" .. slot, "txd"), read(self.mock, "Poster" .. slot, "tex"))
    end

    lu.assertNotEquals(pictures[1], pictures[2])
    lu.assertNotEquals(pictures[1], pictures[3])
    lu.assertNotEquals(pictures[2], pictures[3])
end

function TestBountiesExample:test_board_is_not_drawn_while_player_is_away()
    lu.assertFalse(BountyBoard.IsDrawn(self.mock))
end

function TestBountiesExample:test_board_shows_when_player_nears_it()
    self:StandAt(1.0, 40)

    lu.assertTrue(BountyBoard.IsDrawn(self.mock))
end

function TestBountiesExample:test_stands_poster_prop_on_its_model_per_slot_when_map_has_none()
    self:StandAt(1.0, 40)

    lu.assertEquals(#self.game.world.created, 3)
    for slot = 1, 3 do
        local model = ("mp005_p_mp_bountyposter%02dx"):format(slot)
        lu.assertEquals(self.game.world.created[slot].model, self.mock.u32(self.mock.joaat(model)), "slot " .. slot)
    end
end

function TestBountiesExample:test_Bounty_Board_prompt_shows_at_board()
    self:StandAt(1.0, 40)

    local prompt = BountyBoard.FindPrompt(self.mock, USE)
    lu.assertNotNil(prompt)
    lu.assertTrue(prompt.visible)
end

function TestBountiesExample:test_Bounty_Board_prompt_opens_board_and_hides_itself()
    self:OpenBoard()

    lu.assertNotNil(BountyBoard.FindPrompt(self.mock, PICK))
    lu.assertFalse(BountyBoard.FindPrompt(self.mock, USE).visible)
end

function TestBountiesExample:test_opening_board_lights_first_prop()
    self:OpenBoard()

    lu.assertTrue(self.game.light.lit[self.game.world.created[1].entity])
end

function TestBountiesExample:test_board_camera_frames_board_from_middle_poster()
    self:OpenBoard()

    local view = self.game.cameras.made[self.game.cameras.nextCam]
    local middle = self.game.places[self.game.world.created[2].entity]
    lu.assertTrue(self.game.cameras.rendering)
    lu.assertAlmostEquals(#(view.position - middle.position), math.sqrt(0.612 ^ 2 + 0.226 ^ 2), NEAR)
    lu.assertAlmostEquals(view.rotation.z % 360.0, 9.0, NEAR)
end

function TestBountiesExample:test_pick_takes_bounty_off_board_for_next()
    self:OpenBoard()

    self:Press(PICK)
    self.mock.ticks(3)

    lu.assertEquals(read(self.mock, "Poster0", "name"), "The De la Mare Gang")
end

function TestBountiesExample:test_pick_closes_prompts_and_posts_notice()
    self:OpenBoard()
    local notices = self.game.notices

    self:Press(PICK)
    self.mock.ticks(3)

    lu.assertNil(BountyBoard.FindPrompt(self.mock, PICK))
    lu.assertTrue(self.game.notices > notices)
end

function TestBountiesExample:test_second_pick_takes_nothing_and_posts_notice()
    self:OpenBoard()
    self:Press(PICK)
    self.mock.ticks(3)
    self:OpenBoard()
    local notices = self.game.notices

    self:Press(PICK)
    self.mock.ticks(3)

    lu.assertEquals(read(self.mock, "Poster0", "name"), "The De la Mare Gang")
    lu.assertTrue(self.game.notices > notices)
end

function TestBountiesExample:test_Change_Poster_hangs_another_bounty()
    self:OpenBoard()

    self:Press(DOWN)

    lu.assertEquals(read(self.mock, "Poster0", "name"), "The De la Mare Gang")
end

function TestBountiesExample:test_last_slot_turns_from_its_bounty_to_legendary_bounty()
    self:OpenBoard()
    self:Press(NEXT)
    self:Press(NEXT)

    self:Press(DOWN)

    lu.assertFalse(read(self.mock, "Poster2", "isVisible"))
    lu.assertTrue(read(self.mock, "legendaryPoster2", "isVisible"))
    lu.assertEquals(read(self.mock, "legendaryPoster2", "header"), "Barbarella Alcazar")
    lu.assertEquals(read(self.mock, "legendaryPoster2", "setDifficulty"), 3)
end

function TestBountiesExample:test_last_slot_turns_to_next_legendary_bounty()
    self:OpenBoard()
    self:Press(NEXT)
    self:Press(NEXT)
    self:Press(DOWN)

    self:Press(DOWN)

    lu.assertEquals(read(self.mock, "legendaryPoster2", "header"), 'Gene "Beau" Finley')
end

function TestBountiesExample:test_last_slot_turns_back_to_its_bounty_never_advert()
    self:OpenBoard()
    self:Press(NEXT)
    self:Press(NEXT)
    self:Press(DOWN)
    self:Press(DOWN)

    self:Press(DOWN)

    lu.assertFalse(read(self.mock, "legendaryPoster2", "isVisible"))
    lu.assertTrue(read(self.mock, "Poster2", "isVisible"))
    lu.assertFalse(read(self.mock, "advertPoster2", "isVisible"))
end

function TestBountiesExample:test_Up_turns_last_slot_back()
    self:OpenBoard()
    self:Press(NEXT)
    self:Press(NEXT)

    self:Press(UP)

    lu.assertEquals(read(self.mock, "legendaryPoster2", "header"), 'Gene "Beau" Finley')
end

function TestBountiesExample:test_Legendary_Bounties_shows_first_one_and_focuses_it()
    self:OpenBoard()
    self:Press(NEXT)
    self:Press(NEXT)
    self:Press(UP)
    self:Press(PREVIOUS)

    self:Press(LEGENDARY)

    lu.assertEquals(read(self.mock, "legendaryPoster2", "header"), "Barbarella Alcazar")
    lu.assertEquals(
        self:CallExample("NativeBounties", function(api)
            return api.GetFocus()
        end),
        3
    )
end

function TestBountiesExample:test_pick_on_legendary_poster_hunts_it_and_leaves_it_up()
    self:OpenBoard()
    self:Press(LEGENDARY)
    local notices = self.game.notices
    local from = #self.mock.log

    self:Press(PICK)
    self.mock.ticks(3)

    lu.assertTrue(self.game.notices > notices)
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Pick: slot 3, legendary3.")
    lu.assertNil(BountyBoard.FindPrompt(self.mock, PICK))
    lu.assertTrue(read(self.mock, "legendaryPoster2", "isVisible"))
    lu.assertEquals(
        self:CallExample("ExampleBounties", function(example)
            return example.Posters.hunting.id
        end),
        "alcazar"
    )
end

function TestBountiesExample:test_Read_opens_translation_overlay_with_board_prompts_shut()
    self:OpenBoard()

    self:Press(READ)
    self.mock.ticks(5)

    lu.assertTrue(self:CallExample("NativeTranslate", function(api)
        return api.IsOpen()
    end))
    lu.assertNil(BountyBoard.FindPrompt(self.mock, PICK))
    lu.assertTrue(self.game.cameras.rendering)
end

function TestBountiesExample:test_closing_overlay_goes_back_to_board_view()
    self:OpenBoard()
    local boardCam = self.game.cameras.nextCam
    self:Press(READ)
    self.mock.ticks(5)

    self:CallExample("NativeTranslate", function(api)
        return api.Close()
    end)
    self.mock.ticks(60)

    local blend = self.game.cameras.blends[#self.game.cameras.blends]
    lu.assertNotNil(BountyBoard.FindPrompt(self.mock, PICK))
    lu.assertTrue(self.game.cameras.rendering)
    lu.assertEquals(blend.to, boardCam)
    lu.assertTrue(self.game.cameras.made[blend.from].alive)
end

function TestBountiesExample:test_walking_away_closes_prompts_board_and_camera()
    self:OpenBoard()

    self:StandAt(self.config.showDistanceM + 10.0, 60)

    lu.assertNil(BountyBoard.FindPrompt(self.mock, PICK))
    lu.assertFalse(BountyBoard.IsDrawn(self.mock))
    lu.assertFalse(self.game.cameras.rendering)
    lu.assertEquals(BountyBoard.CountLiveCameras(self.game), 0)
end

function TestBountiesExample:test_done_turns_bounty_in_so_next_pick_takes_one()
    self:OpenBoard()
    self:Press(PICK)
    self.mock.ticks(3)

    Fixture.RunCommand(self.mock, self.config.command, { "done" })
    self:OpenBoard()
    self:Press(PICK)
    self.mock.ticks(3)

    lu.assertNotEquals(read(self.mock, "Poster0", "name"), "The De la Mare Gang")
end

function TestBountiesExample:test_done_posts_notice_when_player_hunts_nobody()
    local notices = self.game.notices

    Fixture.RunCommand(self.mock, self.config.command, { "done" })

    lu.assertTrue(self.game.notices > notices)
end

function TestBountiesExample:test_reset_hangs_every_bounty_again()
    self:OpenBoard()
    self:Press(PICK)
    self.mock.ticks(3)

    Fixture.RunCommand(self.mock, self.config.command, { "reset" })

    lu.assertEquals(read(self.mock, "Poster0", "name"), "Cyrus Bell")
    lu.assertEquals(read(self.mock, "Poster1", "type"), 2)
end

function TestBountiesExample:test_stopping_example_deletes_its_props()
    self:StandAt(1.0, 40)

    self.mock.stop("example-bounties")

    for slot = 1, 3 do
        lu.assertTrue(self.game.world.deleted[self.game.world.created[slot].entity], "slot " .. slot)
    end
end

os.exit(lu.LuaUnit.run())
