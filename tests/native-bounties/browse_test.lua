-- Integration tests for browsing native-bounties' board, run against the mock
-- with two consumer resources: the prompts, the focus over the slots that show
-- something, the light, sounds and cameras, every event with its poster, prompt
-- changes, one browse at a time, closing and the owner stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")
local BountyBoard = require("support.bounties")

local CORE <const> = "resources/native-bounties"
local API <const> = "resources/native-bounties/client/api.lua"

-- The events a browse sends
local EVENTS <const> = { "focus", "pick", "read", "change", "legendary", "close" }

-- The props of slots 1 and 3, which face south side by side
local LEFT_PROP <const> = 11
local RIGHT_PROP <const> = 13
local ENTITIES <const> = { [1] = LEFT_PROP, [3] = RIGHT_PROP }

-- The controls of the board's prompts
local CONTROLS <const> = {
    "INPUT_GAME_MENU_CANCEL",
    "INPUT_GAME_MENU_ACCEPT",
    "INPUT_GAME_MENU_OPTION",
    "INPUT_GAME_MENU_RIGHT",
    "INPUT_GAME_MENU_LEFT",
    "INPUT_GAME_MENU_UP",
    "INPUT_GAME_MENU_DOWN",
    "INPUT_GAME_MENU_EXTRA_OPTION",
}

-- The precision the cameras' places are checked to, in metres
local NEAR <const> = 0.001

--- Calls body as a consumer, with its NativeBounties.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeBounties.
---@return any ... What body returns.
local function callBounties(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeBounties", body)
end

--- Starts native-lib, native-bounties and the consumers "first" and "second",
--- with the board showing poster 1 and legendary poster 3 and the props placed.
--- "first" hears its own browse's events, "second" every resource's.
---@return table Mock
---@return table game The game table of tests/mocks/bounties.lua.
---@return table[] heard The events "first" heard, as { name, event }.
---@return table[] heardAll The events "second" heard, as { name, event }.
local function startBoard()
    local Mock = Fixture.NewMock()
    local game = require("mocks.bounties").Install(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)

    local vector3 = Mock.globals.vector3
    game.places[LEFT_PROP] = { position = vector3(-0.4, 0.0, 1.0), heading = 180.0 }
    game.places[RIGHT_PROP] = { position = vector3(0.4, 0.0, 1.0), heading = 180.0 }

    local heard = {}
    local heardAll = {}
    callBounties(Mock, "first", function(api)
        api.GetPoster(1):Update({ visible = true, name = "Cyrus Bell" })
        api.GetLegendaryPoster(3):SetVisible(true)
        for _, name in ipairs(EVENTS) do
            api.AddEventHandler(name, function(event)
                heard[#heard + 1] = { name = name, event = event }
            end)
        end

        return api.Show()
    end)
    callBounties(Mock, "second", function(api)
        for _, name in ipairs(EVENTS) do
            api.AddEventHandler(name, function(event)
                heardAll[#heardAll + 1] = { name = name, event = event }
            end, { allResources = true })
        end
    end)
    Mock.ticks(3)
    return Mock, game, heard, heardAll
end

--- Opens a browse as "first", then runs two frames.
---@param Mock table The mock.
---@param options table? Open's options.
---@return any ... What Open returned.
local function open(Mock, options)
    local results = table.pack(callBounties(Mock, "first", function(api)
        return api.Open(options)
    end))
    Mock.ticks(2)
    return table.unpack(results, 1, results.n)
end

--- Closes the browse as "first", then runs two frames.
---@param Mock table The mock.
---@param ... any Close's arguments.
local function close(Mock, ...)
    local arguments = table.pack(...)
    callBounties(Mock, "first", function(api)
        return api.Close(table.unpack(arguments, 1, arguments.n))
    end)
    Mock.ticks(2)
end

TestBountiesOpen = {}

function TestBountiesOpen:setUp()
    self.mock, self.game, self.heard, self.heardAll = startBoard()
end

function TestBountiesOpen:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestBountiesOpen:test_Open_returns_true()
    local ok = open(self.mock, { entities = ENTITIES })

    lu.assertTrue(ok)
end

function TestBountiesOpen:test_Open_refuses_entities_that_are_not_props_by_slot()
    local ok, reason = open(self.mock, { entities = "board" })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "bad options")
end

function TestBountiesOpen:test_Open_refuses_prompt_that_is_not_text()
    local ok, reason = open(self.mock, { prompts = { pick = {} } })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "bad options")
end

function TestBountiesOpen:test_Open_focuses_slot_asked_for()
    open(self.mock, { focus = 3 })

    lu.assertEquals(self.heard[#self.heard].event.slot, 3)
end

function TestBountiesOpen:test_Close_closes_with_reason_script()
    open(self.mock, { focus = 3 })

    close(self.mock)

    lu.assertEquals(self.heard[#self.heard].event.reason, "script")
end

function TestBountiesOpen:test_browse_without_props_takes_no_camera()
    open(self.mock, { focus = 3 })

    lu.assertFalse(self.game.cameras.rendering)
end

function TestBountiesOpen:test_camera_false_takes_no_camera()
    open(self.mock, { entities = { [1] = LEFT_PROP }, camera = false })

    lu.assertFalse(self.game.cameras.rendering)
end

function TestBountiesOpen:test_browse_closes_when_its_owner_stops()
    callBounties(self.mock, "second", function(api)
        return api.Open()
    end)
    self.mock.ticks(2)

    self.mock.stop("second")
    self.mock.ticks(2)

    lu.assertNil(BountyBoard.FindPrompt(self.mock, "INPUT_GAME_MENU_ACCEPT"))
end

TestBountiesBrowse = {}

function TestBountiesBrowse:setUp()
    self.mock, self.game, self.heard, self.heardAll = startBoard()
    open(self.mock, { entities = ENTITIES })
    self.boardCam = self.game.cameras.nextCam
end

function TestBountiesBrowse:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Gets the last event "first" heard.
---@return table heard { name, event }
function TestBountiesBrowse:GetLast()
    return self.heard[#self.heard]
end

--- Uses the prompt on a control.
---@param control string The control's name.
function TestBountiesBrowse:Press(control)
    BountyBoard.Press(self.mock, control)
end

--- Calls body as "first", with its NativeBounties.
---@param body function Gets NativeBounties.
---@return any ... What body returns.
function TestBountiesBrowse:CallFirst(body)
    return callBounties(self.mock, "first", body)
end

function TestBountiesBrowse:test_browse_runs_one_loop()
    lu.assertEquals(self.mock.liveThreads("native-bounties"), 1)
end

function TestBountiesBrowse:test_prompts_register_as_game_does()
    for _, control in ipairs(CONTROLS) do
        local prompt = BountyBoard.FindPrompt(self.mock, control)
        lu.assertEquals(prompt.priority, 3, control)
        lu.assertEquals(prompt.transportMode, 0, control)
        lu.assertTrue(prompt.attributes[18], control)
    end
end

function TestBountiesBrowse:test_exit_and_legendary_prompts_show()
    lu.assertTrue(BountyBoard.FindPrompt(self.mock, "INPUT_GAME_MENU_CANCEL").visible)
    lu.assertTrue(BountyBoard.FindPrompt(self.mock, "INPUT_GAME_MENU_EXTRA_OPTION").visible)
end

function TestBountiesBrowse:test_close_command_closes_browse_with_reason_script()
    Fixture.RunCommand(self.mock, "native_bounties", { "close" })

    lu.assertEquals(self:GetLast().name, "close")
    lu.assertEquals(self:GetLast().event.reason, "script")
    lu.assertNil(BountyBoard.FindPrompt(self.mock, "INPUT_GAME_MENU_CANCEL"))
    lu.assertFalse(self.game.cameras.rendering)
    lu.assertTrue(self.game.cameras.control)
end

function TestBountiesBrowse:test_close_command_names_owner()
    local from = #self.mock.log

    Fixture.RunCommand(self.mock, "native_bounties", { "close" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Closed the bounty board's browse of first.")
end

function TestBountiesBrowse:test_close_command_with_nobody_browsing_says_so()
    self:Press("INPUT_GAME_MENU_CANCEL")
    local from = #self.mock.log

    Fixture.RunCommand(self.mock, "native_bounties", { "close" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Nobody browses the bounty board.")
end

function TestBountiesBrowse:test_pick_prompt_shows_game_text()
    lu.assertEquals(BountyBoard.GetPromptText(self.mock, "INPUT_GAME_MENU_ACCEPT"), "Choose Bounty Poster")
end

function TestBountiesBrowse:test_prompt_without_game_text_has_one()
    lu.assertNotNil(BountyBoard.GetPromptText(self.mock, "INPUT_GAME_MENU_EXTRA_OPTION"))
end

function TestBountiesBrowse:test_board_has_eight_prompts()
    lu.assertEquals(#self.mock.prompts, 8)
end

function TestBountiesBrowse:test_opening_focuses_first_slot_that_shows_something()
    lu.assertEquals(self:GetLast().name, "focus")
    lu.assertEquals(self:GetLast().event.slot, 1)
end

function TestBountiesBrowse:test_focus_event_carries_slot_poster_handle()
    local same = self:CallFirst(function(api)
        return self:GetLast().event.poster == api.GetPoster(1)
    end)

    lu.assertTrue(same)
end

function TestBountiesBrowse:test_resource_listening_to_all_hears_focus()
    lu.assertEquals(self.heardAll[#self.heardAll].name, "focus")
end

function TestBountiesBrowse:test_focused_prop_lights_up_with_selection_effect()
    lu.assertTrue(self.game.light.mask)
    lu.assertTrue(self.game.light.lit[LEFT_PROP])
    lu.assertTrue(self.game.light.effects.MP_BountySelection)
end

function TestBountiesBrowse:test_board_camera_cuts_in()
    lu.assertTrue(self.game.cameras.rendering)
    lu.assertFalse(self.game.cameras.eased)
end

function TestBountiesBrowse:test_board_view_is_only_live_camera_and_active()
    lu.assertEquals(BountyBoard.CountLiveCameras(self.game), 1)
    lu.assertTrue(self.game.cameras.active[self.boardCam])
end

function TestBountiesBrowse:test_board_view_stands_in_front_of_first_prop()
    local view = self.game.cameras.made[self.boardCam]

    lu.assertAlmostEquals(view.position.x, -0.4, NEAR)
    lu.assertAlmostEquals(view.position.y, -0.612, NEAR)
    lu.assertAlmostEquals(view.position.z, 1.226, NEAR)
end

function TestBountiesBrowse:test_board_view_looks_back_level_with_game_fov()
    local view = self.game.cameras.made[self.boardCam]

    lu.assertAlmostEquals(view.rotation.x, 0.0, NEAR)
    lu.assertAlmostEquals(view.rotation.z % 360.0, 0.0, NEAR)
    lu.assertEquals(view.fov, 70.0)
end

function TestBountiesBrowse:test_player_stands_still_while_browsing()
    lu.assertFalse(self.game.cameras.control)
end

function TestBountiesBrowse:test_Next_skips_slot_that_shows_nothing()
    self:Press("INPUT_GAME_MENU_RIGHT")

    lu.assertEquals(self:GetLast().event.slot, 3)
end

function TestBountiesBrowse:test_focus_on_legendary_slot_carries_its_handle()
    self:Press("INPUT_GAME_MENU_RIGHT")

    local same = self:CallFirst(function(api)
        return self:GetLast().event.poster == api.GetLegendaryPoster(3)
    end)

    lu.assertTrue(same)
end

function TestBountiesBrowse:test_Next_plays_game_sound()
    self:Press("INPUT_GAME_MENU_RIGHT")

    lu.assertEquals(self.game.sounds[#self.game.sounds], self.mock.u32(self.mock.joaat("NAV_RIGHT")))
end

function TestBountiesBrowse:test_light_moves_with_focus()
    self:Press("INPUT_GAME_MENU_RIGHT")

    lu.assertTrue(self.game.light.lit[RIGHT_PROP])
    lu.assertNil(self.game.light.lit[LEFT_PROP])
end

function TestBountiesBrowse:test_Next_wraps_around()
    self:Press("INPUT_GAME_MENU_RIGHT")

    self:Press("INPUT_GAME_MENU_RIGHT")

    lu.assertEquals(self:GetLast().event.slot, 1)
end

function TestBountiesBrowse:test_Previous_goes_back_with_its_own_sound()
    self:Press("INPUT_GAME_MENU_LEFT")

    lu.assertEquals(self:GetLast().event.slot, 3)
    lu.assertEquals(self.game.sounds[#self.game.sounds], self.mock.u32(self.mock.joaat("NAV_LEFT")))
end

function TestBountiesBrowse:test_pick_prompt_sends_pick_for_focused_slot()
    self:Press("INPUT_GAME_MENU_LEFT")

    self:Press("INPUT_GAME_MENU_ACCEPT")

    lu.assertEquals(self:GetLast().name, "pick")
    lu.assertEquals(self:GetLast().event.slot, 3)
end

function TestBountiesBrowse:test_Read_sends_read()
    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(self:GetLast().name, "read")
end

function TestBountiesBrowse:test_Read_blends_from_board_view_in_game_time()
    local blends = #self.game.cameras.blends

    self:Press("INPUT_GAME_MENU_OPTION")

    local blend = self.game.cameras.blends[#self.game.cameras.blends]
    lu.assertEquals(#self.game.cameras.blends, blends + 1)
    lu.assertEquals(blend.from, self.boardCam)
    lu.assertEquals(blend.duration, 750)
end

function TestBountiesBrowse:test_Read_blends_to_close_view_of_focused_poster()
    self:Press("INPUT_GAME_MENU_LEFT")

    self:Press("INPUT_GAME_MENU_OPTION")

    local view = self.game.cameras.made[self.game.cameras.blends[#self.game.cameras.blends].to]
    lu.assertAlmostEquals(view.position.x, 0.4 - 0.086, NEAR)
    lu.assertAlmostEquals(view.position.y, -0.349, NEAR)
    lu.assertAlmostEquals(view.position.z, 1.235, NEAR)
end

function TestBountiesBrowse:test_Next_after_Read_blends_back_to_board_view()
    self:Press("INPUT_GAME_MENU_OPTION")

    self:Press("INPUT_GAME_MENU_RIGHT")

    lu.assertEquals(self.game.cameras.blends[#self.game.cameras.blends].to, self.boardCam)
end

function TestBountiesBrowse:test_Previous_on_board_view_moves_no_camera()
    self:Press("INPUT_GAME_MENU_OPTION")
    self:Press("INPUT_GAME_MENU_RIGHT")
    local blends = #self.game.cameras.blends

    self:Press("INPUT_GAME_MENU_LEFT")

    lu.assertEquals(#self.game.cameras.blends, blends)
end

function TestBountiesBrowse:test_Up_sends_change_up()
    self:Press("INPUT_GAME_MENU_UP")

    lu.assertEquals(self:GetLast().name, "change")
    lu.assertEquals(self:GetLast().event.direction, "up")
end

function TestBountiesBrowse:test_Down_sends_change_down()
    self:Press("INPUT_GAME_MENU_DOWN")

    lu.assertEquals(self:GetLast().name, "change")
    lu.assertEquals(self:GetLast().event.direction, "down")
end

function TestBountiesBrowse:test_legendary_prompt_sends_legendary()
    self:Press("INPUT_GAME_MENU_EXTRA_OPTION")

    lu.assertEquals(self:GetLast().name, "legendary")
end

function TestBountiesBrowse:test_events_change_nothing_on_board_by_themselves()
    for _, control in ipairs({
        "INPUT_GAME_MENU_ACCEPT",
        "INPUT_GAME_MENU_UP",
        "INPUT_GAME_MENU_EXTRA_OPTION",
    }) do
        self:Press(control)
    end

    lu.assertTrue(BountyBoard.Read(self.mock, "Poster0", "isVisible"))
    lu.assertEquals(BountyBoard.Read(self.mock, "Poster0", "name"), "Cyrus Bell")
end

function TestBountiesBrowse:test_SetPrompt_changes_prompt_text()
    local ok = self:CallFirst(function(api)
        return api.SetPrompt("pick", "Take Poster")
    end)

    lu.assertTrue(ok)
    lu.assertEquals(BountyBoard.GetPromptText(self.mock, "INPUT_GAME_MENU_ACCEPT"), "Take Poster")
end

function TestBountiesBrowse:test_SetPrompt_false_hides_prompt()
    self:CallFirst(function(api)
        return api.SetPrompt("read", false)
    end)
    self.mock.ticks(1)

    lu.assertFalse(BountyBoard.FindPrompt(self.mock, "INPUT_GAME_MENU_OPTION").visible)
end

function TestBountiesBrowse:test_hidden_prompt_sends_nothing()
    self:CallFirst(function(api)
        return api.SetPrompt("read", false)
    end)
    self.mock.ticks(1)
    local count = #self.heard

    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(#self.heard, count)
end

function TestBountiesBrowse:test_SetPrompt_refuses_unknown_prompt()
    local ok = self:CallFirst(function(api)
        return api.SetPrompt("fly", "Fly")
    end)

    lu.assertFalse(ok)
end

function TestBountiesBrowse:test_SetFocus_refuses_slot_that_shows_nothing()
    local ok = self:CallFirst(function(api)
        return api.SetFocus(2)
    end)

    lu.assertFalse(ok)
end

function TestBountiesBrowse:test_SetFocus_moves_to_slot_that_shows_something()
    local ok = self:CallFirst(function(api)
        return api.SetFocus(3)
    end)
    self.mock.ticks(2)

    lu.assertTrue(ok)
    lu.assertEquals(self:GetLast().event.slot, 3)
end

function TestBountiesBrowse:test_focus_moves_on_when_its_slot_empties()
    self:CallFirst(function(api)
        return api.GetPoster(1):SetVisible(false)
    end)
    self.mock.ticks(2)

    lu.assertEquals(self:GetLast().event.slot, 3)
end

function TestBountiesBrowse:test_GetFocus_gives_slot_and_its_poster()
    self:CallFirst(function(api)
        return api.GetPoster(1):SetVisible(false)
    end)
    self.mock.ticks(2)

    local focus = callBounties(self.mock, "second", function(api)
        local slot, poster = api.GetFocus()
        return ("%d %s"):format(slot, poster.id)
    end)

    lu.assertEquals(focus, "3 legendary3")
end

function TestBountiesBrowse:test_no_slot_has_focus_when_board_is_empty()
    self:CallFirst(function(api)
        api.GetPoster(1):SetVisible(false)
        return api.GetLegendaryPoster(3):SetVisible(false)
    end)
    self.mock.ticks(2)

    lu.assertNil(self:GetLast().event.slot)
    lu.assertFalse(BountyBoard.FindPrompt(self.mock, "INPUT_GAME_MENU_ACCEPT").enabled)
end

function TestBountiesBrowse:test_poster_that_shows_takes_focus_of_empty_board()
    self:CallFirst(function(api)
        api.GetPoster(1):SetVisible(false)
        return api.GetLegendaryPoster(3):SetVisible(false)
    end)
    self.mock.ticks(2)

    self:CallFirst(function(api)
        return api.GetPoster(1):SetVisible(true)
    end)
    self.mock.ticks(2)

    lu.assertEquals(self:GetLast().event.slot, 1)
end

function TestBountiesBrowse:test_second_browse_is_busy()
    local ok, reason = callBounties(self.mock, "second", function(api)
        return api.Open()
    end)

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
end

function TestBountiesBrowse:test_another_resource_cannot_close_browse()
    callBounties(self.mock, "second", function(api)
        return api.Close()
    end)

    local isOpen = self:CallFirst(function(api)
        return api.IsOpen()
    end)

    lu.assertTrue(isOpen)
end

function TestBountiesBrowse:test_Exit_closes_with_reason_exit()
    self:Press("INPUT_GAME_MENU_CANCEL")

    lu.assertEquals(self:GetLast().name, "close")
    lu.assertEquals(self:GetLast().event.reason, "exit")
end

function TestBountiesBrowse:test_Exit_removes_prompts()
    self:Press("INPUT_GAME_MENU_CANCEL")

    lu.assertNil(BountyBoard.FindPrompt(self.mock, "INPUT_GAME_MENU_ACCEPT"))
end

function TestBountiesBrowse:test_Exit_turns_light_and_selection_effect_off()
    self:Press("INPUT_GAME_MENU_CANCEL")

    lu.assertFalse(self.game.light.mask)
    lu.assertNil(self.game.light.lit[LEFT_PROP])
    lu.assertNil(self.game.light.effects.MP_BountySelection)
end

function TestBountiesBrowse:test_Exit_cuts_back_to_gameplay_camera()
    self:Press("INPUT_GAME_MENU_CANCEL")

    lu.assertFalse(self.game.cameras.rendering)
    lu.assertFalse(self.game.cameras.eased)
    lu.assertEquals(BountyBoard.CountLiveCameras(self.game), 0)
end

function TestBountiesBrowse:test_Exit_gives_player_control_and_stops_loop()
    self:Press("INPUT_GAME_MENU_CANCEL")

    lu.assertTrue(self.game.cameras.control)
    lu.assertEquals(self.mock.liveThreads("native-bounties"), 0)
end

TestBountiesKeepCamera = {}

function TestBountiesKeepCamera:setUp()
    self.mock, self.game, self.heard = startBoard()
    open(self.mock, { focus = 1, entities = ENTITIES })
    self.boardCam = self.game.cameras.nextCam
    BountyBoard.Press(self.mock, "INPUT_GAME_MENU_OPTION")
    self.closeCam = self.game.cameras.blends[#self.game.cameras.blends].to
    close(self.mock, "read", { keepCamera = true })
end

function TestBountiesKeepCamera:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestBountiesKeepCamera:test_Close_with_keepCamera_closes_browse()
    lu.assertEquals(self.heard[#self.heard].event.reason, "read")
end

function TestBountiesKeepCamera:test_Close_with_keepCamera_keeps_close_view()
    lu.assertTrue(self.game.cameras.rendering)
    lu.assertTrue(self.game.cameras.made[self.closeCam].alive)
end

function TestBountiesKeepCamera:test_opening_again_blends_back_to_board_view()
    open(self.mock, { focus = 1, entities = ENTITIES })

    local blend = self.game.cameras.blends[#self.game.cameras.blends]
    lu.assertEquals(blend.from, self.closeCam)
    lu.assertEquals(blend.to, self.boardCam)
end

function TestBountiesKeepCamera:test_opening_again_makes_no_new_camera()
    open(self.mock, { focus = 1, entities = ENTITIES })

    lu.assertEquals(BountyBoard.CountLiveCameras(self.game), 2)
end

function TestBountiesKeepCamera:test_Close_after_browse_closed_drops_kept_camera()
    close(self.mock)

    lu.assertFalse(self.game.cameras.rendering)
    lu.assertEquals(BountyBoard.CountLiveCameras(self.game), 0)
    lu.assertTrue(self.game.cameras.control)
end

os.exit(lu.LuaUnit.run())
