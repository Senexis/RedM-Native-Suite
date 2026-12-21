-- Integration tests for example-missioninfo's /missioninfo command, run
-- against the mock with native-missioninfo: the mission's screen, the lobby
-- with its countdown and Ready Up, and setting a key

local lu = require("luaunit")
local Fixture = require("support.fixture")

TestMissionInfoCommand = {}

function TestMissionInfoCommand:setUp()
    self.mock = Fixture.NewMock()
    local globals = self.mock.globals
    globals.AddTextEntry("GAME_START_TIMER", "Game Start")
    globals.AddTextEntry("TEAMS_LOCK_TIMER", "Teams Lock")

    -- The frontend sounds played, as "soundset/name"
    self.sounds = {}
    globals.PlaySoundFrontend = function(name, soundset)
        self.sounds[#self.sounds + 1] = soundset .. "/" .. name
    end

    -- The example's countdown reads the system clock: let it run with the game
    globals.GetSystemTime = function()
        return self.mock.time
    end

    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-missioninfo")
    Fixture.StartResource(self.mock, "resources/[examples]/example-missioninfo")
    self.mock.ticks(12)
end

function TestMissionInfoCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /missioninfo with arguments, then three frames.
---@param ... string Its arguments.
function TestMissionInfoCommand:RunMissionInfo(...)
    Fixture.RunCommand(self.mock, "missioninfo", { ... }, 3)
end

--- Runs the frames of a time.
---@param durationMs integer
function TestMissionInfoCommand:RunFor(durationMs)
    self.mock.ticks(math.ceil(durationMs / 16))
end

--- Checks whether the screen's app runs.
---@return boolean
function TestMissionInfoCommand:IsRunning()
    return self.mock.GetApp("mp_mission_info").running == true
end

--- Opens the lobby and readies the player.
function TestMissionInfoCommand:ReadyUp()
    self:RunMissionInfo("lobby")
    self:RunFor(2300)
    self.mock.PostUiEvent("MAIN_LOBBY_HOST", {
        event = "ITEM_SELECTED",
        hash = "NET_UGC_LOBBY_UI_EVENT_READY_UP",
    })
    self:RunFor(300)
end

function TestMissionInfoCommand:test_opens_mission_screen()
    self:RunMissionInfo()

    lu.assertTrue(self:IsRunning())
    lu.assertEquals(self.mock.get("lobby_data.main_title"), "The Widow's Ledger")
    lu.assertEquals(self.mock.get("lobby_details_data.playercount_requirement"), "1-4 Players")
end

function TestMissionInfoCommand:test_briefing_has_footer()
    self:RunMissionInfo()

    lu.assertEquals(self.mock.get("lobby_data.main_footer"), "Rhodes, New Hanover")
end

function TestMissionInfoCommand:test_lobby_has_footer()
    self:RunMissionInfo("lobby")

    lu.assertEquals(self.mock.get("lobby_data.main_footer"), "Rhodes, New Hanover")
end

function TestMissionInfoCommand:test_ready_up_has_footer()
    self:ReadyUp()

    lu.assertEquals(self.mock.get("lobby_data.main_footer"), "Waiting for the posse")
end

function TestMissionInfoCommand:test_profile_has_footer()
    self:RunMissionInfo("lobby")
    self:RunFor(2300)

    self.mock.PostUiEvent("MAIN_LOBBY_HOST", {
        event = "ITEM_SELECTED",
        hash = "NET_UGC_LOBBY_UI_EVENT_VIEW_PROFILE",
    })
    self:RunFor(300)

    lu.assertNotEquals(self.mock.get("lobby_data.main_footer") or "", "")
end

function TestMissionInfoCommand:test_opens_without_lobby_panel_or_ready_up()
    self:RunMissionInfo()

    lu.assertFalse(self.mock.get("lobby_data.rm_host_visibility"))
    lu.assertFalse(self.mock.get("lobby_data.ready_up_visible"))
end

function TestMissionInfoCommand:test_plays_game_sound_when_opening()
    self:RunMissionInfo()

    lu.assertEquals(self.sounds[#self.sounds], "RDRO_COOP_Matchmaking_Sounds/show_info")
end

function TestMissionInfoCommand:test_hides_screen_when_run_again()
    self:RunMissionInfo()

    self:RunMissionInfo()

    lu.assertFalse(self:IsRunning())
end

function TestMissionInfoCommand:test_lobby_opens_with_panel_counting_down_from_minute()
    self:RunMissionInfo("lobby")

    lu.assertTrue(self:IsRunning())
    lu.assertTrue(self.mock.get("lobby_data.rm_host_visibility"))
    lu.assertEquals(self.mock.get("lobby_data.game_start_timer_time"), "1:00")
    lu.assertEquals(self.mock.get("lobby_data.team_member_count"), "1/4")
end

function TestMissionInfoCommand:test_lobby_counts_timer_down()
    self:RunMissionInfo("lobby")

    self:RunFor(2300)

    lu.assertEquals(self.mock.get("lobby_data.game_start_timer_time"), "0:58")
end

function TestMissionInfoCommand:test_ready_up_readies_player_and_grows_posse()
    self:ReadyUp()

    lu.assertEquals(self.mock.get("lobby_data.ready_up_text"), "Not Ready")
    lu.assertEquals(self.mock.get("lobby_data.team_member_count"), "2/4")
end

function TestMissionInfoCommand:test_ready_up_runs_timer_down_to_ten_seconds()
    self:ReadyUp()

    lu.assertEquals(self.mock.get("lobby_data.game_start_timer_time"), "0:10")
end

function TestMissionInfoCommand:test_closes_screen_when_timer_runs_out()
    self:ReadyUp()

    self:RunFor(11000)

    lu.assertFalse(self:IsRunning())
end

function TestMissionInfoCommand:test_set_sets_key()
    self:RunMissionInfo("set", "title", "Any", "Title")

    local title = Fixture.CallApi(self.mock, "example-missioninfo", "NativeMissionInfo", function(api)
        return api.GetScreen():GetTitle()
    end)

    lu.assertEquals(title, "Any Title")
end

os.exit(lu.LuaUnit.run())
