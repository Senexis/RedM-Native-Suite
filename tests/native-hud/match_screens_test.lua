-- Integration tests for native-hud's match screens, run against the mock: the
-- countdown splash, the HUD's countdown circle, the transition screens and the
-- lobby's with their links and fields, the corona title, and all of them with a
-- layout

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hud = require("support.hud")

-- The winner screen with every field it writes
local WINNER <const> = {
    screen = "winner",
    gamerTag = "Winner",
    teamName = "Arthur",
    teamNameColor = "COLOR_NET_PLAYER1",
    info = { "Held the Flag" },
    keyPlayers = { { name = "Arthur", color = "COLOR_NET_PLAYER2", style = "Sharpshooter" } },
}

-- The screens beyond the winner's, with the link each takes
local SCREEN_LINKS <const> = {
    playerIntro = "to_player_intro",
    teamIntro = "to_team_intro",
    playerOutro = "to_player_outro",
    loading = "to_code_to_script_loading_screen",
}

--- Starts native-hud and shows a HUD with only the corner as hud-first.
---@param self table The test class's instance; gets mock and screens.
local function showScreens(self)
    self.mock = Hud.Start()
    self.screens = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show({ corner = { { label = "You", value = 0 } } })
    end)
    self.mock.ticks(10)
end

--- Calls a method of the test's HUD as hud-first, then runs frames.
---@param self table The test class's instance.
---@param frames integer The frames to run after it.
---@param method string
---@param ... any Its arguments.
---@return any ... What it returns.
local function callScreens(self, frames, method, ...)
    local arguments = table.pack(...)
    local results = table.pack(Hud.Call(self.mock, "hud-first", function()
        return self.screens[method](self.screens, table.unpack(arguments, 1, arguments.n))
    end))
    self.mock.ticks(frames)
    return table.unpack(results, 1, results.n)
end

TestHudSplash = {}

function TestHudSplash:setUp()
    self.mock = Hud.Start()
    self.screens = Hud.Call(self.mock, "hud-first", function(api)
        return api.Show({ splash = 3 })
    end)
    self.mock.ticks(10)
    self.flow = Hud.HashOf(self.mock, "COUNTDOWN_SPLASH_FLOW")
end

function TestHudSplash:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudSplash.CallScreens = callScreens

function TestHudSplash:test_Show_returns_hud_with_only_splash()
    lu.assertNotNil(self.screens)
end

function TestHudSplash:test_Show_enters_splash_flow_at_COUNTDOWN()
    lu.assertEquals(self.mock.flows[self.flow].entered, Hud.HashOf(self.mock, "COUNTDOWN"))
end

function TestHudSplash:test_Show_creates_splash_state_machine()
    lu.assertNotNil(self.mock.machines[Hud.SPLASH_MACHINE])
end

function TestHudSplash:test_Show_writes_splash_text()
    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "3")
end

function TestHudSplash:test_Show_leaves_circle_switch_alone()
    lu.assertNil(self.mock.get("MPCountdown.showTimer"))
end

function TestHudSplash:test_Show_enters_no_layout_when_hud_has_only_splash()
    lu.assertNil(Hud.GetEntered(self.mock))
end

function TestHudSplash:test_SetSplash_changes_text()
    self:CallScreens(2, "SetSplash", "Go")

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "Go")
end

function TestHudSplash:test_GetSplash_reads_text_back()
    self:CallScreens(2, "SetSplash", "Go")

    lu.assertEquals(self:CallScreens(0, "GetSplash").text, "Go")
end

function TestHudSplash:test_SetSplash_nil_destroys_state_machine()
    self:CallScreens(10, "SetSplash", nil)

    lu.assertNil(self.mock.machines[Hud.SPLASH_MACHINE])
end

function TestHudSplash:test_SetSplash_nil_releases_flow_block()
    self:CallScreens(10, "SetSplash", nil)

    lu.assertTrue(self.mock.flows[self.flow].released)
end

function TestHudSplash:test_SetSplash_nil_empties_text()
    self:CallScreens(10, "SetSplash", nil)

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "")
end

TestHudCircle = {}

function TestHudCircle:setUp()
    showScreens(self)
    self:CallScreens(2, "SetCircle", 10)
end

function TestHudCircle:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudCircle.CallScreens = callScreens

function TestHudCircle:test_SetCircle_shows_countdown_circle()
    lu.assertTrue(self.mock.get("MPCountdown.showTimer"))
end

function TestHudCircle:test_SetCircle_writes_text()
    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "10")
end

function TestHudCircle:test_SetCircle_creates_no_state_machine()
    lu.assertNil(self.mock.machines[Hud.SPLASH_MACHINE])
end

function TestHudCircle:test_GetCircle_reads_text_back()
    lu.assertEquals(self:CallScreens(0, "GetCircle").text, 10)
end

function TestHudCircle:test_shows_splash_text_while_both_are_set()
    self:CallScreens(10, "SetSplash", "Go")

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "Go")
end

function TestHudCircle:test_shows_circle_text_again_when_splash_goes()
    self:CallScreens(10, "SetSplash", "Go")

    self:CallScreens(10, "SetSplash", nil)

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "10")
end

function TestHudCircle:test_keeps_circle_when_splash_goes()
    self:CallScreens(10, "SetSplash", "Go")

    self:CallScreens(10, "SetSplash", nil)

    lu.assertTrue(self.mock.get("MPCountdown.showTimer"))
end

function TestHudCircle:test_Set_circle_false_hides_circle()
    self:CallScreens(2, "Set", "circle", false)

    lu.assertFalse(self.mock.get("MPCountdown.showTimer"))
end

function TestHudCircle:test_Set_circle_false_empties_text()
    self:CallScreens(2, "Set", "circle", false)

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "")
end

--- Shows a game label whose text isn't loaded, as the game reads it: "".
function TestHudCircle:ShowUnloadedLabel()
    local getString = self.mock.globals.GetStringFromHashKey
    self.mock.globals.GetStringFromHashKey = function(keyOrHash)
        if keyOrHash == "GEIRON_RACE_GO" then return "" end
        return getString(keyOrHash)
    end

    Hud.Call(self.mock, "hud-first", function(api)
        self.screens:SetCircle(api.GetGameText("GEIRON_RACE_GO"))
    end)
    self.mock.ticks(2)
end

function TestHudCircle:test_SetCircle_shows_key_when_label_has_no_text_loaded()
    self:ShowUnloadedLabel()

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "GEIRON_RACE_GO")
end

function TestHudCircle:test_SetCircle_warns_when_label_has_no_text_loaded()
    local from = #self.mock.log

    self:ShowUnloadedLabel()

    lu.assertTrue(Hud.HasLogged(self.mock, from, "no text loaded"))
end

TestHudTransition = {}

function TestHudTransition:setUp()
    showScreens(self)
    self:CallScreens(10, "SetTransition", WINNER)
end

function TestHudTransition:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudTransition.CallScreens = callScreens

--- Reads a field under transitionData.
---@param name string
---@return any
function TestHudTransition:Read(name)
    return self.mock.get("transitionData." .. name)
end

--- Reads a hash field under transitionData.
---@param name string
---@return integer?
function TestHudTransition:ReadHash(name)
    return Hud.HashField(self.mock, "transitionData." .. name)
end

function TestHudTransition:test_SetTransition_enters_transitions_flow_at_root()
    lu.assertEquals(self.mock.flows[Hud.TRANSITION_FLOW].entered, Hud.HashOf(self.mock, "transition_root"))
end

function TestHudTransition:test_SetTransition_creates_machine_named_by_block_handle()
    lu.assertNotNil(Hud.GetTransitionMachine(self.mock))
end

function TestHudTransition:test_SetTransition_takes_winner_link()
    lu.assertEquals(Hud.GetLastLink(self.mock), Hud.HashOf(self.mock, "to_winner_screen"))
end

function TestHudTransition:test_SetTransition_shows_text_unless_visible_is_false()
    lu.assertTrue(self:Read("showTransitionScreen"))
end

function TestHudTransition:test_SetTransition_writes_gamerTag_and_teamName()
    lu.assertEquals({ self:Read("gamerTag"), self:Read("teamName") }, { "Winner", "Arthur" })
end

function TestHudTransition:test_SetTransition_writes_teamNameColor_as_hash()
    lu.assertEquals(self:ReadHash("teamNameColor"), Hud.HashOf(self.mock, "COLOR_NET_PLAYER1"))
end

function TestHudTransition:test_SetTransition_writes_info_lines_and_empties_rest()
    lu.assertEquals({ self:Read("info0"), self:Read("info1") }, { "Held the Flag", "" })
end

function TestHudTransition:test_SetTransition_writes_key_player_name_and_style()
    lu.assertEquals({
        self:Read("nameKeyPlayer0"),
        self:Read("styleKeyPlayer0"),
    }, {
        "Arthur",
        "Sharpshooter",
    })
end

function TestHudTransition:test_SetTransition_writes_key_player_color()
    lu.assertEquals(self:ReadHash("colorKeyPlayer0"), Hud.HashOf(self.mock, "COLOR_NET_PLAYER2"))
end

function TestHudTransition:test_SetTransition_colors_key_player_left_out_white()
    lu.assertEquals(self:ReadHash("colorKeyPlayer1"), Hud.HashOf(self.mock, "COLOR_PURE_WHITE"))
end

function TestHudTransition:test_SetTransition_hides_text_when_visible_is_false()
    self:CallScreens(2, "SetTransition", { visible = false })

    lu.assertFalse(self:Read("showTransitionScreen"))
end

function TestHudTransition:test_SetTransition_keeps_other_keys_when_merging()
    self:CallScreens(2, "SetTransition", { visible = false })

    lu.assertEquals(self:Read("gamerTag"), "Winner")
end

function TestHudTransition:test_SetTransition_takes_one_link_to_another_screen()
    local links = #Hud.GetTransitionMachine(self.mock).transitions

    self:CallScreens(10, "SetTransition", {
        screen = "mvp",
        mvpTitle = "MVP",
        gamerTagColor = "COLOR_GOLD",
        visible = true,
    })

    lu.assertEquals(Hud.GetLastLink(self.mock), Hud.HashOf(self.mock, "to_mvp_screen"))
    lu.assertEquals(#Hud.GetTransitionMachine(self.mock).transitions, links + 1)
end

function TestHudTransition:test_SetTransition_writes_mvp_fields()
    self:CallScreens(10, "SetTransition", {
        screen = "mvp",
        mvpTitle = "MVP",
        gamerTagColor = "COLOR_GOLD",
        visible = true,
    })

    lu.assertEquals(self:Read("mvpTitle"), "MVP")
    lu.assertEquals(self:ReadHash("gamerTagColor"), Hud.HashOf(self.mock, "COLOR_GOLD"))
end

function TestHudTransition:test_SetTransition_takes_each_screen_link()
    local links = {}

    for screen in pairs(SCREEN_LINKS) do
        self:CallScreens(10, "SetTransition", { screen = screen })
        links[screen] = Hud.GetLastLink(self.mock)
    end

    local expected = {}
    for screen, link in pairs(SCREEN_LINKS) do
        expected[screen] = Hud.HashOf(self.mock, link)
    end
    lu.assertEquals(links, expected)
end

function TestHudTransition:test_SetTransition_writes_loading_screen_fields()
    self:CallScreens(2, "SetTransition", {
        screen = "loading",
        largeHeader = "Dead Drop",
        subHeader = "Event",
        body = "Deliver it",
    })

    lu.assertEquals({ self:Read("largeHeader"), self:Read("body") }, { "Dead Drop", "Deliver it" })
end

function TestHudTransition:test_SetTransition_enters_legacy_entry_for_match_completion()
    self:CallScreens(10, "SetTransition", {
        screen = "matchCompletion",
        completionTitle = "Shootout",
        completionSubtitle = "Valentine",
    })

    lu.assertEquals(self.mock.flows[Hud.TRANSITION_FLOW].entered, Hud.HashOf(self.mock, "legacy"))
end

function TestHudTransition:test_SetTransition_takes_next_from_legacy_host_for_match_completion()
    self:CallScreens(10, "SetTransition", {
        screen = "matchCompletion",
        completionTitle = "Shootout",
        completionSubtitle = "Valentine",
    })

    lu.assertEquals(Hud.GetLastLink(self.mock), Hud.HashOf(self.mock, "next"))
end

function TestHudTransition:test_SetTransition_writes_match_completion_title_and_subtitle()
    self:CallScreens(10, "SetTransition", {
        screen = "matchCompletion",
        completionTitle = "Shootout",
        completionSubtitle = "Valentine",
    })

    lu.assertEquals({
        self.mock.get("MPLobbiesTransition.ScreenTitle"),
        self.mock.get("MPLobbiesTransition.ScreenSubtitle"),
    }, { "Shootout", "Valentine" })
end

function TestHudTransition:test_SetTransition_warns_when_screen_is_unknown()
    local from = #self.mock.log

    self:CallScreens(2, "SetTransition", { screen = "podium" })

    lu.assertTrue(Hud.HasLogged(self.mock, from, "wrong kind of value"))
end

function TestHudTransition:test_SetTransition_changes_nothing_when_screen_is_unknown()
    self:CallScreens(2, "SetTransition", { screen = "podium" })

    lu.assertEquals(Hud.GetLastLink(self.mock), Hud.HashOf(self.mock, "to_winner_screen"))
end

function TestHudTransition:test_SetTransition_false_destroys_state_machine()
    self:CallScreens(10, "SetTransition", false)

    lu.assertNil(Hud.GetTransitionMachine(self.mock))
end

function TestHudTransition:test_SetTransition_false_releases_flow_block()
    self:CallScreens(10, "SetTransition", false)

    lu.assertTrue(self.mock.flows[Hud.TRANSITION_FLOW].released)
end

function TestHudTransition:test_SetTransition_false_hides_text()
    self:CallScreens(10, "SetTransition", false)

    lu.assertFalse(self:Read("showTransitionScreen"))
end

TestHudLobbyTransition = {}

-- The game mode card with every field it writes
local GAME_MODE <const> = {
    screen = "gameMode",
    completionTitle = "Shootout",
    completionSubtitle = "Valentine",
    modeDescription = "Most kills wins",
    modeIcon = "LEADERBOARD_GOLD",
    modeBackground = { "mp_lobby_textures", "SCOREBOARD_BG_1A" },
}

-- The lobby screens beyond the game mode card's, with the link each takes
local LOBBY_LINKS <const> = {
    ready = "to_mp_lobby_ready",
    countdown = "to_countdown",
    lobbyCompletion = "to_match_completion",
}

function TestHudLobbyTransition:setUp()
    showScreens(self)
    self.flow = Hud.HashOf(self.mock, "LOBBY/TRANSITIONS/LOBBY_TRANSITIONS_FLOW")
    self:CallScreens(10, "SetTransition", GAME_MODE)
end

function TestHudLobbyTransition:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudLobbyTransition.CallScreens = callScreens

--- Reads a field under MPLobbiesTransition.
---@param name string
---@return any
function TestHudLobbyTransition:Read(name)
    return self.mock.get("MPLobbiesTransition." .. name)
end

function TestHudLobbyTransition:test_SetTransition_enters_lobby_flow_at_0()
    lu.assertEquals(self.mock.flows[self.flow].entered, 0)
end

function TestHudLobbyTransition:test_SetTransition_creates_machine_named_by_block_handle()
    lu.assertNotNil(Hud.GetTransitionMachine(self.mock, self.flow))
end

function TestHudLobbyTransition:test_SetTransition_takes_game_mode_link()
    lu.assertEquals(Hud.GetLastLink(self.mock, self.flow), Hud.HashOf(self.mock, "to_game_mode_transition"))
end

function TestHudLobbyTransition:test_SetTransition_leaves_transitions_flow_alone()
    lu.assertNil(self.mock.flows[Hud.TRANSITION_FLOW])
end

function TestHudLobbyTransition:test_SetTransition_writes_game_mode_texts()
    lu.assertEquals({
        self:Read("ScreenTitle"),
        self:Read("ScreenSubtitle"),
        self:Read("ScreenDescription"),
    }, { "Shootout", "Valentine", "Most kills wins" })
end

function TestHudLobbyTransition:test_SetTransition_writes_game_mode_icon()
    lu.assertEquals(self:Read("ScreenIcon"), "LEADERBOARD_GOLD")
end

function TestHudLobbyTransition:test_SetTransition_writes_and_shows_background()
    lu.assertEquals({
        self:Read("ScreenBackgroundTXD"),
        self:Read("ScreenBackground"),
        self:Read("ScreenBackgroundVisible"),
    }, { "mp_lobby_textures", "SCOREBOARD_BG_1A", true })
end

function TestHudLobbyTransition:test_SetTransition_takes_background_by_dict_and_texture_keys()
    self:CallScreens(2, "SetTransition", {
        modeBackground = { dict = "menu_textures", texture = "MENU_ICON_TICK" },
    })

    lu.assertEquals({
        self:Read("ScreenBackgroundTXD"),
        self:Read("ScreenBackground"),
    }, {
        "menu_textures",
        "MENU_ICON_TICK",
    })
end

function TestHudLobbyTransition:test_SetTransition_hides_background_when_cleared()
    self:CallScreens(2, "SetTransition", { modeBackground = false })

    lu.assertEquals({
        self:Read("ScreenBackground"),
        self:Read("ScreenBackgroundVisible"),
    }, {
        "",
        false,
    })
end

function TestHudLobbyTransition:test_SetTransition_hides_background_whose_dictionary_is_missing()
    self.mock.missingDicts.no_such_dict = true

    self:CallScreens(2, "SetTransition", { modeBackground = { "no_such_dict", "BG" } })

    lu.assertFalse(self:Read("ScreenBackgroundVisible"))
end

function TestHudLobbyTransition:test_SetTransition_takes_each_lobby_screen_link()
    local links = {}

    for screen in pairs(LOBBY_LINKS) do
        self:CallScreens(10, "SetTransition", { screen = screen })
        links[screen] = Hud.GetLastLink(self.mock, self.flow)
    end

    local expected = {}
    for screen, link in pairs(LOBBY_LINKS) do
        expected[screen] = Hud.HashOf(self.mock, link)
    end
    lu.assertEquals(links, expected)
end

function TestHudLobbyTransition:test_SetTransition_takes_one_link_to_another_lobby_screen()
    local links = #Hud.GetTransitionMachine(self.mock, self.flow).transitions

    self:CallScreens(10, "SetTransition", { screen = "ready" })

    lu.assertEquals(#Hud.GetTransitionMachine(self.mock, self.flow).transitions, links + 1)
end

function TestHudLobbyTransition:test_SetTransition_writes_countdown_text_on_countdown_screen()
    self:CallScreens(10, "SetTransition", { screen = "countdown", countdown = 3 })

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "3")
end

function TestHudLobbyTransition:test_SetTransition_leaves_countdown_text_empty_off_countdown_screen()
    self:CallScreens(10, "SetTransition", { countdown = 3 })

    lu.assertNil(self.mock.get("MPCountdown.Timer"))
end

function TestHudLobbyTransition:test_SetTransition_empties_countdown_text_when_countdown_screen_goes()
    self:CallScreens(10, "SetTransition", { screen = "countdown", countdown = 3 })

    self:CallScreens(10, "SetTransition", { screen = "ready" })

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "")
end

function TestHudLobbyTransition:test_splash_text_wins_over_countdown_screen()
    self:CallScreens(10, "SetTransition", { screen = "countdown", countdown = 3 })

    self:CallScreens(10, "SetSplash", "GO")

    lu.assertEquals(self.mock.get("MPCountdown.Timer"), "GO")
end

function TestHudLobbyTransition:test_SetTransition_leaves_lobby_flow_for_transition_screen()
    self:CallScreens(10, "SetTransition", { screen = "winner" })

    lu.assertNil(Hud.GetTransitionMachine(self.mock, self.flow))
    lu.assertTrue(self.mock.flows[self.flow].released)
    lu.assertEquals(Hud.GetLastLink(self.mock), Hud.HashOf(self.mock, "to_winner_screen"))
end

function TestHudLobbyTransition:test_SetTransition_false_releases_lobby_flow()
    self:CallScreens(10, "SetTransition", false)

    lu.assertNil(Hud.GetTransitionMachine(self.mock, self.flow))
    lu.assertTrue(self.mock.flows[self.flow].released)
end

function TestHudLobbyTransition:test_SetTransition_false_hides_background()
    self:CallScreens(10, "SetTransition", false)

    lu.assertFalse(self:Read("ScreenBackgroundVisible"))
end

TestHudCorona = {}

function TestHudCorona:setUp()
    showScreens(self)
    self:CallScreens(10, "SetCorona", { gameMode = "Races", playerCount = "3 of 8 Players" })
end

function TestHudCorona:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudCorona.CallScreens = callScreens

function TestHudCorona:test_SetCorona_enters_flow_at_MP_PLAYLIST_SERIES()
    local flow = self.mock.flows[Hud.HashOf(self.mock, "CORONA/CORONA_TITLE_FLOW")]

    lu.assertEquals(flow.entered, Hud.HashOf(self.mock, "MP_PLAYLIST_SERIES"))
end

function TestHudCorona:test_SetCorona_creates_state_machine()
    lu.assertNotNil(self.mock.machines[Hud.CORONA_MACHINE])
end

function TestHudCorona:test_SetCorona_writes_mode_name_as_text_key()
    lu.assertEquals(self.mock.text(self.mock.get("CoronaTitle.GameModeText")), "Races")
end

function TestHudCorona:test_SetCorona_writes_player_count()
    lu.assertEquals(self.mock.get("CoronaTitle.PlayerCountText"), "3 of 8 Players")
end

TestHudScreensWithLayout = {}

function TestHudScreensWithLayout:setUp()
    showScreens(self)
    self:CallScreens(10, "SetCorona", { gameMode = "Races", playerCount = "3 of 8 Players" })
    Hud.Call(self.mock, "hud-first", function()
        self.screens:Update({ splash = "1", transition = { screen = "winner" } })
        self.screens:SetLayout("timer", { timer = { text = "1:00" } })
    end)
    self.mock.ticks(10)
end

function TestHudScreensWithLayout:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

TestHudScreensWithLayout.CallScreens = callScreens

function TestHudScreensWithLayout:test_keeps_match_screens_over_layout()
    lu.assertNotNil(self.mock.machines[Hud.SPLASH_MACHINE])
    lu.assertNotNil(Hud.GetTransitionMachine(self.mock))
end

function TestHudScreensWithLayout:test_shows_layout_beside_match_screens()
    lu.assertEquals(Hud.GetEntered(self.mock), Hud.HashOf(self.mock, "cTimer"))
end

function TestHudScreensWithLayout:test_Hide_takes_every_match_screen_off()
    self:CallScreens(10, "Hide")

    lu.assertNil(self.mock.machines[Hud.SPLASH_MACHINE])
    lu.assertNil(self.mock.machines[Hud.CORONA_MACHINE])
    lu.assertNil(Hud.GetTransitionMachine(self.mock))
end

function TestHudScreensWithLayout:test_Hide_releases_every_match_screen_flow_block()
    self:CallScreens(10, "Hide")

    lu.assertTrue(self.mock.flows[Hud.HashOf(self.mock, "COUNTDOWN_SPLASH_FLOW")].released)
    lu.assertTrue(self.mock.flows[Hud.HashOf(self.mock, "CORONA/CORONA_TITLE_FLOW")].released)
    lu.assertTrue(self.mock.flows[Hud.TRANSITION_FLOW].released)
end

os.exit(lu.LuaUnit.run())
