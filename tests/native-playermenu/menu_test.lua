-- Integration tests for native-playermenu, run against the mock with two consumer
-- resources: the page setters, refusals, the fields each page's keys write, the
-- steppers and the camp location list, the menu's events, closing and owners
-- stopping

local lu = require("luaunit")
local Dividers = require("support.dividers")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-playermenu"
local API <const> = "resources/native-playermenu/client/api.lua"

-- The UI event a turned stepper sends
local STEPPER_CHANGED <const> = -1151569080

-- Keys for every page, as most tests open with
local SAMPLE <const> = {
    main = {
        header = "Player Menu",
        footer = "Open a page",
        footerColor = "COLOR_RED",
        playersEnabled = true,
        invitesEnabled = true,
        invitesBadge = true,
        invitePlayersEnabled = true,
        telegramsEnabled = true,
        pinnedEnabled = true,
        logEnabled = true,
        dailyChallengesEnabled = true,
        dailyChallengesFocused = true,
        posseEnabled = true,
        jobsText = "Quick Play",
        quitVisible = true,
        cancelMatchmakingVisible = true,
        moonshineEnabled = true,
        moonshineInviteEnabled = true,
        moonshineLocationEnabled = true,
    },
    camp = {
        hasCamp = true,
        flag = { values = { "Raised", "Lowered" }, index = 2 },
        district = "Big Valley",
        size = "Small Camp",
        dailyFee = 2.5,
        description = "By the river",
        image = { "menu_camp_textures", "camp_big_valley" },
    },
    campSize = {
        description = "A tent and a fire",
        dailyFee = 1.25,
    },
    campLocation = {
        title = "Big Valley",
        titleArrows = true,
        locations = {
            { id = "valley", label = "Big Valley", checked = true },
            { id = "heartlands", label = "The Heartlands", enabled = false },
        },
        image = { "menu_camp_textures", "district_big_valley" },
        price = 5,
        priceEnabled = true,
    },
    stables = { vehiclesVisible = false },
    options = {
        voice = { values = { "Everyone", "Posse" }, index = 1 },
        session = { values = { "Public", "Friends" }, index = 2 },
        passive = { values = { "Defensive", "Offensive" } },
        emotesEnabled = true,
        walkStylesEnabled = true,
        gunSpinningEnabled = true,
        hostility = "Low",
        hostilityColor = "COLOR_GREEN",
        changeAppearanceEnabled = true,
        changeAppearanceNew = true,
        changeAppearanceSale = true,
        image = { "mp_online_options", "voice" },
        imageColor = "COLOR_GREY",
        text = "Who hears you",
        price = { cash = 3 },
    },
    jobs = {
        showdownEnabled = true,
        showdownVisible = true,
        raceVisible = true,
        image = { "pausemenu_textures", "showdown" },
        socialClubVisible = true,
        socialClubEnabled = true,
    },
    matchmaking = { lines = { "Looking for players", "Players: 3/8" } },
    emotes = {
        greets = {
            {
                id = "tip",
                label = "Tip Hat",
                equipped = true,
                favorite = true,
                image = { "multiwheel_emotes", "emote_greet_tip_hat" },
                description = "A polite greeting",
            },
            { id = "wave", label = "Wave" },
        },
        taunts = { { id = "boast", label = "Boast" } },
    },
    walkStyles = {
        styles = {
            { id = "casual", label = "Casual", checked = true },
            { id = "drunk", label = "Drunk", enabled = false },
        },
    },
    gunSpinning = {
        tricks = {
            { id = "reverse", label = "Reverse Spin" },
            { id = "flip", label = "Flip", checked = true },
        },
        previewEnabled = true,
    },
}

--- Starts native-lib, native-playermenu and the consumers "first" and "second".
--- Mock.events holds the events each consumer got.
---@return table Mock
local function startMenu()
    local Mock = Fixture.NewMock()
    Mock.globals.AddTextEntry("HOSTILITY_LINK", "Hostility")
    Mock.globals.AddTextEntry("NET_CAMP_FLAG_STATUS", "Camp Flag")
    Mock.globals.AddTextEntry("POST_OFFICE_HEADER", "DELIVERIES")
    Mock.machines[Mock.u32(Mock.joaat("player_menu"))] = { transitions = {}, busyFrames = 0 }
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)

    Mock.events = { first = {}, second = {} }
    for resource, list in pairs(Mock.events) do
        for _, name in ipairs({ "opened", "closed", "focus", "select", "change" }) do
            Fixture.CallApi(Mock, resource, "NativePlayerMenu", function(api)
                api.AddEventHandler(name, function(data)
                    list[#list + 1] = { name = name, data = data }
                end)
            end)
        end
    end

    return Mock
end

--- Calls body as a consumer, with NativePlayerMenu.
---@param Mock table
---@param resource string "first" or "second".
---@param body function Gets NativePlayerMenu.
---@return any ...
local function call(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativePlayerMenu", body)
end

--- Sets the sample keys as a consumer.
---@param Mock table
---@param resource string
local function setSample(Mock, resource)
    call(Mock, resource, function(api)
        for page, keys in pairs(SAMPLE) do
            api.GetPage(page):Update(keys)
        end
    end)
end

--- Opens the menu as a consumer and waits for Open to return.
---@param Mock table
---@param resource string
---@param options table? Without interrupts when nil.
---@return boolean ok
---@return string? reason
local function open(Mock, resource, options)
    local results = nil
    options = options or {}
    if options.interrupts == nil then
        options.interrupts = false
    end

    Mock.spawn(resource, function()
        results = { Mock.resources[resource].env.NativePlayerMenu.Open(options) }
    end)
    for _ = 1, 300 do
        if results then
            break
        end
        Mock.tick()
    end

    Mock.ticks(2)
    return results[1], results[2]
end

--- Gets the last event of a name a consumer got.
---@param Mock table
---@param resource string
---@param name string
---@return table? data
local function getLast(Mock, resource, name)
    local list = Mock.events[resource]
    for index = #list, 1, -1 do
        if list[index].name == name then return list[index].data end
    end
end

--- Posts a UI event on the menu's channel and runs two frames.
---@param Mock table
---@param event table
local function post(Mock, event)
    Mock.PostUiEvent("PLAYER_MENU", event)
    Mock.ticks(2)
end

--- Reads the text of a label hash field.
---@param Mock table
---@param path string
---@return string
local function readLabel(Mock, path)
    return Mock.globals.GetStringFromHashKey(Mock.get(path))
end

--- Gets the texts a stepper's array holds.
---@param Mock table
---@param path string The stepper's container.
---@return string[] texts
local function readStepper(Mock, path)
    local array = Mock.get(path .. ".dynamic_list_item_option_stepper_items")
    local texts = {}
    for index, hash in ipairs(type(array) == "table" and array.values or {}) do
        texts[index] = Mock.globals.GetStringFromHashKey(hash)
    end

    return texts
end

TestPlayerMenuStart = {}

function TestPlayerMenuStart:setUp()
    self.mock = startMenu()
end

function TestPlayerMenuStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestPlayerMenuStart:test_runs_no_thread_when_started()
    local threads = self.mock.liveThreads("native-playermenu")

    lu.assertEquals(threads, 0)
end

function TestPlayerMenuStart:test_writes_no_container_when_started()
    local container = self.mock.get("player_menu_data")

    lu.assertNil(container)
end

function TestPlayerMenuStart:test_IsOpen_returns_false_when_started()
    local isOpen = call(self.mock, "first", function(api)
        return api.IsOpen()
    end)

    lu.assertFalse(isOpen)
end

TestPlayerMenuKeys = {}

function TestPlayerMenuKeys:setUp()
    self.mock = startMenu()
end

function TestPlayerMenuKeys:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Sets one key of a page as "first".
---@param page string
---@param key string
---@param value any
---@return boolean ok
function TestPlayerMenuKeys:Set(page, key, value)
    return call(self.mock, "first", function(api)
        return api.GetPage(page):Set(key, value)
    end)
end

function TestPlayerMenuKeys:test_every_setter_form_returns_true()
    local ok = call(self.mock, "first", function(api)
        local page = api.GetPage("main")
        return page:Set("header", "Menu") and page:SetFooter("Footer") and page:Set({ jobsEnabled = false }) and page:Update({ footer = api.unset })
    end)

    lu.assertTrue(ok)
end

function TestPlayerMenuKeys:test_GetHeader_returns_key_another_resource_set()
    self:Set("main", "header", "Menu")

    local header = call(self.mock, "second", function(api)
        return api.GetPage("main"):GetHeader()
    end)

    lu.assertEquals(header, "Menu")
end

function TestPlayerMenuKeys:test_Get_returns_default_when_unset()
    local enabled = call(self.mock, "first", function(api)
        return api.GetPage("stables"):Get("horsesEnabled")
    end)

    lu.assertTrue(enabled)
end

function TestPlayerMenuKeys:test_GetPage_returns_nil_for_unknown_page()
    local page = call(self.mock, "first", function(api)
        return api.GetPage("sizzle")
    end)

    lu.assertNil(page)
end

function TestPlayerMenuKeys:test_Set_refuses_text_for_bool_key()
    local ok = self:Set("camp", "hasCamp", "yes")

    lu.assertFalse(ok)
end

function TestPlayerMenuKeys:test_Set_refuses_unknown_key()
    local ok = self:Set("main", "sizzle", true)

    lu.assertFalse(ok)
end

function TestPlayerMenuKeys:test_Set_refuses_negative_money()
    local ok = self:Set("camp", "dailyFee", -1)

    lu.assertFalse(ok)
end

function TestPlayerMenuKeys:test_Set_refuses_stepper_without_values()
    local ok = self:Set("options", "voice", { index = 1 })

    lu.assertFalse(ok)
end

function TestPlayerMenuKeys:test_Set_refuses_stepper_with_fractional_index()
    local ok = self:Set("options", "voice", { values = { "A" }, index = 1.5 })

    lu.assertFalse(ok)
end

function TestPlayerMenuKeys:test_Set_refuses_location_without_label()
    local ok = self:Set("campLocation", "locations", { { id = "valley" } })

    lu.assertFalse(ok)
end

function TestPlayerMenuKeys:test_Set_refuses_picture_without_texture()
    local ok = self:Set("camp", "image", "menu_camp_textures")

    lu.assertFalse(ok)
end

function TestPlayerMenuKeys:test_Set_refuses_price_with_text_cash()
    local ok = self:Set("options", "price", { cash = "3" })

    lu.assertFalse(ok)
end

function TestPlayerMenuKeys:test_Set_refuses_color_that_is_a_bool()
    local ok = self:Set("main", "footerColor", true)

    lu.assertFalse(ok)
end

TestPlayerMenuOpen = {}

function TestPlayerMenuOpen:setUp()
    self.mock = startMenu()
    setSample(self.mock, "first")
    self.ok, self.reason = open(self.mock, "first")
end

function TestPlayerMenuOpen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field.
---@param path string
---@return any
function TestPlayerMenuOpen:Read(path)
    return self.mock.get(path)
end

function TestPlayerMenuOpen:test_Open_returns_true()
    lu.assertTrue(self.ok)
end

function TestPlayerMenuOpen:test_Open_launches_player_menu_on_mp_entry()
    local app = self.mock.GetApp("player_menu")

    lu.assertEquals(app.entry, self.mock.u32(self.mock.joaat("mp")))
end

function TestPlayerMenuOpen:test_Open_sends_opened_to_owner()
    local event = getLast(self.mock, "first", "opened")

    lu.assertEquals(event.page, "main")
end

function TestPlayerMenuOpen:test_Open_returns_open_when_already_open()
    local ok, reason = open(self.mock, "second")

    lu.assertFalse(ok)
    lu.assertEquals(reason, "open")
end

function TestPlayerMenuOpen:test_writes_header_as_raw_text()
    lu.assertEquals(self:Read("player_menu_data.header_text"), "Player Menu")
end

function TestPlayerMenuOpen:test_writes_footer_and_its_color()
    lu.assertEquals(self:Read("player_menu_data.footer_tooltip_text"), "Open a page")
    lu.assertEquals(self:Read("player_menu_data.footer_tooltip_color"), self.mock.joaat("COLOR_RED"))
end

function TestPlayerMenuOpen:test_writes_every_root_row_flag()
    local fields = {
        "player_menu_players_enabled",
        "player_menu_invites_enabled",
        "player_menu_invites_icon_visible",
        "player_menu_invite_players_enabled",
        "player_menu_telegrams_enabled",
        "player_menu_pinned_enabled",
        "player_menu_log_enabled",
        "player_menu_daily_challenges_enabled",
        "player_menu_daily_challenges_focused",
        "player_menu_posse_enabled",
        "player_menu_camp_and_property_enabled",
        "player_menu_camp_and_property_visible",
        "player_menu_stables_enabled",
        "player_menu_jobs_enabled",
        "options_menu_visible",
        "player_menu_options_enabled",
        "player_menu_quit_to_free_roam",
        "player_menu_camp_enabled",
        "player_menu_moonshine_property_enabled",
        "moonshine_property.invite_enabled",
        "moonshine_property.location_enabled",
    }
    local values = {}
    for _, field in ipairs(fields) do
        values[#values + 1] = self:Read("player_menu_data." .. field)
    end

    lu.assertEquals(
        values,
        (function()
            local expected = {}
            for index = 1, #fields do
                expected[index] = true
            end
            return expected
        end)()
    )
end

function TestPlayerMenuOpen:test_writes_jobs_text_as_label_key_string()
    local key = self:Read("job_list_data.jobs_text")

    lu.assertEquals(self.mock.globals.GetStringFromHashKey(key), "Quick Play")
end

function TestPlayerMenuOpen:test_writes_jobs_prompt_and_matchmaking_cancel()
    lu.assertTrue(self:Read("job_list_data.select_prompt_visible"))
    lu.assertTrue(self:Read("match_data.cancel_matchmaking_visible"))
end

function TestPlayerMenuOpen:test_writes_camp_rows()
    lu.assertTrue(self:Read("camp_data.local_player_has_camp"))
    lu.assertTrue(self:Read("camp_data.set_camp_location_enabled"))
    lu.assertTrue(self:Read("camp_data.camp_stats_enabled"))
end

function TestPlayerMenuOpen:test_writes_flag_stepper_values()
    local values = readStepper(self.mock, "camp_data.camp_flag_status_root")

    lu.assertEquals(values, { "Raised", "Lowered" })
end

function TestPlayerMenuOpen:test_writes_flag_stepper_index_from_zero()
    lu.assertEquals(self:Read("camp_data.camp_flag_status_root.dynamic_list_item_option_stepper_current_index"), 1)
end

function TestPlayerMenuOpen:test_writes_flag_stepper_current_value_hash()
    local hash = self:Read("camp_data.camp_flag_status_root.dynamic_list_item_option_stepper_current_hash")

    lu.assertEquals(self.mock.globals.GetStringFromHashKey(hash), "Lowered")
end

function TestPlayerMenuOpen:test_writes_flag_stepper_game_label()
    lu.assertEquals(self:Read("camp_data.camp_flag_status_root.dynamic_list_item_raw_text_entry"), "Camp Flag")
end

function TestPlayerMenuOpen:test_writes_camp_stats()
    lu.assertEquals(self:Read("player_menu_data.camp_district_text"), "Big Valley")
    lu.assertEquals(self:Read("player_menu_data.camp_size_text"), "Small Camp")
    lu.assertEquals(self:Read("player_menu_data.camp_daily_fee"), 250)
    lu.assertEquals(self:Read("player_menu_data.camp_location_desc"), "By the river")
end

function TestPlayerMenuOpen:test_writes_camp_picture()
    lu.assertEquals(self:Read("player_menu_data.camp_image_texture_dictionary"), self.mock.joaat("menu_camp_textures"))
    lu.assertEquals(self:Read("player_menu_data.camp_image_texture"), self.mock.joaat("camp_big_valley"))
end

function TestPlayerMenuOpen:test_writes_camp_size_page()
    lu.assertTrue(self:Read("camp_size_data.camp_size_smallest_enabled"))
    lu.assertTrue(self:Read("camp_size_data.camp_size_largest_enabled"))
    lu.assertEquals(readLabel(self.mock, "camp_size_data.camp_size_description_text"), "A tent and a fire")
    lu.assertEquals(self:Read("camp_size_data.camp_size_daily_price"), 125)
    lu.assertTrue(self:Read("camp_size_data.camp_size_daily_price_enabled"))
end

function TestPlayerMenuOpen:test_writes_camp_location_header()
    lu.assertEquals(readLabel(self.mock, "posse_general_data.posse_subheader_label"), "Big Valley")
    lu.assertTrue(self:Read("posse_general_data.posse_subheader_nav_visible"))
end

function TestPlayerMenuOpen:test_writes_camp_location_rows()
    local list = self:Read("camp_location_data.camp_location_collection")

    lu.assertEquals(#list.items, 2)
end

function TestPlayerMenuOpen:test_writes_camp_location_row_text_and_tick()
    lu.assertEquals(self:Read("camp_location_data.Camp_Location_Root_0.dynamic_list_item_raw_text_entry"), "Big Valley")
    lu.assertTrue(self:Read("camp_location_data.Camp_Location_Root_0.dynamic_list_item_end_img_visible"))
    lu.assertFalse(self:Read("camp_location_data.Camp_Location_Root_1.dynamic_list_item_end_img_visible"))
end

function TestPlayerMenuOpen:test_writes_disabled_camp_location_row()
    lu.assertFalse(self:Read("camp_location_data.Camp_Location_Root_1.dynamic_list_item_enabled"))
end

function TestPlayerMenuOpen:test_writes_camp_location_picture_and_price()
    lu.assertEquals(self:Read("camp_location_data.camp_district_image_texture"), self.mock.joaat("menu_camp_textures"))
    lu.assertEquals(self:Read("camp_location_data.camp_district_image"), self.mock.joaat("district_big_valley"))
    lu.assertEquals(self:Read("camp_location_data.camp_selection_price"), 500)
    lu.assertTrue(self:Read("camp_location_data.camp_selection_price_enabled"))
end

function TestPlayerMenuOpen:test_writes_stables_rows()
    lu.assertTrue(self:Read("player_menu_stables.horses_enabled"))
    lu.assertTrue(self:Read("player_menu_stables.horses_visible"))
    lu.assertTrue(self:Read("player_menu_stables.vehicles_enabled"))
    lu.assertFalse(self:Read("player_menu_stables.vehicles_visible"))
end

function TestPlayerMenuOpen:test_writes_options_steppers()
    lu.assertEquals(readStepper(self.mock, "options_data.voice_options_root"), {
        "Everyone",
        "Posse",
    })
    lu.assertEquals(readStepper(self.mock, "options_data.session_preference_root"), {
        "Public",
        "Friends",
    })
    lu.assertEquals(readStepper(self.mock, "options_data.passive_options_root"), {
        "Defensive",
        "Offensive",
    })
end

function TestPlayerMenuOpen:test_writes_options_rows()
    lu.assertTrue(self:Read("options_data.kill_yourself_enabled"))
    lu.assertTrue(self:Read("emote_types_data.emote_options_enabled"))
    lu.assertTrue(self:Read("@root.walk_options_enabled"))
    lu.assertTrue(self:Read("@root.gun_spinning_enabled"))
end

function TestPlayerMenuOpen:test_writes_hostility_in_its_color()
    lu.assertEquals(self:Read("options_data.hostility_options_root.dynamic_list_item_raw_text_entry"), "Hostility")
    lu.assertEquals(self:Read("options_data.hostility_options_root.dynamic_list_item_secondary_raw_text_entry"), "Low")
    lu.assertTrue(self:Read("options_data.hostility_options_root.dynamic_list_item_secondary_text_visible"))
    lu.assertEquals(self:Read("options_data.hostility_options_root.dynamic_list_item_secondary_color"), self.mock.joaat("COLOR_GREEN"))
end

function TestPlayerMenuOpen:test_writes_change_appearance_row()
    lu.assertTrue(self:Read("options_data.change_appearance_options_root.dynamic_list_item_enabled"))
    lu.assertTrue(self:Read("options_data.change_appearance_options_root.dynamic_list_item_main_img_visible"))
    lu.assertTrue(self:Read("options_data.change_appearance_options_root.uiItemSale"))
end

function TestPlayerMenuOpen:test_writes_options_details_panel()
    lu.assertEquals(self:Read("options_data.details_photo_dictionary"), self.mock.joaat("mp_online_options"))
    lu.assertEquals(self:Read("options_data.details_photo_image"), self.mock.joaat("voice"))
    lu.assertTrue(self:Read("options_data.details_photo_visibility"))
    lu.assertEquals(self:Read("options_data.details_photo_color"), self.mock.joaat("COLOR_GREY"))
    lu.assertEquals(self:Read("options_data.details_text"), "Who hears you")
    lu.assertTrue(self:Read("options_data.details_text_visibility"))
end

function TestPlayerMenuOpen:test_writes_options_price_footer()
    lu.assertTrue(self:Read("options_data.price_details.visible"))
    lu.assertEquals(self:Read("options_data.price_details.purchasePrice"), 300)
end

function TestPlayerMenuOpen:test_options_with_price_show_one_divider_over_it()
    lu.assertEquals(Dividers.FindStacked(Dividers.PLAYER_OPTIONS, self.mock.get), {})
end

-- The details panel's divider has no binding, so without a price it sits on the
-- footer's (docs/spec/player-menu.md)
function TestPlayerMenuOpen:test_options_without_price_leave_details_divider_on_footer_divider()
    call(self.mock, "first", function(api)
        api.GetPage("options"):Update({ price = api.unset })
    end)

    lu.assertEquals(Dividers.FindStacked(Dividers.PLAYER_OPTIONS, self.mock.get), {
        "details divider + footer divider",
    })
end

function TestPlayerMenuOpen:test_writes_jobs_playlist_flags()
    lu.assertTrue(self:Read("job_list_data.JobMenuPlaylistAdversaryMediumEnabled"))
    lu.assertTrue(self:Read("job_list_data.JobMenuPlaylistAdversaryMediumVisible"))
    lu.assertFalse(self:Read("job_list_data.JobMenuPlaylistRaceSeriesEnabled"))
    lu.assertTrue(self:Read("job_list_data.JobMenuPlaylistRaceSeriesVisible"))
end

function TestPlayerMenuOpen:test_writes_every_jobs_playlist_field()
    local missing = {}
    for _, stem in ipairs({
        "HardcoreSeries",
        "CaptureSeries",
        "ShootoutSeries",
        "PSN1Series",
        "PSN2Series",
        "Featured001",
        "AdversarySmall",
        "AdversaryLarge",
        "EliminationMedium",
        "EliminationLarge",
        "NominatedSeries",
        "DebugPlay1Series",
        "DebugPlay2Series",
        "DebugPlay3Series",
        "StorySeries",
        "SeriesOnCall",
    }) do
        for _, suffix in ipairs({ "Enabled", "Visible" }) do
            if self:Read("job_list_data.JobMenuPlaylist" .. stem .. suffix) == nil then
                missing[#missing + 1] = stem .. suffix
            end
        end
    end

    lu.assertEquals(missing, {})
end

function TestPlayerMenuOpen:test_writes_jobs_details_and_social_club()
    lu.assertEquals(self:Read("job_list_data.details_photo_dictionary"), self.mock.joaat("pausemenu_textures"))
    lu.assertEquals(self:Read("job_list_data.details_photo_image"), self.mock.joaat("showdown"))
    lu.assertTrue(self:Read("job_list_data.social_club_visible"))
    lu.assertTrue(self:Read("job_list_data.social_club_enable"))
end

function TestPlayerMenuOpen:test_Set_while_open_writes_at_once()
    call(self.mock, "first", function(api)
        api.GetPage("main"):SetHeader("Changed")
    end)

    lu.assertEquals(self:Read("player_menu_data.header_text"), "Changed")
end

function TestPlayerMenuOpen:test_header_game_text_is_written_as_a_label_var_string()
    call(self.mock, "first", function(api)
        api.GetPage("main"):SetHeader({ __nativeGameText = "POST_OFFICE_HEADER" })
    end)

    lu.assertEquals(self.mock.varText[self:Read("player_menu_data.header_text")], "POST_OFFICE_HEADER")
end

function TestPlayerMenuOpen:test_header_game_text_without_its_label_waits_for_it()
    call(self.mock, "first", function(api)
        api.GetPage("main"):SetHeader({ __nativeGameText = "LATE_HEADER" })
    end)
    self.mock.ticks(2)
    local before = self:Read("player_menu_data.header_text")
    self.mock.globals.AddTextEntry("LATE_HEADER", "LATE")
    self.mock.ticks(2)

    lu.assertEquals(before, "")
    lu.assertEquals(self.mock.varText[self:Read("player_menu_data.header_text")], "LATE_HEADER")
end

function TestPlayerMenuOpen:test_header_game_text_reading_empty_is_written_again()
    local varString = self.mock.globals.VarString
    self.mock.globals.VarString = function()
        return ""
    end
    call(self.mock, "first", function(api)
        api.GetPage("main"):SetHeader({ __nativeGameText = "POST_OFFICE_HEADER" })
    end)
    self.mock.ticks(2)
    local before = self:Read("player_menu_data.header_text")
    self.mock.globals.VarString = varString
    self.mock.ticks(2)

    lu.assertEquals(before, "")
    lu.assertEquals(self.mock.varText[self:Read("player_menu_data.header_text")], "POST_OFFICE_HEADER")
end

function TestPlayerMenuOpen:test_header_text_after_a_game_text_is_written_as_text()
    call(self.mock, "first", function(api)
        api.GetPage("main"):SetHeader({ __nativeGameText = "POST_OFFICE_HEADER" })
        api.GetPage("main"):SetHeader("Player Menu")
    end)

    lu.assertEquals(self:Read("player_menu_data.header_text"), "Player Menu")
end

--- Shows a screen: sets the app's activity to its name's hash and runs two
--- frames.
---@param screen string The screen's activity name.
function TestPlayerMenuOpen:Show(screen)
    self.mock.GetApp("player_menu").activity = self.mock.u32(self.mock.joaat(screen))
    self.mock.ticks(2)
end

--- Reads the header: the label of a var string, else the text written.
---@return string
function TestPlayerMenuOpen:ReadHeader()
    local header = self:Read("player_menu_data.header_text")
    return self.mock.varText[header] or header
end

-- Each titled screen's header, as player_menu func_1067 gives it for the
-- screen's activity (func_355)
local SCREEN_HEADERS <const> = {
    pm_camp_and_properties = "CAMP_AND_PROPERTIES_HEADER",
    pm_moonshine_property = "CAMP_AND_PROPERTIES_HEADER",
    pm_property_players_invite = "PROPERTY_INVITE_HEADER",
    pm_mp_invites = "INVITES_HEADER",
    pm_log = "LOG_HEADER",
    pm_log_mission_details = "LOG_HEADER",
    pm_daily_challenges = "DAILY_HEADER",
    pm_daily_challenges_today = "DAILY_HEADER",
    pm_players = "PLAYERS_HEADER",
    pm_invite_players = "POSSE_INVITE_HEADER",
    pm_player_options = "PLAYERS_OPTIONS_HEADER",
    pm_player_report = "PLAYER_REPORT_HEADER",
    pm_player_report_offensive = "PLAYER_REPORT_HEADER",
    pm_player_report_cheating = "PLAYER_REPORT_HEADER",
    pm_jobs = "MATCHMAKING_HEADER",
    pm_post_office = "POST_OFFICE_HEADER",
    pm_posse_list = "POSSE_HEADER",
    pm_posse_list_empty = "POSSE_HEADER",
    pm_posse_create = "POSSE_HEADER",
    pm_posse_options = "POSSE_HEADER",
    pm_posse_settings = "POSSE_HEADER",
    pm_view_current_posse = "POSSE_HEADER",
    pm_posse_versus = "POSSE_HEADER",
    pm_posse_versus_infighting = "POSSE_VERSUS_INFIGHTING_HEADER",
    pm_posse_players_invite = "POSSE_INVITE_HEADER",
    pm_stables = "STABLES_HEADER",
    pm_stable_horses = "STABLES_HEADER",
    pm_horses = "OWNED_HORSES_HEADER",
    pm_horse_defaults = "HORSE_SPECIALTY_HEADER",
    pm_horse_defaults_freeroam_selection = "HORSE_SPECIALTY_FREEROAM_SELECTION_HEADER",
    pm_horse_defaults_race_selection = "HORSE_SPECIALTY_RACE_SELECTION_HEADER",
    pm_horse_defaults_coop_selection = "HORSE_SPECIALTY_COOP_SELECTION_HEADER",
    pm_horse_defaults_competitive_selection = "HORSE_SPECIALTY_COMPETITIVE_SELECTION_HEADER",
    pm_stable_vehicles = "STABLES_HEADER",
    pm_vehicles = "OWNED_VEHICLES_HEADER",
    pm_camp = "CAMP_HEADER",
    pm_camp_stats = "CAMP_HEADER",
    pm_camp_location = "CAMP_LOCATION_HEADER",
    pm_camp_size = "CAMP_LOCATION_HEADER",
    pm_options = "ONLINE_OPTIONS_HEADER",
    pm_bounty_mp = "BOUNTY_HEADER_MP_OPEN_BOUNTIES",
    pm_emotes = "EMOTES_HEADER",
    pm_emotes_specific_type = "EMOTES_HEADER",
    pm_player_walk_styles = "PLAYER_WALK_STYLES_HEADER",
    pm_player_gun_spinning = "PLAYER_GUN_SPINNING_HEADER",
    pm_minigame_options = "MINIGAME_POKER_HEADER",
    pm_minigame_details = "MINIGAME_POKER_HEADER",
    pm_minigame_landing = "MINIGAME_POKER_HEADER",
    pm_minigame_jip_landing = "MINIGAME_POKER_HEADER",
    pm_minigame_players = "PLAYERS_HEADER",
    pm_moonshine_properties = "MOONSHINE_LOCATIONS_HEADER",
    cloud_drop_mission_info = "CLOUD_DROP_SUBH",
    cloud_drop_mission_playlists = "TELEGRAMS_HEADER",
    gfh_missions = "GFH_MISSIONS",
    legendary_bounty_replay = "BOUNTY_REPLAY_HEADER",
}

--- Shows screens in turn and reads the header on each.
---@param labels string[] The game labels to add first.
---@param screens string[]
---@return string[] headers
function TestPlayerMenuOpen:Walk(labels, screens)
    for _, label in ipairs(labels) do
        self.mock.globals.AddTextEntry(label, label)
    end

    local headers = {}
    for _, screen in ipairs(screens) do
        self:Show(screen)
        headers[#headers + 1] = self:ReadHeader()
    end

    return headers
end

function TestPlayerMenuOpen:test_each_titled_screen_writes_its_game_header()
    local headers = {}
    for screen, label in pairs(SCREEN_HEADERS) do
        self.mock.globals.AddTextEntry(label, label)
        self:Show("pm_mp")
        self:Show(screen)
        headers[screen] = self:ReadHeader()
    end

    lu.assertEquals(headers, SCREEN_HEADERS)
end

function TestPlayerMenuOpen:test_root_screen_shows_the_main_header_again()
    self.mock.globals.AddTextEntry("INVITES_HEADER", "INVITES")
    self:Show("pm_mp_invites")
    self:Show("pm_mp")

    lu.assertEquals(self:Read("player_menu_data.header_text"), "Player Menu")
end

function TestPlayerMenuOpen:test_posse_screens_write_posse_infighting_and_invite_headers()
    local headers = self:Walk({
        "POSSE_HEADER",
        "POSSE_VERSUS_INFIGHTING_HEADER",
        "POSSE_INVITE_HEADER",
    }, {
        "pm_posse_list",
        "pm_posse_options",
        "pm_posse_versus",
        "pm_posse_versus_infighting",
        "pm_posse_versus",
        "pm_posse_players_invite",
        "pm_view_current_posse",
    })

    lu.assertEquals(headers, {
        "POSSE_HEADER",
        "POSSE_HEADER",
        "POSSE_HEADER",
        "POSSE_VERSUS_INFIGHTING_HEADER",
        "POSSE_HEADER",
        "POSSE_INVITE_HEADER",
        "POSSE_HEADER",
    })
end

function TestPlayerMenuOpen:test_players_screens_write_players_options_and_report_headers()
    local headers = self:Walk({
        "PLAYERS_HEADER",
        "PLAYERS_OPTIONS_HEADER",
        "PLAYER_REPORT_HEADER",
    }, {
        "pm_players",
        "pm_player_options",
        "pm_player_report",
        "pm_player_report_cheating",
        "pm_player_options",
        "pm_players",
    })

    lu.assertEquals(headers, {
        "PLAYERS_HEADER",
        "PLAYERS_OPTIONS_HEADER",
        "PLAYER_REPORT_HEADER",
        "PLAYER_REPORT_HEADER",
        "PLAYERS_OPTIONS_HEADER",
        "PLAYERS_HEADER",
    })
end

function TestPlayerMenuOpen:test_stable_screens_write_stables_and_owned_headers()
    local headers = self:Walk({
        "STABLES_HEADER",
        "OWNED_HORSES_HEADER",
        "HORSE_SPECIALTY_HEADER",
        "HORSE_SPECIALTY_RACE_SELECTION_HEADER",
        "OWNED_VEHICLES_HEADER",
    }, {
        "pm_stables",
        "pm_stable_horses",
        "pm_horses",
        "pm_stable_horses",
        "pm_horse_defaults",
        "pm_horse_defaults_race_selection",
        "pm_stables",
        "pm_stable_vehicles",
        "pm_vehicles",
    })

    lu.assertEquals(headers, {
        "STABLES_HEADER",
        "STABLES_HEADER",
        "OWNED_HORSES_HEADER",
        "STABLES_HEADER",
        "HORSE_SPECIALTY_HEADER",
        "HORSE_SPECIALTY_RACE_SELECTION_HEADER",
        "STABLES_HEADER",
        "STABLES_HEADER",
        "OWNED_VEHICLES_HEADER",
    })
end

function TestPlayerMenuOpen:test_vehicle_defaults_keeps_the_owned_vehicles_header()
    local headers = self:Walk({ "OWNED_VEHICLES_HEADER" }, { "pm_vehicles", "pm_vehicle_defaults" })

    lu.assertEquals(headers, { "OWNED_VEHICLES_HEADER", "OWNED_VEHICLES_HEADER" })
end

function TestPlayerMenuOpen:test_camp_screens_write_camp_and_camp_location_headers()
    local headers = self:Walk({
        "CAMP_AND_PROPERTIES_HEADER",
        "CAMP_HEADER",
        "CAMP_LOCATION_HEADER",
    }, {
        "pm_camp_and_properties",
        "pm_camp",
        "pm_camp_stats",
        "pm_camp",
        "pm_camp_location",
        "pm_camp_size",
        "pm_camp_and_properties",
        "pm_moonshine_property",
    })

    lu.assertEquals(headers, {
        "CAMP_AND_PROPERTIES_HEADER",
        "CAMP_HEADER",
        "CAMP_HEADER",
        "CAMP_HEADER",
        "CAMP_LOCATION_HEADER",
        "CAMP_LOCATION_HEADER",
        "CAMP_AND_PROPERTIES_HEADER",
        "CAMP_AND_PROPERTIES_HEADER",
    })
end

function TestPlayerMenuOpen:test_minigame_screens_write_poker_and_players_headers()
    local headers = self:Walk({ "MINIGAME_POKER_HEADER", "PLAYERS_HEADER" }, {
        "pm_minigame_options",
        "pm_minigame_details",
        "pm_minigame_options",
        "pm_minigame_players",
        "pm_minigame_landing",
        "pm_minigame_jip_landing",
    })

    lu.assertEquals(headers, {
        "MINIGAME_POKER_HEADER",
        "MINIGAME_POKER_HEADER",
        "MINIGAME_POKER_HEADER",
        "PLAYERS_HEADER",
        "MINIGAME_POKER_HEADER",
        "MINIGAME_POKER_HEADER",
    })
end

function TestPlayerMenuOpen:test_untitled_screen_keeps_the_header_before_it()
    local headers = self:Walk({ "INVITES_HEADER" }, { "pm_mp_invites", "pm_game_invite_details" })

    lu.assertEquals(headers, { "INVITES_HEADER", "INVITES_HEADER" })
end

function TestPlayerMenuOpen:test_skipped_posse_main_keeps_the_header_before_it()
    self:Show("pm_posse_main")

    lu.assertEquals(self:Read("player_menu_data.header_text"), "Player Menu")
end

function TestPlayerMenuOpen:test_rows_focused_leave_the_header()
    self.mock.globals.AddTextEntry("ONLINE_OPTIONS_HEADER", "ONLINE OPTIONS")
    post(self.mock, { event = "ITEM_FOCUSED", hash = "PLAYER_MENU_OPTIONS_KILL_SELF_EVENT" })

    lu.assertEquals(self:Read("player_menu_data.header_text"), "Player Menu")
end

function TestPlayerMenuOpen:test_activity_left_from_before_the_menu_opened_is_not_followed()
    self.mock.GetApp("player_menu").activity = self.mock.u32(self.mock.joaat("pm_post_office"))
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(10)
    local ok = open(self.mock, "first")

    lu.assertTrue(ok)
    lu.assertEquals(self:Read("player_menu_data.header_text"), "Player Menu")
end

function TestPlayerMenuOpen:test_headers_entry_replaces_a_pages_game_header()
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("headers", { invites = "My Invites" })
    end)
    self:Show("pm_mp_invites")

    lu.assertEquals(self:Read("player_menu_data.header_text"), "My Invites")
end

function TestPlayerMenuOpen:test_headers_page_entry_titles_each_of_its_screens()
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("headers", { horses = "Horses" })
    end)
    local headers = self:Walk({}, { "pm_stable_horses", "pm_horses", "pm_horse_defaults" })

    lu.assertEquals(headers, { "Horses", "Horses", "Horses" })
end

function TestPlayerMenuOpen:test_headers_screen_entry_comes_before_its_pages()
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("headers", { horses = "Horses", pm_horses = "Owned" })
    end)
    local headers = self:Walk({}, { "pm_stable_horses", "pm_horses" })

    lu.assertEquals(headers, { "Horses", "Owned" })
end

function TestPlayerMenuOpen:test_headers_main_entry_titles_camp_and_properties_not_the_root()
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("headers", { main = "Properties" })
    end)
    local headers = self:Walk({}, { "pm_camp_and_properties", "pm_mp" })

    lu.assertEquals(headers, { "Properties", "Player Menu" })
end

function TestPlayerMenuOpen:test_headers_entry_false_keeps_the_main_header()
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("headers", { invites = false })
    end)
    self:Show("pm_mp_invites")

    lu.assertEquals(self:Read("player_menu_data.header_text"), "Player Menu")
end

function TestPlayerMenuOpen:test_headers_set_on_the_screen_shown_writes_at_once()
    self:Show("pm_mp_invites")
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("headers", { invites = "My Invites" })
    end)

    lu.assertEquals(self:Read("player_menu_data.header_text"), "My Invites")
end

function TestPlayerMenuOpen:test_Set_refuses_headers_that_are_no_texts()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("main"):Set("headers", { invites = true })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuOpen:test_screen_game_header_without_its_label_waits_for_it()
    self:Show("pm_mp_invites")
    local before = self:Read("player_menu_data.header_text")
    self.mock.globals.AddTextEntry("INVITES_HEADER", "INVITES")
    self.mock.ticks(2)

    lu.assertEquals(before, "")
    lu.assertEquals(self.mock.varText[self:Read("player_menu_data.header_text")], "INVITES_HEADER")
end

function TestPlayerMenuOpen:test_unset_hostility_hides_it()
    call(self.mock, "first", function(api)
        api.GetPage("options"):Update({ hostility = api.unset })
    end)

    lu.assertFalse(self:Read("options_data.hostility_options_root.dynamic_list_item_secondary_text_visible"))
end

function TestPlayerMenuOpen:test_unset_details_text_hides_it()
    call(self.mock, "first", function(api)
        api.GetPage("options"):Update({ text = api.unset })
    end)

    lu.assertFalse(self:Read("options_data.details_text_visibility"))
end

function TestPlayerMenuOpen:test_unset_stepper_hides_it()
    call(self.mock, "first", function(api)
        api.GetPage("options"):Update({ voice = api.unset })
    end)

    lu.assertFalse(self:Read("options_data.voice_options_root.dynamic_list_item_visible"))
end

function TestPlayerMenuOpen:test_changed_locations_rebuild_the_list()
    call(self.mock, "first", function(api)
        api.GetPage("campLocation"):SetLocations({ { id = "roanoke", label = "Roanoke Ridge" } })
    end)

    lu.assertEquals(#self:Read("camp_location_data.camp_location_collection").items, 1)
end

function TestPlayerMenuOpen:test_turned_stepper_sends_change()
    local path = "options_data.voice_options_root"
    self.mock.set(path .. ".dynamic_list_item_option_stepper_current_index", 1)
    post(self.mock, { event = self.mock.u32(STEPPER_CHANGED), datastore = self.mock.get(path).id })

    local event = getLast(self.mock, "first", "change")

    lu.assertEquals({
        event.page,
        event.key,
        event.index,
        event.value,
    }, {
        "options",
        "voice",
        2,
        "Posse",
    })
end

function TestPlayerMenuOpen:test_turned_stepper_keeps_its_index()
    local path = "camp_data.camp_flag_status_root"
    self.mock.set(path .. ".dynamic_list_item_option_stepper_current_index", 0)
    post(self.mock, { event = self.mock.u32(STEPPER_CHANGED), datastore = self.mock.get(path).id })

    local flag = call(self.mock, "second", function(api)
        return api.GetPage("camp"):GetFlag()
    end)

    lu.assertEquals(flag.index, 1)
end

function TestPlayerMenuOpen:test_focused_stepper_names_its_key()
    local path = "options_data.passive_options_root"
    post(self.mock, {
        event = "ITEM_FOCUSED",
        hash = "PLAYER_MENU_PASSIVE_FOCUS_EVENT",
        datastore = self.mock.get(path).id,
    })

    local event = getLast(self.mock, "first", "focus")

    lu.assertEquals({ event.page, event.item }, { "options", "passive" })
end

function TestPlayerMenuOpen:test_selected_playlist_names_it()
    post(self.mock, { event = "ITEM_SELECTED", hash = "PLAYER_MENU_MATCHMAKE_RACE_EVENT" })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "jobs", "race" })
end

function TestPlayerMenuOpen:test_selected_camp_size_names_it()
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_CAMP_SET_SIZE_LARGEST_SCRIPT_EVENT",
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "campSize", "large" })
end

function TestPlayerMenuOpen:test_selected_location_row_sends_its_id()
    local path = "camp_location_data.Camp_Location_Root_1"
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = 0x5F8C83CD,
        datastore = self.mock.get(path).id,
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.id }, { "campLocation", "heartlands" })
end

function TestPlayerMenuOpen:test_unknown_hash_sends_select_without_page()
    post(self.mock, { event = "ITEM_SELECTED", hash = "SOMETHING_ELSE" })

    local event = getLast(self.mock, "first", "select")

    lu.assertNil(event.page)
end

function TestPlayerMenuOpen:test_camp_location_wrapper_moves_flow_on()
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_NAVIGATION_CAMP_LOCATION_SCRIPT_EVENT",
    })

    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions

    lu.assertEquals(transitions[#transitions], self.mock.u32(self.mock.joaat("next")))
end

function TestPlayerMenuOpen:test_camp_location_wrapper_sends_select()
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_NAVIGATION_CAMP_LOCATION_SCRIPT_EVENT",
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals(event.item, "setLocation")
end

function TestPlayerMenuOpen:test_events_go_to_owner_only()
    post(self.mock, { event = "ITEM_SELECTED", hash = "PLAYER_MENU_MATCHMAKE_RACE_EVENT" })

    lu.assertNil(getLast(self.mock, "second", "select"))
end

function TestPlayerMenuOpen:test_Close_removes_containers()
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertNil(self:Read("player_menu_data"))
end

function TestPlayerMenuOpen:test_Close_sends_closed_with_reason()
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertEquals(getLast(self.mock, "first", "closed").reason, "script")
end

function TestPlayerMenuOpen:test_Close_by_other_resource_returns_false()
    local closing = call(self.mock, "second", function(api)
        return api.Close()
    end)

    lu.assertFalse(closing)
end

function TestPlayerMenuOpen:test_Close_by_owner_returns_true()
    local closing = call(self.mock, "first", function(api)
        return api.Close()
    end)

    lu.assertTrue(closing)
end

function TestPlayerMenuOpen:test_Close_by_owner_closes_open_menu()
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    local isOpen = call(self.mock, "second", function(api)
        return api.IsOpen()
    end)

    lu.assertFalse(isOpen)
    lu.assertFalse(self.mock.GetApp("player_menu").running)
end

function TestPlayerMenuOpen:test_Close_by_other_resource_keeps_menu_open()
    call(self.mock, "second", function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    local isOpen = call(self.mock, "first", function(api)
        return api.IsOpen()
    end)

    lu.assertTrue(isOpen)
end

function TestPlayerMenuOpen:test_owner_stopping_closes_menu()
    self.mock.stop("first")
    self.mock.ticks(3)

    local isOpen = call(self.mock, "second", function(api)
        return api.IsOpen()
    end)

    lu.assertFalse(isOpen)
end

TestPlayerMenuEntries = {}

function TestPlayerMenuEntries:setUp()
    self.mock = startMenu()
end

function TestPlayerMenuEntries:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Makes the text blocks load once requested, noting each request with whether
--- the app ran then, and each delete.
---@param Mock table
---@param loaded table<string, boolean>? Blocks loaded before.
---@return table[] requests block and running.
---@return string[] deleted
local function recordTextBlocks(Mock, loaded)
    local requests = {}
    local deleted = {}
    loaded = loaded or {}
    Mock.globals.TextBlockRequest = function(block)
        requests[#requests + 1] = { block = block, running = Mock.GetApp("player_menu").running }
        loaded[block] = true
    end
    Mock.globals.TextBlockIsLoaded = function(block)
        return loaded[block] and 1 or 0
    end
    Mock.globals.TextBlockDelete = function(block)
        deleted[#deleted + 1] = block
        loaded[block] = nil
    end

    return requests, deleted
end

function TestPlayerMenuEntries:test_Open_loads_text_blocks_of_fixed_labels_before_launch()
    local requests = recordTextBlocks(self.mock)
    open(self.mock, "first")

    lu.assertEquals(requests, {
        { block = "NMNU", running = false },
        { block = "GFHI", running = false },
        { block = "SHOP", running = false },
    })
end

function TestPlayerMenuEntries:test_Open_on_campSize_loads_text_block_of_size_rows()
    local requests = recordTextBlocks(self.mock)
    open(self.mock, "first", { page = "campSize" })

    lu.assertEquals(requests[1], { block = "NMNU", running = false })
end

function TestPlayerMenuEntries:test_close_deletes_text_blocks_open_loaded()
    local _, deleted = recordTextBlocks(self.mock)
    open(self.mock, "first")
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertEquals(deleted, { "NMNU", "GFHI", "SHOP" })
end

function TestPlayerMenuEntries:test_close_keeps_text_blocks_loaded_before_open()
    local _, deleted = recordTextBlocks(self.mock, { SHOP = true })
    open(self.mock, "first")
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertEquals(deleted, { "NMNU", "GFHI" })
end

function TestPlayerMenuEntries:test_Open_on_campSize_launches_camp_selection_entry()
    open(self.mock, "first", { page = "campSize" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_camp_selection")))
end

function TestPlayerMenuEntries:test_Open_on_matchmaking_launches_launcher_matchmaking_entry()
    open(self.mock, "first", { page = "matchmaking" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_matchmaking")))
end

function TestPlayerMenuEntries:test_Open_on_emotes_launches_launcher_emote_types_entry()
    open(self.mock, "first", { page = "emotes" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_emote_types")))
end

function TestPlayerMenuEntries:test_Open_refuses_page_without_entry()
    local ok, reason = open(self.mock, "first", { page = "jobs" })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "page")
end

function TestPlayerMenuEntries:test_Open_writes_defaults_without_keys()
    open(self.mock, "first")

    lu.assertFalse(self.mock.get("player_menu_data.player_menu_invites_enabled"))
    lu.assertTrue(self.mock.get("player_menu_data.player_menu_posse_enabled"))
    lu.assertEquals(self.mock.get("job_list_data.jobs_text"), "MATCHMAKING_LINK")
end

function TestPlayerMenuEntries:test_matchmaking_hides_exit_prompt_until_active()
    open(self.mock, "first")

    lu.assertFalse(self.mock.get("match_data.cancel_matchmaking_visible"))
end

function TestPlayerMenuEntries:test_active_matchmaking_shows_root_row_and_exit_prompt()
    open(self.mock, "first")
    call(self.mock, "first", function(api)
        api.GetPage("matchmaking"):SetActive(true)
    end)

    lu.assertEquals(self.mock.get("job_list_data.jobs_text"), "MATCHMAKING_ACTIVE_LINK")
    lu.assertTrue(self.mock.get("match_data.cancel_matchmaking_visible"))
end

function TestPlayerMenuEntries:test_active_matchmaking_set_before_open_shows_on_open()
    call(self.mock, "first", function(api)
        api.GetPage("matchmaking"):SetActive(true)
    end)
    open(self.mock, "first")

    lu.assertEquals(self.mock.get("job_list_data.jobs_text"), "MATCHMAKING_ACTIVE_LINK")
    lu.assertTrue(self.mock.get("match_data.cancel_matchmaking_visible"))
end

function TestPlayerMenuEntries:test_stopped_matchmaking_shows_quick_join_again()
    open(self.mock, "first")
    call(self.mock, "first", function(api)
        api.GetPage("matchmaking"):SetActive(true)
        api.GetPage("matchmaking"):SetActive(false)
    end)

    lu.assertEquals(self.mock.get("job_list_data.jobs_text"), "MATCHMAKING_LINK")
    lu.assertFalse(self.mock.get("match_data.cancel_matchmaking_visible"))
end

function TestPlayerMenuEntries:test_root_keys_set_win_over_active_matchmaking()
    open(self.mock, "first")
    call(self.mock, "first", function(api)
        api.GetPage("main"):Update({ jobsText = "Quick Play", cancelMatchmakingVisible = false })
        api.GetPage("matchmaking"):SetActive(true)
    end)

    lu.assertEquals(self.mock.globals.GetStringFromHashKey(self.mock.get("job_list_data.jobs_text")), "Quick Play")
    lu.assertFalse(self.mock.get("match_data.cancel_matchmaking_visible"))
end

function TestPlayerMenuEntries:test_Get_reads_matchmaking_defaults_as_they_show()
    local shown = call(self.mock, "first", function(api)
        api.GetPage("matchmaking"):SetActive(true)
        return api.GetPage("main"):GetCancelMatchmakingVisible()
    end)

    lu.assertTrue(shown)
end

function TestPlayerMenuEntries:test_Set_refuses_active_that_is_not_a_bool()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("matchmaking"):SetActive("yes")
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuEntries:test_keys_of_stopped_resource_go_back_to_default()
    call(self.mock, "first", function(api)
        api.GetPage("main"):SetHeader("Mine")
    end)
    self.mock.stop("first")
    self.mock.ticks(2)

    local header = call(self.mock, "second", function(api)
        return api.GetPage("main"):GetHeader()
    end)

    lu.assertEquals(header, "")
end

function TestPlayerMenuEntries:test_native_playermenu_command_logs_keys()
    local from = #self.mock.log
    Fixture.RunCommand(self.mock, "native_playermenu", { "camp" })

    local lines = Fixture.GetLogSince(self.mock, from)

    lu.assertStrContains(lines, "camp.hasCamp")
end

TestPlayerMenuLists = {}

function TestPlayerMenuLists:setUp()
    self.mock = startMenu()
    setSample(self.mock, "first")
    open(self.mock, "first")
end

function TestPlayerMenuLists:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field.
---@param path string
---@return any
function TestPlayerMenuLists:Read(path)
    return self.mock.get(path)
end

--- Picks an emote category, as its row does.
---@param hash string The category row's hash.
function TestPlayerMenuLists:PickCategory(hash)
    post(self.mock, { event = "ITEM_SELECTED", hash = hash })
end

--- Posts an event about an emote row.
---@param event string "ITEM_FOCUSED" or "ITEM_SELECTED".
---@param hash integer The hash the row sends.
---@param index integer The row, from 0.
function TestPlayerMenuLists:PostEmote(event, hash, index)
    post(self.mock, {
        event = event,
        hash = hash,
        datastore = self:Read(("emote_types_data.emote_specific_%d"):format(index)).id,
    })
end

function TestPlayerMenuLists:test_Set_refuses_line_that_is_a_bool()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("matchmaking"):SetLines({ true })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuLists:test_Set_refuses_emote_with_text_image()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("emotes"):SetGreets({ { id = "tip", label = "Tip", image = "tip" } })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuLists:test_writes_quick_join_lines()
    local list = self:Read("match_data.match_data_entries")

    lu.assertEquals(#list.items, 2)
    lu.assertEquals(self:Read("match_data.Match_Entry_1.label"), "Players: 3/8")
end

function TestPlayerMenuLists:test_changed_lines_keep_the_list()
    call(self.mock, "first", function(api)
        api.GetPage("matchmaking"):SetLines({ "Looking for players", "Players: 4/8" })
    end)

    lu.assertEquals(self:Read("match_data.Match_Entry_1.label"), "Players: 4/8")
    lu.assertEquals(#self:Read("match_data.match_data_entries").items, 2)
end

function TestPlayerMenuLists:test_writes_walk_style_rows()
    local list = self:Read("player_walk_types_data.player_walk_types_collection")

    lu.assertEquals(#list.items, 2)
    lu.assertEquals(self:Read("player_walk_types_data.walk_type_0.dynamic_list_item_raw_text_entry"), "Casual")
end

function TestPlayerMenuLists:test_writes_walk_style_tick_and_index()
    lu.assertTrue(self:Read("player_walk_types_data.walk_type_0.dynamic_list_item_end_img_visible"))
    lu.assertEquals(self:Read("player_walk_types_data.walk_type_1.dynamic_list_item_walk_enum"), 1)
end

function TestPlayerMenuLists:test_writes_disabled_walk_style_row()
    lu.assertFalse(self:Read("player_walk_types_data.walk_type_1.dynamic_list_item_enabled"))
end

function TestPlayerMenuLists:test_writes_trick_rows_and_index()
    lu.assertEquals(#self:Read("gun_spinning_types_data.player_gun_spinning_collection").items, 2)
    lu.assertEquals(self:Read("gun_spinning_types_data.gun_spin_type_1.dynamic_list_item_spin_enum"), 1)
end

function TestPlayerMenuLists:test_writes_trick_preview_prompt()
    lu.assertTrue(self:Read("gun_spinning_types_data.player_options_prompt_preview_enabled"))
end

function TestPlayerMenuLists:test_selected_walk_style_sends_its_id()
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = 0x8ECB5A33,
        datastore = self:Read("player_walk_types_data.walk_type_1").id,
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "walkStyles", "style", "drunk" })
end

function TestPlayerMenuLists:test_focused_trick_sends_its_id()
    post(self.mock, {
        event = "ITEM_FOCUSED",
        hash = 0x0B2D6197,
        datastore = self:Read("gun_spinning_types_data.gun_spin_type_0").id,
    })

    local event = getLast(self.mock, "first", "focus")

    lu.assertEquals({ event.page, event.item, event.id }, { "gunSpinning", "trick", "reverse" })
end

function TestPlayerMenuLists:test_preview_prompt_sends_select()
    post(self.mock, { event = "ITEM_SELECTED", hash = "PLAYER_MENU_GUN_SPINNING_PREVIEW_EVENT" })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "gunSpinning", "preview" })
end

function TestPlayerMenuLists:test_cancel_matchmaking_sends_select()
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_CANCEL_MATCHMAKING_SELECTION_EVENT",
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "matchmaking", "cancel" })
end

function TestPlayerMenuLists:test_emote_list_stays_empty_until_a_category_is_picked()
    lu.assertNil(self:Read("emote_types_data.emote_specific_type_collection"))
end

function TestPlayerMenuLists:test_picked_category_writes_its_emotes()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")

    lu.assertEquals(#self:Read("emote_types_data.emote_specific_type_collection").items, 2)
    lu.assertEquals(self:Read("emote_types_data.emote_specific_0.dynamic_list_item_raw_text_entry"), "Tip Hat")
end

function TestPlayerMenuLists:test_picked_category_writes_its_name()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_ANTAGONIZE_EVENT")

    lu.assertEquals(self:Read("emote_types_data.specific_type_display_name"), "EMOTE_CATEGORY_NAME_ANTAGONIZE")
end

function TestPlayerMenuLists:test_picked_category_sends_select()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "emotes", "greets" })
end

function TestPlayerMenuLists:test_other_category_replaces_the_emotes()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_ANTAGONIZE_EVENT")

    lu.assertEquals(#self:Read("emote_types_data.emote_specific_type_collection").items, 1)
end

function TestPlayerMenuLists:test_equipped_favorite_emote_shows_tick_corner_and_prompts()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    local row = "emote_types_data.emote_specific_0."

    lu.assertEquals({
        self:Read(row .. "dynamic_list_item_end_img_visible"),
        self:Read(row .. "dynamic_list_item_corner_end_img_visible"),
        self:Read(row .. "dynamic_list_item_corner_end_img_texture_dic"),
        self:Read(row .. "dynamic_list_item_corner_end_img_texture"),
        self:Read(row .. "dynamic_list_item_prompt_text"),
        self:Read(row .. "dynamic_list_item_prompt_option_text"),
        self:Read(row .. "dynamic_list_item_prompt_option_enabled"),
        self:Read(row .. "dynamic_list_item_prompt_option_visible"),
        self:Read(row .. "dynamic_list_item_prompt_option_select_hash"),
    }, {
        true,
        true,
        self.mock.joaat("multiwheel_emotes"),
        self.mock.joaat("emote_favorite"),
        self.mock.joaat("IB_EMOTE_UNEQUIP"),
        self.mock.joaat("IB_EMOTE_UNFAVOR"),
        true,
        true,
        self.mock.u32(0x45E9EB2C),
    })
end

function TestPlayerMenuLists:test_emote_rows_show_the_filter_prompt()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    local row = "emote_types_data.emote_specific_1."

    lu.assertEquals({
        self:Read(row .. "dynamic_list_item_prompt_toggle_text"),
        self:Read(row .. "dynamic_list_item_prompt_toggle_enabled"),
        self:Read(row .. "dynamic_list_item_prompt_toggle_select_hash"),
    }, {
        self.mock.joaat("IB_EMOTE_SHOW_EQUIPPED"),
        true,
        self.mock.u32(0xE103B3B1),
    })
end

function TestPlayerMenuLists:test_showingEquipped_turns_the_filter_prompt()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    call(self.mock, "first", function(api)
        api.GetPage("emotes"):SetShowingEquipped(true)
    end)

    local text = self:Read("emote_types_data.emote_specific_0.dynamic_list_item_prompt_toggle_text")

    lu.assertEquals(text, self.mock.joaat("IB_EMOTE_SHOW_ALL"))
end

function TestPlayerMenuLists:test_focused_emote_shows_its_details()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    self:PostEmote("ITEM_FOCUSED", 0xB1F126F9, 0)

    lu.assertEquals(self:Read("emote_types_data.emote_specific_texture"), self.mock.joaat("emote_greet_tip_hat"))
    lu.assertEquals(readLabel(self.mock, "emote_types_data.emote_specific_description"), "A polite greeting")
    lu.assertTrue(self:Read("emote_types_data.emote_specific_visible"))
end

function TestPlayerMenuLists:test_focused_emote_without_details_hides_them()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    self:PostEmote("ITEM_FOCUSED", 0xB1F126F9, 1)

    lu.assertFalse(self:Read("emote_types_data.emote_specific_visible"))
end

function TestPlayerMenuLists:test_favor_prompt_sends_favorite_with_category()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    self:PostEmote("ITEM_SELECTED", 0x45E9EB2C, 0)

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({
        event.page,
        event.item,
        event.category,
        event.id,
    }, {
        "emotes",
        "favorite",
        "greets",
        "tip",
    })
end

function TestPlayerMenuLists:test_changed_emotes_of_shown_category_are_written()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_ANTAGONIZE_EVENT")
    call(self.mock, "first", function(api)
        api.GetPage("emotes"):SetTaunts({ { id = "boast", label = "Big Boast" } })
    end)

    local text = self:Read("emote_types_data.emote_specific_0.dynamic_list_item_raw_text_entry")

    lu.assertEquals(text, "Big Boast")
end

function TestPlayerMenuLists:test_equipped_emote_keeps_its_details()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    self:PostEmote("ITEM_FOCUSED", 0xB1F126F9, 0)
    call(self.mock, "first", function(api)
        api.GetPage("emotes"):SetGreets({
            {
                id = "tip",
                label = "Tip Hat",
                equipped = false,
                image = { "multiwheel_emotes", "emote_greet_tip_hat" },
                description = "A polite greeting",
            },
        })
    end)

    lu.assertEquals({
        self:Read("emote_types_data.emote_specific_texture"),
        self:Read("emote_types_data.emote_specific_visible"),
    }, { self.mock.joaat("emote_greet_tip_hat"), true })
end

function TestPlayerMenuLists:test_picked_category_clears_the_focused_emote()
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")
    self:PostEmote("ITEM_FOCUSED", 0xB1F126F9, 0)
    self:PickCategory("PLAYER_MENU_EMOTE_TYPES_GREET_EVENT")

    lu.assertFalse(self:Read("emote_types_data.emote_specific_visible"))
end

TestPlayerMenuPlayers = {}

-- The players list's rows, as most tests set them
local PLAYERS <const> = {
    {
        id = 7,
        name = "Sadie",
        rank = "42",
        color = "COLOR_YELLOW",
        icon = { "generic_textures_tu", "mp_rank_shield" },
    },
    { id = 9, name = "Charles", enabled = false },
}

function TestPlayerMenuPlayers:setUp()
    self.mock = startMenu()
    setSample(self.mock, "first")
    call(self.mock, "first", function(api)
        api.GetPage("players"):Update({
            filter = "All Players",
            filterArrows = true,
            players = PLAYERS,
            filterPrompt = "Filter",
            filterPromptEnabled = true,
            filterPromptVisible = true,
            inviteAllEnabled = true,
            inviteAllVisible = true,
        })
        api.GetPage("playerOptions"):Update({
            voiceChat = "Posse",
            muteText = "Mute",
            muteEnabled = true,
            muteVisible = true,
            abilityLoadoutVisible = true,
            reportText = "Aimbot",
            kickFromPosseVisible = true,
            joinSessionEnabled = false,
        })
    end)
    open(self.mock, "first")
end

function TestPlayerMenuPlayers:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field.
---@param path string
---@return any
function TestPlayerMenuPlayers:Read(path)
    return self.mock.get(path)
end

--- Selects a player row.
---@param index integer The row, from 0.
function TestPlayerMenuPlayers:SelectPlayer(index)
    self:Show("pm_players")
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = 0x0F0D84B7,
        datastore = self:Read(("player_data.Player_List_Entry_%d"):format(index)).id,
    })
    self:Show("pm_player_options")
end

--- Shows a screen: sets the app's activity to its name's hash and runs two
--- frames.
---@param screen string The screen's activity name.
function TestPlayerMenuPlayers:Show(screen)
    self.mock.GetApp("player_menu").activity = self.mock.u32(self.mock.joaat(screen))
    self.mock.ticks(2)
end

--- Reads the sub header's fields the root page's header writes.
---@return table
function TestPlayerMenuPlayers:ReadRootHeader()
    local header = "player_menu_data.player_sub_header."
    return {
        self:Read(header .. "dynamic_list_item_raw_text_entry"),
        self:Read(header .. "dynamic_list_item_secondary_raw_text_entry"),
        self:Read(header .. "dynamic_list_item_secondary_text_visible"),
        self:Read(header .. "dynamic_list_item_main_color"),
        self:Read(header .. "dynamic_list_item_status_icon_texture_dic"),
        self:Read(header .. "dynamic_list_item_status_icon_texture"),
        self:Read(header .. "dynamic_list_item_status_icon_visible"),
        self:Read(header .. "dynamic_list_item_end_img_visible"),
    }
end

function TestPlayerMenuPlayers:test_root_sub_header_shows_the_local_player()
    lu.assertEquals(self:ReadRootHeader(), {
        "Sim Player",
        "",
        false,
        self.mock.joaat("COLOR_POSSE_ALLY"),
        self.mock.joaat("OVERHEAD"),
        self.mock.joaat("OVERHEAD_NORMAL"),
        true,
        false,
    })
end

function TestPlayerMenuPlayers:test_back_to_root_writes_the_local_player_again()
    local atRoot = self:ReadRootHeader()
    self:SelectPlayer(0)
    local picked = self:ReadRootHeader()
    self:Show("pm_players")
    self:Show("pm_mp")

    lu.assertEquals(picked[1], "Sadie")
    lu.assertEquals(self:ReadRootHeader(), atRoot)
end

function TestPlayerMenuPlayers:test_players_update_on_the_root_keeps_the_local_player()
    call(self.mock, "first", function(api)
        api.GetPage("players"):SetPlayers({ { id = 5, name = "Arthur" } })
    end)

    lu.assertEquals(self:ReadRootHeader()[1], "Sim Player")
end

function TestPlayerMenuPlayers:test_root_rank_shows_in_its_shield()
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("rank", 42)
    end)

    local header = "player_menu_data.player_sub_header."
    lu.assertEquals(self:ReadRootHeader()[2], "42")
    lu.assertTrue(self:ReadRootHeader()[3])
    lu.assertEquals(self:Read(header .. "dynamic_list_item_end_img_texture_dic"), self.mock.joaat("GENERIC_TEXTURES_TU"))
    lu.assertEquals(self:Read(header .. "dynamic_list_item_end_img_texture"), self.mock.joaat("MP_RANK_SHIELD"))
    lu.assertTrue(self:ReadRootHeader()[8])
end

function TestPlayerMenuPlayers:test_root_rank_cleared_hides_the_shield()
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("rank", 42)
        api.GetPage("main"):Set("rank", nil)
    end)

    lu.assertEquals(self:ReadRootHeader()[2], "")
    lu.assertFalse(self:ReadRootHeader()[3])
    lu.assertFalse(self:ReadRootHeader()[8])
end

function TestPlayerMenuPlayers:test_root_status_writes_its_icon()
    for status, texture in pairs({
        speaker = "OVERHEAD_SPEAKER",
        speakerOff = "OVERHEAD_SPEAKER_OFF",
        leader = "OVERHEAD_LEADER",
        normal = "OVERHEAD_NORMAL",
    }) do
        call(self.mock, "first", function(api)
            api.GetPage("main"):Set("status", status)
        end)

        lu.assertEquals(self:ReadRootHeader()[6], self.mock.joaat(texture), status)
    end
end

function TestPlayerMenuPlayers:test_root_status_refuses_unknown_value()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("main"):Set("status", "talking")
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuPlayers:test_root_rank_waits_for_the_root_page()
    self:SelectPlayer(0)
    call(self.mock, "first", function(api)
        api.GetPage("main"):Set("rank", 42)
    end)

    lu.assertEquals(self:ReadRootHeader()[1], "Sadie")
    self:Show("pm_players")
    self:Show("pm_mp")
    lu.assertEquals(self:ReadRootHeader()[2], "42")
end

function TestPlayerMenuPlayers:test_Set_refuses_player_without_name()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("players"):SetPlayers({ { id = 1 } })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuPlayers:test_Set_refuses_player_with_bool_color()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("players"):SetPlayers({ { id = 1, name = "A", color = true } })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuPlayers:test_writes_player_rows()
    lu.assertEquals(#self:Read("player_data.player_collection").items, 2)
    lu.assertEquals(self:Read("player_data.Player_List_Entry_0.dynamic_list_item_raw_text_entry"), "Sadie")
end

function TestPlayerMenuPlayers:test_writes_player_rank_color_and_badge()
    local row = "player_data.Player_List_Entry_0."

    lu.assertEquals({
        self:Read(row .. "dynamic_list_item_secondary_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_secondary_text_visible"),
        self:Read(row .. "dynamic_list_item_main_color"),
        self:Read(row .. "dynamic_list_item_end_img_texture"),
        self:Read(row .. "dynamic_list_item_end_img_visible"),
        self:Read(row .. "dynamic_list_item_entry_player_index"),
    }, {
        "42",
        true,
        self.mock.joaat("COLOR_YELLOW"),
        self.mock.joaat("mp_rank_shield"),
        true,
        0,
    })
end

function TestPlayerMenuPlayers:test_player_rows_hide_their_line_head_shot_and_status_icon()
    local row = "player_data.Player_List_Entry_1."

    lu.assertEquals({
        self:Read("player_data.Player_List_Entry_0.dynamic_list_item_extra_img_one_visible"),
        self:Read(row .. "dynamic_list_item_extra_img_one_visible"),
        self:Read(row .. "dynamic_list_item_main_img_visible"),
        self:Read(row .. "dynamic_list_item_status_icon_visible"),
    }, { false, false, false, false })
end

function TestPlayerMenuPlayers:test_enabled_player_row_links_to_options()
    lu.assertEquals(self:Read("player_data.Player_List_Entry_0.dynamic_list_item_link"), self.mock.joaat("to_player_options"))
end

function TestPlayerMenuPlayers:test_disabled_player_row_has_no_link()
    lu.assertEquals(self:Read("player_data.Player_List_Entry_1.dynamic_list_item_link"), 0)
    lu.assertFalse(self:Read("player_data.Player_List_Entry_1.dynamic_list_item_enabled"))
end

function TestPlayerMenuPlayers:test_writes_filter_prompt()
    lu.assertEquals({
        self:Read("players_pages.dynamic_list_item_prompt_dpad_left_right_text"),
        self:Read("players_pages.dynamic_list_item_prompt_dpad_left_right_enabled"),
        self:Read("players_pages.dynamic_list_item_prompt_dpad_left_right_visible"),
        self:Read("players_pages.dynamic_list_item_event_channel_hash"),
        self:Read("players_pages.dynamic_list_item_select_dpad_left_right_select_hash"),
    }, {
        "Filter",
        true,
        true,
        self.mock.joaat("PLAYER_MENU"),
        -1996395310,
    })
end

function TestPlayerMenuPlayers:test_writes_invite_all_prompt()
    lu.assertTrue(self:Read("players_pages.invite_all_enabled"))
    lu.assertTrue(self:Read("players_pages.invite_all_visible"))
end

function TestPlayerMenuPlayers:test_header_shows_camp_location_title_until_players_open()
    lu.assertEquals(readLabel(self.mock, "posse_general_data.posse_subheader_label"), "Big Valley")
end

function TestPlayerMenuPlayers:test_players_row_shows_filter_in_header()
    post(self.mock, { event = "ITEM_SELECTED", hash = "PLAYER_MENU_PLAYERS_ROOT_SCRIPT_EVENT" })

    lu.assertEquals(readLabel(self.mock, "posse_general_data.posse_subheader_label"), "All Players")
    lu.assertTrue(self:Read("posse_general_data.posse_subheader_nav_visible"))
end

function TestPlayerMenuPlayers:test_camp_location_wrapper_shows_its_title_again()
    post(self.mock, { event = "ITEM_SELECTED", hash = "PLAYER_MENU_PLAYERS_ROOT_SCRIPT_EVENT" })
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_NAVIGATION_CAMP_LOCATION_SCRIPT_EVENT",
    })

    lu.assertEquals(readLabel(self.mock, "posse_general_data.posse_subheader_label"), "Big Valley")
end

function TestPlayerMenuPlayers:test_selected_player_sends_its_id()
    self:SelectPlayer(0)

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "players", "player", 7 })
end

function TestPlayerMenuPlayers:test_selected_player_fills_options_sub_header()
    self:SelectPlayer(0)
    local header = "player_menu_data.player_sub_header."

    lu.assertEquals({
        self:Read(header .. "dynamic_list_item_raw_text_entry"),
        self:Read(header .. "dynamic_list_item_secondary_raw_text_entry"),
        self:Read(header .. "dynamic_list_item_main_color"),
        self:Read(header .. "dynamic_list_item_enabled"),
        self:Read(header .. "dynamic_list_item_status_icon_visible"),
    }, {
        "Sadie",
        "42",
        self.mock.joaat("COLOR_YELLOW"),
        true,
        false,
    })
end

function TestPlayerMenuPlayers:test_option_row_sends_the_selected_player()
    self:SelectPlayer(0)
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_PLAYER_OPTIONS_ADD_FRIEND_SELECT_EVENT",
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.player }, { "playerOptions", "addFriend", 7 })
end

function TestPlayerMenuPlayers:test_mute_prompt_sends_select()
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_PLAYER_OPTIONS_MUTE_SELECT_EVENT",
    })

    lu.assertEquals(getLast(self.mock, "first", "select").item, "mute")
end

function TestPlayerMenuPlayers:test_filter_prompt_sends_select()
    post(self.mock, { event = "ITEM_SELECTED", hash = 0x89016CD2 })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "players", "filter" })
end

function TestPlayerMenuPlayers:test_invite_all_sends_select()
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_PLAYER_LIST_INVITE_ALL_PLAYERS_EVENT",
    })

    lu.assertEquals(getLast(self.mock, "first", "select").item, "inviteAll")
end

function TestPlayerMenuPlayers:test_options_back_moves_flow_on()
    post(self.mock, { event = "ITEM_SELECTED", hash = "PLAYER_MENU_PLAYER_OPTIONS_CLEANUP_EVENT" })

    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions

    lu.assertEquals(transitions[#transitions], self.mock.u32(self.mock.joaat("next")))
    lu.assertEquals(getLast(self.mock, "first", "select").item, "back")
end

function TestPlayerMenuPlayers:test_writes_option_rows_shown_and_enabled()
    lu.assertTrue(self:Read("player_options_data.kickFromPosse.dynamic_list_item_visible"))
    lu.assertFalse(self:Read("player_options_data.removeFriend.dynamic_list_item_visible"))
    lu.assertFalse(self:Read("player_options_data.joinSession.dynamic_list_item_enabled"))
    lu.assertTrue(self:Read("player_options_data.viewPosse.dynamic_list_item_enabled"))
end

function TestPlayerMenuPlayers:test_writes_every_option_row()
    local rows = {
        "kickFromPosse",
        "inviteToPosse",
        "inviteToSession",
        "joinSession",
        "viewAbilityLoadout",
        "viewPosse",
        "addFriend",
        "removeFriend",
        "message",
        "report",
        "gamerCard",
    }
    local missing = {}
    for _, row in ipairs(rows) do
        if self:Read("player_options_data." .. row .. ".dynamic_list_item_enabled") == nil then
            missing[#missing + 1] = row
        end
    end

    lu.assertEquals(missing, {})
end

function TestPlayerMenuPlayers:test_writes_voice_chat_row()
    lu.assertEquals(self:Read("player_options_data.voiceChatChannel.dynamic_list_item_secondary_raw_text_entry"), "Posse")
    lu.assertTrue(self:Read("player_options_data.voiceChatChannel.dynamic_list_item_visible"))
end

function TestPlayerMenuPlayers:test_writes_mute_prompt()
    lu.assertEquals(readLabel(self.mock, "player_options_data.player_options_prompt_mute_player_text"), "Mute")
    lu.assertTrue(self:Read("player_options_data.player_options_prompt_mute_player_enabled"))
    lu.assertTrue(self:Read("player_options_data.player_options_prompt_mute_player_visible"))
end

function TestPlayerMenuPlayers:test_writes_ability_loadout_and_report_text()
    lu.assertTrue(self:Read("player_options_data.view_ability_loadout_focused"))
    lu.assertEquals(self:Read("player_options_data.report_data.report_player_text"), "Aimbot")
end

TestPlayerMenuPosse = {}

-- A posse's description panel, as the posse pages' keys set it
local PANEL <const> = {
    leader = "Sadie",
    reputation = "Well Known",
    type = "Persistent",
    hostility = "Low",
    hostilityColor = "COLOR_GREEN",
    pictures = { { "generic_textures", "sadie" }, { "generic_textures", "charles" } },
}

function TestPlayerMenuPosse:setUp()
    self.mock = startMenu()
    call(self.mock, "first", function(api)
        api.GetPage("players"):Update({
            filter = "All Players",
            players = { { id = 7, name = "Sadie", posse = PANEL }, { id = 9, name = "Charles" } },
        })
        api.GetPage("posses"):Update({
            title = "Posses Nearby",
            titleArrows = true,
            posses = {
                {
                    id = "riders",
                    name = "The Riders",
                    members = "3/7",
                    icon = "leader",
                    details = PANEL,
                },
                { id = "mine", name = "My Posse", members = "1/7", checked = true },
                { id = "closed", name = "Closed", enabled = false },
            },
            createEnabled = false,
            emptyText = "No posses nearby",
        })
        api.GetPage("posse"):Update({
            title = "The Riders",
            titleArrows = true,
            details = PANEL,
            memberCount = "3/7",
            members = {
                {
                    id = 7,
                    name = "Sadie",
                    position = "Leader",
                    reputation = "Well Known",
                    hostility = "Low",
                    hostilityColor = "COLOR_GREEN",
                },
                { id = 11, name = "Arthur" },
            },
            membersTitle = "Members",
            membersTitleArrows = true,
            modes = {
                { id = "infighting", label = "Infighting", infighting = true },
                { id = "versus", label = "Versus", enabled = false },
            },
            positions = {
                { id = 7, name = "Sadie", position = "Leader", color = "COLOR_POSSE_ALLY" },
                { id = 11, name = "Arthur", enabled = false },
            },
            promoteEnabled = true,
            joinVisible = true,
            abandonEnabled = false,
        })
        api.GetPage("posseSettings"):Update({
            name = "The Riders",
            type = "Persistent",
            privacy = { values = { "Closed", "Open" }, index = 2 },
            outfit = { values = { "None", "City", "Rugged" } },
            friendlyFire = { values = { "Off", "On" } },
            disbandVisible = false,
            abandonVisible = true,
        })
        api.GetPage("posseCreate"):Update({
            type = { values = { "Persistent", "Temporary" } },
            privacy = { values = { "Open", "Closed" } },
            friendlyFire = { values = { "On", "Off" } },
            camp = "Big Valley",
            name = "New Posse",
            nameEnabled = false,
            submitEnabled = false,
            fee = 2,
        })
    end)
    open(self.mock, "first")
end

function TestPlayerMenuPosse:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field.
---@param path string
---@return any
function TestPlayerMenuPosse:Read(path)
    return self.mock.get(path)
end

--- Sets keys of a page as "first".
---@param page string
---@param keys table
---@return boolean ok
function TestPlayerMenuPosse:Update(page, keys)
    return call(self.mock, "first", function(api)
        return api.GetPage(page):Update(keys)
    end)
end

--- Gets the last link the menu asked its flow for, as a hash.
---@return integer? link
function TestPlayerMenuPosse:LastLink()
    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions
    return transitions[#transitions]
end

--- Gets a link's hash as the flow gets it.
---@param link string
---@return integer
function TestPlayerMenuPosse:Link(link)
    return self.mock.u32(self.mock.joaat(link))
end

--- Posts a row's event: focused or selected, by the row's container.
---@param event string "ITEM_FOCUSED" or "ITEM_SELECTED".
---@param hash any The hash it sends.
---@param path string The row's container.
function TestPlayerMenuPosse:PostRow(event, hash, path)
    post(self.mock, { event = event, hash = hash, datastore = self:Read(path).id })
end

--- Posts a wrapper's or a fixed row's select event.
---@param hash string
function TestPlayerMenuPosse:Select(hash)
    post(self.mock, { event = "ITEM_SELECTED", hash = hash })
end

function TestPlayerMenuPosse:test_Set_refuses_posse_with_unknown_icon()
    local ok = self:Update("posses", { posses = { { id = 1, name = "A", icon = "boss" } } })

    lu.assertFalse(ok)
end

function TestPlayerMenuPosse:test_Set_refuses_unknown_landing()
    local ok = self:Update("posses", { landing = "camp" })

    lu.assertFalse(ok)
end

function TestPlayerMenuPosse:test_Set_refuses_panel_with_bad_picture()
    local ok = self:Update("posse", { details = { pictures = { "sadie" } } })

    lu.assertFalse(ok)
end

function TestPlayerMenuPosse:test_Set_refuses_fee_below_zero()
    local ok = self:Update("posseCreate", { fee = -1 })

    lu.assertFalse(ok)
end

function TestPlayerMenuPosse:test_writes_posse_list_header_and_empty_text()
    lu.assertEquals({
        self:Read("posse_select_data.subheader_raw_label"),
        self:Read("posse_select_data.subheader_nav_visible"),
        self:Read("posse_select_data.create_posse_enabled"),
        self:Read("posse_select_data.posse_list_empty_text"),
    }, { "Posses Nearby", true, false, "No posses nearby" })
end

function TestPlayerMenuPosse:test_writes_posse_rows()
    local row = "posse_select_data.Posse_Entry_Root_0."

    lu.assertEquals(#self:Read("posse_select_data.posse_collection").items, 3)
    lu.assertEquals({
        self:Read(row .. "dynamic_list_item_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_secondary_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_secondary_text_visible"),
        self:Read(row .. "dynamic_list_item_main_img_texture_dic"),
        self:Read(row .. "dynamic_list_item_main_img_texture"),
        self:Read(row .. "dynamic_list_item_main_img_visible"),
        self:Read(row .. "dynamic_list_item_tertiary_color"),
        self:Read(row .. "dynamic_list_item_link"),
    }, {
        "The Riders",
        "3/7",
        true,
        self.mock.joaat("overhead"),
        self.mock.joaat("overhead_leader"),
        true,
        self.mock.joaat("COLOR_BLUE"),
        self.mock.joaat("to_posse_options"),
    })
end

function TestPlayerMenuPosse:test_ticked_posse_row_hides_its_members()
    local row = "posse_select_data.Posse_Entry_Root_1."

    lu.assertTrue(self:Read(row .. "dynamic_list_item_end_img_visible"))
    lu.assertFalse(self:Read(row .. "dynamic_list_item_secondary_text_visible"))
    lu.assertFalse(self:Read(row .. "dynamic_list_item_main_img_visible"))
end

function TestPlayerMenuPosse:test_disabled_posse_row_has_no_link()
    lu.assertEquals(self:Read("posse_select_data.Posse_Entry_Root_2.dynamic_list_item_link"), 0)
end

function TestPlayerMenuPosse:test_focused_posse_shows_its_details()
    self:PostRow("ITEM_FOCUSED", 0x11C818C4, "posse_select_data.Posse_Entry_Root_0")
    local panel = "posse_general_data.posse_description_panel."

    lu.assertEquals({
        self:Read(panel .. "dynamic_list_item_visible"),
        self:Read(panel .. "posse_leader_name_rawtext"),
        self:Read(panel .. "posse_reputation_rawtext"),
        self:Read(panel .. "posse_type_rawtext"),
        self:Read(panel .. "posse_privacy_rawtext"),
        self:Read(panel .. "posse_hostility_level_secondary_color"),
        #self:Read(panel .. "posse_pedshot_collection").items,
        self:Read(panel .. "Posse_Member_Pedshot_1.dynamic_list_item_main_img_texture"),
    }, {
        true,
        "Sadie",
        "Well Known",
        "Persistent",
        "Low",
        self.mock.joaat("COLOR_GREEN"),
        2,
        self.mock.joaat("charles"),
    })
end

function TestPlayerMenuPosse:test_focused_posse_without_details_hides_the_panel()
    self:PostRow("ITEM_FOCUSED", 0x11C818C4, "posse_select_data.Posse_Entry_Root_1")

    lu.assertFalse(self:Read("posse_general_data.posse_description_panel.dynamic_list_item_visible"))
end

function TestPlayerMenuPosse:test_selected_posse_sends_its_id()
    self:PostRow("ITEM_SELECTED", 0x11C818C4, "posse_select_data.Posse_Entry_Root_0")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "posses", "posse", "riders" })
end

function TestPlayerMenuPosse:test_posse_row_lands_on_list_with_posses()
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_SCRIPT_EVENT")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals(self:LastLink(), self:Link("to_posse_list"))
    lu.assertEquals({ event.page, event.item, event.landing }, { "posses", "open", "list" })
end

function TestPlayerMenuPosse:test_posse_row_lands_on_empty_page_without_posses()
    self:Update("posses", { posses = {} })
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_SCRIPT_EVENT")

    lu.assertEquals(self:LastLink(), self:Link("to_posse_list_empty"))
end

function TestPlayerMenuPosse:test_posse_row_lands_where_landing_says()
    self:Update("posses", { landing = "options" })
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_SCRIPT_EVENT")

    lu.assertEquals(self:LastLink(), self:Link("to_posse_options"))
end

function TestPlayerMenuPosse:test_Set_refuses_unknown_quit_alert()
    local ok = self:Update("main", { quitAlert = "leader" })

    lu.assertFalse(ok)
end

function TestPlayerMenuPosse:test_quit_prompt_asks_solo_alert_by_default()
    self:Select("PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals(self:LastLink(), self:Link("to_verify_exit_solo"))
    lu.assertEquals({ event.page, event.item, event.alert }, { "main", "quitPrompt", "solo" })
end

function TestPlayerMenuPosse:test_quit_prompt_asks_posse_alert_when_quitAlert_says()
    self:Update("main", { quitAlert = "posseMember" })
    self:Select("PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals(self:LastLink(), self:Link("to_verify_exit_posse_member"))
    lu.assertEquals(event.alert, "posseMember")
end

function TestPlayerMenuPosse:test_quit_prompt_asks_solo_alert_again_once_unset()
    self:Update("main", { quitAlert = "posseMember" })
    call(self.mock, "first", function(api)
        return api.GetPage("main"):Update({ quitAlert = api.unset })
    end)
    self:Select("PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN")

    lu.assertEquals(self:LastLink(), self:Link("to_verify_exit_solo"))
end

function TestPlayerMenuPosse:test_options_wrapper_moves_flow_on()
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals(self:LastLink(), self:Link("next"))
    lu.assertEquals({ event.page, event.item }, { "posse", "open" })
end

function TestPlayerMenuPosse:test_options_back_returns_to_list_it_came_from()
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_SCRIPT_EVENT")
    self:PostRow("ITEM_SELECTED", 0x11C818C4, "posse_select_data.Posse_Entry_Root_0")
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_BACKOUT_EVENT")

    lu.assertEquals(self:LastLink(), self:Link("to_posse_list"))
end

function TestPlayerMenuPosse:test_options_back_returns_to_root_without_list()
    self:Update("posses", { landing = "options" })
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_SCRIPT_EVENT")
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_BACKOUT_EVENT")

    lu.assertEquals(self:LastLink(), self:Link("to_player_menu"))
end

function TestPlayerMenuPosse:test_form_a_posse_prompt_opens_create_page()
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_CREATE_ENTER_EVENT")

    lu.assertEquals(self:LastLink(), self:Link("to_posse_create"))
    lu.assertEquals(getLast(self.mock, "first", "select").item, "create")
end

function TestPlayerMenuPosse:test_create_page_back_moves_flow_on()
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_CREATE_EXIT_EVENT")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals(self:LastLink(), self:Link("next"))
    lu.assertEquals({ event.page, event.item }, { "posseCreate", "back" })
end

function TestPlayerMenuPosse:test_writes_posse_options_header_count_and_details()
    lu.assertEquals({
        self:Read("posse_options_data.subheader_raw_label"),
        self:Read("posse_options_data.subheader_nav_visible"),
        self:Read("posse_general_data.posse_member_count_text"),
        self:Read("posse_options_data.posse_description_panel.posse_leader_name_rawtext"),
        #self:Read("posse_options_data.posse_description_panel.posse_pedshot_collection").items,
    }, { "The Riders", true, "3/7", "Sadie", 2 })
end

function TestPlayerMenuPosse:test_writes_every_posse_option_row()
    local missing = {}
    for _, row in ipairs({
        "posse_join",
        "posse_activate",
        "posse_activate_m",
        "posse_versus",
        "posse_settings",
        "posse_invite",
        "posse_leave",
        "posse_stand_down",
    }) do
        if self:Read("posse_options_data." .. row .. ".dynamic_list_item_visible") == nil then
            missing[#missing + 1] = row
        end
    end

    lu.assertEquals(missing, {})
end

function TestPlayerMenuPosse:test_posse_option_rows_show_as_set()
    lu.assertTrue(self:Read("posse_options_data.posse_join.dynamic_list_item_visible"))
    lu.assertFalse(self:Read("posse_options_data.posse_leave.dynamic_list_item_enabled"))
    lu.assertFalse(self:Read("posse_options_data.posse_stand_down.dynamic_list_item_visible"))
end

function TestPlayerMenuPosse:test_posse_option_row_sends_select()
    self:Select("PLAYER_MENU_VIEW_POSSE_JOIN_EVENT")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "posse", "join" })
end

--- Counts the select events "first" got about a page's item.
---@param page string
---@param item string
---@return integer count
function TestPlayerMenuPosse:CountSelects(page, item)
    local count = 0
    for _, entry in ipairs(self.mock.events.first) do
        if entry.name == "select" and entry.data.page == page and entry.data.item == item then
            count = count + 1
        end
    end

    return count
end

function TestPlayerMenuPosse:test_hiding_focused_row_builds_options_again()
    post(self.mock, { event = "ITEM_FOCUSED", hash = "PLAYER_MENU_VIEW_POSSE_JOIN_EVENT" })
    self:Update("posse", { joinVisible = false })

    lu.assertEquals(self:LastLink(), self:Link("to_refresh"))
end

function TestPlayerMenuPosse:test_hiding_selected_row_builds_options_again()
    self:Select("PLAYER_MENU_VIEW_POSSE_JOIN_EVENT")
    self:Update("posse", { joinVisible = false, abandonVisible = true })

    lu.assertEquals(self:LastLink(), self:Link("to_refresh"))
end

function TestPlayerMenuPosse:test_hiding_focused_row_asks_one_refresh()
    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions
    self:Select("PLAYER_MENU_VIEW_POSSE_JOIN_EVENT")
    local before = #transitions
    self:Update("posse", { joinVisible = false })
    self:Update("posse", { joinVisible = true })
    self:Update("posse", { joinVisible = false })

    lu.assertEquals(#transitions - before, 1)
end

function TestPlayerMenuPosse:test_refreshed_options_move_on_without_second_open()
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT")
    self:Select("PLAYER_MENU_VIEW_POSSE_JOIN_EVENT")
    self:Update("posse", { joinVisible = false })
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT")

    lu.assertEquals(self:LastLink(), self:Link("next"))
    lu.assertEquals(self:CountSelects("posse", "open"), 1)
end

function TestPlayerMenuPosse:test_wrapper_after_refresh_sends_open()
    self:Select("PLAYER_MENU_VIEW_POSSE_JOIN_EVENT")
    self:Update("posse", { joinVisible = false })
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT")
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT")

    lu.assertEquals(self:CountSelects("posse", "open"), 1)
end

function TestPlayerMenuPosse:test_hiding_other_row_keeps_screen()
    self:Select("PLAYER_MENU_VIEW_POSSE_JOIN_EVENT")
    self:Update("posse", { versusVisible = false })

    lu.assertNotEquals(self:LastLink(), self:Link("to_refresh"))
end

function TestPlayerMenuPosse:test_hiding_row_after_focus_left_keeps_screen()
    post(self.mock, { event = "ITEM_FOCUSED", hash = "PLAYER_MENU_VIEW_POSSE_JOIN_EVENT" })
    post(self.mock, { event = "ITEM_UNFOCUSED", hash = "PLAYER_MENU_VIEW_POSSE_JOIN_EVENT" })
    self:Update("posse", { joinVisible = false })

    lu.assertNotEquals(self:LastLink(), self:Link("to_refresh"))
end

function TestPlayerMenuPosse:test_hiding_row_after_focus_moved_keeps_screen()
    post(self.mock, { event = "ITEM_FOCUSED", hash = "PLAYER_MENU_VIEW_POSSE_JOIN_EVENT" })
    post(self.mock, { event = "ITEM_FOCUSED", hash = "PLAYER_MENU_VIEW_POSSE_VERSUS_EVENT" })
    self:Update("posse", { joinVisible = false })

    lu.assertNotEquals(self:LastLink(), self:Link("to_refresh"))
end

function TestPlayerMenuPosse:test_hiding_focused_settings_row_keeps_screen()
    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions
    self:Select("PLAYER_MENU_POSSE_SETTINGS_DISBAND_POSSE_EVENT")
    local before = #transitions
    self:Update("posseSettings", { disbandVisible = false })

    lu.assertEquals(#transitions, before)
end

function TestPlayerMenuPosse:test_reopened_menu_forgets_focused_row()
    self:Select("PLAYER_MENU_VIEW_POSSE_JOIN_EVENT")
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(30)
    open(self.mock, "first")
    self:Update("posse", { joinVisible = false })

    lu.assertNotEquals(self:LastLink(), self:Link("to_refresh"))
end

function TestPlayerMenuPosse:test_members_row_shows_members_and_their_header()
    self:Select("PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_MEMBERS")

    lu.assertEquals(#self:Read("player_data.player_collection").items, 2)
    lu.assertEquals(self:Read("player_data.Player_List_Entry_1.dynamic_list_item_raw_text_entry"), "Arthur")
    lu.assertEquals(readLabel(self.mock, "posse_general_data.posse_subheader_label"), "Members")
end

function TestPlayerMenuPosse:test_focused_member_shows_member_panel()
    self:Select("PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_MEMBERS")
    self:PostRow("ITEM_FOCUSED", 0x0F0D84B7, "player_data.Player_List_Entry_0")
    local panel = "posse_player_data.posse_member_description_panel."

    lu.assertEquals({
        self:Read(panel .. "dynamic_list_item_visible"),
        self:Read(panel .. "posse_position_rawtext"),
        self:Read(panel .. "posse_reputation_rawtext"),
        self:Read(panel .. "posse_hostility_rawtext"),
        self:Read(panel .. "posse_hostility_level_secondary_color"),
    }, { true, "Leader", "Well Known", "Low", self.mock.joaat("COLOR_GREEN") })
end

function TestPlayerMenuPosse:test_selected_member_sends_member_and_fills_sub_header()
    self:Select("PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_MEMBERS")
    self.mock.GetApp("player_menu").activity = self.mock.u32(self.mock.joaat("pm_posse_options"))
    self.mock.ticks(2)
    self:PostRow("ITEM_SELECTED", 0x0F0D84B7, "player_data.Player_List_Entry_1")
    self.mock.GetApp("player_menu").activity = self.mock.u32(self.mock.joaat("pm_player_options"))
    self.mock.ticks(2)

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "posse", "member", 11 })
    lu.assertEquals(self:Read("player_menu_data.player_sub_header.dynamic_list_item_raw_text_entry"), "Arthur")
end

function TestPlayerMenuPosse:test_invite_row_shows_the_players_again()
    self:Select("PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_MEMBERS")
    self:Select("PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_PLAYER_INVITE")

    lu.assertEquals(self:Read("player_data.Player_List_Entry_1.dynamic_list_item_raw_text_entry"), "Charles")
    lu.assertEquals(readLabel(self.mock, "posse_general_data.posse_subheader_label"), "All Players")
end

function TestPlayerMenuPosse:test_writes_versus_modes()
    local row = "posse_versus_data.Posse_Versus_Root_1."

    lu.assertEquals(#self:Read("posse_versus_data.posse_versus_collection").items, 2)
    lu.assertEquals({
        self:Read("posse_versus_data.Posse_Versus_Root_0.dynamic_list_item_select_hash"),
        self:Read(row .. "dynamic_list_item_select_hash"),
        self:Read(row .. "dynamic_list_item_raw_text_entry"),
        self:Read(row .. "posse_versus_content_type"),
    }, { 0x3111D25C, 0x538A2EAA, "Versus", 1 })
end

function TestPlayerMenuPosse:test_infighting_mode_links_team_infighting()
    lu.assertEquals({
        self:Read("posse_versus_data.Posse_Versus_Root_0.dynamic_list_item_link"),
        self:Read("posse_versus_data.Posse_Versus_Root_1.dynamic_list_item_link"),
    }, { self.mock.joaat("to_versus_infighting"), 0 })
end

function TestPlayerMenuPosse:test_Set_refuses_infighting_that_is_no_boolean()
    lu.assertFalse(self:Update("posse", {
        modes = { { id = 1, label = "A", infighting = "yes" } },
    }))
end

--- Shows a screen as the app's activity and runs two frames.
---@param screen string
function TestPlayerMenuPosse:ShowScreen(screen)
    self.mock.GetApp("player_menu").activity = self.mock.u32(self.mock.joaat(screen))
    self.mock.ticks(2)
end

function TestPlayerMenuPosse:test_team_infighting_shows_members_and_change_team()
    self.mock.globals.AddTextEntry("NM_MW_POSSE_VERSUS_CHANGE_TEAM", "Change Team")
    self:ShowScreen("pm_posse_versus")
    self:ShowScreen("pm_posse_versus_infighting")

    lu.assertEquals({
        self:Read("player_data.Player_List_Entry_1.dynamic_list_item_raw_text_entry"),
        self:Read("players_pages.dynamic_list_item_prompt_dpad_left_right_text"),
        self:Read("players_pages.dynamic_list_item_prompt_dpad_left_right_visible"),
        self:Read("players_pages.dynamic_list_item_select_dpad_left_right_select_hash"),
    }, {
        "Arthur",
        "Change Team",
        true,
        self.mock.joaat("PLAYER_MENU_POSSE_VERSUS_INFIGHTING_SWAP_TEAM_EVENT"),
    })
end

function TestPlayerMenuPosse:test_change_team_disabled_hides_its_prompt()
    self:Update("posse", { changeTeamEnabled = false })
    self:ShowScreen("pm_posse_versus_infighting")

    lu.assertEquals({
        self:Read("players_pages.dynamic_list_item_prompt_dpad_left_right_enabled"),
        self:Read("players_pages.dynamic_list_item_prompt_dpad_left_right_visible"),
    }, { false, false })
end

function TestPlayerMenuPosse:test_leaving_team_infighting_gives_players_prompt_back()
    self:Update("players", { filterPrompt = "Filter", filterPromptVisible = true })
    self:ShowScreen("pm_posse_versus_infighting")
    self:ShowScreen("pm_players")

    lu.assertEquals({
        self:Read("players_pages.dynamic_list_item_prompt_dpad_left_right_text"),
        self:Read("players_pages.dynamic_list_item_select_dpad_left_right_select_hash"),
    }, { "Filter", 0x89016CD2 - 0x100000000 })
end

function TestPlayerMenuPosse:test_swap_team_sends_its_event()
    self:Select("PLAYER_MENU_POSSE_VERSUS_INFIGHTING_SWAP_TEAM_EVENT")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "posse", "swapTeam" })
end

function TestPlayerMenuPosse:test_writes_member_positions()
    local row = "posse_player_data.Posse_Position_Root_0."
    local items = self:Read("posse_player_data.posse_player_and_text_collection").items

    lu.assertEquals({
        #items,
        items[1].template,
        self:Read(row .. "dynamic_list_item_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_secondary_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_secondary_text_visible"),
        self:Read(row .. "dynamic_list_item_main_color"),
        self:Read("posse_player_data.Posse_Position_Root_1.dynamic_list_item_enabled"),
        self:Read("posse_player_data.Posse_Position_Root_1.dynamic_list_item_secondary_text_visible"),
        self:Read("posse_member_positions_data.promote_enabled"),
        self:Read("posse_member_positions_data.demote_enabled"),
    }, {
        2,
        "pm_dynamic_player_entry_and_text",
        "Sadie",
        "Leader",
        true,
        self.mock.joaat("COLOR_POSSE_ALLY"),
        false,
        false,
        true,
        false,
    })
end

function TestPlayerMenuPosse:test_promote_names_the_focused_member()
    self:PostRow("ITEM_FOCUSED", "PLAYER_MENU_POSSE_MEMBER_POSITION_SELECT_EVENT", "posse_player_data.Posse_Position_Root_0")
    self:Select("PLAYER_MENU_PLAYER_OPTIONS_PROMOTE_PLAYER_DEPUTY_EVENT")
    local promote = getLast(self.mock, "first", "select")
    self:Select("PLAYER_MENU_PLAYER_OPTIONS_DEMOTE_PLAYER_MEMBER_EVENT")
    local demote = getLast(self.mock, "first", "select")

    lu.assertEquals({
        promote.item,
        promote.id,
        demote.item,
        demote.id,
    }, {
        "promote",
        7,
        "demote",
        7,
    })
end

function TestPlayerMenuPosse:test_Show_positions_from_posse_settings_takes_its_link()
    self:ShowScreen("pm_posse_settings")
    local ok = call(self.mock, "first", function(api)
        return api.Show("positions")
    end)

    lu.assertEquals({ ok, self:LastLink() }, { true, self:Link("to_posse_member_positions") })
end

function TestPlayerMenuPosse:test_Show_vehicle_specialty_from_vehicle_stables_takes_its_link()
    self:ShowScreen("pm_stable_vehicles")
    local ok = call(self.mock, "first", function(api)
        return api.Show("vehicleSpecialty")
    end)

    lu.assertEquals({ ok, self:LastLink() }, { true, self:Link("to_specialty") })
end

function TestPlayerMenuPosse:test_Show_refuses_from_another_screen()
    self:ShowScreen("pm_posse_options")
    local results = call(self.mock, "first", function(api)
        return { api.Show("positions") }
    end)

    lu.assertEquals(results, { false, "from" })
end

function TestPlayerMenuPosse:test_Show_refuses_unknown_screen()
    local results = call(self.mock, "first", function(api)
        return { api.Show("hierarchy") }
    end)

    lu.assertEquals(results, { false, "screen" })
end

function TestPlayerMenuPosse:test_Show_refuses_menu_of_another_resource()
    self:ShowScreen("pm_posse_settings")
    local results = call(self.mock, "second", function(api)
        return { api.Show("positions") }
    end)

    lu.assertEquals(results, { false, "owner" })
end

function TestPlayerMenuPosse:test_Show_refuses_closed_menu()
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(30)
    local results = call(self.mock, "first", function(api)
        return { api.Show("positions") }
    end)

    lu.assertEquals(results, { false, "closed" })
end

function TestPlayerMenuPosse:test_selected_mode_sends_its_id()
    self:PostRow("ITEM_SELECTED", 0x3111D25C, "posse_versus_data.Posse_Versus_Root_0")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "posse", "mode", "infighting" })
end

function TestPlayerMenuPosse:test_writes_posse_settings()
    lu.assertEquals({
        self:Read("posse_settings_data.posse_posse_name_raw_text"),
        self:Read("player_menu_data.posse_title_name"),
        self.mock.globals.GetStringFromHashKey(self:Read("posse_settings_data.posse_type_text")),
        readStepper(self.mock, "posse_settings_data.posse_privacy_stepper"),
        self:Read("posse_settings_data.posse_privacy_stepper.dynamic_list_item_option_stepper_current_index"),
        #readStepper(self.mock, "posse_settings_data.posse_outfit_stepper"),
        #readStepper(self.mock, "posse_settings_data.posse_ff_stepper"),
    }, { "The Riders", "The Riders", "Persistent", { "Closed", "Open" }, 1, 3, 2 })
end

function TestPlayerMenuPosse:test_posse_settings_rows_show_as_set()
    lu.assertFalse(self:Read("posse_settings_data.posse_disband.dynamic_list_item_visible"))
    lu.assertTrue(self:Read("posse_settings_data.posse_abandon.dynamic_list_item_visible"))
    lu.assertTrue(self:Read("posse_settings_data.posse_camp.dynamic_list_item_enabled"))
    lu.assertTrue(self:Read("posse_settings_data.posse_name.dynamic_list_item_visible"))
end

function TestPlayerMenuPosse:test_turned_settings_stepper_sends_change()
    local path = "posse_settings_data.posse_privacy_stepper"
    self.mock.set(path .. ".dynamic_list_item_option_stepper_current_index", 0)
    post(self.mock, { event = self.mock.u32(STEPPER_CHANGED), datastore = self:Read(path).id })

    local event = getLast(self.mock, "first", "change")

    lu.assertEquals({
        event.page,
        event.key,
        event.index,
        event.value,
    }, {
        "posseSettings",
        "privacy",
        1,
        "Closed",
    })
end

function TestPlayerMenuPosse:test_writes_create_page()
    lu.assertEquals({
        #readStepper(self.mock, "posse_create_data.posse_persistence_stepper"),
        #readStepper(self.mock, "posse_create_data.posse_privacy_stepper"),
        #readStepper(self.mock, "posse_create_data.posse_friendly_fire_stepper"),
        self:Read("posse_create_data.posse_camp_text"),
        self:Read("posse_create_data.posse_camp_enabled"),
        self:Read("posse_create_data.posse_name_text"),
        self:Read("posse_create_data.posse_name_enabled"),
        self:Read("posse_create_data.posse_create_subbmit_enabled"),
        self:Read("posse_create_data.posse_create_subbmit_visible"),
    }, { 2, 2, 2, "Big Valley", true, "New Posse", false, false, true })
end

function TestPlayerMenuPosse:test_writes_fee_in_cents()
    lu.assertEquals({
        self:Read("posse_create_data.posse_create_cost_visible"),
        self:Read("posse_create_data.posse_create_cost_value"),
        self:Read("posse_create_data.posse_create_cost_value_visible"),
        self:Read("posse_create_data.posse_create_cost_text_visible"),
        self:Read("posse_create_data.posse_create_cost_enabled"),
    }, { true, 200, true, false, true })
end

function TestPlayerMenuPosse:test_writes_text_fee()
    self:Update("posseCreate", { fee = "Free" })

    lu.assertEquals({
        self.mock.globals.GetStringFromHashKey(self:Read("posse_create_data.posse_create_cost_text")),
        self:Read("posse_create_data.posse_create_cost_text_visible"),
        self:Read("posse_create_data.posse_create_cost_value_visible"),
    }, { "Free", true, false })
end

function TestPlayerMenuPosse:test_no_fee_hides_it()
    self:Update("posseCreate", { fee = call(self.mock, "first", function(api)
        return api.unset
    end) })

    lu.assertFalse(self:Read("posse_create_data.posse_create_cost_visible"))
end

function TestPlayerMenuPosse:test_create_rows_send_select()
    self:Select("PLAYER_MENU_POSSE_SELECTION_EVENT_CREATE_POSSE")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "posseCreate", "submit" })
end

function TestPlayerMenuPosse:test_selected_player_shows_their_posse()
    self:Select("PLAYER_MENU_PLAYERS_ROOT_SCRIPT_EVENT")
    self:PostRow("ITEM_SELECTED", 0x0F0D84B7, "player_data.Player_List_Entry_0")

    lu.assertEquals(self:Read("posse_general_data.posse_description_panel.posse_type_rawtext"), "Persistent")
end

function TestPlayerMenuPosse:test_view_posse_opens_the_posse_options()
    self:Select("PLAYER_MENU_PLAYERS_ROOT_SCRIPT_EVENT")
    self:PostRow("ITEM_SELECTED", 0x0F0D84B7, "player_data.Player_List_Entry_0")
    self:Select("PLAYER_MENU_PLAYER_OPTIONS_POSSE_OPTIONS_SELECT_EVENT")
    local viewPosse = getLast(self.mock, "first", "select")
    self:Select("PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT")
    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions

    lu.assertTrue(self:Read("player_options_data.viewPosse.dynamic_list_item_enabled"))
    lu.assertEquals({
        viewPosse.page,
        viewPosse.item,
        viewPosse.player,
    }, {
        "playerOptions",
        "openPosse",
        7,
    })
    lu.assertEquals({
        transitions[#transitions - 1],
        transitions[#transitions],
    }, {
        self:Link("next"),
        self:Link("next"),
    })
    lu.assertEquals(getLast(self.mock, "first", "select").page, "posse")
end

TestPlayerMenuMissions = {}

function TestPlayerMenuMissions:setUp()
    self.mock = startMenu()
    call(self.mock, "first", function(api)
        api.GetPage("moonshine"):Update({
            title = "Moonshine Shacks",
            titleArrows = true,
            locations = {
                { id = "lemoyne", label = "Lemoyne", checked = true },
                { id = "roanoke", label = "Roanoke" },
            },
            image = { "menu_camp_textures", "camp_district_roanoke" },
            price = { gold = 25 },
        })
        api.GetPage("telegrams"):Set("playlists", {
            { id = "featured", title = "Featured", description = "This week's telegrams." },
            { id = "old", title = "Old Telegrams", enabled = false },
        })
        api.GetPage("cloudDrop"):Update({
            title = "Telegram Missions",
            missions = {
                {
                    id = "jake",
                    title = "A Bad Lot",
                    subtitle = "Easy",
                    image = { "inventory_items_mp", "folder_letters_cloud" },
                    done = true,
                    details = {
                        title = "A Bad Lot",
                        image = { "pausemenu_textures", "jake" },
                        text = "Find Jake.",
                    },
                },
                { id = "abe", title = "Abe's Feud", timed = true, enabled = false },
            },
            description = "Telegrams from the post office",
            detailsEnabled = false,
        })
        api.GetPage("animalSightings"):Update({
            sightings = {
                {
                    id = "bear",
                    title = "Legendary Bear",
                    subtitle = "Roanoke",
                    location = "ROANOKE_RIDGE",
                },
                { id = "elk", title = "Legendary Elk" },
            },
            location = "BIG_VALLEY",
            hideoutEnabled = true,
        })
        api.GetPage("bountyReplay"):Update({
            title = "Legendary Bounties",
            bounties = {
                { id = "red", title = "Red Ben Clempson", mission = 12 },
                { id = "yukon", title = "Yukon Nik", mission = "yukon" },
            },
            difficulty = 3,
            description = "Replay a bounty",
        })
    end)
end

function TestPlayerMenuMissions:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field.
---@param path string
---@return any
function TestPlayerMenuMissions:Read(path)
    return self.mock.get(path)
end

--- Posts a row's event by the row's container.
---@param event string
---@param hash integer
---@param path string
function TestPlayerMenuMissions:PostRow(event, hash, path)
    post(self.mock, { event = event, hash = hash, datastore = self:Read(path).id })
end

--- Sets one key of a page as "first".
---@param page string
---@param key string
---@param value any
---@return boolean ok
function TestPlayerMenuMissions:Set(page, key, value)
    return call(self.mock, "first", function(api)
        return api.GetPage(page):Set(key, value)
    end)
end

function TestPlayerMenuMissions:test_Set_refuses_card_without_title()
    lu.assertFalse(self:Set("cloudDrop", "missions", { { id = 1 } }))
end

function TestPlayerMenuMissions:test_Set_refuses_six_stars()
    lu.assertFalse(self:Set("bountyReplay", "difficulty", 6))
end

function TestPlayerMenuMissions:test_Open_on_each_mission_page_launches_its_entry()
    local entries = {}
    for _, page in ipairs({
        "moonshine",
        "telegrams",
        "cloudDrop",
        "animalSightings",
        "bountyReplay",
    }) do
        open(self.mock, "first", { page = page })
        entries[#entries + 1] = self.mock.GetApp("player_menu").entry
        call(self.mock, "first", function(api)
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

function TestPlayerMenuMissions:test_moonshine_page_shows_its_header()
    open(self.mock, "first", { page = "moonshine" })

    lu.assertEquals(readLabel(self.mock, "posse_general_data.posse_subheader_label"), "Moonshine Shacks")
    lu.assertTrue(self:Read("posse_general_data.posse_subheader_nav_visible"))
end

function TestPlayerMenuMissions:test_writes_moonshine_locations_picture_and_price()
    open(self.mock, "first", { page = "moonshine" })
    local row = "moonshine_property_data.Moonshine_Location_Root_0."

    lu.assertEquals({
        #self:Read("moonshine_property_data.moonshine_property_collection").items,
        self:Read(row .. "dynamic_list_item_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_end_img_visible"),
        self:Read(row .. "dynamic_list_item_prompt_text"),
        self:Read("moonshine_property_data.moonshine_district_image_texture"),
        self:Read("moonshine_property_data.moonshine_district_image"),
        self:Read("moonshine_property_data.location_price_details.isGoldPrice"),
    }, {
        2,
        "Lemoyne",
        true,
        self.mock.joaat("IB_PURCHASE"),
        self.mock.joaat("menu_camp_textures"),
        self.mock.joaat("camp_district_roanoke"),
        true,
    })
end

function TestPlayerMenuMissions:test_selected_moonshine_location_sends_its_id()
    open(self.mock, "first", { page = "moonshine" })
    self:PostRow("ITEM_SELECTED", 0x0FFA9CF8, "moonshine_property_data.Moonshine_Location_Root_1")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "moonshine", "location", "roanoke" })
end

function TestPlayerMenuMissions:test_writes_telegram_missions()
    open(self.mock, "first", { page = "cloudDrop" })
    local row = "cloud_drop_mission_data.Cloud_Drop_Mission_0."

    lu.assertEquals({
        self:Read("cloud_drop_mission_data.cloud_drop_mission_main_sub_header_rawtext"),
        self:Read("cloud_drop_mission_data.cloud_drop_mission_main_sub_header"),
        self.mock.globals.GetStringFromHashKey(self:Read("cloud_drop_mission_data.cloud_drop_playlist_desc")),
        self:Read("cloud_drop_mission_data.player_options_prompt_details_enabled"),
        #self:Read("cloud_drop_mission_data.cloud_drop_mission_collection").items,
        self:Read(row .. "dynamic_list_item_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_secondary_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_main_img_texture"),
        self:Read(row .. "dynamic_list_item_overlay_tick_visible"),
        self:Read(row .. "dynamic_list_item_cloud_drop_mission_name"),
        self:Read(row .. "dynamic_list_item_select_hash"),
        self:Read("cloud_drop_mission_data.Cloud_Drop_Mission_1.dynamic_list_item_overlay_time_visible"),
    }, {
        "Telegram Missions",
        0,
        "Telegrams from the post office",
        false,
        2,
        "A Bad Lot",
        "Easy",
        self.mock.joaat("folder_letters_cloud"),
        true,
        "A Bad Lot",
        0x7FFAA6C0,
        true,
    })
end

function TestPlayerMenuMissions:test_focused_telegram_mission_fills_details()
    open(self.mock, "first", { page = "cloudDrop" })
    self:PostRow("ITEM_FOCUSED", 0xCADD03D1, "cloud_drop_mission_data.Cloud_Drop_Mission_0")
    local base = "cloud_drop_mission_data.cloud_drop_mission_details_"

    lu.assertEquals({
        readLabel(self.mock, base .. "sub_header"),
        self:Read(base .. "texture_dictionary"),
        self:Read(base .. "texture"),
        self:Read(base .. "descirption_0"),
    }, {
        "A Bad Lot",
        self.mock.joaat("pausemenu_textures"),
        self.mock.joaat("jake"),
        "Find Jake.",
    })
end

function TestPlayerMenuMissions:test_selected_telegram_mission_sends_its_id()
    open(self.mock, "first", { page = "cloudDrop" })
    self:PostRow("ITEM_SELECTED", 0x7FFAA6C0, "cloud_drop_mission_data.Cloud_Drop_Mission_0")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "cloudDrop", "mission", "jake" })
end

function TestPlayerMenuMissions:test_writes_telegram_playlists()
    open(self.mock, "first", { page = "telegrams" })
    local data = "cloud_drop_mission_data."
    local row = data .. "listItemDataContainer.listitem0."
    local disabled = data .. "listItemDataContainer.listitem1."

    lu.assertEquals({
        #self:Read(data .. "cloud_drop_mission_playlist_collection").items,
        self:Read(data .. "cloud_drop_mission_playlists_subheader"),
        self:Read(row .. "dynamic_list_item_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_mission_playlist_name"),
        self:Read(row .. "dynamic_list_item_mission_hash"),
        self:Read(row .. "dynamic_list_item_link"),
        self:Read(row .. "dynamic_list_item_select_hash"),
        self:Read(disabled .. "dynamic_list_item_mission_hash"),
        self:Read(disabled .. "dynamic_list_item_link"),
        self:Read(disabled .. "dynamic_list_item_enabled"),
    }, {
        2,
        0,
        "Featured",
        "Featured",
        0,
        0x27C232D1,
        0xE2DFBD4C,
        1,
        0,
        false,
    })
end

function TestPlayerMenuMissions:test_telegram_playlists_title_defaults_to_game_text()
    self.mock.globals.AddTextEntry("TELEGRAM_MENU_SUBH", "Telegrams")
    open(self.mock, "first", { page = "telegrams" })
    local title = self:Read("cloud_drop_mission_data.cloud_drop_mission_playlists_sub_header_rawtext")

    lu.assertEquals(self.mock.varText[title], "TELEGRAM_MENU_SUBH")
end

function TestPlayerMenuMissions:test_telegram_playlists_title_writes_own_text()
    self:Set("telegrams", "title", "Playlists")
    open(self.mock, "first", { page = "telegrams" })

    lu.assertEquals(self:Read("cloud_drop_mission_data.cloud_drop_mission_playlists_sub_header_rawtext"), "Playlists")
end

function TestPlayerMenuMissions:test_focused_telegram_playlist_shows_its_description()
    open(self.mock, "first", { page = "telegrams" })
    local data = "cloud_drop_mission_data."
    self:PostRow("ITEM_FOCUSED", 0xE2DFBD4C, data .. "listItemDataContainer.listitem0")
    local first = self:Read(data .. "telegram_playlist_desc")
    self:PostRow("ITEM_FOCUSED", 0xE2DFBD4C, data .. "listItemDataContainer.listitem1")

    lu.assertEquals({
        first,
        self:Read(data .. "telegram_playlist_desc"),
    }, {
        "This week's telegrams.",
        "",
    })
end

function TestPlayerMenuMissions:test_selected_telegram_playlist_sends_its_id()
    open(self.mock, "first", { page = "telegrams" })
    self:PostRow("ITEM_SELECTED", 0xE2DFBD4C, "cloud_drop_mission_data.listItemDataContainer.listitem0")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "telegrams", "playlist", "featured" })
end

function TestPlayerMenuMissions:test_writes_animal_sightings()
    open(self.mock, "first", { page = "animalSightings" })
    local row = "AnimalSightingMissions.listItemDataContainer.listItemData0."

    lu.assertEquals({
        #self:Read("AnimalSightingMissions.listItems").items,
        self:Read(row .. "dynamic_list_item_raw_text_entry"),
        self:Read(row .. "map_location"),
        self:Read("AnimalSightingMissions.listItemDataContainer.listItemData1.slot_idx"),
        self:Read("AnimalSightingMissions.locationTexture"),
        self:Read("AnimalSightingMissions.hideoutMissionPromptEnabled"),
    }, {
        2,
        "Legendary Bear",
        self.mock.joaat("ROANOKE_RIDGE"),
        1,
        self.mock.joaat("BIG_VALLEY"),
        true,
    })
end

function TestPlayerMenuMissions:test_hideout_prompt_sends_select()
    open(self.mock, "first", { page = "animalSightings" })
    post(self.mock, { event = "ITEM_SELECTED", hash = "LAUNCH_HIDEOUT_MISSION" })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "animalSightings", "hideout" })
end

function TestPlayerMenuMissions:test_writes_bounty_replays()
    open(self.mock, "first", { page = "bountyReplay" })
    local row = "BountyHunterReplayMenu.listItemDataContainer.listItemData"

    lu.assertEquals({
        #self:Read("BountyHunterReplayMenu.itemsList").items,
        self:Read(row .. "0.dynamic_list_item_raw_text_entry"),
        self:Read(row .. "0.dynamic_list_item_mission_hash"),
        self:Read(row .. "1.dynamic_list_item_mission_hash"),
        self:Read("BountyHunterReplayMenu.setDifficulty"),
        readLabel(self.mock, "BountyHunterReplayMenu.descriptionText"),
        readLabel(self.mock, "posse_general_data.posse_subheader_label"),
    }, {
        2,
        "Red Ben Clempson",
        12,
        self.mock.joaat("yukon"),
        3,
        "Replay a bounty",
        "Legendary Bounties",
    })
end

function TestPlayerMenuMissions:test_selected_bounty_sends_its_id()
    open(self.mock, "first", { page = "bountyReplay" })
    self:PostRow("ITEM_SELECTED", 0x1F48DB9B, "BountyHunterReplayMenu.listItemDataContainer.listItemData1")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "bountyReplay", "bounty", "yukon" })
end

TestPlayerMenuFreeRoam = {}

function TestPlayerMenuFreeRoam:setUp()
    self.mock = startMenu()
    self.mock.globals.AddTextEntry("GFH_MISSION_MENU__LAUNCH_MISSION", "Launch Mission")
    call(self.mock, "first", function(api)
        api.GetPage("gfhMissions"):Update({
            tabs = { "Free Roam", "Legendary" },
            missions = {
                {
                    id = "duel",
                    title = "Duel",
                    subtitle = "Free Roam Mission",
                    image = { "menu_textures", "mp_gun_for_hire_menu" },
                    mission = "duel",
                    description = "Settle a score.",
                    cost = 2,
                    affordable = false,
                },
                { id = "ring", title = "Ring", tab = 1, prompt = "Start" },
                {
                    id = "etta",
                    title = "Etta Doyle",
                    tab = 2,
                    description = "A legendary outlaw.",
                    cost = 15,
                },
            },
            difficulty = { values = { "Standard", "Hardcore", "Ruthless" } },
            detailsText = "Honor",
            detailsEnabled = true,
            detailsVisible = true,
            costText = "Cost",
        })
    end)
end

function TestPlayerMenuFreeRoam:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field of the page's container.
---@param field string
---@return any
function TestPlayerMenuFreeRoam:Read(field)
    return self.mock.get("gfh_missions_data." .. field)
end

--- Posts an event on the page's channel and runs two frames.
---@param event table
function TestPlayerMenuFreeRoam:Post(event)
    self.mock.PostUiEvent("GFH_MENU", event)
    self.mock.ticks(2)
end

--- Focuses a card by its row's index.
---@param index integer From 0.
function TestPlayerMenuFreeRoam:Focus(index)
    self:Post({
        event = "ITEM_FOCUSED",
        hash = 0xAF7DE645,
        datastore = self:Read("Gfh_Mission_" .. index).id,
    })
end

function TestPlayerMenuFreeRoam:test_Set_refuses_card_with_text_cost()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("gfhMissions"):Set("missions", {
            { id = 1, title = "Duel", cost = "two" },
        })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuFreeRoam:test_Open_launches_its_entry()
    open(self.mock, "first", { page = "gfhMissions" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_gfh_missions_menu")))
end

function TestPlayerMenuFreeRoam:test_writes_cards_of_first_tab_on_its_channel()
    open(self.mock, "first", { page = "gfhMissions" })

    lu.assertEquals({
        #self:Read("itemsList").items,
        self:Read("Gfh_Mission_0.dynamic_list_item_raw_text_entry"),
        self:Read("Gfh_Mission_0.dynamic_list_item_main_img_texture"),
        self:Read("Gfh_Mission_0.dynamic_list_item_event_channel_hash"),
        self:Read("Gfh_Mission_0.dynamic_list_item_select_hash"),
        self:Read("Gfh_Mission_0.dynamic_list_item_mission_hash"),
        self:Read("Gfh_Mission_0.dynamic_list_item_prompt_text_raw"),
        self:Read("Gfh_Mission_1.dynamic_list_item_prompt_text_raw"),
    }, {
        2,
        "Duel",
        self.mock.joaat("mp_gun_for_hire_menu"),
        self.mock.joaat("GFH_MENU"),
        0xAF7DE645,
        self.mock.joaat("duel"),
        "Launch Mission",
        "Start",
    })
end

function TestPlayerMenuFreeRoam:test_writes_tab_filter()
    open(self.mock, "first", { page = "gfhMissions" })

    lu.assertEquals({
        self:Read("filterCount"),
        self:Read("filterIndex"),
        readLabel(self.mock, "gfh_missions_data.filterLabel"),
    }, { 2, 0, "Free Roam" })
end

function TestPlayerMenuFreeRoam:test_turned_tab_shows_its_cards_and_sends_change()
    open(self.mock, "first", { page = "gfhMissions" })
    self.mock.set("gfh_missions_data.filterIndex", 1)
    self:Post({ event = 0xD4E9057D, hash = "GFH_MISSION_MENU_UI_FILTER_CHANGE_EVENT" })

    local event = getLast(self.mock, "first", "change")

    lu.assertEquals({
        #self:Read("itemsList").items,
        self:Read("Gfh_Mission_0.dynamic_list_item_raw_text_entry"),
        readLabel(self.mock, "gfh_missions_data.filterLabel"),
        event.page,
        event.key,
        event.index,
        event.value,
    }, { 1, "Etta Doyle", "Legendary", "gfhMissions", "tabs", 2, "Legendary" })
end

function TestPlayerMenuFreeRoam:test_focused_card_writes_its_descriptions_and_cost()
    open(self.mock, "first", { page = "gfhMissions" })
    self:Focus(0)

    lu.assertEquals({
        self:Read("item_description"),
        self:Read("item_desc_visible"),
        self:Read("item_description2"),
        self:Read("item_desc_visible2"),
        self:Read("currency_price"),
        self:Read("currency_price_visible"),
        self:Read("capitali_value_enabled"),
    }, { "Settle a score.", true, "Standard", true, 2, true, false })
end

function TestPlayerMenuFreeRoam:test_focused_card_without_cost_hides_it()
    open(self.mock, "first", { page = "gfhMissions" })
    self:Focus(1)

    lu.assertEquals({
        self:Read("item_desc_visible"),
        self:Read("currency_price_visible"),
        self:Read("capitali_value_enabled"),
    }, { false, false, true })
end

function TestPlayerMenuFreeRoam:test_writes_difficulty_and_details_prompts()
    open(self.mock, "first", { page = "gfhMissions" })

    lu.assertEquals({
        self:Read("dynamic_list_item_prompt_dpad_left_right_enabled"),
        self:Read("dynamic_list_item_prompt_dpad_left_right_visible"),
        self:Read("dynamic_list_item_prompt_dpad_left_right_text"),
        readLabel(self.mock, "gfh_missions_data.details_text"),
        self:Read("details_enabled"),
        self:Read("details_visible"),
        readLabel(self.mock, "gfh_missions_data.currency_text"),
    }, { true, true, self.mock.joaat("GFH_MISSION_MENU__DIFFICULTY"), "Honor", true, true, "Cost" })
end

function TestPlayerMenuFreeRoam:test_turned_difficulty_shows_it_and_sends_change()
    open(self.mock, "first", { page = "gfhMissions" })
    self:Focus(0)
    self:Post({
        event = STEPPER_CHANGED,
        intParam = -1,
        hash = "GFH_MISSION_MENU_UI_OPTION_STEPPER_EVENT_DIFFICULTY_CHANGED",
    })

    local event = getLast(self.mock, "first", "change")

    lu.assertEquals({
        self:Read("item_description2"),
        event.key,
        event.index,
        event.value,
        event.id,
    }, { "Ruthless", "difficulty", 3, "Ruthless", "duel" })
end

function TestPlayerMenuFreeRoam:test_selected_card_sends_its_id()
    open(self.mock, "first", { page = "gfhMissions" })
    self:Post({
        event = "ITEM_SELECTED",
        hash = 0xAF7DE645,
        datastore = self:Read("Gfh_Mission_1").id,
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "gfhMissions", "mission", "ring" })
end

function TestPlayerMenuFreeRoam:test_details_prompt_sends_focused_card()
    open(self.mock, "first", { page = "gfhMissions" })
    self:Focus(0)
    self:Post({ event = "ITEM_SELECTED", hash = "GFH_MISSION_MENU_UI_DETAILS" })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "gfhMissions", "details", "duel" })
end

TestPlayerMenuPostOffice = {}

function TestPlayerMenuPostOffice:setUp()
    self.mock = startMenu()
    self.mock.globals.AddTextEntry("IB_ACCEPT", "Accept")
    call(self.mock, "first", function(api)
        api.GetPage("postOffice"):Set("letters", {
            {
                id = "sadie",
                title = "A Word from Sadie",
                subtitle = "From Sadie Adler",
                image = { "menu_textures", "mp_gun_for_hire_menu" },
            },
            { id = "bank", title = "Statement", prompt = "Collect" },
        })
    end)
end

function TestPlayerMenuPostOffice:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field of the page's container.
---@param field string
---@return any
function TestPlayerMenuPostOffice:Read(field)
    return self.mock.get("post_office_data." .. field)
end

--- Posts a letter row's event and runs two frames.
---@param event string
---@param index integer The row, from 0.
function TestPlayerMenuPostOffice:PostRow(event, index)
    post(self.mock, {
        event = event,
        hash = "POST_OFFICE_LETTER_SELECT",
        datastore = self:Read("Post_Office_" .. index).id,
    })
end

function TestPlayerMenuPostOffice:test_Set_refuses_letter_without_title()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("postOffice"):Set("letters", { { id = 1 } })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuPostOffice:test_Open_launches_its_entry()
    open(self.mock, "first", { page = "postOffice" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_post_office")))
end

function TestPlayerMenuPostOffice:test_inserts_letters_as_hold_rows()
    open(self.mock, "first", { page = "postOffice" })

    local items = self:Read("post_office_collection").items

    lu.assertEquals({ #items, items[1].template, items[2].template }, {
        2,
        "pm_dynamic_large_image_and_stacked_text_with_hold",
        "pm_dynamic_large_image_and_stacked_text_with_hold",
    })
end

function TestPlayerMenuPostOffice:test_writes_letter_fields()
    open(self.mock, "first", { page = "postOffice" })

    lu.assertEquals({
        self:Read("Post_Office_0.dynamic_list_item_raw_text_entry"),
        self:Read("Post_Office_0.dynamic_list_item_secondary_raw_text_entry"),
        self:Read("Post_Office_0.dynamic_list_item_main_img_texture_dic"),
        self:Read("Post_Office_0.dynamic_list_item_main_img_texture"),
        self:Read("Post_Office_0.dynamic_list_item_select_hash"),
        self:Read("Post_Office_0.dynamic_list_item_event_channel_hash"),
    }, {
        "A Word from Sadie",
        "From Sadie Adler",
        self.mock.joaat("menu_textures"),
        self.mock.joaat("mp_gun_for_hire_menu"),
        self.mock.joaat("POST_OFFICE_LETTER_SELECT"),
        self.mock.joaat("PLAYER_MENU"),
    })
end

function TestPlayerMenuPostOffice:test_hold_prompt_is_letters_own_or_accept()
    open(self.mock, "first", { page = "postOffice" })

    lu.assertEquals({
        self:Read("Post_Office_0.dynamic_list_item_prompt_text_raw"),
        self:Read("Post_Office_1.dynamic_list_item_prompt_text_raw"),
    }, { "Accept", "Collect" })
end

function TestPlayerMenuPostOffice:test_empty_page_creates_the_list()
    call(self.mock, "first", function(api)
        api.GetPage("postOffice"):Set("letters", {})
    end)
    open(self.mock, "first", { page = "postOffice" })

    lu.assertEquals(#self:Read("post_office_collection").items, 0)
end

function TestPlayerMenuPostOffice:test_selected_letter_sends_its_id()
    open(self.mock, "first", { page = "postOffice" })
    self:PostRow("ITEM_SELECTED", 1)

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "postOffice", "letter", "bank" })
end

function TestPlayerMenuPostOffice:test_focused_letter_sends_its_id()
    open(self.mock, "first", { page = "postOffice" })
    self:PostRow("ITEM_FOCUSED", 0)

    local event = getLast(self.mock, "first", "focus")

    lu.assertEquals({ event.page, event.item, event.id }, { "postOffice", "letter", "sadie" })
end

function TestPlayerMenuPostOffice:test_removing_a_letter_rewrites_the_list()
    open(self.mock, "first", { page = "postOffice" })
    call(self.mock, "first", function(api)
        api.GetPage("postOffice"):Set("letters", { { id = "bank", title = "Statement" } })
    end)
    self.mock.ticks(2)

    lu.assertEquals({
        #self:Read("post_office_collection").items,
        self:Read("Post_Office_0.dynamic_list_item_raw_text_entry"),
    }, { 1, "Statement" })
end

function TestPlayerMenuPostOffice:test_emptying_the_list_unlists_its_rows()
    local clears = 0
    local clear = self.mock.globals.DatabindingClearBindingArray
    self.mock.globals.DatabindingClearBindingArray = function(...)
        clears = clears + 1
        return clear(...)
    end
    open(self.mock, "first", { page = "postOffice" })
    local before = clears
    call(self.mock, "first", function(api)
        api.GetPage("postOffice"):Set("letters", {})
    end)
    self.mock.ticks(2)

    lu.assertEquals({ #self:Read("post_office_collection").items, clears - before }, { 0, 0 })
end

function TestPlayerMenuPostOffice:test_letters_return_after_the_list_was_emptied()
    open(self.mock, "first", { page = "postOffice" })
    call(self.mock, "first", function(api)
        api.GetPage("postOffice"):Set("letters", {})
    end)
    self.mock.ticks(2)
    call(self.mock, "first", function(api)
        api.GetPage("postOffice"):Set("letters", { { id = "bank", title = "Statement" } })
    end)
    self.mock.ticks(2)

    lu.assertEquals({
        #self:Read("post_office_collection").items,
        self:Read("Post_Office_0.dynamic_list_item_raw_text_entry"),
    }, { 1, "Statement" })
end

TestPlayerMenuInvites = {}

-- The UI event kinds the invites tab filter sends
local TAB_DECREMENT <const> = 0xD4E9057D
local TAB_INCREMENT <const> = 0x29EB385C

function TestPlayerMenuInvites:setUp()
    self.mock = startMenu()
    self.mock.globals.AddTextEntry("IB_GAMERCARD", "View Profile")
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Update({
            invites = {
                {
                    id = "race",
                    title = "Valentine Sprint",
                    subtitle = "Race Invite",
                    image = { "blips_mp", "BLIP_MP_PLAYLIST_RACES", "COLOR_YELLOW" },
                    tab = { 1, 2 },
                    profile = true,
                    details = {
                        image = { "menu_camp_textures", "camp_district_heartlands" },
                        description = "A point to point race",
                        players = "3/8 Players",
                        from = "Sadie Adler",
                    },
                },
                {
                    id = "posse",
                    title = "The Riders",
                    tab = 3,
                    details = { title = "Posse Invite" },
                },
                { id = "bounty", title = "Legendary Bounty", enabled = false },
            },
        })
    end)
end

function TestPlayerMenuInvites:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field of the page's container.
---@param field string
---@return any
function TestPlayerMenuInvites:Read(field)
    return self.mock.get("invite_data." .. field)
end

--- Posts an invite row's event and runs two frames.
---@param event string
---@param index integer The row, from 0.
---@param hash string? The hash it sends: the details view's by default.
function TestPlayerMenuInvites:PostRow(event, index, hash)
    post(self.mock, {
        event = event,
        hash = hash or "PLAYER_MENU_INVITE_ITEM_VIEW_DETAILS",
        datastore = self:Read("Invite_Root_" .. index).id,
    })
end

--- Sets the invites tabs as the first consumer.
function TestPlayerMenuInvites:SetTabs()
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("tabs", { "All", "Game Invites", "Posse Invites" })
    end)
end

--- Gets the transitions the menu's state machine was asked for.
---@return integer[]
function TestPlayerMenuInvites:GetTransitions()
    return self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions
end

function TestPlayerMenuInvites:test_Set_refuses_invite_without_title()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("invites"):Set("invites", { { id = 1 } })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuInvites:test_Set_refuses_tab_that_is_no_number()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("invites"):Set("invites", {
            { id = 1, title = "Race", tab = { "game" } },
        })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuInvites:test_Set_refuses_details_with_bad_image()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("invites"):Set("invites", {
            { id = 1, title = "Race", details = { image = "camp" } },
        })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuInvites:test_Open_on_log_launches_single_player_entry()
    open(self.mock, "first", { page = "log" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("sp")))
end

function TestPlayerMenuInvites:test_log_opens_on_tasks_by_default()
    open(self.mock, "first", { page = "log" })

    lu.assertEquals(self.mock.get("player_menu_data.player_menu_root_filter_index"), 0)
end

function TestPlayerMenuInvites:test_log_tab_writes_its_index()
    call(self.mock, "first", function(api)
        api.GetPage("log"):Set("tab", "invites")
    end)
    open(self.mock, "first", { page = "log" })

    lu.assertEquals(self.mock.get("player_menu_data.player_menu_root_filter_index"), 3)
end

function TestPlayerMenuInvites:test_Set_refuses_unknown_log_tab()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("log"):Set("tab", 2)
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuInvites:test_log_writes_the_log_header()
    self.mock.globals.AddTextEntry("LOG_HEADER", "LOG")
    open(self.mock, "first", { page = "log" })

    lu.assertEquals(self.mock.varText[self.mock.get("player_menu_data.header_text")], "LOG_HEADER")
end

function TestPlayerMenuInvites:test_focused_invite_from_player_shows_view_profile()
    open(self.mock, "first", { page = "log" })
    self:PostRow("ITEM_FOCUSED", 0)
    local fromPlayer = self:Read("isLastFocusedInviteFromPlayer")
    self:PostRow("ITEM_FOCUSED", 1)

    lu.assertEquals({ fromPlayer, self:Read("isLastFocusedInviteFromPlayer") }, { true, false })
end

function TestPlayerMenuInvites:test_Open_launches_its_entry()
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_invites")))
end

function TestPlayerMenuInvites:test_Open_waits_for_row_and_details_pictures()
    local asked = {}
    local loaded = self.mock.globals.HasStreamedTxdLoaded
    self.mock.globals.HasStreamedTxdLoaded = function(dict)
        asked[dict] = true
        return loaded(dict)
    end
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({ asked.blips_mp, asked.menu_camp_textures }, { true, true })
end

function TestPlayerMenuInvites:test_Open_writes_the_invites_header()
    self.mock.globals.AddTextEntry("INVITES_HEADER", "INVITES")
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals(self.mock.varText[self.mock.get("player_menu_data.header_text")], "INVITES_HEADER")
end

function TestPlayerMenuInvites:test_inserts_invites_as_invite_rows()
    open(self.mock, "first", { page = "invites" })

    local items = self:Read("invite_collection").items

    lu.assertEquals({
        #items,
        items[1].template,
        items[3].template,
    }, {
        3,
        "pm_invite_item",
        "pm_invite_item",
    })
end

function TestPlayerMenuInvites:test_writes_invite_fields()
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({
        self:Read("Invite_Root_0.dynamic_list_item_enabled"),
        self:Read("Invite_Root_0.dynamic_list_item_visible"),
        self:Read("Invite_Root_0.dynamic_list_item_raw_text_entry"),
        self:Read("Invite_Root_0.dynamic_list_item_secondary_raw_text_entry"),
        self:Read("Invite_Root_0.dynamic_list_item_main_img_texture_dic"),
        self:Read("Invite_Root_0.dynamic_list_item_main_img_texture"),
        self:Read("Invite_Root_0.dynamic_list_item_tertiary_color"),
        self:Read("Invite_Root_0.dynamic_list_item_main_color"),
        self:Read("Invite_Root_0.dynamic_list_item_secondary_color"),
    }, {
        true,
        true,
        "Valentine Sprint",
        "Race Invite",
        self.mock.joaat("blips_mp"),
        self.mock.joaat("BLIP_MP_PLAYLIST_RACES"),
        self.mock.joaat("COLOR_YELLOW"),
        self.mock.joaat("COLOR_WHITE"),
        self.mock.joaat("COLOR_WHITE"),
    })
end

function TestPlayerMenuInvites:test_invite_without_extras_writes_blanks()
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({
        self:Read("Invite_Root_2.dynamic_list_item_enabled"),
        self:Read("Invite_Root_2.dynamic_list_item_secondary_raw_text_entry"),
        self:Read("Invite_Root_2.dynamic_list_item_main_img_texture_dic"),
        self:Read("Invite_Root_2.dynamic_list_item_tertiary_color"),
    }, { false, "", 0, self.mock.joaat("COLOR_WHITE") })
end

function TestPlayerMenuInvites:test_details_view_follows_the_details_card()
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({
        self:Read("Invite_Root_0.inviteSupportsDetailsView"),
        self:Read("Invite_Root_1.inviteSupportsDetailsView"),
        self:Read("Invite_Root_2.inviteSupportsDetailsView"),
    }, { true, true, false })
end

function TestPlayerMenuInvites:test_profile_prompt_follows_profile()
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({
        self:Read("Invite_Root_0.dynamic_list_item_prompt_r3_visible"),
        self:Read("Invite_Root_1.dynamic_list_item_prompt_r3_visible"),
        readLabel(self.mock, "invite_data.Invite_Root_0.dynamic_list_item_prompt_r3_text"),
    }, { true, false, "View Profile" })
end

function TestPlayerMenuInvites:test_writes_invite_count()
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals(self:Read("invite_count"), "3")
end

function TestPlayerMenuInvites:test_empty_page_creates_the_list_and_details()
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", {})
    end)
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({
        #self:Read("invite_collection").items,
        self:Read("invite_count"),
        self:Read("current_invite_details.title"),
        self:Read("current_invite_details.txd"),
    }, { 0, "0", "", 0 })
end

function TestPlayerMenuInvites:test_no_tabs_writes_no_filter()
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({
        self:Read("filterCount"),
        self:Read("filterIndex"),
        self:Read("filter"),
    }, {
        0,
        0,
        0,
    })
end

function TestPlayerMenuInvites:test_writes_tab_filter_and_first_tabs_invites()
    self:SetTabs()
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({
        self:Read("filterCount"),
        readLabel(self.mock, "invite_data.filter"),
        #self:Read("invite_collection").items,
        self:Read("invite_count"),
    }, { 3, "All", 2, "3" })
end

function TestPlayerMenuInvites:test_turned_tab_shows_its_invites_and_sends_change()
    self:SetTabs()
    open(self.mock, "first", { page = "invites" })
    post(self.mock, { event = TAB_DECREMENT, hash = "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT" })

    local event = getLast(self.mock, "first", "change")

    lu.assertEquals({
        #self:Read("invite_collection").items,
        self:Read("Invite_Root_0.dynamic_list_item_raw_text_entry"),
        readLabel(self.mock, "invite_data.filter"),
        self:Read("filterIndex"),
        event.page,
        event.key,
        event.index,
        event.value,
    }, { 2, "The Riders", "Posse Invites", 2, "invites", "tabs", 3, "Posse Invites" })
end

function TestPlayerMenuInvites:test_tab_turned_on_wraps_to_the_first()
    self:SetTabs()
    open(self.mock, "first", { page = "invites" })
    for _ = 1, 3 do
        post(self.mock, { event = TAB_INCREMENT, hash = "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT" })
    end

    lu.assertEquals(getLast(self.mock, "first", "change").index, 1)
end

function TestPlayerMenuInvites:test_tab_filter_without_tabs_sends_nothing()
    open(self.mock, "first", { page = "invites" })
    post(self.mock, { event = TAB_INCREMENT, hash = "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT" })

    lu.assertNil(getLast(self.mock, "first", "change"))
end

function TestPlayerMenuInvites:test_focused_invite_writes_its_details()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_FOCUSED", 0)

    lu.assertEquals({
        self:Read("current_invite_details.title"),
        self:Read("current_invite_details.txd"),
        self:Read("current_invite_details.texture"),
        self:Read("current_invite_details.description"),
        self:Read("current_invite_details.playerCount"),
        self:Read("current_invite_details.associatedGamertag"),
    }, {
        "Valentine Sprint",
        self.mock.joaat("menu_camp_textures"),
        self.mock.joaat("camp_district_heartlands"),
        "A point to point race",
        "3/8 Players",
        "Sadie Adler",
    })
end

function TestPlayerMenuInvites:test_details_title_is_the_cards_own()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_FOCUSED", 1)

    lu.assertEquals({
        self:Read("current_invite_details.title"),
        self:Read("current_invite_details.txd"),
        self:Read("current_invite_details.associatedGamertag"),
    }, { "Posse Invite", 0, "" })
end

function TestPlayerMenuInvites:test_focused_invite_sends_its_id()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_FOCUSED", 1)

    local event = getLast(self.mock, "first", "focus")

    lu.assertEquals({ event.page, event.item, event.id }, { "invites", "invite", "posse" })
end

function TestPlayerMenuInvites:test_view_sends_view_with_its_id()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_SELECTED", 0)

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "invites", "view", "race" })
end

function TestPlayerMenuInvites:test_select_without_details_sends_invite()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_SELECTED", 2, "PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT")

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "invites", "invite", "bounty" })
end

function TestPlayerMenuInvites:test_prompts_send_the_focused_invite()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_FOCUSED", 1)
    local sent = {}
    for _, hash in ipairs({
        "PLAYER_MENU_INVITE_ITEM_SELECTION_EVENT",
        "PLAYER_MENU_INVITE_ITEM_DELETION_EVENT",
        "PLAYER_MENU_INVITE_ITEM_R3_EVENT",
    }) do
        post(self.mock, { event = "ITEM_SELECTED", hash = hash })
        local event = getLast(self.mock, "first", "select")
        sent[#sent + 1] = ("%s %s %s"):format(event.page, event.item, event.id)
    end

    lu.assertEquals(sent, {
        "invites accept posse",
        "invites delete posse",
        "invites profile posse",
    })
end

function TestPlayerMenuInvites:test_removed_invite_on_details_screen_goes_back()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_SELECTED", 0)
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", { { id = "posse", title = "The Riders" } })
    end)
    self.mock.ticks(2)

    local transitions = self:GetTransitions()

    lu.assertEquals(transitions[#transitions], self.mock.u32(self.mock.joaat("back")))
end

function TestPlayerMenuInvites:test_declined_invite_does_not_go_back_twice()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_SELECTED", 0)
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_INVITE_ITEM_DELETION_EVENT",
        intParam = 2,
    })
    local before = #self:GetTransitions()
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", { { id = "posse", title = "The Riders" } })
    end)
    self.mock.ticks(2)

    lu.assertEquals(#self:GetTransitions(), before)
end

function TestPlayerMenuInvites:test_removed_invite_on_the_list_does_not_go_back()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_SELECTED", 0)
    self:PostRow("ITEM_FOCUSED", 0)
    local before = #self:GetTransitions()
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", { { id = "posse", title = "The Riders" } })
    end)
    self.mock.ticks(2)

    lu.assertEquals(#self:GetTransitions(), before)
end

function TestPlayerMenuInvites:test_list_waits_while_the_details_screen_shows()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_SELECTED", 0)
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", { { id = "posse", title = "The Riders" } })
    end)
    self.mock.ticks(2)

    lu.assertEquals({
        #self:Read("invite_collection").items,
        self:Read("invite_count"),
    }, { 3, "1" })
end

function TestPlayerMenuInvites:test_list_is_built_when_the_focus_comes_back()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_SELECTED", 0)
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", { { id = "posse", title = "The Riders" } })
    end)
    self.mock.ticks(2)
    self:PostRow("ITEM_FOCUSED", 1)

    lu.assertEquals({
        #self:Read("invite_collection").items,
        self:Read("Invite_Root_0.dynamic_list_item_raw_text_entry"),
    }, { 1, "The Riders" })
end

function TestPlayerMenuInvites:test_declined_invite_waits_for_the_list()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_SELECTED", 0)
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_INVITE_ITEM_DELETION_EVENT",
        intParam = 2,
    })
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", { { id = "posse", title = "The Riders" } })
    end)
    self.mock.ticks(2)
    local before = #self:Read("invite_collection").items
    self:PostRow("ITEM_FOCUSED", 0)

    lu.assertEquals({ before, #self:Read("invite_collection").items }, { 3, 1 })
end

function TestPlayerMenuInvites:test_deleted_invite_on_the_list_leaves_at_once()
    open(self.mock, "first", { page = "invites" })
    self:PostRow("ITEM_FOCUSED", 0)
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_INVITE_ITEM_DELETION_EVENT",
        intParam = 3,
    })
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", { { id = "posse", title = "The Riders" } })
    end)
    self.mock.ticks(2)

    lu.assertEquals(#self:Read("invite_collection").items, 1)
end

function TestPlayerMenuInvites:test_emptying_the_list_unlists_its_rows()
    open(self.mock, "first", { page = "invites" })
    call(self.mock, "first", function(api)
        api.GetPage("invites"):Set("invites", {})
    end)
    self.mock.ticks(2)

    lu.assertEquals({
        #self:Read("invite_collection").items,
        self:Read("invite_count"),
    }, {
        0,
        "0",
    })
end

function TestPlayerMenuInvites:test_close_forgets_the_tab_and_focus()
    self:SetTabs()
    open(self.mock, "first", { page = "invites" })
    post(self.mock, { event = TAB_INCREMENT, hash = "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT" })
    self:PostRow("ITEM_FOCUSED", 0)
    call(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(30)
    open(self.mock, "first", { page = "invites" })

    lu.assertEquals({
        readLabel(self.mock, "invite_data.filter"),
        self:Read("current_invite_details.title"),
    }, { "All", "" })
end

TestPlayerMenuMinigame = {}

function TestPlayerMenuMinigame:setUp()
    self.mock = startMenu()
    call(self.mock, "first", function(api)
        api.GetPage("minigame"):Update({
            title = "Poker",
            image = { "map_card_poker_valentine", "map_card_poker_valentine" },
            description = "Texas Hold'em at the saloon.",
            forced = true,
            buyIn = "Buy In $10.00",
            buyInVisible = false,
            buyInEnabled = false,
            publicBuyIn = "Join for $5.00",
            publicBuyInVisible = false,
            publicBuyInEnabled = true,
            privateVisible = false,
            privateEnabled = true,
        })
        api.GetPage("players"):Update({ players = { { id = 3, name = "Sadie" } } })
    end)
end

function TestPlayerMenuMinigame:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field of the page's container.
---@param field string
---@return any
function TestPlayerMenuMinigame:Read(field)
    return self.mock.get("minigame_data." .. field)
end

function TestPlayerMenuMinigame:test_Open_on_each_minigame_page_launches_its_entry()
    local entries = {}
    for _, page in ipairs({ "minigame", "minigameLanding", "minigameJoin" }) do
        open(self.mock, "first", { page = page })
        entries[#entries + 1] = self.mock.GetApp("player_menu").entry
        call(self.mock, "first", function(api)
            api.Close()
        end)
        self.mock.ticks(30)
    end

    lu.assertEquals(entries, {
        self.mock.u32(self.mock.joaat("mp_minigame")),
        self.mock.u32(self.mock.joaat("mp_minigame_landing")),
        self.mock.u32(self.mock.joaat("mp_minigame_jip_landing")),
    })
end

function TestPlayerMenuMinigame:test_writes_index_page()
    open(self.mock, "first", { page = "minigame" })

    lu.assertEquals({
        self:Read("minigame_sub_header_raw_text"),
        self:Read("minigame_ui_is_forced"),
        self:Read("minigame_game_buy_in_raw_text"),
        self:Read("minigame_game_buy_in_visible"),
        self:Read("minigame_game_buy_in_enabled"),
        self:Read("minigame_game_details_texture_dictionary"),
        self:Read("minigame_game_details_texture"),
        self.mock.globals.GetStringFromHashKey(self:Read("minigame_game_details_body_text")),
    }, {
        "Poker",
        true,
        "Buy In $10.00",
        false,
        false,
        self.mock.joaat("map_card_poker_valentine"),
        self.mock.joaat("map_card_poker_valentine"),
        "Texas Hold'em at the saloon.",
    })
end

function TestPlayerMenuMinigame:test_writes_landing_prompts()
    open(self.mock, "first", { page = "minigameLanding" })

    lu.assertEquals({
        self:Read("minigame_game_landing_public_buy_in_raw_text"),
        self:Read("minigame_game_landing_public_buy_in_visible"),
        self:Read("minigame_game_landing_public_buy_in_enabled"),
        self:Read("minigame_game_landing_private_visible"),
        self:Read("minigame_game_landing_private_enabled"),
    }, { "Join for $5.00", false, true, false, true })
end

function TestPlayerMenuMinigame:test_continue_moves_join_landing_on()
    open(self.mock, "first", { page = "minigameJoin" })
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_CONTINUE_FROM_JIP_EVENT",
    })

    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions
    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({
        transitions[#transitions],
        event.page,
        event.item,
    }, { self.mock.u32(self.mock.joaat("continue")), "minigame", "continue" })
end

function TestPlayerMenuMinigame:test_buy_in_prompt_sends_select()
    open(self.mock, "first", { page = "minigame" })
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_GAME_BUY_IN_EVENT",
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item }, { "minigame", "buyIn" })
end

function TestPlayerMenuMinigame:test_players_row_shows_players_list()
    open(self.mock, "first", { page = "minigame" })
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_PLAYERS_EVENT",
    })

    lu.assertEquals({
        #self.mock.get("player_data.player_collection").items,
        getLast(self.mock, "first", "select").item,
    }, { 1, "players" })
end

TestPlayerMenuStables = {}

function TestPlayerMenuStables:setUp()
    self.mock = startMenu()
    call(self.mock, "first", function(api)
        api.GetPage("horses"):Update({
            access = { values = { "Owner", "Posse", "Everyone" }, index = 2 },
            cargoAccess = { values = { "Owner", "Posse" } },
            leading = { values = { "No", "Yes" } },
            dismountEnabled = true,
            horses = {
                {
                    id = "buck",
                    name = "Buck",
                    subtitle = "Lv 4",
                    checked = true,
                    stats = {
                        speed = 6,
                        speedEquipment = 1,
                        speedCapacity = 8,
                        acceleration = 5,
                        accelerationEquipment = 12,
                        accelerationCapacity = 7,
                        handling = "Standard",
                        type = "Race",
                        breed = "Morgan",
                        coat = "Bay",
                        gender = "Male",
                        health = {
                            value = 0.5,
                            max = 7,
                            core = 12,
                            overpowered = true,
                            preview = { value = 0.8, core = 15 },
                        },
                        stamina = { value = 0, max = 6, core = 3 },
                        bonding = 3,
                    },
                },
                { id = "dusty", name = "Dusty", enabled = false, stats = { view = "info" } },
            },
            filter = "Owned Horses",
            filterIcons = true,
            name = "Buck",
            dismissEnabled = false,
            summary = "A fast horse",
            statsPromptVisible = false,
            statsPromptText = "Info",
            statsVisible = false,
        })
        api.GetPage("vehicles"):Update({
            access = { values = { "Owner", "Posse" } },
            vehicles = {
                {
                    id = "wagon",
                    name = "Hunting Wagon",
                    stats = {
                        maxSpeed = "Slow",
                        acceleration = "Fair",
                        steering = "Heavy",
                        description = "Carries pelts",
                    },
                },
            },
            filter = "Owned Wagons",
            filterIcons = true,
            name = "Hunting Wagon",
            dismissEnabled = false,
        })
    end)
    open(self.mock, "first")
end

function TestPlayerMenuStables:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one field.
---@param path string
---@return any
function TestPlayerMenuStables:Read(path)
    return self.mock.get(path)
end

--- Focuses a row of a stable list.
---@param hash integer
---@param path string
function TestPlayerMenuStables:Focus(hash, path)
    post(self.mock, { event = "ITEM_FOCUSED", hash = hash, datastore = self:Read(path).id })
end

function TestPlayerMenuStables:test_Set_refuses_horse_without_name()
    local ok = call(self.mock, "first", function(api)
        return api.GetPage("horses"):SetHorses({ { id = 1 } })
    end)

    lu.assertFalse(ok)
end

function TestPlayerMenuStables:test_writes_stable_steppers()
    lu.assertEquals({
        readStepper(self.mock, "stable_data.horse_access_options_root"),
        self:Read("stable_data.horse_access_options_root.dynamic_list_item_option_stepper_current_index"),
        #readStepper(self.mock, "stable_data.horse_cargo_access_options_root"),
        #readStepper(self.mock, "stable_data.allow_leading_root"),
        #readStepper(self.mock, "stable_data.vehicle_access_options_root"),
    }, { { "Owner", "Posse", "Everyone" }, 1, 2, 2, 2 })
end

function TestPlayerMenuStables:test_writes_stable_page_fields()
    lu.assertEquals({
        self:Read("stable_data.dismountEnabled"),
        self.mock.globals.GetStringFromHashKey(self:Read("stable_data.horse_filter_name")),
        self:Read("stable_data.horse_filter_icons_visible"),
        self:Read("stable_data.horse_name.value"),
        self:Read("stable_data.dismissHorseEnabled"),
        self:Read("stable_data.horseSummary"),
        self:Read("stable_data.dynamic_list_item_prompt_r3_visible"),
        readLabel(self.mock, "stable_data.dynamic_list_item_stats_info_toggle_prompt_text"),
        self:Read("stable_data.shop_stats_block_visible"),
        self.mock.globals.GetStringFromHashKey(self:Read("stable_data.vehicle_filter_name")),
        self:Read("stable_data.vehicle_filter_icons_visible"),
        self:Read("stable_data.vehicle_name.value"),
        self:Read("stable_data.dismissVehicleEnabled"),
    }, {
        true,
        "Owned Horses",
        true,
        "Buck",
        false,
        "A fast horse",
        false,
        "Info",
        false,
        "Owned Wagons",
        true,
        "Hunting Wagon",
        false,
    })
end

function TestPlayerMenuStables:test_writes_horse_rows()
    local row = "stable_data.horse_0."

    lu.assertEquals({
        #self:Read("stable_data.horseList").items,
        self:Read(row .. "dynamic_list_item_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_secondary_raw_text_entry"),
        self:Read(row .. "dynamic_list_item_end_img_visible"),
        self:Read(row .. "dynamic_list_item_main_img_texture"),
        self:Read(row .. "dynamic_list_item_link"),
        self:Read("stable_data.horse_1.dynamic_list_item_link"),
    }, {
        2,
        "Buck",
        "Lv 4",
        true,
        self.mock.joaat("blip_horse_owned_active"),
        self.mock.joaat("to_horse_options"),
        0,
    })
end

function TestPlayerMenuStables:test_focused_horse_fills_stats_block()
    self:Focus(0xB98E36D6, "stable_data.horse_0")
    local scene = "stable_data.Scene."

    lu.assertEquals({
        self:Read(scene .. "stats_block_visible"),
        self:Read(scene .. "info_block_visible"),
        self:Read(scene .. "HorseSpeedValue"),
        self:Read(scene .. "HorseSpeedEquipmentValue"),
        self:Read(scene .. "HorseSpeedCapacityValue"),
        self:Read(scene .. "HorseAccValue"),
        self:Read(scene .. "HorseAccEquipmentValue"),
        self:Read(scene .. "HorseAccCapacityMaxValue"),
        self:Read(scene .. "HorseAccCapacityMinValue"),
        readLabel(self.mock, scene .. "HorseBreed"),
        readLabel(self.mock, scene .. "HorseGender"),
        self:Read(scene .. "VehicleSteering"),
    }, { true, false, 6, 1, 8, 5, 10, 10, 0, "Morgan", "Male", 0 })
end

function TestPlayerMenuStables:test_focused_horse_fills_rings()
    self:Focus(0xB98E36D6, "stable_data.horse_0")
    local health = "stable_data.horseRpgStats.health."
    local stamina = "stable_data.horseRpgStats.stamina."

    lu.assertEquals({
        self:Read(health .. "normalizedValue"),
        self:Read(health .. "unlockedMaxAsState"),
        self:Read(health .. "overpowered"),
        self:Read(health .. "itemPreview.active"),
        self:Read(health .. "itemPreview.value"),
        self:Read(health .. "healthCore.status.state"),
        self:Read(health .. "healthCore.overpowered"),
        self:Read(health .. "healthCore.itemPreview.status.state"),
        self:Read(stamina .. "isMeterDepleted"),
        self:Read(stamina .. "staminaCore.status.state"),
        self:Read(stamina .. "staminaCore.itemPreview.active"),
    }, { 0.5, 7, true, true, 0.8, 12, true, 15, true, 3, false })
end

function TestPlayerMenuStables:test_horse_in_info_view_shows_info_block()
    self:Focus(0xB98E36D6, "stable_data.horse_1")

    lu.assertFalse(self:Read("stable_data.Scene.stats_block_visible"))
    lu.assertTrue(self:Read("stable_data.Scene.info_block_visible"))
end

function TestPlayerMenuStables:test_focused_horse_writes_bonding_icon()
    self:Focus(0xB98E36D6, "stable_data.horse_0")

    local icon = self:Read("stable_data.horseRpgStats.bonding.bondingRankTexture")

    lu.assertEquals(icon, self.mock.joaat("BLIP_HORSE_OWNED_BONDING_3"))
end

function TestPlayerMenuStables:test_horse_without_bonding_clears_its_icon()
    self:Focus(0xB98E36D6, "stable_data.horse_0")
    self:Focus(0xB98E36D6, "stable_data.horse_1")

    lu.assertEquals(self:Read("stable_data.horseRpgStats.bonding.bondingRankTexture"), 0)
end

function TestPlayerMenuStables:test_info_prompt_turns_to_info_view()
    self:Focus(0xB98E36D6, "stable_data.horse_0")
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT",
    })

    lu.assertEquals({
        self:Read("stable_data.Scene.stats_block_visible"),
        self:Read("stable_data.Scene.info_block_visible"),
    }, { false, true })
end

function TestPlayerMenuStables:test_info_prompt_sends_view_with_focused_id()
    self:Focus(0xB98E36D6, "stable_data.horse_0")
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT",
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({
        event.page,
        event.item,
        event.view,
        event.id,
    }, {
        "horses",
        "view",
        "info",
        "buck",
    })
end

function TestPlayerMenuStables:test_info_prompt_twice_turns_back_to_stats()
    self:Focus(0xB98E36D6, "stable_data.horse_0")
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT",
    })
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT",
    })

    lu.assertEquals({
        self:Read("stable_data.Scene.stats_block_visible"),
        self:Read("stable_data.Scene.info_block_visible"),
    }, { true, false })
end

function TestPlayerMenuStables:test_turned_view_stays_on_next_focused_horse()
    self:Focus(0xB98E36D6, "stable_data.horse_1")
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT",
    })
    self:Focus(0xB98E36D6, "stable_data.horse_0")

    lu.assertTrue(self:Read("stable_data.Scene.stats_block_visible"))
end

function TestPlayerMenuStables:test_vehicle_info_prompt_sends_view()
    self:Focus(0x8F535831, "stable_data.vehicle_0")
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = "PLAYER_MENU_VEHICLE_SWAP_STATS_SELECTION_EVENT",
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({
        event.page,
        event.item,
        event.view,
        event.id,
    }, {
        "vehicles",
        "view",
        "info",
        "wagon",
    })
end

function TestPlayerMenuStables:test_changed_horses_rewrite_the_focused_stats()
    self:Focus(0xB98E36D6, "stable_data.horse_0")
    call(self.mock, "first", function(api)
        api.GetPage("horses"):SetHorses({ { id = "buck", name = "Buck", stats = { speed = 2 } } })
    end)

    lu.assertEquals(self:Read("stable_data.Scene.HorseSpeedValue"), 2)
end

function TestPlayerMenuStables:test_focused_vehicle_fills_its_stats()
    self:Focus(0x8F535831, "stable_data.vehicle_0")
    local scene = "stable_data.Scene."

    lu.assertEquals({
        readLabel(self.mock, scene .. "VehicleMaxSpeed"),
        readLabel(self.mock, scene .. "VehicleAcceleration"),
        readLabel(self.mock, scene .. "VehicleSteering"),
        readLabel(self.mock, scene .. "VehicleDescription"),
        self:Read(scene .. "HorseBreed"),
    }, { "Slow", "Fair", "Heavy", "Carries pelts", 0 })
end

function TestPlayerMenuStables:test_selected_vehicle_sends_its_id()
    post(self.mock, {
        event = "ITEM_SELECTED",
        hash = 0x8F535831,
        datastore = self:Read("stable_data.vehicle_0").id,
    })

    local event = getLast(self.mock, "first", "select")

    lu.assertEquals({ event.page, event.item, event.id }, { "vehicles", "vehicle", "wagon" })
end

function TestPlayerMenuStables:test_owned_horses_row_moves_flow_on()
    post(self.mock, { event = "ITEM_SELECTED", hash = "PLAYER_MENU_HORSES_SELECTION_EVENT" })

    local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions
    local event = getLast(self.mock, "first", "select")

    lu.assertEquals(transitions[#transitions], self.mock.u32(self.mock.joaat("next")))
    lu.assertEquals({ event.page, event.item }, { "horses", "open" })
end

function TestPlayerMenuStables:test_turned_horse_access_sends_change()
    local path = "stable_data.horse_access_options_root"
    self.mock.set(path .. ".dynamic_list_item_option_stepper_current_index", 2)
    post(self.mock, { event = self.mock.u32(STEPPER_CHANGED), datastore = self:Read(path).id })

    local event = getLast(self.mock, "first", "change")

    lu.assertEquals({
        event.page,
        event.key,
        event.index,
        event.value,
    }, {
        "horses",
        "access",
        3,
        "Everyone",
    })
end

TestPlayerMenuListEntries = {}

function TestPlayerMenuListEntries:setUp()
    self.mock = startMenu()
end

function TestPlayerMenuListEntries:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestPlayerMenuListEntries:test_Open_on_matchmaking_launches_its_entry()
    open(self.mock, "first", { page = "matchmaking" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_matchmaking")))
end

function TestPlayerMenuListEntries:test_Open_on_emotes_launches_emote_types_entry()
    open(self.mock, "first", { page = "emotes" })

    lu.assertEquals(self.mock.GetApp("player_menu").entry, self.mock.u32(self.mock.joaat("mp_emote_types")))
end

TestPlayerMenuFocusEvents = {}

-- The fixed rows' and prompts' hashes the screens send on focus or select, and
-- the page and item the event names
local FOCUS_EVENTS <const> = {
    { "PLAYER_MENU_INVITES_ROOT_SCRIPT_EVENT", "main", "invites" },
    { "PLAYER_MENU_LOG_ROOT_SCRIPT_EVENT", "main", "log" },
    { "PLAYER_MENU_TELEGRAM_ROOT_SCRIPT_EVENT", "main", "telegrams" },
    { "PLAYER_MENU_PINNED_ROOT_SCRIPT_EVENT", "main", "pinned" },
    { "PLAYER_MENU_DAILY_CHALLENGES_SCRIPT_EVENT", "main", "dailyChallenges" },
    { "PLAYER_MENU_POSSE_ROOT_SCRIPT_EVENT", "main", "posse" },
    { "PLAYER_MENU_UI_CAMP_AND_PROPERTIES_ROOT_FOCUS_EVENT", "main", "campAndProperties" },
    { "PLAYER_MENU_STABLES_ROOT_SCRIPT_EVENT", "main", "stables" },
    { "PLAYER_MENU_JOBS_ROOT_SCRIPT_EVENT", "main", "jobs" },
    { "PLAYER_MENU_OPTIONS_ROOT_SCRIPT_EVENT", "main", "options" },
    { "PLAYER_MENU_EXIT_TO_FREEROAM_ROOT_SCRIPT_EVENT", "main", "quitRow" },
    { "PLAYER_MENU_CANCEL_MATCHMAKING_SCRIPT_EVENT", "main", "cancelMatchmaking" },
    { "PLAYER_MENU_CAMP_ROOT_SCRIPT_EVENT", "camp", "open" },
    { "PLAYER_MENU_UI_MOONSHINE_ROOT_FOCUS_EVENT", "moonshine", "open" },
    { "PLAYER_MENU_MOONSHINE_LOCATION_ROOT_SCRIPT_EVENT", "moonshine", "propertyLocation" },
    { "PLAYER_MENU_MOONSHINE_INVITE_ROOT_SCRIPT_EVENT", "moonshine", "propertyInvite" },
    { "PLAYER_MENU_STABLE_HORSES_SCRIPT_EVENT", "stables", "horses" },
    { "PLAYER_MENU_STABLE_VEHICLES_SCRIPT_EVENT", "stables", "vehicles" },
    { "PLAYER_MENU_STABLE_VEHICLES_FOCUS_EVENT", "vehicles", "vehicles" },
    { "PLAYER_MENU_STABLE_VEHICLE_ACCESS_FOCUS_EVENT", "vehicles", "access" },
    { "PLAYER_MENU_STABLE_VEHICLE_DISMOUNT_FOCUS_EVENT", "vehicles", "dismount" },
    { "PLAYER_MENU_HORSE_ACCESS_SELECTION_EVENT", "horses", "accessMenu" },
    { "PLAYER_MENU_VEHICLE_ACCESS_SELECTION_EVENT", "vehicles", "accessMenu" },
    { "PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT", "horses", "swapStats" },
    { "PLAYER_MENU_VEHICLE_SWAP_STATS_SELECTION_EVENT", "vehicles", "swapStats" },
    { "PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_RACE_FOCUS_EVENT", "horses", "specialtyRace" },
    { "PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_COOP_FOCUS_EVENT", "horses", "specialtyCoop" },
    {
        "PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_COMPETITIVE_FOCUS_EVENT",
        "horses",
        "specialtyCompetitive",
    },
    {
        "PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_FREEROAM_FOCUS_EVENT",
        "horses",
        "specialtyFreeroam",
    },
    { "PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_RACE_FOCUS_EVENT", "vehicles", "specialtyRace" },
    { "PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_COOP_FOCUS_EVENT", "vehicles", "specialtyCoop" },
    {
        "PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_COMPETITIVE_FOCUS_EVENT",
        "vehicles",
        "specialtyCompetitive",
    },
    {
        "PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_FREEROAM_FOCUS_EVENT",
        "vehicles",
        "specialtyFreeroam",
    },
    { "PLAYER_MENU_PLAYER_REPORT_CHEATING_SELECT_EVENT", "playerOptions", "reportCheating" },
    { "PLAYER_MENU_PLAYER_REPORT_CHEATING_SCRIPT_EVENT", "playerOptions", "reportCheatingSubmit" },
    { "PLAYER_MENU_PLAYER_REPORT_ABUSIVE_CHAT_SELECT_EVENT", "playerOptions", "reportAbusiveChat" },
    {
        "PLAYER_MENU_PLAYER_REPORT_DISRUPTIVE_BEHAVIOUR_SELECT_EVENT",
        "playerOptions",
        "reportDisruptive",
    },
    {
        "PLAYER_MENU_PLAYER_REPORT_OFFENSIVE_BEHAVIOUR_SELECT_EVENT",
        "playerOptions",
        "reportOffensive",
    },
    { "PLAYER_MENU_PLAYER_REPORT_OPN_SELECT_EVENT", "playerOptions", "reportOffensiveName" },
    { "PLAYER_MENU_PLAYER_REPORT_OHN_SELECT_EVENT", "playerOptions", "reportOffensiveHorseName" },
    { "PLAYER_MENU_VIEW_POSSE_FOCUS_EVENT", "posse", "hierarchy" },
    { "PLAYER_MENU_POSSE", "posse", "startInfighting" },
    { "PLAYER_MENU_PLAYER_OPTIONS_PROMOTE_PLAYER_DEPUTY_EVENT", "posse", "promote" },
    { "PLAYER_MENU_PLAYER_OPTIONS_DEMOTE_PLAYER_MEMBER_EVENT", "posse", "demote" },
    { "PLAYER_MENU_INVITE_ITEM_SELECTION_EVENT", "invites", "accept" },
    { "PLAYER_MENU_INVITE_ITEM_DELETION_EVENT", "invites", "delete" },
    { "PLAYER_MENU_INVITE_ITEM_R3_EVENT", "invites", "profile" },
    { "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT", "invites", "filter" },
    { "PLAYER_MENU_CUSTOM_JOB_START_EVENT", "jobs", "customJob" },
    { "PLAYER_MENU_REPLAY_BOUNTY_TRANSLATE_SCRIPT_EVENT", "bountyReplay", "read" },
}

-- The wrapper states the flows wait in, the page and item the event names and
-- the link that moves each on
local WRAPPER_EVENTS <const> = {
    { "PLAYER_MENU_NAVIGATION_LOG_TASK_CHECKLIST_EVENT", "log", "checklist", "next" },
    { "PLAYER_MENU_POSSE_VERSUS_INFIGHTING_SWAP_TEAM_EVENT", "posse", "swapTeam", "next" },
    { "PLAYER_MENU_POSSE_SETTINGS_RAISE_LOWER_FLAG_EVENT", "posseSettings", "flag", "next" },
    {
        "PLAYER_MENU_POSSE_SETTINGS_PERSISTENCE_TOGGLE_EVENT",
        "posseSettings",
        "persistence",
        "next",
    },
}

function TestPlayerMenuFocusEvents:setUp()
    self.mock = startMenu()
    setSample(self.mock, "first")
end

function TestPlayerMenuFocusEvents:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

for _, entry in ipairs(FOCUS_EVENTS) do
    local hash, page, item = table.unpack(entry)
    TestPlayerMenuFocusEvents["test_focused_" .. hash .. "_names_" .. page .. "_" .. item] = function(self)
        open(self.mock, "first")
        post(self.mock, { event = "ITEM_FOCUSED", hash = hash })

        local event = getLast(self.mock, "first", "focus")

        lu.assertEquals({ event.page, event.item }, { page, item })
    end
end

for _, entry in ipairs(WRAPPER_EVENTS) do
    local hash, page, item, link = table.unpack(entry)
    TestPlayerMenuFocusEvents["test_wrapper_" .. hash .. "_names_" .. item .. "_and_links_" .. link] = function(self)
        open(self.mock, "first")
        post(self.mock, { event = "ITEM_SELECTED", hash = hash })

        local event = getLast(self.mock, "first", "select")
        local transitions = self.mock.machines[self.mock.u32(self.mock.joaat("player_menu"))].transitions

        lu.assertEquals({
            event.page,
            event.item,
            transitions[#transitions],
        }, {
            page,
            item,
            self.mock.u32(self.mock.joaat(link)),
        })
    end
end

function TestPlayerMenuFocusEvents:test_focused_invites_row_names_minigame_page_on_poker_index()
    open(self.mock, "first", { page = "minigame" })
    post(self.mock, { event = "ITEM_FOCUSED", hash = "PLAYER_MENU_INVITES_ROOT_SCRIPT_EVENT" })

    local event = getLast(self.mock, "first", "focus")

    lu.assertEquals({ event.page, event.item }, { "minigame", "invites" })
end

function TestPlayerMenuFocusEvents:test_focused_log_row_names_minigame_page_on_poker_landing()
    open(self.mock, "first", { page = "minigameLanding" })
    post(self.mock, { event = "ITEM_FOCUSED", hash = "PLAYER_MENU_LOG_ROOT_SCRIPT_EVENT" })

    local event = getLast(self.mock, "first", "focus")

    lu.assertEquals({ event.page, event.item }, { "minigame", "log" })
end

function TestPlayerMenuFocusEvents:test_focused_poker_rules_row_names_it()
    open(self.mock, "first", { page = "minigame" })
    post(self.mock, {
        event = "ITEM_FOCUSED",
        hash = "PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_RULES_EVENT",
    })

    local event = getLast(self.mock, "first", "focus")

    lu.assertEquals({ event.page, event.item }, { "minigame", "rules" })
end

function TestPlayerMenuStables:test_vehicle_access_stepper_writes_its_focus_hash()
    local written = self:Read("stable_data.vehicle_access_options_root.dynamic_list_item_focus_hash")

    lu.assertEquals(written, self.mock.joaat("PLAYER_MENU_STABLE_VEHICLE_ACCESS_FOCUS_EVENT"))
end

os.exit(lu.LuaUnit.run())
