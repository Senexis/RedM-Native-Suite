-- Integration tests for example-lobby's /lobby command, run against the mock
-- with native-lobby: its teams, ready count, outfits, side pages, buying,
-- nominating, invites, leaving, its positions and a lobby written again after
-- the mission info screen removed the shared container

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lobby = require("support.lobby")

local HOST <const> = "MAIN_LOBBY_HOST"
local PLAYER_MENU <const> = "PLAYER_MENU"
local MENU <const> = "lobby_main_menu_data"
local TEAMS <const> = "lobby_main_menu_data.teams"
local ROLES <const> = "lobby_main_menu_data.roles"
local LOADOUT <const> = "weapon_loadout_types_data"
local PURCHASES <const> = "lobby_purchases_data"
local PLAYERS_LIST <const> = "lobby_player_data.lobby_player_collection"

-- The UI's selects of a row in the player menu's lists
local SELECT_OUTFIT <const> = 153098848
local SELECT_MISSION <const> = -1023243955
local FOCUS_MISSION <const> = 1733453449

TestLobbyCommand = {}

function TestLobbyCommand:setUp()
    local Mock = Fixture.NewMock()
    self.mock = Mock
    self.game = Lobby.InstallGame(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-lobby")
    Fixture.StartResource(Mock, "resources/[examples]/example-lobby")
    self.app = Mock.GetApp("lobbies_menu")
    self:RunLobby()
end

function TestLobbyCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /lobby, then six frames.
function TestLobbyCommand:RunLobby()
    Fixture.RunCommand(self.mock, "lobby", {}, 6)
end

--- Reads a datastore field.
---@param path string
---@return any
function TestLobbyCommand:Get(path)
    return self.mock.get(path)
end

--- Posts an event about a container.
---@param channel string
---@param event string
---@param hash string|integer
---@param path string
function TestLobbyCommand:PostAbout(channel, event, hash, path)
    Lobby.Post(self.mock, channel, {
        event = event,
        hash = hash,
        datastore = Lobby.HandleOf(self.mock, path),
    })
end

--- Gets the last line the example printed.
---@return string
function TestLobbyCommand:LastLine()
    return self.mock.log[#self.mock.log] or ""
end

--- Turns the position stepper a number of times from where the UI shows.
---@param shown integer
---@param step integer
---@param times integer
---@return integer shown
function TestLobbyCommand:TurnRoles(shown, step, times)
    for _ = 1, times do
        shown = Lobby.TurnStepper(self.mock, self.game, ROLES, shown, step)
    end

    return shown
end

function TestLobbyCommand:test_opens_lobby_with_its_title()
    lu.assertTrue(self.app.running)
    lu.assertEquals(self:Get("lobby_data.main_title"), "SHOOTOUT")
end

function TestLobbyCommand:test_shows_its_sheriffs()
    lu.assertEquals(Lobby.CountRows(self.mock, "lobby_player_data.lobby_player_collection"), 3)
end

function TestLobbyCommand:test_counts_who_is_ready()
    lu.assertEquals(self:Get("lobby_data.ready_up_text"), "Ready Up (0/6)")
end

function TestLobbyCommand:test_readying_up_counts_player()
    Lobby.Select(self.mock, "NET_UGC_LOBBY_UI_EVENT_READY_UP")

    lu.assertEquals(self:Get("lobby_data.ready_up_text"), "Not Ready (1/6)")
end

function TestLobbyCommand:test_join_team_shows_on_other_team()
    Lobby.SetStepper(self.mock, HOST, TEAMS, 1)

    lu.assertTrue(self:Get("lobby_main_menu_data.join_team_visible"))
end

function TestLobbyCommand:test_ready_player_cannot_change_teams()
    Lobby.Select(self.mock, "NET_UGC_LOBBY_UI_EVENT_READY_UP")

    Lobby.SetStepper(self.mock, HOST, TEAMS, 1)

    lu.assertFalse(self:Get("lobby_main_menu_data.join_team_enabled"))
end

function TestLobbyCommand:test_tick_moves_to_outfit_picked()
    self:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_OUTFIT, "lobby_outfits_data.Outfit_List_Root_2")

    lu.assertTrue(self:Get("lobby_outfits_data.Outfit_List_Root_2.dynamic_list_item_end_img_visible"))
    lu.assertFalse(self:Get("lobby_outfits_data.Outfit_List_Root_1.dynamic_list_item_end_img_visible"))
end

function TestLobbyCommand:test_shows_its_own_horses()
    lu.assertEquals(Lobby.CountRows(self.mock, "lobby_stable_data.lobby_stable_collection"), 3)
end

function TestLobbyCommand:test_slots_show_their_weapons()
    lu.assertEquals(self:Get(LOADOUT .. ".secondaryText_LongArm"), "Lancaster Repeater")
end

function TestLobbyCommand:test_picking_weapon_puts_it_in_slot()
    Lobby.Post(self.mock, HOST, {
        event = "ITEM_SELECTED",
        hash = "NET_UGC_LOBBY_UI_EVENT_SELECT_WEAPON_LOADOUT_TYPE",
        intParam = 2,
    })

    self:PostAbout(HOST, "ITEM_SELECTED", "NET_UGC_LOBBY_UI_EVENT_SELECT_WEAPON_LOADOUT_WEAPON", LOADOUT .. ".Weapon_List_Root_2")

    lu.assertEquals(self:Get(LOADOUT .. ".secondaryText_LongArm"), "Litchfield Repeater")
    lu.assertTrue(self:Get(LOADOUT .. ".Weapon_List_Root_2.dynamic_list_item_end_img_visible"))
end

function TestLobbyCommand:test_buying_spends_its_cash()
    local before = #self.mock.log

    self:PostAbout(HOST, "ITEM_SELECTED", "NET_UGC_LOBBY_UI_EVENT_PURCHASES_SELECT_ITEM", "lobby_purchases_data.Purchase_List_Root_1")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "Bought 1 x Repeater Ammo for 75¢.")
end

--- Turns a side page's tab once.
---@param hash string The hash the page's tab sends.
function TestLobbyCommand:TurnTab(hash)
    Lobby.Post(self.mock, HOST, { event = "TAB_PAGE_INCREMENT", hash = hash })
end

--- Shows the purchases' Provisions tab and focuses one of its rows.
---@param row integer The row, from 1.
function TestLobbyCommand:FocusProvision(row)
    self:TurnTab("NET_UGC_LOBBY_PURCHASE_FILTER_EVENT")
    self:PostAbout(HOST, "ITEM_FOCUSED", "NET_UGC_LOBBY_UI_EVENT_PURCHASES_SELECT_ITEM", PURCHASES .. ".Purchase_List_Root_" .. row)
end

function TestLobbyCommand:test_opens_with_footer()
    lu.assertStrContains(tostring(self:Get("lobby_data.main_footer")), "$")
end

function TestLobbyCommand:test_focused_provision_has_footer()
    self:FocusProvision(2)

    lu.assertNotEquals(self:Get("lobby_data.main_footer") or "", "")
end

function TestLobbyCommand:test_invite_players_page_has_footer()
    Lobby.Select(self.mock, "NET_UGC_LOBBY_UI_EVENT_FOCUS_INVITE_PLAYERS")

    lu.assertNotEquals(self:Get("lobby_data.main_footer") or "", "")
end

function TestLobbyCommand:test_tonic_shows_its_effects()
    self:FocusProvision(1)

    lu.assertTrue(self:Get(PURCHASES .. ".item_icon_visible"))
    lu.assertEquals(self:Get(PURCHASES .. ".item_effect.health"), 2)
    lu.assertEquals(self:Get(PURCHASES .. ".item_effect.healthCore"), 1)
end

function TestLobbyCommand:test_stew_without_effects_hides_them()
    self:FocusProvision(2)

    lu.assertFalse(self:Get(PURCHASES .. ".item_icon_visible"))
end

function TestLobbyCommand:test_show_stable_prompt_shows()
    lu.assertTrue(self:Get("lobby_player_data.show_stable_visible"))
end

function TestLobbyCommand:test_show_stable_prints_horse_picked()
    local before = #self.mock.log

    Lobby.Select(self.mock, "NET_UGC_LOBBY_UI_EVENT_SHOW_STABLE")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "The stable would open now, with the White Arabian picked.")
end

function TestLobbyCommand:test_invite_players_page_shows_its_prompt_and_empty_text()
    Lobby.Select(self.mock, "NET_UGC_LOBBY_UI_EVENT_FOCUS_INVITE_PLAYERS")

    lu.assertEquals(self:Get("lobby_player_data.dynamic_list_item_prompt_dpad_left_right_text"), "Friends / Recent / Crew")
    lu.assertTrue(self:Get("lobby_player_data.dynamic_list_item_prompt_dpad_left_right_visible"))
    lu.assertEquals(self.mock.text(self.mock.joaat(self:Get("lobby_player_data.player_list_info_text"))), "Nobody to invite")
end

function TestLobbyCommand:test_crew_tab_has_nobody_to_invite()
    Lobby.Select(self.mock, "NET_UGC_LOBBY_UI_EVENT_FOCUS_INVITE_PLAYERS")

    self:TurnTab("NET_UGC_LOBBY_INVITE_FILTER_EVENT")
    self:TurnTab("NET_UGC_LOBBY_INVITE_FILTER_EVENT")

    lu.assertEquals(Lobby.CountRows(self.mock, PLAYERS_LIST), 0)
end

--- Nominates the first mission of the first tab, then focuses the Nominate row.
function TestLobbyCommand:Nominate()
    self:PostAbout(PLAYER_MENU, "ITEM_SELECTED", SELECT_MISSION, "nominate_mission_data.Mission_List_Root_1")
    Lobby.Post(self.mock, HOST, {
        event = "ITEM_FOCUSED",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_NOMINATE",
    })
end

function TestLobbyCommand:test_nominate_tip_shows_before_nominating()
    Lobby.Post(self.mock, HOST, {
        event = "ITEM_FOCUSED",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_NOMINATE",
    })

    lu.assertTrue(self:Get("lobby_data.nominate_tip_text_visible"))
    lu.assertFalse(self:Get("lobby_data.nominate_mission_info_visible"))
end

function TestLobbyCommand:test_nominating_moves_tick_and_shows_mission_card()
    self:Nominate()

    lu.assertTrue(self:Get("nominate_mission_data.Mission_List_Root_1.dynamic_list_item_overlay_tick_visible"))
    lu.assertFalse(self:Get("nominate_mission_data.Mission_List_Root_1.dynamic_list_item_enabled"))
    lu.assertTrue(self:Get("lobby_data.nominate_mission_info_visible"))
    lu.assertFalse(self:Get("lobby_data.nominate_tip_text_visible"))
    lu.assertEquals(self:Get("lobby_data.nominate_mission_info_text"), "Most Wanted")
end

function TestLobbyCommand:test_nominate_row_shows_exclamation_mark_before_nominating()
    lu.assertTrue(self:Get(MENU .. ".nominate_warning_icon_visible"))
    lu.assertEquals(self:Get(MENU .. ".nominate_txd"), self.mock.joaat("menu_textures"))
    lu.assertEquals(self:Get(MENU .. ".nominate_texture"), self.mock.joaat("menu_icon_exclamation_mark"))
end

function TestLobbyCommand:test_nominate_row_shows_tick_after_nominating()
    self:Nominate()

    lu.assertEquals(self:Get(MENU .. ".nominate_txd"), self.mock.joaat("generic_textures"))
    lu.assertEquals(self:Get(MENU .. ".nominate_texture"), self.mock.joaat("tick"))
end

function TestLobbyCommand:test_nominate_page_footer_before_nominating()
    self:PostAbout(PLAYER_MENU, "ITEM_FOCUSED", FOCUS_MISSION, "nominate_mission_data.Mission_List_Root_1")

    lu.assertEquals(self:Get("lobby_data.main_footer"), "No mode nominated")
end

function TestLobbyCommand:test_nominate_page_footer_names_mission_nominated()
    self:Nominate()
    self:TurnTab("NET_UGC_LOBBY_NOMINATE_FILTER_EVENT")
    self:PostAbout(PLAYER_MENU, "ITEM_FOCUSED", FOCUS_MISSION, "nominate_mission_data.Mission_List_Root_1")

    lu.assertEquals(self:Get("lobby_data.main_footer"), "Nominated: Most Wanted")
end

function TestLobbyCommand:test_nominated_mission_card_shows_its_mode_icon()
    self:Nominate()

    lu.assertEquals(self:Get("lobby_data.nominated_mission_info_txd"), self.mock.joaat("mp_nominated_playlist"))
    lu.assertEquals(self:Get("lobby_data.nominated_mission_info_txt"), self.mock.joaat("menu_icon_mp_playlist_shootout"))
end

function TestLobbyCommand:test_missions_show_their_mode_icons()
    local dict = self:Get("nominate_mission_data.Mission_List_Root_1.dynamic_list_item_main_img_texture_dic")
    local texture = self:Get("nominate_mission_data.Mission_List_Root_1.dynamic_list_item_main_img_texture")

    lu.assertEquals(self.mock.u32(self.mock.joaat(dict)), self.mock.u32(self.mock.joaat("mp_nominated_playlist")))
    lu.assertEquals(self.mock.u32(self.mock.joaat(texture)), self.mock.u32(self.mock.joaat("menu_icon_mp_playlist_shootout")))
    lu.assertEquals(self:Get("nominate_mission_data.Mission_List_Root_1.dynamic_list_item_raw_text_entry"), "Most Wanted")
end

function TestLobbyCommand:test_nominate_page_has_a_tab_per_mode()
    lu.assertEquals(self:Get("nominate_mission_data.filterCount"), 3)
end

function TestLobbyCommand:test_game_details_shows_its_photo()
    lu.assertTrue(self:Get("lobby_data.details_photo_visible"))
    lu.assertEquals(self:Get("lobby_data.details_photo_dictionary"), "map_card_story_clay2_rhodes")
    lu.assertEquals(self:Get("lobby_data.details_photo_image"), "image")
end

function TestLobbyCommand:test_teams_lock_timer_counts_down()
    lu.assertTrue(self:Get("lobby_data.teams_lock_timer_enabled"))

    self.mock.ticks(70)

    lu.assertEquals(self:Get("lobby_data.teams_lock_timer_time"), "0:59")
end

function TestLobbyCommand:test_teams_lock_when_timer_runs_out()
    self.mock.ticks(3800)

    lu.assertEquals(self:Get("lobby_data.teams_lock_timer_time"), "Locked")
    lu.assertTrue(self:Get("lobby_data.teams_lock_timer_enabled"))
    lu.assertFalse(self:Get(TEAMS .. ".dynamic_list_item_enabled"))
end

function TestLobbyCommand:test_accepted_invite_leaves()
    local before = Lobby.CountRows(self.mock, "invite_data.invite_collection")

    self:PostAbout(PLAYER_MENU, "ITEM_SELECTED", "PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT", "invite_data.Invite_Root_1")

    lu.assertEquals(Lobby.CountRows(self.mock, "invite_data.invite_collection"), before - 1)
end

function TestLobbyCommand:test_leaving_prints_and_closes_lobby()
    local before = #self.mock.log

    Lobby.Select(self.mock, "NET_UGC_LOBBY_UI_EVENT_CHOOSE_ALERT_SCREEN")
    Lobby.Select(self.mock, "NET_UGC_LOBBY_UI_EVENT_EXIT_LOBBY")
    self.mock.ticks(3)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "You left the lobby.")
    lu.assertFalse(self.app.running)
end

--- Leaves, removes the containers the mission info screen shares, as it does
--- once it closes, and runs /lobby again.
function TestLobbyCommand:ReopenAfterSharedContainerGoes()
    local mock = self.mock
    Lobby.Select(mock, "NET_UGC_LOBBY_UI_EVENT_CHOOSE_ALERT_SCREEN")
    Lobby.Select(mock, "NET_UGC_LOBBY_UI_EVENT_EXIT_LOBBY")
    mock.ticks(3)
    mock.run("native-lobby", function()
        mock.globals.DatabindingRemoveDataEntry(mock.get("lobby_data").id)
        mock.globals.DatabindingRemoveDataEntry(mock.get("lobby_details_data").id)
    end)
    lu.assertNil(mock.get("lobby_data.main_title"))
    self:RunLobby()
end

function TestLobbyCommand:test_next_lobby_writes_shared_fields_again()
    self:ReopenAfterSharedContainerGoes()

    lu.assertTrue(self.app.running)
    lu.assertEquals(self:Get("lobby_data.main_title"), "SHOOTOUT")
    lu.assertNotEquals(self:Get("lobby_data.main_footer") or "", "")
    lu.assertTrue(self:Get("lobby_data.game_start_timer_visible"))
    lu.assertNotEquals(self:Get("lobby_data.team_name") or "", "")
    lu.assertNotNil(self:Get("lobby_details_data.job_description"))
end

function TestLobbyCommand:test_next_lobby_fills_positions_again()
    self:ReopenAfterSharedContainerGoes()

    lu.assertEquals(#Lobby.GetStepperValues(self.mock, self.game, ROLES), 4)
end

function TestLobbyCommand:test_position_stepper_turns_to_flank()
    self:TurnRoles(0, 1, 2)

    lu.assertStrContains(self:LastLine(), "position is now Flank.")
end

function TestLobbyCommand:test_position_stepper_wraps_past_back_line_to_any()
    self:TurnRoles(0, 1, 4)

    lu.assertStrContains(self:LastLine(), "position is now Any.")
end

function TestLobbyCommand:test_position_stepper_turns_left_from_any_to_back_line()
    self:TurnRoles(0, -1, 1)

    lu.assertStrContains(self:LastLine(), "position is now Back Line.")
end

function TestLobbyCommand:test_Close_closes_its_lobby()
    Fixture.CallApi(self.mock, "example-lobby", "NativeLobby", function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertFalse(self.app.running)
end

os.exit(lu.LuaUnit.run())
