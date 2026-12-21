-- Integration tests for example-playermenu's /playermenu command, run against
-- the mock with native-playermenu: the pages it fills, the entries it opens on,
-- picking a camp size and location, and the lines it prints

local lu = require("luaunit")
local Fixture = require("support.fixture")

-- The hash a camp location row sends
local LOCATION_HASH <const> = 0x5F8C83CD

TestPlayerMenuCommand = {}

function TestPlayerMenuCommand:setUp()
    self.mock = Fixture.NewMock()
    self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))] = {
        transitions = {},
        busyFrames = 0,
    }
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-playermenu")
    Fixture.StartResource(self.mock, "resources/[examples]/example-playermenu")
    self.mock.ticks(4)
end

function TestPlayerMenuCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /playermenu with arguments, then a few frames for the launch.
---@param ... string Its arguments.
function TestPlayerMenuCommand:RunPlayerMenu(...)
    Fixture.RunCommand(self.mock, "playermenu", { ... }, 12)
end

--- Posts a UI event on the menu's channel and runs two frames.
---@param event table
function TestPlayerMenuCommand:Post(event)
    self.mock.PostUiEvent("PLAYER_MENU", event)
    self.mock.ticks(3)
end

--- Selects a camp location row.
---@param index integer The row, from 0.
function TestPlayerMenuCommand:SelectLocation(index)
    local row = self.mock.get(("camp_location_data.Camp_Location_Root_%d"):format(index))
    self:Post({ event = "ITEM_SELECTED", hash = LOCATION_HASH, datastore = row.id })
end

function TestPlayerMenuCommand:test_opens_menu_on_root_page()
    self:RunPlayerMenu()

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp")))
end

function TestPlayerMenuCommand:test_camp_opens_menu_on_camp_size_page()
    self:RunPlayerMenu("camp")

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_camp_selection")))
end

function TestPlayerMenuCommand:test_writes_header()
    self:RunPlayerMenu()

    lu.assertEquals(self.mock.get("player_menu_data.header_text"), "Player Menu")
end

function TestPlayerMenuCommand:test_shows_configured_playlists_only()
    self:RunPlayerMenu()

    lu.assertTrue(self.mock.get("job_list_data.JobMenuPlaylistRaceSeriesVisible"))
    lu.assertFalse(self.mock.get("job_list_data.JobMenuPlaylistHardcoreSeriesVisible"))
end

function TestPlayerMenuCommand:test_grays_disabled_playlist()
    self:RunPlayerMenu()

    lu.assertFalse(self.mock.get("job_list_data.JobMenuPlaylistStorySeriesEnabled"))
end

function TestPlayerMenuCommand:test_large_camp_sets_its_fee()
    self:RunPlayerMenu("camp")
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_CAMP_SET_SIZE_LARGEST_SCRIPT_EVENT" })

    lu.assertEquals(self.mock.get("camp_size_data.camp_size_daily_price"), 100)
end

function TestPlayerMenuCommand:test_focused_large_camp_shows_its_fee()
    self:RunPlayerMenu("camp")
    self:Post({ event = "ITEM_FOCUSED", hash = "PLAYER_MENU_CAMP_SET_SIZE_LARGEST_SCRIPT_EVENT" })

    lu.assertEquals(self.mock.get("camp_size_data.camp_size_daily_price"), 100)
end

function TestPlayerMenuCommand:test_picked_location_is_ticked()
    self:RunPlayerMenu("camp")
    self:SelectLocation(1)

    lu.assertTrue(self.mock.get("camp_location_data.Camp_Location_Root_1.dynamic_list_item_end_img_visible"))
end

function TestPlayerMenuCommand:test_picked_location_sets_camp_stats()
    self:RunPlayerMenu("camp")
    self:SelectLocation(2)

    lu.assertEquals(self.mock.get("player_menu_data.camp_district_text"), "Roanoke Ridge")
    lu.assertTrue(self.mock.get("camp_data.local_player_has_camp"))
end

function TestPlayerMenuCommand:test_prints_selected_playlist()
    self:RunPlayerMenu()
    local from = #self.mock.log
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_MATCHMAKE_RACE_EVENT" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Selected jobs race.")
end

function TestPlayerMenuCommand:test_prints_turned_stepper()
    self:RunPlayerMenu()
    local path = "options_data.voice_options_root"
    self.mock.set(path .. ".dynamic_list_item_option_stepper_current_index", 1)
    local from = #self.mock.log
    self:Post({ event = self.mock.u32(-1151569080), datastore = self.mock.get(path).id })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Turned options voice to Posse Only.")
end

function TestPlayerMenuCommand:test_join_opens_menu_on_quick_join()
    self:RunPlayerMenu("join")

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_matchmaking")))
end

function TestPlayerMenuCommand:test_menu_opens_without_matchmaking()
    self:RunPlayerMenu()

    lu.assertEquals(self.mock.get("job_list_data.jobs_text"), "MATCHMAKING_LINK")
    lu.assertFalse(self.mock.get("match_data.cancel_matchmaking_visible"))
    lu.assertNil(self.mock.get("match_data.Match_Entry_0"))
end

function TestPlayerMenuCommand:test_picked_playlist_starts_matchmaking()
    self:RunPlayerMenu()
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_MATCHMAKE_RACE_EVENT" })

    lu.assertEquals(self.mock.get("job_list_data.jobs_text"), "MATCHMAKING_ACTIVE_LINK")
    lu.assertTrue(self.mock.get("match_data.cancel_matchmaking_visible"))
    lu.assertEquals(self.mock.get("match_data.Match_Entry_0.label"), "Race Series")
    lu.assertEquals(self.mock.get("match_data.Match_Entry_1.label"), "Matched Players: 3")
end

function TestPlayerMenuCommand:test_exit_matchmaking_stops_it()
    self:RunPlayerMenu()
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_MATCHMAKE_ADVERSARY_MEDIUM_EVENT" })
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_CANCEL_MATCHMAKING_SCRIPT_EVENT" })

    lu.assertEquals(self.mock.get("job_list_data.jobs_text"), "MATCHMAKING_LINK")
    lu.assertFalse(self.mock.get("match_data.cancel_matchmaking_visible"))
    lu.assertEquals(#self.mock.get("match_data.match_data_entries").items, 0)
end

function TestPlayerMenuCommand:test_joined_posse_builds_options_again()
    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions
    self:RunPlayerMenu()
    self:Post({
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT",
    })
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_VIEW_POSSE_JOIN_EVENT" })

    lu.assertEquals(transitions[#transitions], self.mock.u32(self.mock.joaat("to_refresh")))
end

function TestPlayerMenuCommand:test_emotes_opens_menu_on_emote_types()
    self:RunPlayerMenu("emotes")

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_emote_types")))
end

function TestPlayerMenuCommand:test_picked_walk_style_is_ticked()
    self:RunPlayerMenu()
    local row = self.mock.get("player_walk_types_data.walk_type_2")
    self:Post({ event = "ITEM_SELECTED", hash = 0x8ECB5A33, datastore = row.id })

    lu.assertTrue(self.mock.get("player_walk_types_data.walk_type_2.dynamic_list_item_end_img_visible"))
    lu.assertFalse(self.mock.get("player_walk_types_data.walk_type_0.dynamic_list_item_end_img_visible"))
end

function TestPlayerMenuCommand:test_picked_trick_is_ticked()
    self:RunPlayerMenu()
    local row = self.mock.get("gun_spinning_types_data.gun_spin_type_3")
    self:Post({ event = "ITEM_SELECTED", hash = 0x0B2D6197, datastore = row.id })

    lu.assertTrue(self.mock.get("gun_spinning_types_data.gun_spin_type_3.dynamic_list_item_end_img_visible"))
end

function TestPlayerMenuCommand:test_picked_emote_is_equipped()
    self:RunPlayerMenu("emotes")
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_EMOTE_TYPES_GREET_EVENT" })
    local row = self.mock.get("emote_types_data.emote_specific_1")
    self:Post({ event = "ITEM_SELECTED", hash = 0xB1F126F9, datastore = row.id })

    lu.assertTrue(self.mock.get("emote_types_data.emote_specific_1.dynamic_list_item_end_img_visible"))
end

function TestPlayerMenuCommand:test_filter_prompt_shows_equipped_emotes_only()
    self:RunPlayerMenu("emotes")
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_EMOTE_TYPES_GREET_EVENT" })
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0xB1F126F9,
        datastore = self.mock.get("emote_types_data.emote_specific_0").id,
    })
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0xE103B3B1,
        datastore = self.mock.get("emote_types_data.emote_specific_0").id,
    })

    lu.assertEquals(#self.mock.get("emote_types_data.emote_specific_type_collection").items, 1)
end

function TestPlayerMenuCommand:test_favor_prompt_marks_the_emote()
    self:RunPlayerMenu("emotes")
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_EMOTE_TYPES_ACTION_EVENT" })
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0x45E9EB2C,
        datastore = self.mock.get("emote_types_data.emote_specific_1").id,
    })

    lu.assertTrue(self.mock.get("emote_types_data.emote_specific_1.dynamic_list_item_corner_end_img_visible"))
end

function TestPlayerMenuCommand:test_lists_you_first_then_sample_players()
    self:RunPlayerMenu()

    lu.assertEquals(#self.mock.get("player_data.player_collection").items, 3)
    lu.assertEquals(self.mock.get("player_data.Player_List_Entry_1.dynamic_list_item_raw_text_entry"), "Sadie Adler")
end

function TestPlayerMenuCommand:test_prints_option_picked_for_player()
    self:RunPlayerMenu()
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0x0F0D84B7,
        datastore = self.mock.get("player_data.Player_List_Entry_2").id,
    })
    local from = #self.mock.log
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_PLAYER_OPTIONS_MESSAGE_SELECT_EVENT" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Selected playerOptions message for charles.")
end

--- Selects a posse row.
---@param index integer The row, from 0.
function TestPlayerMenuCommand:SelectPosse(index)
    local row = self.mock.get(("posse_select_data.Posse_Entry_Root_%d"):format(index))
    self:Post({ event = "ITEM_SELECTED", hash = 0x11C818C4, datastore = row.id })
end

function TestPlayerMenuCommand:test_lists_the_posses_nearby()
    self:RunPlayerMenu()

    lu.assertEquals(#self.mock.get("posse_select_data.posse_collection").items, 2)
    lu.assertEquals(self.mock.get("posse_select_data.Posse_Entry_Root_0.dynamic_list_item_secondary_raw_text_entry"), "2/7")
end

function TestPlayerMenuCommand:test_picked_posse_shows_its_options()
    self:RunPlayerMenu()
    self:SelectPosse(1)

    lu.assertEquals(self.mock.get("posse_options_data.subheader_raw_label"), "The Drifters")
    lu.assertTrue(self.mock.get("posse_options_data.posse_join.dynamic_list_item_visible"))
end

function TestPlayerMenuCommand:test_join_ticks_the_posse()
    self:RunPlayerMenu()
    self:SelectPosse(0)
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_VIEW_POSSE_JOIN_EVENT" })

    lu.assertTrue(self.mock.get("posse_select_data.Posse_Entry_Root_0.dynamic_list_item_end_img_visible"))
    lu.assertEquals(self.mock.get("posse_general_data.posse_member_count_text"), "3/7")
end

function TestPlayerMenuCommand:test_form_a_posse_adds_yours()
    self:RunPlayerMenu()
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_POSSE_SELECTION_EVENT_CREATE_POSSE" })

    lu.assertEquals(#self.mock.get("posse_select_data.posse_collection").items, 3)
    lu.assertEquals(self.mock.get("posse_options_data.subheader_raw_label"), "Your Posse")
end

function TestPlayerMenuCommand:test_your_posse_lets_you_promote_a_member()
    self:RunPlayerMenu()
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_POSSE_SELECTION_EVENT_CREATE_POSSE" })

    lu.assertEquals({
        self.mock.get("posse_player_data.Posse_Position_Root_0.dynamic_list_item_secondary_raw_text_entry"),
        self.mock.get("posse_member_positions_data.promote_enabled"),
        self.mock.get("posse_versus_data.Posse_Versus_Root_0.dynamic_list_item_link"),
    }, { "Leader", true, self.mock.joaat("to_versus_infighting") })
end

function TestPlayerMenuCommand:test_promoted_member_shows_deputy()
    self:RunPlayerMenu()
    self:SelectPosse(0)
    local row = self.mock.get("posse_player_data.Posse_Position_Root_1")
    self:Post({
        event = "ITEM_FOCUSED",
        hash = "PLAYER_MENU_POSSE_MEMBER_POSITION_SELECT_EVENT",
        datastore = row.id,
    })
    self:Post({
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_PLAYER_OPTIONS_PROMOTE_PLAYER_DEPUTY_EVENT",
    })

    lu.assertEquals(self.mock.get("posse_player_data.Posse_Position_Root_1.dynamic_list_item_secondary_raw_text_entry"), "Deputy")
end

function TestPlayerMenuCommand:test_root_sub_header_shows_your_rank()
    self:RunPlayerMenu()

    lu.assertEquals(self.mock.get("player_menu_data.player_sub_header.dynamic_list_item_secondary_raw_text_entry"), "24")
end

function TestPlayerMenuCommand:test_leading_a_posse_shows_the_leader_icon()
    self:RunPlayerMenu()
    local icon = "player_menu_data.player_sub_header.dynamic_list_item_status_icon_texture"
    local before = self.mock.get(icon)
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_POSSE_SELECTION_EVENT_CREATE_POSSE" })
    self.mock.GetApp("player_menu").activity = self.mock.u32(self.mock.joaat("pm_mp"))
    self.mock.ticks(2)

    lu.assertEquals(before, self.mock.joaat("OVERHEAD_NORMAL"))
    lu.assertEquals(self.mock.get(icon), self.mock.joaat("OVERHEAD_LEADER"))
end

function TestPlayerMenuCommand:test_positions_away_from_posse_settings_says_why()
    self:RunPlayerMenu()
    local from = #self.mock.log
    self:RunPlayerMenu("positions")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "The menu didn't move: from.")
end

function TestPlayerMenuCommand:test_specialty_on_vehicle_stables_takes_its_link()
    self:RunPlayerMenu()
    self.mock.GetApp("player_menu").activity = self.mock.u32(self.mock.joaat("pm_stable_vehicles"))
    self.mock.ticks(2)
    self:RunPlayerMenu("specialty")
    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions

    lu.assertEquals(transitions[#transitions], self.mock.u32(self.mock.joaat("to_specialty")))
end

--- Selects Quit to Free Roam's prompt and gets the link the menu asked for.
---@return integer? link
function TestPlayerMenuCommand:QuitLink()
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN" })
    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions
    return transitions[#transitions]
end

function TestPlayerMenuCommand:test_shows_quit_to_free_roam()
    self:RunPlayerMenu()

    lu.assertTrue(self.mock.get("player_menu_data.player_menu_quit_to_free_roam"))
end

function TestPlayerMenuCommand:test_quit_asks_solo_alert_outside_a_posse()
    self:RunPlayerMenu()

    lu.assertEquals(self:QuitLink(), self.mock.u32(self.mock.joaat("to_verify_exit_solo")))
end

function TestPlayerMenuCommand:test_quit_asks_posse_alert_after_joining()
    self:RunPlayerMenu()
    self:SelectPosse(0)
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_VIEW_POSSE_JOIN_EVENT" })

    lu.assertEquals(self:QuitLink(), self.mock.u32(self.mock.joaat("to_verify_exit_posse_member")))
end

function TestPlayerMenuCommand:test_quit_asks_solo_alert_leading_a_posse_alone()
    self:RunPlayerMenu()
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_POSSE_SELECTION_EVENT_CREATE_POSSE" })

    lu.assertEquals(self:QuitLink(), self.mock.u32(self.mock.joaat("to_verify_exit_solo")))
end

function TestPlayerMenuCommand:test_view_posse_shows_the_players_posse()
    self:RunPlayerMenu()
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0x0F0D84B7,
        datastore = self.mock.get("player_data.Player_List_Entry_2").id,
    })
    self:Post({
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_PLAYER_OPTIONS_POSSE_OPTIONS_SELECT_EVENT",
    })

    lu.assertEquals(self.mock.get("posse_options_data.subheader_raw_label"), "The Riders")
end

function TestPlayerMenuCommand:test_picked_horse_becomes_active()
    self:RunPlayerMenu()
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0xB98E36D6,
        datastore = self.mock.get("stable_data.horse_1").id,
    })

    lu.assertTrue(self.mock.get("stable_data.horse_1.dynamic_list_item_end_img_visible"))
    lu.assertEquals(self.mock.get("stable_data.horse_name.value"), "Dusty")
end

function TestPlayerMenuCommand:test_prints_usage_for_unknown_argument()
    local from = #self.mock.log
    self:RunPlayerMenu("sizzle")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "/playermenu [camp, join, emotes, moonshine, playlists, telegrams, sightings, bounties, freeroam, mail, invites, log, poker, pokerlanding, pokerjoin, positions, specialty or close]")
end

function TestPlayerMenuCommand:test_close_closes_open_menu()
    self:RunPlayerMenu()
    self:RunPlayerMenu("close")

    local isOpen = Fixture.CallApi(self.mock, "example-playermenu", "NativePlayerMenu", function(api)
        return api.IsOpen()
    end)

    lu.assertFalse(isOpen)
end

function TestPlayerMenuCommand:test_close_prints_closed_reason()
    self:RunPlayerMenu()
    local from = #self.mock.log
    self:RunPlayerMenu("close")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "The menu closed: script.")
end

function TestPlayerMenuCommand:test_mission_arguments_open_their_entries()
    local entries = {}
    for _, argument in ipairs({ "moonshine", "playlists", "telegrams", "sightings", "bounties" }) do
        self:RunPlayerMenu(argument)
        entries[#entries + 1] = self.mock.GetApp("player_menu").entry
        Fixture.CallApi(self.mock, "example-playermenu", "NativePlayerMenu", function(api)
            api.Close()
        end)
        self.mock.ticks(30)
    end

    lu.assertEquals(entries, {
        self.mock.u32(self.mock.joaat("mp_moonshine_selection")),
        self.mock.u32(self.mock.joaat("mp_telegram")),
        self.mock.u32(self.mock.joaat("cloud_drop_mission_info")),
        self.mock.u32(self.mock.joaat("mp_animal_sighting_missions")),
        self.mock.u32(self.mock.joaat("mp_legendary_bounty_replay_menu")),
    })
end

function TestPlayerMenuCommand:test_every_entry_shows_footer()
    local empty = {}
    for _, argument in ipairs({
        "main",
        "camp",
        "join",
        "emotes",
        "moonshine",
        "playlists",
        "telegrams",
        "sightings",
        "bounties",
        "freeroam",
        "mail",
        "invites",
        "log",
        "poker",
        "pokerlanding",
        "pokerjoin",
    }) do
        if argument == "main" then
            self:RunPlayerMenu()
        else
            self:RunPlayerMenu(argument)
        end
        if (self.mock.get("player_menu_data.footer_tooltip_text") or "") == "" then
            empty[#empty + 1] = argument
        end
        Fixture.CallApi(self.mock, "example-playermenu", "NativePlayerMenu", function(api)
            api.Close()
        end)
        self.mock.ticks(30)
    end

    lu.assertEquals(empty, {})
end

function TestPlayerMenuCommand:test_bought_shack_is_ticked()
    self:RunPlayerMenu("moonshine")
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0x0FFA9CF8,
        datastore = self.mock.get("moonshine_property_data.Moonshine_Location_Root_1").id,
    })

    lu.assertTrue(self.mock.get("moonshine_property_data.Moonshine_Location_Root_1.dynamic_list_item_end_img_visible"))
end

function TestPlayerMenuCommand:test_played_telegram_mission_is_ticked()
    self:RunPlayerMenu("telegrams")
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0x7FFAA6C0,
        datastore = self.mock.get("cloud_drop_mission_data.Cloud_Drop_Mission_0").id,
    })

    lu.assertTrue(self.mock.get("cloud_drop_mission_data.Cloud_Drop_Mission_0.dynamic_list_item_overlay_tick_visible"))
end

function TestPlayerMenuCommand:test_picked_playlist_sets_its_missions()
    self:RunPlayerMenu("playlists")
    local before = #self.mock.get("cloud_drop_mission_data.cloud_drop_mission_collection").items
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0xE2DFBD4C,
        datastore = self.mock.get("cloud_drop_mission_data.listItemDataContainer.listitem1").id,
    })

    lu.assertEquals({
        before,
        #self.mock.get("cloud_drop_mission_data.cloud_drop_mission_collection").items,
        self.mock.get("cloud_drop_mission_data.cloud_drop_mission_main_sub_header_rawtext"),
    }, { 2, 1, "Story Telegrams" })
end

function TestPlayerMenuCommand:test_log_opens_on_invites_tab()
    self:RunPlayerMenu("log")

    lu.assertEquals({
        self.mock.GetApp("player_menu").entry,
        self.mock.get("player_menu_data.player_menu_root_filter_index"),
        #self.mock.get("invite_data.invite_collection").items > 0,
    }, { self.mock.u32(self.mock.joaat("sp")), 3, true })
end

function TestPlayerMenuCommand:test_root_page_enables_telegrams()
    self:RunPlayerMenu()

    lu.assertTrue(self.mock.get("player_menu_data.player_menu_telegrams_enabled"))
end

function TestPlayerMenuCommand:test_focused_sighting_shows_its_district()
    self:RunPlayerMenu("sightings")
    self:Post({
        event = "ITEM_FOCUSED",
        hash = 0xB2F1A6F1,
        datastore = self.mock.get("AnimalSightingMissions.listItemDataContainer.listItemData1").id,
    })

    lu.assertEquals(self.mock.get("AnimalSightingMissions.locationTexture"), self.mock.joaat("BIG_VALLEY"))
end

function TestPlayerMenuCommand:test_freeroam_and_poker_arguments_open_their_entries()
    local entries = {}
    for _, argument in ipairs({ "freeroam", "poker", "pokerlanding", "pokerjoin" }) do
        self:RunPlayerMenu(argument)
        entries[#entries + 1] = self.mock.GetApp("player_menu").entry
        Fixture.CallApi(self.mock, "example-playermenu", "NativePlayerMenu", function(api)
            api.Close()
        end)
        self.mock.ticks(30)
    end

    lu.assertEquals(entries, {
        self.mock.u32(self.mock.joaat("mp_gfh_missions_menu")),
        self.mock.u32(self.mock.joaat("mp_minigame")),
        self.mock.u32(self.mock.joaat("mp_minigame_landing")),
        self.mock.u32(self.mock.joaat("mp_minigame_jip_landing")),
    })
end

function TestPlayerMenuCommand:test_launched_free_roam_mission_is_ticked()
    self:RunPlayerMenu("freeroam")
    self.mock.PostUiEvent("GFH_MENU", {
        event = "ITEM_SELECTED",
        hash = 0xAF7DE645,
        datastore = self.mock.get("gfh_missions_data.Gfh_Mission_0").id,
    })
    self.mock.ticks(3)

    lu.assertTrue(self.mock.get("gfh_missions_data.Gfh_Mission_0.dynamic_list_item_overlay_tick_visible"))
end

function TestPlayerMenuCommand:test_mail_argument_opens_post_office_with_three_letters()
    self:RunPlayerMenu("mail")

    lu.assertEquals({
        self.mock.GetApp("player_menu").entry,
        #self.mock.get("post_office_data.post_office_collection").items,
        self.mock.get("post_office_data.Post_Office_0.dynamic_list_item_raw_text_entry"),
    }, { self.mock.u32(self.mock.joaat("mp_post_office")), 3, "A Word from Sadie" })
end

function TestPlayerMenuCommand:test_mail_argument_titles_the_menu_deliveries()
    self.mock.globals.AddTextEntry("POST_OFFICE_HEADER", "DELIVERIES")
    self:RunPlayerMenu("mail")

    -- The label goes as a var string, as the game's script writes it
    lu.assertEquals(self.mock.varText[self.mock.get("player_menu_data.header_text")], "POST_OFFICE_HEADER")
end

function TestPlayerMenuCommand:test_root_page_shows_the_example_header()
    self:RunPlayerMenu()

    lu.assertEquals(self.mock.get("player_menu_data.header_text"), "Player Menu")
end

function TestPlayerMenuCommand:test_invites_from_the_root_show_the_invites_header()
    self.mock.globals.AddTextEntry("INVITES_HEADER", "INVITES")
    self:RunPlayerMenu()
    local app = self.mock.GetApp("player_menu")
    app.activity = self.mock.u32(self.mock.joaat("pm_mp_invites"))
    self.mock.ticks(2)
    local invites = self.mock.varText[self.mock.get("player_menu_data.header_text")]
    app.activity = self.mock.u32(self.mock.joaat("pm_mp"))
    self.mock.ticks(2)

    lu.assertEquals({
        invites,
        self.mock.get("player_menu_data.header_text"),
    }, {
        "INVITES_HEADER",
        "Player Menu",
    })
end

function TestPlayerMenuCommand:test_completed_hold_removes_its_letter()
    self:RunPlayerMenu("mail")
    self:Post({
        event = "ITEM_SELECTED",
        hash = "POST_OFFICE_LETTER_SELECT",
        datastore = self.mock.get("post_office_data.Post_Office_0").id,
    })

    lu.assertEquals({
        #self.mock.get("post_office_data.post_office_collection").items,
        self.mock.get("post_office_data.Post_Office_0.dynamic_list_item_raw_text_entry"),
    }, { 2, "Camp Supplies" })
end

function TestPlayerMenuCommand:test_poker_buy_in_hides_its_prompts()
    self:RunPlayerMenu("pokerlanding")
    self:Post({
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_PUBLIC_BUY_IN_EVENT",
    })

    lu.assertFalse(self.mock.get("minigame_data.minigame_game_landing_public_buy_in_visible"))
end

--- Posts an invite row's event: its View with the details card, else its Select.
---@param event string The UI event.
---@param index integer The row, from 0.
---@param hash string? The hash it sends; the row's View by default.
function TestPlayerMenuCommand:PostInvite(event, index, hash)
    self:Post({
        event = event,
        hash = hash or "PLAYER_MENU_INVITE_ITEM_VIEW_DETAILS",
        datastore = self.mock.get(("invite_data.Invite_Root_%d"):format(index)).id,
    })
end

function TestPlayerMenuCommand:test_invites_argument_opens_invites_with_three_invites()
    self:RunPlayerMenu("invites")

    lu.assertEquals({
        self.mock.GetApp("player_menu").entry,
        #self.mock.get("invite_data.invite_collection").items,
        self.mock.get("invite_data.Invite_Root_0.dynamic_list_item_raw_text_entry"),
        self.mock.get("invite_data.invite_count"),
        self.mock.get("invite_data.filterCount"),
    }, { self.mock.u32(self.mock.joaat("mp_invites")), 3, "Valentine Sprint", "3", 3 })
end

function TestPlayerMenuCommand:test_invites_argument_titles_the_menu_invites()
    self.mock.globals.AddTextEntry("INVITES_HEADER", "INVITES")
    self:RunPlayerMenu("invites")

    lu.assertEquals(self.mock.varText[self.mock.get("player_menu_data.header_text")], "INVITES_HEADER")
end

function TestPlayerMenuCommand:test_root_page_enables_invites_with_badge()
    self:RunPlayerMenu()

    lu.assertEquals({
        self.mock.get("player_menu_data.player_menu_invites_enabled"),
        self.mock.get("player_menu_data.player_menu_invites_icon_visible"),
    }, { true, true })
end

function TestPlayerMenuCommand:test_focused_invite_shows_its_details()
    self:RunPlayerMenu("invites")
    self:PostInvite("ITEM_FOCUSED", 1)

    lu.assertEquals({
        self.mock.get("invite_data.current_invite_details.title"),
        self.mock.get("invite_data.current_invite_details.playerCount"),
        self.mock.get("invite_data.current_invite_details.associatedGamertag"),
    }, { "The Riders", "2/7 Members", "Charles Smith" })
end

function TestPlayerMenuCommand:test_accepted_invite_leaves_the_list()
    self:RunPlayerMenu("invites")
    self:PostInvite("ITEM_SELECTED", 0)
    local from = #self.mock.log
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_INVITE_ITEM_SELECTION_EVENT" })
    -- The list is built again once the focus is back on it
    self:PostInvite("ITEM_FOCUSED", 0)

    lu.assertEquals({
        #self.mock.get("invite_data.invite_collection").items,
        self.mock.get("invite_data.Invite_Root_0.dynamic_list_item_raw_text_entry"),
        self.mock.get("invite_data.invite_count"),
    }, { 2, "The Riders", "2" })
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Accepted Valentine Sprint.")
end

function TestPlayerMenuCommand:test_deleted_invite_leaves_the_list()
    self:RunPlayerMenu("invites")
    self:PostInvite("ITEM_FOCUSED", 2, "PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT")
    self:Post({
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_INVITE_ITEM_DELETION_EVENT",
        intParam = 3,
    })

    lu.assertEquals(#self.mock.get("invite_data.invite_collection").items, 2)
end

function TestPlayerMenuCommand:test_selected_invite_without_details_is_accepted()
    self:RunPlayerMenu("invites")
    self:PostInvite("ITEM_SELECTED", 2, "PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT")

    lu.assertEquals(#self.mock.get("invite_data.invite_collection").items, 2)
end

function TestPlayerMenuCommand:test_profile_prompt_prints_the_sender()
    self:RunPlayerMenu("invites")
    self:PostInvite("ITEM_FOCUSED", 0)
    local from = #self.mock.log
    self:Post({ event = "ITEM_SELECTED", hash = "PLAYER_MENU_INVITE_ITEM_R3_EVENT" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Sadie Adler's profile would open here.")
    lu.assertEquals(#self.mock.get("invite_data.invite_collection").items, 3)
end

function TestPlayerMenuCommand:test_posse_tab_shows_the_posse_invite()
    self:RunPlayerMenu("invites")
    self:Post({ event = 0x29EB385C, hash = "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT" })
    self:Post({ event = 0x29EB385C, hash = "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT" })

    lu.assertEquals({
        #self.mock.get("invite_data.invite_collection").items,
        self.mock.get("invite_data.Invite_Root_0.dynamic_list_item_raw_text_entry"),
    }, { 1, "The Riders" })
end

os.exit(lu.LuaUnit.run())
