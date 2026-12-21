-- Integration tests for native-missioninfo's screen, run against the mock with
-- two consumer resources: every setter form, refusals, the fields each key
-- writes, the picture's dictionary, the prompts it draws, closing, the
-- interrupts, owners stopping and the core restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-missioninfo"
local API <const> = "resources/native-missioninfo/client/api.lua"

-- The story intro's prompt group, which the screen's prompts join
local PROMPT_GROUP <const> = 0xE4A3BF92

-- The keys the screen opens with in most tests
local SAMPLE <const> = {
    title = "First Title",
    subtitle = "STORY",
    description = "About it",
    players = "1-4 Players",
    footer = "Footer",
    image = { "map_card_story_clay2_rhodes", "image" },
    readyVisible = true,
    readyEnabled = true,
    readyText = "Ready Up",
    profileVisible = true,
    sideVisible = true,
    walletVisible = true,
    ammoVisible = true,
    ammoClip = 6,
    ammoReserve = -1,
    startTimerEnabled = true,
    startTimerText = "Mission Start",
    startTimerTime = "0:30",
    lockTimerTime = "0:25",
    lockTimerText = "Posse Locks",
    teamName = "Posse",
    teamCount = "1/4",
    queueVisible = true,
    queueText = "Queue",
}

--- Starts native-lib, native-missioninfo and the consumers "first" and
--- "second", with the game's side the screen reads. Mock.events holds the
--- events each consumer got and Mock.groupFrames the frames a prompt group
--- showed.
---@return table Mock
local function startMissionInfo()
    local Mock = Fixture.NewMock()
    local globals = Mock.globals
    globals.AddTextEntry("GAME_START_TIMER", "Game Start")
    globals.AddTextEntry("TEAMS_LOCK_TIMER", "Teams Lock")

    -- The frames a prompt group shows
    Mock.groupFrames = 0
    local invokeNative = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == 0xC65A45D4453C2627 then -- _UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME
            Mock.groupFrames = Mock.groupFrames + 1
            return nil
        end

        return invokeNative(nativeHash, ...)
    end

    -- Aiming and firing, for the aiming interrupt: the game's shooting check, and
    -- a revolver in hand with Mock.ped.ammo
    globals.IsPlayerFreeAiming = function()
        return Mock.ped.aiming == true
    end
    globals.IsPedShooting = function()
        return Mock.ped.shooting == true
    end
    globals.GetCurrentPedWeapon = function()
        local weapon = Mock.ped.ammo and "WEAPON_REVOLVER_CATTLEMAN" or "WEAPON_UNARMED"
        return Mock.ped.ammo ~= nil, Mock.u32(Mock.joaat(weapon))
    end
    globals.GetAmmoInPedWeapon = function()
        return Mock.ped.ammo or 0
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)

    Mock.events = { first = {}, second = {} }
    for resource, list in pairs(Mock.events) do
        for _, name in ipairs({ "opened", "closed", "readyUp", "profile" }) do
            Fixture.CallApi(Mock, resource, "NativeMissionInfo", function(api)
                api.AddEventHandler(name, function(data)
                    list[#list + 1] = { name = name, data = data }
                end)
            end)
        end
    end

    return Mock
end

--- Calls body as a consumer, with its screen and NativeMissionInfo.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets the screen and NativeMissionInfo.
---@return any ... What body returns.
local function callScreen(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeMissionInfo", function(api)
        return body(api.GetScreen(), api)
    end)
end

--- Opens the screen as a consumer and waits for Open to return.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param options table? Without interrupts when nil.
---@return boolean ok
---@return string? reason
local function open(Mock, resource, options)
    local results = nil
    Mock.spawn(resource, function()
        results = {
            Mock.resources[resource].env.NativeMissionInfo.Open(options or { interrupts = false }),
        }
    end)
    -- Open waits for the picture's dictionary and the launch
    for _ = 1, 300 do
        if results then
            break
        end
        Mock.tick()
    end

    Mock.ticks(2)
    return results[1], results[2]
end

--- Gets the last event a consumer got.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@return table? event { name, data }
local function getLastEvent(Mock, resource)
    local list = Mock.events[resource]
    return list[#list]
end

--- Checks whether the screen's app runs.
---@param Mock table The mock.
---@return boolean
local function isRunning(Mock)
    return Mock.GetApp("mp_mission_info").running == true
end

--- Reads a game text by its key.
---@param Mock table The mock.
---@param key string|integer
---@return string
local function readText(Mock, key)
    return Mock.globals.GetStringFromHashKey(key)
end

--- Finds the newest prompt on a control that isn't deleted.
---@param Mock table The mock.
---@param control string
---@return table? prompt
---@return integer? id
local function findPrompt(Mock, control)
    for id = #Mock.prompts, 1, -1 do
        local prompt = Mock.prompts[id]
        if prompt.control == Mock.u32(Mock.joaat(control)) and not prompt.deleted then
            return prompt, id
        end
    end
end

--- Presses a control for one frame.
---@param Mock table The mock.
---@param control string
local function press(Mock, control)
    Mock.justPressed[Mock.u32(Mock.joaat(control))] = true
    Mock.tick()
end

--- Sets the sample keys as "first" and opens the screen with its picture's
--- dictionary loaded.
---@param Mock table The mock.
---@param options table? Open's options.
---@return boolean ok
local function openSample(Mock, options)
    callScreen(Mock, "first", function(screen)
        screen:Update(SAMPLE)
    end)
    return open(Mock, "first", options)
end

TestMissionInfoStart = {}

function TestMissionInfoStart:setUp()
    self.mock = startMissionInfo()
end

function TestMissionInfoStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestMissionInfoStart:test_runs_no_thread_when_started()
    local threads = self.mock.liveThreads("native-missioninfo")

    lu.assertEquals(threads, 0)
end

function TestMissionInfoStart:test_writes_no_container_when_started()
    local container = self.mock.get("lobby_data")

    lu.assertNil(container)
end

function TestMissionInfoStart:test_IsOpen_returns_false_when_started()
    local isOpen = callScreen(self.mock, "first", function(_, api)
        return api.IsOpen()
    end)

    lu.assertFalse(isOpen)
end

TestMissionInfoKeys = {}

function TestMissionInfoKeys:setUp()
    self.mock = startMissionInfo()
end

function TestMissionInfoKeys:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Sets one key as "first".
---@param key string
---@param value any
---@return boolean ok What Set returns.
function TestMissionInfoKeys:Set(key, value)
    return callScreen(self.mock, "first", function(screen)
        return screen:Set(key, value)
    end)
end

function TestMissionInfoKeys:test_every_setter_form_returns_true()
    local ok = callScreen(self.mock, "first", function(screen)
        return screen:Set("title", "First Title") and screen:SetSubtitle("STORY") and screen:Set({ description = "About it", players = "1-4 Players" }) and screen:Update({ footer = "Footer" })
    end)

    lu.assertTrue(ok)
end

function TestMissionInfoKeys:test_GetTitle_returns_key_another_resource_set()
    self:Set("title", "First Title")

    local title = callScreen(self.mock, "second", function(screen)
        return screen:GetTitle()
    end)

    lu.assertEquals(title, "First Title")
end

function TestMissionInfoKeys:test_Get_returns_menu_visible_by_default()
    local visible = callScreen(self.mock, "first", function(screen)
        return screen:Get("menuVisible")
    end)

    lu.assertTrue(visible)
end

function TestMissionInfoKeys:test_Set_refuses_boolean_for_text_key()
    local ok = self:Set("title", true)

    lu.assertFalse(ok)
end

function TestMissionInfoKeys:test_Set_refuses_unknown_key()
    local ok = self:Set("sizzle", true)

    lu.assertFalse(ok)
end

function TestMissionInfoKeys:test_SetAmmoClip_refuses_count_that_is_not_whole()
    local ok = callScreen(self.mock, "first", function(screen)
        return screen:SetAmmoClip(1.5)
    end)

    lu.assertFalse(ok)
end

function TestMissionInfoKeys:test_SetImage_refuses_picture_without_dict_and_texture()
    local ok = callScreen(self.mock, "first", function(screen)
        return screen:SetImage("map_card")
    end)

    lu.assertFalse(ok)
end

function TestMissionInfoKeys:test_SetLockTimerText_replaces_game_text_at_once()
    callScreen(self.mock, "first", function(screen)
        screen:SetLockTimerText("Posse Locks")
    end)

    lu.assertEquals(readText(self.mock, "TEAMS_LOCK_TIMER"), "Posse Locks")
end

TestMissionInfoOpen = {}

function TestMissionInfoOpen:setUp()
    self.mock = startMissionInfo()
    -- The picture's dictionary loads only once a test lets it
    self.mock.missingDicts.map_card_story_clay2_rhodes = true
    self.ok, self.reason = openSample(self.mock)
end

function TestMissionInfoOpen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads one of the screen's fields.
---@param path string The field, with its container.
---@return any
function TestMissionInfoOpen:Read(path)
    return self.mock.get(path)
end

--- Lets the picture's dictionary load, then runs frames.
function TestMissionInfoOpen:LoadPicture()
    self.mock.missingDicts.map_card_story_clay2_rhodes = nil
    self.mock.ticks(2)
end

function TestMissionInfoOpen:test_Open_returns_true_and_runs_app()
    local ok = self.ok

    lu.assertTrue(ok, self.reason)
    lu.assertTrue(isRunning(self.mock))
end

function TestMissionInfoOpen:test_stays_open_while_pause_menu_holds_app()
    local app = self.mock.GetApp("mp_mission_info")
    app.running = false
    app.takenOver = true
    self.mock.ticks(120)

    app.takenOver = nil
    app.running = true
    self.mock.ticks(2)

    local isOpen = callScreen(self.mock, "first", function(_, api)
        return api.IsOpen()
    end)
    lu.assertTrue(isOpen)
    lu.assertEquals(app.launches, 1)
end

function TestMissionInfoOpen:test_Open_launches_app_at_its_entry()
    local entry = self.mock.GetApp("mp_mission_info").entry

    lu.assertEquals(entry, self.mock.u32(self.mock.joaat("mp_mission_info_screen")))
end

function TestMissionInfoOpen:test_Open_fires_opened_to_opener_only()
    local opened = getLastEvent(self.mock, "first")

    lu.assertEquals(opened.name, "opened")
    lu.assertEquals(#self.mock.events.second, 0)
end

function TestMissionInfoOpen:test_Open_writes_titles_footer_and_menu()
    lu.assertEquals(self:Read("lobby_data.main_title"), "First Title")
    lu.assertEquals(self:Read("lobby_data.sub_title"), "STORY")
    lu.assertEquals(self:Read("lobby_data.main_footer"), "Footer")
    lu.assertTrue(self:Read("lobby_data.lm_host_visibility"))
end

function TestMissionInfoOpen:test_Open_writes_details()
    lu.assertEquals(self:Read("lobby_details_data.job_description"), "About it")
    lu.assertEquals(self:Read("lobby_details_data.playercount_requirement"), "1-4 Players")
end

function TestMissionInfoOpen:test_Open_writes_ready_and_profile()
    lu.assertTrue(self:Read("lobby_data.ready_up_visible"))
    lu.assertTrue(self:Read("lobby_data.ready_up_enabled"))
    lu.assertEquals(self:Read("lobby_data.ready_up_text"), "Ready Up")
    lu.assertTrue(self:Read("lobby_player_data.show_gamercard_visible"))
end

function TestMissionInfoOpen:test_Open_writes_side_wallet_and_ammo()
    lu.assertTrue(self:Read("lobby_data.rm_host_visibility"))
    lu.assertTrue(self:Read("lobby_data.currency_visibility"))
    lu.assertTrue(self:Read("lobby_data.ammo_visibility"))
    lu.assertEquals(self:Read("lobby_data.ammo_in_clip"), 6)
    lu.assertEquals(self:Read("lobby_data.ammo_in_reserve"), -1)
end

function TestMissionInfoOpen:test_Open_writes_start_timer()
    lu.assertTrue(self:Read("lobby_data.game_start_timer_visible"))
    lu.assertTrue(self:Read("lobby_data.game_start_timer_enabled"))
    lu.assertEquals(self:Read("lobby_data.game_start_timer_time"), "0:30")
    lu.assertEquals(readText(self.mock, self:Read("lobby_data.game_start_timer_text")), "Mission Start")
end

function TestMissionInfoOpen:test_Open_writes_lock_timer_team_and_queue()
    lu.assertEquals(self:Read("lobby_data.teams_lock_timer_time"), "0:25")
    lu.assertEquals(self:Read("lobby_data.team_name"), "Posse")
    lu.assertEquals(self:Read("lobby_data.team_member_count"), "1/4")
    lu.assertTrue(self:Read("lobby_data.nominated_queue_visible"))
    lu.assertEquals(self:Read("lobby_data.nominated_queue_text"), "Queue")
end

function TestMissionInfoOpen:test_Open_leaves_picture_empty_while_dictionary_loads()
    local dictionary = self:Read("lobby_data.details_photo_dictionary")

    lu.assertEquals(dictionary, "")
    lu.assertTrue(self.mock.requestedDicts.map_card_story_clay2_rhodes)
end

function TestMissionInfoOpen:test_Open_writes_picture_once_dictionary_loads()
    self:LoadPicture()

    lu.assertEquals(self:Read("lobby_data.details_photo_dictionary"), "map_card_story_clay2_rhodes")
    lu.assertEquals(self:Read("lobby_data.details_photo_image"), "image")
end

function TestMissionInfoOpen:test_SetTitle_writes_at_once_and_last_resource_wins()
    callScreen(self.mock, "second", function(screen)
        screen:SetTitle("Second Title")
    end)

    lu.assertEquals(self:Read("lobby_data.main_title"), "Second Title")
end

function TestMissionInfoOpen:test_unset_leaves_another_resource_key()
    callScreen(self.mock, "second", function(screen, api)
        screen:SetStartTimerText(api.unset)
    end)

    lu.assertEquals(readText(self.mock, self:Read("lobby_data.game_start_timer_text")), "Mission Start")
end

function TestMissionInfoOpen:test_Open_refuses_second_open()
    local ok = open(self.mock, "second")

    lu.assertFalse(ok)
end

TestMissionInfoPrompts = {}

function TestMissionInfoPrompts:setUp()
    self.mock = startMissionInfo()
    openSample(self.mock)
    self.ready = findPrompt(self.mock, "INPUT_GAME_MENU_ACCEPT")
    self.profile = findPrompt(self.mock, "INPUT_GAME_MENU_OPTION")
    self.mock.ticks(1)
end

function TestMissionInfoPrompts:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Posts one of the screen's UI events, then runs frames.
---@param hash string
function TestMissionInfoPrompts:PostEvent(hash)
    self.mock.PostUiEvent("MAIN_LOBBY_HOST", { event = "ITEM_SELECTED", hash = hash })
    self.mock.ticks(2)
end

--- Gets the name of the last event "first" got.
---@return string?
function TestMissionInfoPrompts:GetLastName()
    local event = getLastEvent(self.mock, "first")
    return event and event.name
end

function TestMissionInfoPrompts:test_ready_up_event_fires_ready_up_with_screen()
    self:PostEvent("NET_UGC_LOBBY_UI_EVENT_READY_UP")

    local event = getLastEvent(self.mock, "first")
    lu.assertEquals(event.name, "readyUp")
    lu.assertNotNil(event.data.screen)
end

function TestMissionInfoPrompts:test_profile_event_fires_profile()
    self:PostEvent("NET_UGC_LOBBY_UI_EVENT_VIEW_PROFILE")

    lu.assertEquals(self:GetLastName(), "profile")
end

function TestMissionInfoPrompts:test_prompt_events_go_to_opener_only()
    self:PostEvent("NET_UGC_LOBBY_UI_EVENT_READY_UP")
    self:PostEvent("NET_UGC_LOBBY_UI_EVENT_VIEW_PROFILE")

    lu.assertEquals(#self.mock.events.second, 0)
end

function TestMissionInfoPrompts:test_draws_ready_up_as_press_prompt_on_first_option()
    local mode = self.ready and self.ready.mode

    lu.assertEquals(mode, "press")
    lu.assertNotNil(self.profile)
end

function TestMissionInfoPrompts:test_puts_prompts_in_story_intro_group()
    local groups = { self.ready.group, self.profile.group }

    lu.assertEquals(groups, { PROMPT_GROUP, PROMPT_GROUP })
end

function TestMissionInfoPrompts:test_shows_and_enables_prompts_as_keys_say()
    lu.assertTrue(self.ready.visible)
    lu.assertTrue(self.ready.enabled)
    lu.assertTrue(self.profile.visible)
end

function TestMissionInfoPrompts:test_shows_prompt_group_every_frame()
    local frames = self.mock.groupFrames

    self.mock.ticks(3)

    lu.assertTrue(self.mock.groupFrames >= frames + 3)
end

function TestMissionInfoPrompts:test_reads_ready_text_into_prompt()
    local text = self.mock.varText[self.ready.text]

    lu.assertEquals(text, "Ready Up")
end

function TestMissionInfoPrompts:test_SetReadyText_changes_prompt_text()
    callScreen(self.mock, "first", function(screen)
        screen:SetReadyText("Not Ready")
    end)

    lu.assertEquals(self.mock.varText[self.ready.text], "Not Ready")
end

function TestMissionInfoPrompts:test_pressing_ready_up_fires_ready_up()
    press(self.mock, "INPUT_GAME_MENU_ACCEPT")
    self.mock.ticks(1)

    lu.assertEquals(self:GetLastName(), "readyUp")
end

function TestMissionInfoPrompts:test_pressing_profile_fires_profile()
    press(self.mock, "INPUT_GAME_MENU_OPTION")
    self.mock.ticks(1)

    lu.assertEquals(self:GetLastName(), "profile")
end

function TestMissionInfoPrompts:test_disabled_ready_up_fires_nothing_and_grays()
    callScreen(self.mock, "first", function(screen)
        screen:SetReadyEnabled(false)
    end)
    local count = #self.mock.events.first

    press(self.mock, "INPUT_GAME_MENU_ACCEPT")
    self.mock.ticks(1)

    lu.assertEquals(#self.mock.events.first, count)
    lu.assertFalse(self.ready.enabled)
    lu.assertTrue(self.ready.visible)
end

TestMissionInfoClose = {}

function TestMissionInfoClose:setUp()
    self.mock = startMissionInfo()
    openSample(self.mock)
end

function TestMissionInfoClose:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Releases Back for one frame, then runs frames.
function TestMissionInfoClose:PressBack()
    self.mock.justReleased[self.mock.u32(self.mock.joaat("INPUT_GAME_MENU_CANCEL"))] = true
    self.mock.ticks(3)
end

--- Closes the screen as "first", then opens it again with the config's
--- interrupts.
function TestMissionInfoClose:ReopenWithInterrupts()
    callScreen(self.mock, "first", function(_, api)
        api.Close()
    end)
    self.mock.ticks(10)
    lu.assertTrue(open(self.mock, "first", {}))
end

--- Fires a revolver from the hip once with the screen open: one frame of the
--- game's shooting check, or the ammo in hand dropping by one.
---@param shoot boolean Whether the shooting check holds.
---@param ammoDrops boolean Whether the ammo drops.
function TestMissionInfoClose:FireOnce(shoot, ammoDrops)
    self.mock.ped.ammo = 200
    self:ReopenWithInterrupts()
    self.mock.ticks(2)
    lu.assertTrue(isRunning(self.mock))

    self.mock.ped.shooting = shoot
    if ammoDrops then
        self.mock.ped.ammo = 199
    end
    self.mock.tick()
    self.mock.ped.shooting = nil
    self.mock.ticks(4)
end

function TestMissionInfoClose:test_Close_returns_false_for_another_resource()
    local ok = callScreen(self.mock, "second", function(_, api)
        return api.Close()
    end)

    lu.assertFalse(ok)
end

function TestMissionInfoClose:test_back_closes_app_as_back()
    local ready = findPrompt(self.mock, "INPUT_GAME_MENU_ACCEPT")

    self:PressBack()

    local event = getLastEvent(self.mock, "first")
    lu.assertFalse(isRunning(self.mock))
    lu.assertEquals(event.name, "closed")
    lu.assertEquals(event.data.reason, "back")
    lu.assertTrue(ready.deleted)
end

function TestMissionInfoClose:test_back_removes_containers()
    self:PressBack()

    lu.assertNil(self.mock.get("lobby_data"))
    lu.assertNil(self.mock.get("lobby_details_data"))
    lu.assertNil(self.mock.get("lobby_player_data"))
end

function TestMissionInfoClose:test_mounting_closes_screen_as_interrupt()
    self:ReopenWithInterrupts()

    self.mock.ped.mounted = true
    self.mock.ticks(10)

    local event = getLastEvent(self.mock, "first")
    lu.assertFalse(isRunning(self.mock))
    lu.assertEquals(event.data.reason, "interrupt")
    lu.assertEquals(event.data.interrupt, "mounted")
end

function TestMissionInfoClose:test_aiming_closes_screen_as_interrupt()
    self:ReopenWithInterrupts()

    self.mock.ped.aiming = true
    self.mock.ticks(10)

    lu.assertFalse(isRunning(self.mock))
    lu.assertEquals(getLastEvent(self.mock, "first").data.interrupt, "aiming")
end

function TestMissionInfoClose:test_one_frame_of_shooting_closes_screen_as_aiming()
    self:FireOnce(true, false)

    lu.assertFalse(isRunning(self.mock))
    lu.assertEquals(getLastEvent(self.mock, "first").data.interrupt, "aiming")
end

function TestMissionInfoClose:test_ammo_in_hand_dropping_closes_screen_as_aiming()
    self:FireOnce(false, true)

    lu.assertFalse(isRunning(self.mock))
    lu.assertEquals(getLastEvent(self.mock, "first").data.interrupt, "aiming")
end

function TestMissionInfoClose:test_opens_again_with_keys_as_they_were()
    self:PressBack()
    self.mock.ticks(10)

    open(self.mock, "first")

    lu.assertEquals(self.mock.get("lobby_data.main_title"), "First Title")
end

function TestMissionInfoClose:test_Close_closes_app_as_script()
    local ok = callScreen(self.mock, "first", function(_, api)
        return api.Close()
    end)
    self.mock.ticks(2)

    lu.assertTrue(ok)
    lu.assertFalse(isRunning(self.mock))
    lu.assertEquals(getLastEvent(self.mock, "first").data.reason, "script")
end

TestMissionInfoOwners = {}

function TestMissionInfoOwners:setUp()
    self.mock = startMissionInfo()
    callScreen(self.mock, "first", function(screen)
        screen:Update(SAMPLE)
    end)
end

function TestMissionInfoOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestMissionInfoOwners:test_closes_screen_when_opener_stops()
    open(self.mock, "second")

    self.mock.stop("second")
    self.mock.ticks(2)

    lu.assertFalse(isRunning(self.mock))
end

function TestMissionInfoOwners:test_gives_keys_back_to_defaults_when_owner_stops()
    callScreen(self.mock, "second", function(screen)
        screen:SetTitle("Second Title")
    end)

    self.mock.stop("second")

    lu.assertEquals(
        callScreen(self.mock, "first", function(screen)
            return screen:GetTitle()
        end),
        ""
    )
end

function TestMissionInfoOwners:test_gives_game_text_back_when_core_stops()
    self.mock.stop("native-missioninfo")

    lu.assertEquals(readText(self.mock, "TEAMS_LOCK_TIMER"), "Teams Lock")
end

function TestMissionInfoOwners:test_gives_keys_again_when_core_restarts()
    self.mock.stop("native-missioninfo")

    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)

    lu.assertEquals(
        callScreen(self.mock, "first", function(screen)
            return screen:GetFooter()
        end),
        "Footer"
    )
    lu.assertEquals(readText(self.mock, "TEAMS_LOCK_TIMER"), "Posse Locks")
end

function TestMissionInfoOwners:test_gives_game_text_back_when_last_owner_stops()
    self.mock.stop("first")

    lu.assertEquals(readText(self.mock, "TEAMS_LOCK_TIMER"), "Teams Lock")
end

os.exit(lu.LuaUnit.run())
