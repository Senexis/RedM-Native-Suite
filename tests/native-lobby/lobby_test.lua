-- Integration tests for native-lobby, run against the mock with a consumer
-- resource: the title and footer, the main page's rows and steppers, the team
-- tabs, the players and outfits lists, the player and game options, the side
-- pages (stable, starting inventory, loadout, purchases, missions, invites),
-- the events each UI event raises, the handles' setters, the purchases' effects,
-- the players pages' own prompts and texts, and leaving

local lu = require("luaunit")
local Dividers = require("support.dividers")
local Fixture = require("support.fixture")
local Lobby = require("support.lobby")

local CORE <const> = "resources/native-lobby"
local CONSUMER <const> = "arena"

local HOST <const> = "MAIN_LOBBY_HOST"
local PLAYER_MENU <const> = "PLAYER_MENU"

local TEAMS <const> = "lobby_main_menu_data.teams"
local ROLES <const> = "lobby_main_menu_data.roles"
local WEATHER <const> = "lobby_game_options.weather"
local PLAYER_LIST <const> = "lobby_player_data.lobby_player_collection"
local FIRST_PLAYER <const> = "lobby_player_data.Player_List_Root_1"
local STABLE <const> = "lobby_stable_data"
local HORSE <const> = STABLE .. ".Stable_List_Entry_1"
local INVENTORY <const> = "lobby_starting_inventory_data"
local LOADOUT <const> = "weapon_loadout_types_data"
local PURCHASES <const> = "lobby_purchases_data"
local PURCHASE <const> = PURCHASES .. ".Purchase_List_Root_1"
local MISSIONS <const> = "nominate_mission_data"
local INVITE <const> = "invite_data.Invite_Root_1"

-- The UI's selects of a row in the player menu's lists
local SELECT_PLAYER <const> = -443656498
local SELECT_OUTFIT <const> = 153098848
local SELECT_HORSE <const> = 1582020365
local SELECT_HORSE_INFO <const> = -2069910617
local SELECT_MISSION <const> = -1023243955
local SELECT_INVITEE <const> = 2063464981

-- The events the consumer listens to
local EVENTS <const> = {
    "open",
    "close",
    "focus",
    "select",
    "action",
    "ready",
    "joinTeam",
    "showStable",
    "team",
    "position",
    "option",
    "exit",
    "tab",
    "view",
    "buy",
    "inviteAll",
    "profile",
    "delete",
}

-- The lobby most tests open
local SAMPLE <const> = {
    title = "SHOOTOUT",
    subtitle = "Team Shootout",
    footer = "Pick your team",
    description = "Two posses face off.",
    playerCount = "2-8 Players",
    rows = {
        teams = { visible = true },
        position = { visible = true, values = { "Any", "Front" } },
        options = { visible = true },
    },
    options = {
        weather = { visible = true, values = { "Sunny", "Rain", "Fog" }, index = 2 },
    },
    teams = {
        { id = "a", label = "Sheriffs", count = "2/4" },
        { id = "b", label = "Outlaws", count = "1/4" },
    },
    players = {
        {
            id = 1,
            name = "You",
            team = "a",
            rank = "24",
            icon = { "generic_textures_tu", "mp_rank_shield" },
        },
        { id = 2, name = "Colter", team = "a" },
        { id = 3, name = "Rufus", team = "b", color = "COLOR_RED" },
    },
    outfits = {
        { id = "duster", label = "Duster Coat", icon = { "generic_textures", "tick" } },
        { id = "poncho", label = "Poncho" },
    },
}

local Test = {}
Test.__index = Test

--- Starts native-lib, native-lobby and the consumer, which records each event,
--- and opens the sample lobby.
---@return table test
local function startLobby()
    local Mock = Fixture.NewMock()
    local self = setmetatable({ mock = Mock, events = {} }, Test)
    self.game = Lobby.InstallGame(Mock)

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start(CONSUMER, {
        "resources/native-lib/client/init.lua",
        "resources/native-lobby/client/api.lua",
    })
    self.app = Mock.GetApp("lobbies_menu")

    self:Api(function(api)
        for _, name in ipairs(EVENTS) do
            api.AddEventHandler(name, function(event)
                self.events[#self.events + 1] = { name = name, event = event }
            end)
        end
    end)

    self.ok, self.reason = self:Open(SAMPLE)
    return self
end

--- Calls body as the consumer, with its NativeLobby.
---@param body function Gets NativeLobby.
---@return any ...
function Test:Api(body)
    return Fixture.CallApi(self.mock, CONSUMER, "NativeLobby", body)
end

--- Opens a lobby as the consumer, in a thread, and runs five frames.
---@param definition table
---@return boolean? ok
---@return string? reason
function Test:Open(definition)
    local result = nil
    self.mock.spawn(CONSUMER, function()
        result = table.pack(self.mock.resources[CONSUMER].env.NativeLobby.Open(definition))
    end)
    self.mock.ticks(5)
    return result and result[1], result and result[2]
end

--- Finds the last event of a name.
---@param name string
---@return table?
function Test:Last(name)
    for index = #self.events, 1, -1 do
        if self.events[index].name == name then return self.events[index].event end
    end
end

--- Reads a datastore field.
---@param path string
---@return any
function Test:Get(path)
    return self.mock.get(path)
end

--- Counts a list's rows.
---@param path string
---@return integer
function Test:Count(path)
    return Lobby.CountRows(self.mock, path)
end

--- Posts a UI event on a channel.
---@param channel string
---@param event table
function Test:Post(channel, event)
    Lobby.Post(self.mock, channel, event)
end

--- Selects a prompt on the host's channel.
---@param hash string|integer
function Test:Select(hash)
    Lobby.Select(self.mock, hash)
end

--- Posts an event about a container.
---@param channel string
---@param event string ITEM_FOCUSED or ITEM_SELECTED.
---@param hash string|integer
---@param path string
function Test:PostAbout(channel, event, hash, path)
    self:Post(channel, { event = event, hash = hash, datastore = Lobby.HandleOf(self.mock, path) })
end

--- Reads a label field's text.
---@param path string
---@return string
function Test:Text(path)
    return self.mock.text(self.mock.joaat(self:Get(path)))
end

--- Turns a stepper as the UI does.
---@param path string
---@param shown integer
---@param step integer
---@return integer shown
function Test:Turn(path, shown, step)
    return Lobby.TurnStepper(self.mock, self.game, path, shown, step)
end

--- Gets the text a stepper shows at an index.
---@param path string
---@param index integer
---@return string
function Test:StepperText(path, index)
    return Lobby.ReadStepperText(self.mock, self.game, path, index)
end

--- Fills the side pages: the stable, the starting inventory, the loadout,
--- the purchases, the missions, the invites and the invitees.
function Test:FillSidePages()
    self:Api(function(api)
        api.GetPage("stable"):SetTabs({ "My Horses", "Loaned" })
        api.SetHorses({
            {
                id = "dutch",
                name = "Dutch Warmblood",
                chosen = true,
                breed = "Dutch Warmblood",
                speed = 6,
                acceleration = 4,
            },
            { id = "mustang", name = "Mustang", tab = 1, speed = 8 },
            { id = "loaner", name = "Loaned Mare", tab = 2 },
        })
        api.SetItems({
            { id = "default", label = "Default", chosen = true },
            {
                id = "gamble",
                label = "Gamble",
                title = "Gamble",
                contents = "A random repeater",
                price = 1250,
                affordable = false,
            },
        })
        api.GetSlot("longArm"):SetText("Lancaster Repeater")
        api.GetSlot("throwables"):SetEnabled(false)
        api.SetWeapons({
            { id = "lancaster", label = "Lancaster Repeater", slot = "longArm", chosen = true },
            { id = "springfield", label = "Springfield Rifle", slot = "longArm" },
            { id = "knife", label = "Hunting Knife", slot = "melee" },
        })
        api.GetPage("purchases"):SetTabs({ "Ammo", "Provisions" })
        api.SetPurchases({
            {
                id = "rounds",
                label = "Repeater Rounds",
                tab = 1,
                description = "Ammo for repeaters.",
                price = 75,
                buyMax = "Buy Max ($4.50)",
                sale = true,
            },
            { id = "tonic", label = "Health Tonic", tab = 2, price = 300 },
        })
        api.GetPage("missions"):SetTabs({ "Bookmarked" })
        api.SetMissions({
            { id = "sow", title = "Spoils of War", text = "Seize the supplies.", chosen = true },
            {
                id = "uis",
                title = "Up in Smoke",
                text = "Burn the stash.",
                color = "COLOR_RED",
                image = { "map_card_story_gunvout_1", "image", "COLOR_GREY" },
            },
        })
        api.SetInvites({
            { id = "posse", title = "Posse Invite", text = "Colter invited you", profile = true },
        })
        api.SetInvitees({
            { id = "friend", name = "Arthur", rank = "40" },
            { id = "recent", name = "Sadie" },
        })
    end)
    self.mock.ticks(1)
end

--- Makes a test class whose tests open a fresh lobby, with setup run on it.
---@param setup function? Gets the test fixture.
---@return table class
local function newClass(setup)
    local class = {}
    function class:setUp()
        self.test = startLobby()
        if setup then
            setup(self.test)
        end
    end
    function class:tearDown()
        local mock = self.test.mock
        -- The class outlives its tests: let the mock go
        self.test = nil
        Fixture.AssertNoErrors(mock)
    end
    return class
end

-- ===================================================================
-- Opening
-- ===================================================================

TestLobbyOpen = newClass()

function TestLobbyOpen:test_opens_app_at_default_entry()
    local test = self.test

    lu.assertTrue(test.ok, tostring(test.reason))
    lu.assertTrue(test.app.running)
    lu.assertEquals(test.app.entry, test.mock.u32(test.mock.joaat("default_entry")))
end

function TestLobbyOpen:test_moves_app_to_lobby()
    lu.assertTrue(Lobby.HasTransition(self.test.mock, "TO_LOBBY"))
end

function TestLobbyOpen:test_open_is_heard()
    lu.assertNotNil(self.test:Last("open"))
end

function TestLobbyOpen:test_shows_title_subtitle_and_footer()
    local test = self.test

    lu.assertEquals(test:Get("lobby_data.main_title"), "SHOOTOUT")
    lu.assertEquals(test:Get("lobby_data.sub_title"), "Team Shootout")
    lu.assertEquals(test:Get("lobby_data.main_footer"), "Pick your team")
    lu.assertTrue(test:Get("lobby_data.lm_host_visibility"))
end

function TestLobbyOpen:test_shows_description_and_player_count()
    lu.assertEquals(self.test:Get("lobby_details_data.job_description"), "Two posses face off.")
    lu.assertEquals(self.test:Get("lobby_details_data.playercount_requirement"), "2-8 Players")
end

function TestLobbyOpen:test_ready_up_has_resource_own_text()
    lu.assertEquals(self.test:Get("lobby_data.ready_up_text"), "Ready Up")
end

function TestLobbyOpen:test_join_team_is_off_by_default()
    lu.assertFalse(self.test:Get("lobby_main_menu_data.join_team_visible"))
end

function TestLobbyOpen:test_main_rows_follow_defaults_and_definition()
    local test = self.test

    lu.assertTrue(test:Get("lobby_main_menu_data.players_visible"))
    lu.assertTrue(test:Get("lobby_main_menu_data.game_details_visible"))
    lu.assertTrue(test:Get("lobby_main_menu_data.game_options_visible"))
    lu.assertFalse(test:Get("lobby_main_menu_data.stable_visible"))
    lu.assertTrue(test:Get("lobby_main_menu_data.quit_enabled"))
end

function TestLobbyOpen:test_teams_stepper_shows_first_of_two_teams()
    local test = self.test

    lu.assertTrue(test:Get(TEAMS .. ".dynamic_list_item_visible"))
    lu.assertEquals(test:Get(TEAMS .. ".dynamic_list_item_option_stepper_max_index"), 1)
    lu.assertEquals(test:Get(TEAMS .. ".dynamic_list_item_option_stepper_current_index"), 0)
    lu.assertEquals(#Lobby.GetStepperValues(test.mock, test.game, TEAMS), 2)
end

function TestLobbyOpen:test_team_tab_names_team_with_count()
    lu.assertEquals(self.test:Get("lobby_data.team_name"), "Sheriffs")
    lu.assertEquals(self.test:Get("lobby_data.team_member_count"), "2/4")
end

function TestLobbyOpen:test_players_page_has_tab_per_team()
    lu.assertEquals(self.test:Get("lobby_data.filterCount"), 2)
end

function TestLobbyOpen:test_steppers_arrays_are_hash_arrays()
    local test = self.test

    lu.assertEquals(#Lobby.GetStepperValues(test.mock, test.game, ROLES), 2)
    lu.assertEquals(Lobby.GetStepperKind(test.mock, test.game, ROLES), "hash")
    lu.assertEquals(Lobby.GetStepperKind(test.mock, test.game, TEAMS), "hash")
end

function TestLobbyOpen:test_position_stepper_shows_first_value_with_its_label()
    local test = self.test

    lu.assertEquals(test:StepperText(ROLES, 0), "Any")
    lu.assertEquals(test.mock.text(test:Get(ROLES .. ".dynamic_list_item_option_stepper_current_hash")), "Any")
end

function TestLobbyOpen:test_players_page_shows_team_shown()
    lu.assertEquals(self.test:Count(PLAYER_LIST), 2)
end

function TestLobbyOpen:test_player_row_shows_name_rank_and_icon()
    local test = self.test

    lu.assertEquals(test:Get(FIRST_PLAYER .. ".dynamic_list_item_raw_text_entry"), "You")
    lu.assertEquals(test:Get(FIRST_PLAYER .. ".dynamic_list_item_secondary_raw_text_entry"), "24")
    lu.assertTrue(test:Get(FIRST_PLAYER .. ".dynamic_list_item_end_img_visible"))
end

function TestLobbyOpen:test_player_row_hides_its_line_head_shot_and_status_icon()
    local test = self.test

    lu.assertEquals({
        test:Get(FIRST_PLAYER .. ".dynamic_list_item_extra_img_one_visible"),
        test:Get(FIRST_PLAYER .. ".dynamic_list_item_main_img_visible"),
        test:Get(FIRST_PLAYER .. ".dynamic_list_item_status_icon_visible"),
    }, { false, false, false })
end

function TestLobbyOpen:test_player_row_opens_player_options()
    local link = self.test:Get(FIRST_PLAYER .. ".dynamic_list_item_link")

    lu.assertEquals(self.test.mock.u32(self.test.mock.joaat(link)), self.test.mock.u32(self.test.mock.joaat("TO_LOBBY_PLAYER_OPTIONS")))
end

function TestLobbyOpen:test_game_option_shows_on_its_index()
    lu.assertTrue(self.test:Get(WEATHER .. ".dynamic_list_item_visible"))
    lu.assertEquals(self.test:Get(WEATHER .. ".dynamic_list_item_option_stepper_current_index"), 1)
end

function TestLobbyOpen:test_options_left_out_stay_hidden()
    lu.assertFalse(self.test:Get("lobby_game_options.target_wins.dynamic_list_item_visible"))
end

function TestLobbyOpen:test_outfits_show()
    lu.assertEquals(self.test:Count("lobby_outfits_data.lobby_outfits_collection"), 2)
end

-- ===================================================================
-- The main page's UI events
-- ===================================================================

TestLobbyEvents = newClass()

function TestLobbyEvents:test_focused_row_tooltip_shows_in_footer()
    self.test:Post(HOST, { event = "ITEM_FOCUSED", hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_PLAYERS" })

    lu.assertEquals(self.test:Get("lobby_data.main_footer"), "View players in the lobby")
    lu.assertEquals(self.test:Last("focus").row.id, "players")
end

function TestLobbyEvents:test_row_without_tooltip_shows_lobby_footer()
    self.test:Post(HOST, { event = "ITEM_FOCUSED", hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_PLAYERS" })

    self.test:Post(HOST, { event = "ITEM_FOCUSED", hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_TEAMS" })

    lu.assertEquals(self.test:Get("lobby_data.main_footer"), "Pick your team")
end

--- Sets the nominate tip, the mission card and the details photo.
function TestLobbyEvents:SetNominateArea()
    self.test:Api(function(api)
        api.Set({
            nominateTip = "Nominate a mode",
            mission = {
                header = "Nominated",
                text = "Spoils of War",
                image = { "mp_nominated_playlist", "menu_icon_mp_playlist_takeover" },
            },
            photo = { "map_card_story_clay2_rhodes", "image" },
        })
    end)
end

function TestLobbyEvents:test_nominate_focus_shows_tip_and_card_not_photo()
    self:SetNominateArea()

    self.test:Post(HOST, { event = "ITEM_FOCUSED", hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_NOMINATE" })

    lu.assertTrue(self.test:Get("lobby_data.nominate_tip_text_visible"))
    lu.assertTrue(self.test:Get("lobby_data.nominate_mission_info_visible"))
    lu.assertFalse(self.test:Get("lobby_data.details_photo_visible"))
end

function TestLobbyEvents:test_other_focus_shows_photo_not_tip_or_card()
    self:SetNominateArea()
    self.test:Post(HOST, { event = "ITEM_FOCUSED", hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_NOMINATE" })

    self.test:Post(HOST, { event = "ITEM_FOCUSED", hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_PLAYERS" })

    lu.assertFalse(self.test:Get("lobby_data.nominate_tip_text_visible"))
    lu.assertFalse(self.test:Get("lobby_data.nominate_mission_info_visible"))
    lu.assertTrue(self.test:Get("lobby_data.details_photo_visible"))
end

function TestLobbyEvents:test_ready_up_raises_ready()
    self.test:Select("NET_UGC_LOBBY_UI_EVENT_READY_UP")

    lu.assertNotNil(self.test:Last("ready"))
end

--- Turns the teams stepper to the Outlaws.
function TestLobbyEvents:ShowOutlaws()
    Lobby.SetStepper(self.test.mock, HOST, TEAMS, 1)
end

function TestLobbyEvents:test_turning_teams_stepper_raises_team()
    self:ShowOutlaws()

    lu.assertEquals(self.test:Last("team").team.id, "b")
end

function TestLobbyEvents:test_team_tab_and_players_follow_teams_stepper()
    self:ShowOutlaws()

    lu.assertEquals(self.test:Get("lobby_data.team_name"), "Outlaws")
    lu.assertEquals(self.test:Count(PLAYER_LIST), 1)
end

function TestLobbyEvents:test_shown_team_reads_back()
    self:ShowOutlaws()

    lu.assertEquals(
        self.test:Api(function(api)
            return api.GetShownTeam()
        end),
        "b"
    )
end

function TestLobbyEvents:test_join_team_names_team_shown()
    self:ShowOutlaws()

    self.test:Select("NET_UGC_LOBBY_UI_EVENT_JOIN_TEAM")

    lu.assertEquals(self.test:Last("joinTeam").team.id, "b")
end

function TestLobbyEvents:test_team_tab_raises_team_and_stepper_follows()
    local test = self.test
    self:ShowOutlaws()
    test.mock.set("lobby_data.filterIndex", 0)

    test:Post(HOST, { event = "TAB_PAGE_DECREMENT", hash = "NET_UGC_LOBBY_TEAMS_FILTER_EVENT" })

    lu.assertEquals(test:Last("team").team.id, "a")
    lu.assertEquals(test:Get(TEAMS .. ".dynamic_list_item_option_stepper_current_index"), 0)
end

function TestLobbyEvents:test_turning_position_stepper_raises_position()
    local shown = self.test:Turn(ROLES, 0, 1)

    lu.assertEquals(self.test:Last("position").value, "Front")
    lu.assertEquals(self.test:StepperText(ROLES, shown), "Front")
end

function TestLobbyEvents:test_position_stepper_wraps_to_first_value()
    local test = self.test
    local shown = test:Turn(ROLES, 0, 1)

    test:Turn(ROLES, shown, 1)

    lu.assertEquals(test:Last("position").value, "Any")
    lu.assertEquals(test:Last("position").index, 1)
end

function TestLobbyEvents:test_turning_left_wraps_back_to_last_value()
    local test = self.test

    test:Turn(ROLES, 0, -1)

    lu.assertEquals(test:Last("position").value, "Front")
end

function TestLobbyEvents:test_index_set_by_api_shows_where_ui_shows()
    local test = self.test
    local shown = test:Turn(ROLES, 0, 1)

    test:Api(function(api)
        api.GetRow("position"):Set("index", 1)
    end)
    test.mock.ticks(2)

    lu.assertEquals(test:StepperText(ROLES, shown), "Any")
end

function TestLobbyEvents:test_turning_from_index_set_by_api_steps_to_next_value()
    local test = self.test
    local shown = test:Turn(ROLES, 0, 1)
    test:Api(function(api)
        api.GetRow("position"):Set("index", 1)
    end)
    test.mock.ticks(2)

    test:Turn(ROLES, shown, 1)

    lu.assertEquals(test:Last("position").value, "Front")
end

function TestLobbyEvents:test_turning_option_raises_option_with_value()
    local test = self.test

    Lobby.SetStepper(test.mock, PLAYER_MENU, WEATHER, 2)

    local event = test:Last("option")
    lu.assertEquals(event.option.id, "weather")
    lu.assertEquals(event.value, "Fog")
end

function TestLobbyEvents:test_option_index_reads_back()
    Lobby.SetStepper(self.test.mock, PLAYER_MENU, WEATHER, 2)

    lu.assertEquals(
        self.test:Api(function(api)
            return api.GetOption("weather"):GetIndex()
        end),
        3
    )
end

--- Chooses the first player.
function TestLobbyEvents:ChoosePlayer()
    self.test:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_PLAYER, FIRST_PLAYER)
end

function TestLobbyEvents:test_choosing_player_raises_select()
    self:ChoosePlayer()

    lu.assertEquals(self.test:Last("select").player.id, 1)
end

function TestLobbyEvents:test_player_options_name_player_and_rank()
    local test = self.test

    self:ChoosePlayer()

    lu.assertEquals(test:Get("lobby_player_options.lobby_player_sub_header.dynamic_list_item_raw_text_entry"), "You")
    lu.assertEquals(test:Get("lobby_player_options.lobby_player_sub_header.dynamic_list_item_secondary_raw_text_entry"), "24")
end

function TestLobbyEvents:test_player_option_raises_action_naming_player()
    self:ChoosePlayer()

    self.test:Select("NET_UGC_LOBBY_UI_EVENT_MUTE_PLAYER")

    local event = self.test:Last("action")
    lu.assertEquals(event.action.id, "mute")
    lu.assertEquals(event.player.id, 1)
end

function TestLobbyEvents:test_picking_outfit_raises_select()
    self.test:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_OUTFIT, "lobby_outfits_data.Outfit_List_Root_2")

    lu.assertEquals(self.test:Last("select").outfit.id, "poncho")
end

-- ===================================================================
-- Setters
-- ===================================================================

TestLobbySetters = newClass(function(test)
    test:Api(function(api)
        api.SetTitle("DUEL")
        api.GetRow("stable"):SetVisible(true)
        api.GetPrompt("readyUp"):SetText("Ready Up (1/3)")
        api.GetTimer("start"):Update({ enabled = true, time = "0:10" })
        api.GetTimer("teamsLock"):Update({ enabled = true, time = "0:45" })
        api.GetAction("kick"):SetCount("1/3")
        api.GetAction("mute"):SetLabel("Unmute")
        api.GetPlayer(2):SetTeam("b")
        api.GetTeam("a"):SetCount("1/4")
    end)
    test.mock.ticks(1)
end)

function TestLobbySetters:test_SetTitle_changes_title()
    lu.assertEquals(self.test:Get("lobby_data.main_title"), "DUEL")
end

function TestLobbySetters:test_row_SetVisible_shows_it()
    lu.assertTrue(self.test:Get("lobby_main_menu_data.stable_visible"))
end

function TestLobbySetters:test_prompt_SetText_changes_it()
    lu.assertEquals(self.test:Get("lobby_data.ready_up_text"), "Ready Up (1/3)")
end

function TestLobbySetters:test_timer_turns_on_with_time()
    lu.assertTrue(self.test:Get("lobby_data.game_start_timer_enabled"))
    lu.assertEquals(self.test:Get("lobby_data.game_start_timer_time"), "0:10")
end

function TestLobbySetters:test_teams_lock_timer_turns_on_with_time()
    lu.assertTrue(self.test:Get("lobby_data.teams_lock_timer_enabled"))
    lu.assertEquals(self.test:Get("lobby_data.teams_lock_timer_time"), "0:45")
end

function TestLobbySetters:test_kick_vote_count_shows()
    lu.assertEquals(self.test:Get("lobby_player_options.kick_vote_count"), "1/3")
end

function TestLobbySetters:test_player_option_label_is_text_key_ui_reads()
    lu.assertEquals(self.test:Text("lobby_player_options.mute_text"), "Unmute")
end

function TestLobbySetters:test_player_moved_to_other_team_leaves_team_shown()
    lu.assertEquals(self.test:Count(PLAYER_LIST), 1)
end

function TestLobbySetters:test_team_count_changes()
    lu.assertEquals(self.test:Get("lobby_data.team_member_count"), "1/4")
end

function TestLobbySetters:test_key_set_to_nil_goes_back_to_default()
    self.test:Api(function(api)
        api.GetRow("stable"):SetVisible(nil)
    end)
    self.test.mock.ticks(1)

    lu.assertFalse(self.test:Get("lobby_main_menu_data.stable_visible"))
end

function TestLobbySetters:test_added_player_shows_and_reads_back()
    local test = self.test

    test:Api(function(api)
        api.AddPlayer({ id = 4, name = "Ada", team = "a" })
    end)
    test.mock.ticks(1)

    lu.assertEquals(test:Count(PLAYER_LIST), 2)
    lu.assertEquals(
        test:Api(function(api)
            return #api.GetPlayers()
        end),
        4
    )
end

function TestLobbySetters:test_removed_player_leaves()
    local test = self.test
    test:Api(function(api)
        api.AddPlayer({ id = 4, name = "Ada", team = "a" })
    end)

    test:Api(function(api)
        api.RemovePlayer(4)
    end)
    test.mock.ticks(1)

    lu.assertEquals(test:Count(PLAYER_LIST), 1)
end

-- ===================================================================
-- The stable
-- ===================================================================

TestLobbyStable = newClass(Test.FillSidePages)

function TestLobbyStable:test_shows_first_tab_horses_and_those_without_tab()
    lu.assertEquals(self.test:Count(STABLE .. ".lobby_stable_collection"), 2)
end

function TestLobbyStable:test_tab_names_itself_with_tab_per_name()
    lu.assertEquals(self.test:Get(STABLE .. ".filter_raw_text"), "My Horses")
    lu.assertEquals(self.test:Get(STABLE .. ".filterCount"), 2)
end

function TestLobbyStable:test_horse_shows_name_and_chosen_check()
    lu.assertEquals(self.test:Get(HORSE .. ".dynamic_list_item_raw_text_entry"), "Dutch Warmblood")
    lu.assertTrue(self.test:Get(HORSE .. ".dynamic_list_item_end_img_visible"))
end

function TestLobbyStable:test_panel_shows_chosen_horse()
    lu.assertEquals(self.test:Get(STABLE .. ".horse_rpg_stats.horse_speed_value"), 6)
    lu.assertEquals(self.test:Text(STABLE .. ".horse_rpg_stats.horse_breed_text"), "Dutch Warmblood")
end

function TestLobbyStable:test_panel_follows_horse_focused()
    local test = self.test

    test:PostAbout(PLAYER_MENU, "ITEM_FOCUSED", SELECT_HORSE, STABLE .. ".Stable_List_Entry_2")

    lu.assertEquals(test:Get(STABLE .. ".horse_rpg_stats.horse_speed_value"), 8)
    lu.assertEquals(test:Last("focus").horse.id, "mustang")
end

function TestLobbyStable:test_info_prompt_turns_panel_to_info()
    local test = self.test
    local mock = test.mock

    test:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_HORSE_INFO, HORSE)

    lu.assertEquals(test:Last("view").view, "info")
    lu.assertEquals(mock.u32(mock.joaat(test:Get(STABLE .. ".horse_rpg_stats.horse_rpg_stat_type"))), mock.u32(mock.joaat("HRS_IT_INFO")))
end

function TestLobbyStable:test_picking_horse_raises_select()
    self.test:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_HORSE, HORSE)

    lu.assertEquals(self.test:Last("select").horse.id, "dutch")
end

--- Turns the stable's tab once.
function TestLobbyStable:TurnTab()
    self.test:Post(HOST, { event = "TAB_PAGE_INCREMENT", hash = "MAIN_LOBBY_HOST_STABLE_FILTER" })
end

function TestLobbyStable:test_turning_tab_raises_tab()
    self.test.mock.set(STABLE .. ".filterIndex", 1)

    self:TurnTab()

    local event = self.test:Last("tab")
    lu.assertEquals(event.page.id, "stable")
    lu.assertEquals(event.index, 2)
end

function TestLobbyStable:test_second_tab_shows_its_horses_and_name()
    self.test.mock.set(STABLE .. ".filterIndex", 1)

    self:TurnTab()

    lu.assertEquals(self.test:Count(STABLE .. ".lobby_stable_collection"), 2)
    lu.assertEquals(self.test:Get(STABLE .. ".filter_raw_text"), "Loaned")
end

function TestLobbyStable:test_tab_ui_did_not_write_back_steps_on_and_wraps()
    self.test.mock.set(STABLE .. ".filterIndex", 1)
    self:TurnTab()

    self:TurnTab()

    lu.assertEquals(self.test:Last("tab").index, 1)
end

-- ===================================================================
-- The starting inventory
-- ===================================================================

TestLobbyInventory = newClass(Test.FillSidePages)

--- Sends an event about the Gamble item.
---@param event string
function TestLobbyInventory:AboutGamble(event)
    self.test:PostAbout(HOST, event, "NET_UGC_LOBBY_UI_EVENT_STARTING_INVENTORY_SELECT", INVENTORY .. ".Item_List_Root_2")
end

function TestLobbyInventory:test_shows_items_with_panel_hidden()
    lu.assertEquals(self.test:Count(INVENTORY .. ".inventory_collection"), 2)
    lu.assertFalse(self.test:Get(INVENTORY .. ".item_info_visible"))
end

function TestLobbyInventory:test_panel_shows_item_focused()
    local test = self.test

    self:AboutGamble("ITEM_FOCUSED")

    lu.assertTrue(test:Get(INVENTORY .. ".item_info_visible"))
    lu.assertEquals(test:Get(INVENTORY .. ".contents"), "A random repeater")
end

function TestLobbyInventory:test_panel_shows_price_out_of_reach()
    local test = self.test

    self:AboutGamble("ITEM_FOCUSED")

    lu.assertEquals(test:Get(INVENTORY .. ".item_dollar_price"), "12")
    lu.assertEquals(test:Get(INVENTORY .. ".item_cents_price"), "50")
    lu.assertFalse(test:Get(INVENTORY .. ".item_is_affordable"))
end

function TestLobbyInventory:test_panel_shows_zero_price_for_item_without_price()
    local test = self.test
    test:Api(function(api)
        api.SetItems({ { id = "gamble", label = "Gamble", title = "Gamble", price = false } })
    end)

    test:PostAbout(HOST, "ITEM_FOCUSED", "NET_UGC_LOBBY_UI_EVENT_STARTING_INVENTORY_SELECT", INVENTORY .. ".Item_List_Root_1")

    lu.assertEquals({
        test:Get(INVENTORY .. ".item_use_cash_price"),
        test:Get(INVENTORY .. ".item_dollar_price"),
        test:Get(INVENTORY .. ".item_cents_price"),
    }, { true, "0", "00" })
end

-- Both separators of the price grid are bound to item_info_visible and the
-- frame's footer divider to nothing, so the bottom one always sits on it
-- (docs/spec/lobby.md)
function TestLobbyInventory:test_focused_item_leaves_price_bottom_line_on_footer_divider()
    local test = self.test

    self:AboutGamble("ITEM_FOCUSED")

    lu.assertEquals(
        Dividers.FindStacked(Dividers.LOBBY_INVENTORY, function(path)
            return test:Get(path)
        end),
        { "price bottom line + footer divider" }
    )
end

function TestLobbyInventory:test_picking_item_raises_select()
    self:AboutGamble("ITEM_SELECTED")

    lu.assertEquals(self.test:Last("select").item.id, "gamble")
end

-- ===================================================================
-- The weapon loadout
-- ===================================================================

TestLobbyLoadout = newClass(Test.FillSidePages)

--- Sends an event about a loadout slot.
---@param event string
---@param slot integer
function TestLobbyLoadout:AboutSlot(event, slot)
    self.test:Post(HOST, {
        event = event,
        hash = "NET_UGC_LOBBY_UI_EVENT_SELECT_WEAPON_LOADOUT_TYPE",
        intParam = slot,
    })
end

function TestLobbyLoadout:test_slot_shows_what_it_holds()
    lu.assertEquals(self.test:Get(LOADOUT .. ".secondaryText_LongArm"), "Lancaster Repeater")
end

function TestLobbyLoadout:test_slot_turns_off()
    lu.assertFalse(self.test:Get(LOADOUT .. ".bEnabled_Throwables"))
end

function TestLobbyLoadout:test_no_weapons_show_until_slot_is_picked()
    lu.assertEquals(self.test:Count(LOADOUT .. ".weapon_loadout_type_collection"), 0)
end

function TestLobbyLoadout:test_picking_slot_raises_select_and_shows_its_weapons()
    local test = self.test

    self:AboutSlot("ITEM_SELECTED", 2)

    lu.assertEquals(test:Last("select").slot.id, "longArm")
    lu.assertEquals(test:Count(LOADOUT .. ".weapon_loadout_type_collection"), 2)
    lu.assertTrue(test:Get(LOADOUT .. ".Weapon_List_Root_1.dynamic_list_item_end_img_visible"))
end

function TestLobbyLoadout:test_picking_weapon_raises_select_naming_slot()
    local test = self.test
    self:AboutSlot("ITEM_SELECTED", 2)

    test:PostAbout(HOST, "ITEM_SELECTED", "NET_UGC_LOBBY_UI_EVENT_SELECT_WEAPON_LOADOUT_WEAPON", LOADOUT .. ".Weapon_List_Root_2")

    local event = test:Last("select")
    lu.assertEquals(event.weapon.id, "springfield")
    lu.assertEquals(event.slot.id, "longArm")
end

function TestLobbyLoadout:test_focusing_slot_raises_focus_with_its_tooltip()
    self:AboutSlot("ITEM_FOCUSED", 4)

    lu.assertEquals(self.test:Last("focus").slot.id, "melee")
    lu.assertEquals(self.test:Get("lobby_data.main_footer"), "MP_LOBBY_WEAPON_LOADOUT_MELEE_WEAPONS_TOOLTIP")
end

-- ===================================================================
-- The purchases
-- ===================================================================

TestLobbyPurchases = newClass(Test.FillSidePages)

function TestLobbyPurchases:test_show_their_tab()
    lu.assertEquals(self.test:Count(PURCHASES .. ".lobby_purchases_collection"), 1)
    lu.assertEquals(self.test:Text(PURCHASES .. ".filterLabel"), "Ammo")
end

function TestLobbyPurchases:test_purchase_shows_label_sale_and_buy_max()
    local test = self.test

    lu.assertEquals(test:Get(PURCHASE .. ".dynamic_list_item_purchase_raw_text_entry"), "Repeater Rounds")
    lu.assertTrue(test:Get(PURCHASE .. ".uiItemSale"))
    lu.assertTrue(test:Get(PURCHASE .. ".dynamic_list_item_prompt_option_visible"))
end

function TestLobbyPurchases:test_focused_purchase_shows_description_and_price()
    local test = self.test

    test:PostAbout(HOST, "ITEM_FOCUSED", "NET_UGC_LOBBY_UI_EVENT_PURCHASES_SELECT_ITEM", PURCHASE)

    lu.assertEquals(test:Get(PURCHASES .. ".item_description"), "Ammo for repeaters.")
    lu.assertEquals(test:Get(PURCHASES .. ".lobby_purchase_refill_price"), 75)
end

-- Separator_Bottom and the frame's footer divider have no binding, so they always
-- stack (docs/spec/lobby.md)
function TestLobbyPurchases:test_focused_purchase_leaves_separator_on_footer_divider()
    local test = self.test

    test:PostAbout(HOST, "ITEM_FOCUSED", "NET_UGC_LOBBY_UI_EVENT_PURCHASES_SELECT_ITEM", PURCHASE)

    lu.assertEquals(
        Dividers.FindStacked(Dividers.LOBBY_PURCHASES, function(path)
            return test:Get(path)
        end),
        { "separator + footer divider" }
    )
end

function TestLobbyPurchases:test_buy_max_raises_buy()
    local test = self.test

    test:PostAbout(HOST, "ITEM_SELECTED", "NET_UGC_LOBBY_UI_EVENT_PURCHASES_REFILL_ITEM_TYPE", PURCHASE)

    local event = test:Last("buy")
    lu.assertEquals(event.purchase.id, "rounds")
    lu.assertTrue(event.max)
end

-- ===================================================================
-- The nominate page and the invites
-- ===================================================================

TestLobbyMissionsAndInvites = newClass(Test.FillSidePages)

function TestLobbyMissionsAndInvites:test_missions_show_with_chosen_tick()
    lu.assertEquals(self.test:Count(MISSIONS .. ".nominate_mission_collection"), 2)
    lu.assertTrue(self.test:Get(MISSIONS .. ".Mission_List_Root_1.dynamic_list_item_overlay_tick_visible"))
end

function TestLobbyMissionsAndInvites:test_mission_text_goes_under_title()
    lu.assertEquals(self.test:Get(MISSIONS .. ".Mission_List_Root_2.dynamic_list_item_raw_text_entry"), "Up in Smoke~n~Burn the stash.")
end

function TestLobbyMissionsAndInvites:test_mission_title_shows_in_its_color()
    local mock = self.test.mock

    local color = self.test:Get(MISSIONS .. ".Mission_List_Root_2.dynamic_list_item_main_color")

    lu.assertEquals(mock.u32(mock.joaat(color)), mock.u32(mock.joaat("COLOR_RED")))
end

function TestLobbyMissionsAndInvites:test_mission_image_shows_in_its_tint()
    local mock = self.test.mock

    local tint = self.test:Get(MISSIONS .. ".Mission_List_Root_2.dynamic_list_item_tertiary_color")
    local texture = self.test:Get(MISSIONS .. ".Mission_List_Root_2.dynamic_list_item_main_img_texture")

    lu.assertEquals(mock.u32(mock.joaat(tint)), mock.u32(mock.joaat("COLOR_GREY")))
    lu.assertEquals(mock.u32(mock.joaat(texture)), mock.u32(mock.joaat("image")))
end

function TestLobbyMissionsAndInvites:test_mission_without_tint_or_color_shows_white()
    local mock = self.test.mock

    local tint = self.test:Get(MISSIONS .. ".Mission_List_Root_1.dynamic_list_item_tertiary_color")
    local color = self.test:Get(MISSIONS .. ".Mission_List_Root_1.dynamic_list_item_main_color")

    lu.assertEquals(mock.u32(mock.joaat(tint)), mock.u32(mock.joaat("COLOR_WHITE")))
    lu.assertEquals(mock.u32(mock.joaat(color)), mock.u32(mock.joaat("COLOR_WHITE")))
end

function TestLobbyMissionsAndInvites:test_nominating_mission_raises_select()
    self.test:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_MISSION, MISSIONS .. ".Mission_List_Root_2")

    lu.assertEquals(self.test:Last("select").mission.id, "uis")
end

function TestLobbyMissionsAndInvites:test_invites_show_and_count_themselves()
    lu.assertEquals(self.test:Count("invite_data.invite_collection"), 1)
    lu.assertEquals(self.test:Get("invite_data.invite_count"), "1")
end

function TestLobbyMissionsAndInvites:test_invite_has_no_details_page()
    lu.assertFalse(self.test:Get(INVITE .. ".inviteSupportsDetailsView"))
end

function TestLobbyMissionsAndInvites:test_invite_profile_prompt_raises_profile()
    self.test:PostAbout(PLAYER_MENU, "ITEM_SELECTED", "PLAYER_MENU_INVITE_ITEM_R3_EVENT", INVITE)

    lu.assertEquals(self.test:Last("profile").invite.id, "posse")
end

function TestLobbyMissionsAndInvites:test_delete_prompt_names_invite_focused()
    local test = self.test
    test:PostAbout(PLAYER_MENU, "ITEM_FOCUSED", "PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT", INVITE)

    test:Post(PLAYER_MENU, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_INVITE_ITEM_DELETION_EVENT",
    })

    lu.assertEquals(test:Last("delete").invite.id, "posse")
end

--- Opens the invite players page.
function TestLobbyMissionsAndInvites:ShowInvitees()
    self.test:Select("NET_UGC_LOBBY_UI_EVENT_FOCUS_INVITE_PLAYERS")
end

function TestLobbyMissionsAndInvites:test_invite_players_page_fills_players_list()
    local test = self.test

    self:ShowInvitees()

    lu.assertEquals(test:Count(PLAYER_LIST), 2)
    lu.assertEquals(test:Get("lobby_player_data.Invitee_List_Root_1.dynamic_list_item_raw_text_entry"), "Arthur")
    lu.assertTrue(test:Get("lobby_data.invite_all_visible"))
end

function TestLobbyMissionsAndInvites:test_invitee_row_hides_its_line_head_shot_and_status_icon()
    local row = "lobby_player_data.Invitee_List_Root_1."

    self:ShowInvitees()

    lu.assertEquals({
        self.test:Get(row .. "dynamic_list_item_extra_img_one_visible"),
        self.test:Get(row .. "dynamic_list_item_main_img_visible"),
        self.test:Get(row .. "dynamic_list_item_status_icon_visible"),
    }, { false, false, false })
end

function TestLobbyMissionsAndInvites:test_picking_invitee_raises_select()
    self:ShowInvitees()

    self.test:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_INVITEE, "lobby_player_data.Invitee_List_Root_2")

    lu.assertEquals(self.test:Last("select").invitee.id, "recent")
end

function TestLobbyMissionsAndInvites:test_profile_prompt_names_invitee_focused()
    self:ShowInvitees()
    self.test:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_INVITEE, "lobby_player_data.Invitee_List_Root_2")

    self.test:Select("NET_UGC_LOBBY_UI_EVENT_VIEW_PROFILE")

    lu.assertEquals(self.test:Last("profile").invitee.id, "recent")
end

function TestLobbyMissionsAndInvites:test_invite_all_raises_inviteAll()
    self:ShowInvitees()

    self.test:Select("NET_UGC_LOBBY_UI_EVENT_INVITE_ALL_PLAYERS")

    lu.assertNotNil(self.test:Last("inviteAll"))
end

function TestLobbyMissionsAndInvites:test_players_page_fills_list_again()
    self:ShowInvitees()

    self.test:Select("NET_UGC_LOBBY_UI_EVENT_FOCUS_PLAYERS")

    lu.assertEquals(self.test:Count(PLAYER_LIST), 2)
    lu.assertEquals(self.test:Get(FIRST_PLAYER .. ".dynamic_list_item_raw_text_entry"), "You")
end

-- ===================================================================
-- Purchase effects
-- ===================================================================

TestLobbyPurchaseEffects = {}

--- Gives the first purchase effects and focuses it.
function TestLobbyPurchaseEffects:setUp()
    self.test = startLobby()
    self.mock = self.test.mock
    self.test:FillSidePages()
    self.test:Api(function(api)
        api.GetPurchase("rounds"):SetEffects({
            health = 2,
            staminaCore = { level = 1, duration = 3 },
        })
    end)
    self.test.mock.ticks(1)
    self.test:PostAbout(HOST, "ITEM_FOCUSED", "NET_UGC_LOBBY_UI_EVENT_PURCHASES_SELECT_ITEM", PURCHASE)
end

function TestLobbyPurchaseEffects:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLobbyPurchaseEffects:test_effects_show_their_panel()
    lu.assertTrue(self.test:Get(PURCHASES .. ".item_icon_visible"))
end

function TestLobbyPurchaseEffects:test_effect_level_writes_its_field()
    lu.assertEquals(self.test:Get(PURCHASES .. ".item_effect.health"), 2)
end

function TestLobbyPurchaseEffects:test_effect_duration_writes_its_category()
    lu.assertEquals(self.test:Get(PURCHASES .. ".item_effect.staminaCoreDurationCategory"), 0x22E96A70)
end

function TestLobbyPurchaseEffects:test_effect_left_out_writes_level_0()
    lu.assertEquals(self.test:Get(PURCHASES .. ".item_effect.staminaCoreHorse"), 0)
end

function TestLobbyPurchaseEffects:test_purchase_without_effects_hides_panel()
    self.test:Api(function(api)
        api.GetPurchase("rounds"):SetEffects(false)
    end)

    self.test.mock.ticks(1)

    lu.assertFalse(self.test:Get(PURCHASES .. ".item_icon_visible"))
    lu.assertEquals(self.test:Get(PURCHASES .. ".item_effect.health"), 0)
end

-- ===================================================================
-- The players pages' own prompts and texts
-- ===================================================================

TestLobbyPlayerPages = {}

function TestLobbyPlayerPages:setUp()
    self.test = startLobby()
    self.mock = self.test.mock
end

function TestLobbyPlayerPages:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLobbyPlayerPages:test_show_stable_prompt_is_hidden_by_default()
    lu.assertFalse(self.test:Get("lobby_player_data.show_stable_visible"))
end

function TestLobbyPlayerPages:test_show_stable_prompt_shows_game_text_by_default()
    lu.assertEquals(self.test:Get("lobby_player_data.show_stable_text"), "MP_LOBBY_SHOW_STABLE")
end

function TestLobbyPlayerPages:test_show_stable_prompt_SetVisible_shows_it()
    self.test:Api(function(api)
        api.GetPrompt("showStable"):Update({ visible = true, text = "Horses" })
    end)

    self.test.mock.ticks(1)

    lu.assertTrue(self.test:Get("lobby_player_data.show_stable_visible"))
    lu.assertEquals(self.test:Get("lobby_player_data.show_stable_text"), "Horses")
end

function TestLobbyPlayerPages:test_show_stable_prompt_has_no_enabled_field()
    lu.assertNil(self.test:Get("lobby_player_data.show_stable_enabled"))
end

function TestLobbyPlayerPages:test_show_stable_prompt_raises_showStable()
    self.test:Select("NET_UGC_LOBBY_UI_EVENT_SHOW_STABLE")

    lu.assertNotNil(self.test:Last("showStable"))
end

function TestLobbyPlayerPages:test_invite_players_prompt_is_hidden_by_default()
    lu.assertFalse(self.test:Get("lobby_player_data.dynamic_list_item_prompt_dpad_left_right_visible"))
end

function TestLobbyPlayerPages:test_invite_players_prompt_shows_its_text()
    self.test:Api(function(api)
        api.GetPage("invitePlayers"):SetPrompt({ text = "Friends / Recent" })
    end)

    self.test.mock.ticks(1)

    lu.assertEquals(self.test:Get("lobby_player_data.dynamic_list_item_prompt_dpad_left_right_text"), "Friends / Recent")
    lu.assertTrue(self.test:Get("lobby_player_data.dynamic_list_item_prompt_dpad_left_right_visible"))
    lu.assertTrue(self.test:Get("lobby_player_data.dynamic_list_item_prompt_dpad_left_right_enabled"))
end

function TestLobbyPlayerPages:test_invite_players_prompt_enabled_false_grays_it()
    self.test:Api(function(api)
        api.GetPage("invitePlayers"):SetPrompt({ text = "Friends", enabled = false })
    end)

    self.test.mock.ticks(1)

    lu.assertFalse(self.test:Get("lobby_player_data.dynamic_list_item_prompt_dpad_left_right_enabled"))
end

function TestLobbyPlayerPages:test_invite_players_info_is_game_text_by_default()
    lu.assertEquals(self.test:Get("lobby_player_data.player_list_info_text"), self.mock.joaat("PLAYERS_EMPTY"))
end

function TestLobbyPlayerPages:test_invite_players_SetInfo_changes_it()
    self.test:Api(function(api)
        api.GetPage("invitePlayers"):SetInfo("Nobody to invite")
    end)

    self.test.mock.ticks(1)

    lu.assertEquals(self.test:Text("lobby_player_data.player_list_info_text"), "Nobody to invite")
end

-- ===================================================================
-- Leaving
-- ===================================================================

TestLobbyLeaving = newClass()

function TestLobbyLeaving:test_quitting_opens_solo_leave_alert()
    self.test:Select("NET_UGC_LOBBY_UI_EVENT_CHOOSE_ALERT_SCREEN")

    lu.assertTrue(Lobby.HasTransition(self.test.mock, "TO_VERIFY_EXIT_SOLO"))
end

--- Leaves with the posse from the leave alert.
function TestLobbyLeaving:LeaveWithPosse()
    self.test:Select("NET_UGC_LOBBY_UI_EVENT_CHOOSE_ALERT_SCREEN")
    self.test:Select("NET_UGC_LOBBY_UI_EVENT_EXIT_WITH_POSSE")
    self.test.mock.ticks(3)
end

function TestLobbyLeaving:test_leaving_with_posse_raises_exit()
    self:LeaveWithPosse()

    lu.assertTrue(self.test:Last("exit").posse)
end

function TestLobbyLeaving:test_leaving_closes_lobby_and_says_why()
    local test = self.test

    self:LeaveWithPosse()

    lu.assertFalse(test.app.running)
    lu.assertEquals(test:Last("close").reason, "exit")
    lu.assertFalse(test:Api(function(api)
        return api.IsOpen()
    end))
end

function TestLobbyLeaving:test_posse_leader_gets_posse_leave_alert()
    local test = self.test
    self:LeaveWithPosse()
    lu.assertTrue(test:Open({ exitAlert = "posseLeader" }))

    test:Select("NET_UGC_LOBBY_UI_EVENT_CHOOSE_ALERT_SCREEN")

    lu.assertTrue(Lobby.HasTransition(test.mock, "TO_VERIFY_EXIT_POSSE_LEADER"))
end

function TestLobbyLeaving:test_new_lobby_starts_with_no_players()
    local test = self.test
    self:LeaveWithPosse()

    test:Open({ exitAlert = "posseLeader" })

    lu.assertEquals(test:Count(PLAYER_LIST), 0)
end

function TestLobbyLeaving:test_Close_closes_lobby()
    self.test:Api(function(api)
        api.Close()
    end)
    self.test.mock.ticks(3)

    lu.assertFalse(self.test.app.running)
end

function TestLobbyLeaving:test_stopping_owner_closes_lobby()
    self.test.mock.stop(CONSUMER)
    self.test.mock.ticks(3)

    lu.assertFalse(self.test.app.running)
end

function TestLobbyLeaving:test_stopping_core_closes_lobby()
    self.test.mock.stop("native-lobby")

    lu.assertFalse(self.test.app.running)
end

function TestLobbyLeaving:test_state_command_prints_open_lobby()
    local before = #self.test.mock.log

    Fixture.RunCommand(self.test.mock, "native_lobby", { "state" }, 0)

    lu.assertStrContains(Fixture.GetLogSince(self.test.mock, before), "SHOOTOUT")
end

os.exit(lu.LuaUnit.run())
