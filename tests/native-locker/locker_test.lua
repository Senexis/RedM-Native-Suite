-- Integration tests for native-locker, run against the mock with a consumer
-- resource that answers every move as example-locker does: the rows, their
-- order, marks, prompts, stats, tabs and footer, the game's rules for moves,
-- the events and refusals, the weapon handles, closing and interrupts, a
-- locker the server opens and decides, and /native_locker

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Locker = require("support.locker")

local CORE <const> = "resources/native-locker"
local CONSUMER <const> = "armory"
local PAGE <const> = Locker.PAGE

-- The prompts' hashes
local STORE <const> = "WEAPON_LOCKER_UI_EVENT_STORE_IN_LOCKER"
local STOW <const> = "WEAPON_LOCKER_UI_EVENT_STOW_ON_HORSE"
local SHOULDER <const> = "WEAPON_LOCKER_UI_EVENT_EQUIP_SHOULDER"
local SIDEARM <const> = "WEAPON_LOCKER_UI_EVENT_EQUIP_SIDEARM"
local OFFHAND <const> = "WEAPON_LOCKER_UI_EVENT_EQUIP_OFFHAND"

-- The sample's one-handed guns, by id
local ONE_HANDED <const> = { cattleman = true, cattleman2 = true, volcanic = true }

-- The rows of the sample on the All tab, by category: pistols, revolvers,
-- shotguns, repeaters, rifles, bows
local ROW <const> = {
    volcanic = 1,
    cattleman = 2,
    cattleman2 = 3,
    pump = 4,
    carbine = 5,
    springfield = 6,
    bow = 7,
}

--- Makes the sample: eight weapons, one of them a knife the locker leaves
--- out and a second one on the shoulder.
---@return table[]
local function newSample()
    return {
        {
            id = "carbine",
            weapon = "WEAPON_REPEATER_CARBINE",
            place = "equipped",
            slot = "shoulder",
            label = "Carbine",
        },
        {
            id = "cattleman",
            weapon = "WEAPON_REVOLVER_CATTLEMAN",
            place = "equipped",
            slot = "sidearm",
            label = "Cattleman",
        },
        { id = "volcanic", weapon = "WEAPON_PISTOL_VOLCANIC", place = "horse", label = "Volcanic" },
        {
            id = "pump",
            weapon = "WEAPON_SHOTGUN_PUMP",
            place = "locker",
            label = "Pump",
            stats = { damage = 80, range = 20, accuracy = 30, fireRate = 40, reload = 150 },
        },
        { id = "bow", weapon = "WEAPON_BOW", place = "equipped", slot = "back", label = "Bow" },
        {
            id = "cattleman2",
            weapon = "WEAPON_REVOLVER_CATTLEMAN",
            place = "locker",
            label = "Cattleman",
        },
        { id = "knife", weapon = "WEAPON_MELEE_KNIFE", place = "locker" },
        {
            id = "springfield",
            weapon = "WEAPON_RIFLE_SPRINGFIELD",
            place = "equipped",
            slot = "shoulder",
            label = "Springfield",
        },
    }
end

-- The moves the move tests make in turn, from the sample: { row, prompt }
local MOVES <const> = {
    -- Stores the Carbine, freeing the shoulder
    { ROW.carbine, STORE },
    -- Equips the Springfield, on the back, to the shoulder
    { ROW.springfield, SHOULDER },
    -- Equips the Carbine to the shoulder: the Springfield takes the back
    { ROW.carbine, SHOULDER },
    -- Equips the Pump to the shoulder: the Carbine goes on the horse
    { ROW.pump, SHOULDER },
    -- Swaps the Springfield on the back to the shoulder
    { ROW.springfield, SHOULDER },
    -- The Volcanic to the off-hand, then the sidearm
    { ROW.volcanic, OFFHAND },
    { ROW.volcanic, SIDEARM },
}

local Test = {}
Test.__index = Test

--- Starts native-lib, native-locker in debug mode with its server side, and
--- the consumer. The consumer records each event, holsters the player's
--- weapons on open, and applies each move with the game's sidearm rule unless
--- refuseNext names the weapon or applying is false.
---@return table test
local function startLocker()
    local Mock = Fixture.NewMock()
    Mock.convars.native_locker_debug = "1"
    local self = setmetatable({ mock = Mock, events = {}, applying = true }, Test)
    self.game = Locker.InstallGame(Mock)

    Fixture.StartLibrary(Mock)
    Fixture.StartServerResource(Mock, CORE)
    Fixture.StartResource(Mock, CORE)
    Mock.start(CONSUMER, {
        "resources/native-lib/client/init.lua",
        "resources/native-locker/client/api.lua",
    })
    self.app = Mock.GetApp("weapon_locker")

    self:Api(function(api)
        for _, name in ipairs({ "open", "close", "focus", "tab", "move" }) do
            api.AddEventHandler(name, function(event)
                self.events[#self.events + 1] = { name = name, event = event }
            end)
        end

        -- The locker moves nothing on its own: this handler answers every move
        api.AddEventHandler("move", function(event)
            if self.refuseNext and event.weapon.id == self.refuseNext then
                event.Refuse("Not that one.")
            elseif self.applying then
                api.ApplyMoves(event.moves)
                self:KeepSidearm(api.GetWeapons())
            end
        end)

        -- The game's holster on open, which the locker leaves to its user
        api.AddEventHandler("open", function()
            Mock.globals.HolsterPedWeapons(Mock.globals.PlayerPedId(), false, false, true, false)
        end)
    end)

    return self
end

--- Calls body as the consumer, with its NativeLocker.
---@param body function Gets NativeLocker.
---@return any ... What body returns.
function Test:Api(body)
    return Fixture.CallApi(self.mock, CONSUMER, "NativeLocker", body)
end

--- Applies the game's sidearm rule as example-locker does: the sidearm's
--- prompts are off, and an equipped one-handed gun's footer says it must stay.
--- Sets them on the open locker when it is.
---@param weapons table[]
---@return table[] weapons
function Test:KeepSidearm(weapons)
    local api = self.mock.resources[CONSUMER].env.NativeLocker
    local locked = { enabled = false }
    for _, weapon in ipairs(weapons) do
        local equipped = weapon.place == "equipped"
        weapon.prompts = nil
        weapon.footer = nil
        if equipped and weapon.slot == "sidearm" then
            weapon.prompts = { toggle = locked, option = locked, store = locked, stow = locked }
        end

        if equipped and ONE_HANDED[weapon.id] then
            weapon.footer = api.GetGameText("WL_FOOTER_ALWAYS_SIDEARMS")
        end
    end

    if api.IsOpen() then
        api.SetWeapons(weapons)
    end

    return weapons
end

--- Opens a locker as the consumer, in a thread, and runs five frames.
---@param definition table
---@return boolean? ok
---@return string? reason
function Test:Open(definition)
    local result = nil
    self.mock.spawn(CONSUMER, function()
        result = table.pack(self.mock.resources[CONSUMER].env.NativeLocker.Open(definition))
    end)
    self.mock.ticks(5)
    return result and result[1], result and result[2]
end

--- Opens the sample with the sidearm rule applied.
---@return boolean? ok
---@return string? reason
function Test:OpenSample()
    local weapons = self.mock.run(CONSUMER, function()
        return self:KeepSidearm(newSample())
    end)
    return self:Open({ weapons = weapons })
end

--- Finds the last event of a name.
---@param name string
---@return table?
function Test:LastEvent(name)
    for index = #self.events, 1, -1 do
        if self.events[index].name == name then return self.events[index].event end
    end
end

--- Reads a row's field.
---@param index integer
---@param field string
---@return any
function Test:Row(index, field)
    return Locker.ReadRow(self.mock, index, field)
end

--- Checks whether a row's end icon is an icon.
---@param index integer
---@param icon string
---@return boolean
function Test:HasIcon(index, icon)
    return Locker.IsHash(self.mock, self:Row(index, "dynamic_list_item_end_img_texture"), icon)
end

--- Uses a row's prompt.
---@param index integer
---@param prompt string
function Test:Use(index, prompt)
    Locker.UsePrompt(self.mock, index, prompt)
end

--- Makes the first count moves of MOVES.
---@param count integer
function Test:Move(count)
    for index = 1, count do
        self:Use(MOVES[index][1], MOVES[index][2])
    end
end

--- Reads a field of the locker's root.
---@param name string
---@return any
function Test:Root(name)
    return self.mock.get("weapon_locker." .. name)
end

--- Sets the open locker's tab as the consumer.
---@param tab string
function Test:SetTab(tab)
    self:Api(function(api)
        api.SetTab(tab)
    end)
end

--- Calls a weapon handle's method as the consumer.
---@param id string The weapon's id.
---@param method string
---@param ... any
---@return any ...
function Test:Weapon(id, method, ...)
    local arguments = table.pack(...)
    return self:Api(function(api)
        local weapon = api.GetWeapon(id)
        return weapon[method](weapon, table.unpack(arguments, 1, arguments.n))
    end)
end

--- Gets where the consumer reads each weapon is, by id.
---@return table<string, table>
function Test:WeaponsById()
    local byId = {}
    for _, weapon in
        ipairs(self:Api(function(api)
            return api.GetWeapons()
        end))
    do
        byId[weapon.id] = weapon
    end

    return byId
end

--- Makes a test class whose tests start a fresh locker, with setup run on it.
---@param setup function? Gets the test fixture.
---@return table class
local function newClass(setup)
    local class = {}
    function class:setUp()
        self.test = startLocker()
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
-- Opening: rows, order, marks, prompts, stats
-- ===================================================================

TestLockerOpen = newClass(function(test)
    test.logBefore = #test.mock.log
    test.ok, test.reason = test:OpenSample()
end)

function TestLockerOpen:test_opens_app()
    lu.assertTrue(self.test.ok, tostring(self.test.reason))
    lu.assertTrue(self.test.app.running)
end

function TestLockerOpen:test_open_handler_puts_weapons_away()
    lu.assertEquals(self.test.game.holstered, 1)
end

function TestLockerOpen:test_open_event_says_tab()
    lu.assertEquals(self.test:LastEvent("open").tab, "all")
end

function TestLockerOpen:test_header_is_game_text()
    lu.assertEquals(self.test:Root("header_text"), "Weapon Locker")
end

function TestLockerOpen:test_leaves_knife_out_with_debug_warning()
    lu.assertStrContains(Fixture.GetLogSince(self.test.mock, self.test.logBefore), "WEAPON_MELEE_KNIFE")
end

function TestLockerOpen:test_moves_second_shoulder_weapon_with_debug_warning()
    lu.assertStrContains(Fixture.GetLogSince(self.test.mock, self.test.logBefore), "had no free slot")
end

function TestLockerOpen:test_shows_seven_of_eight_weapons()
    lu.assertEquals(Locker.CountRows(self.test.mock), 7)
end

function TestLockerOpen:test_orders_rows_by_category()
    local labels = {}
    for index = 1, 7 do
        labels[index] = self.test:Row(index, "dynamic_list_item_raw_text_entry")
    end

    lu.assertEquals(labels, {
        "Volcanic",
        "Cattleman",
        "Cattleman",
        "Pump",
        "Carbine",
        "Springfield",
        "Bow",
    })
end

function TestLockerOpen:test_equipped_weapon_shows_holster_icon()
    lu.assertTrue(self.test:HasIcon(ROW.carbine, "MENU_ICON_HOLSTER"))
end

function TestLockerOpen:test_weapon_on_horse_shows_horse_icon()
    lu.assertTrue(self.test:HasIcon(ROW.volcanic, "MENU_ICON_ON_HORSE"))
end

function TestLockerOpen:test_stored_weapon_shows_locker_icon()
    lu.assertTrue(self.test:HasIcon(ROW.pump, "MENU_ICON_WEAPON_LOCKER"))
end

function TestLockerOpen:test_weapon_whose_shoulder_was_taken_takes_free_back()
    lu.assertTrue(self.test:HasIcon(ROW.springfield, "MENU_ICON_HOLSTER"))
    lu.assertEquals(self.test:WeaponsById().springfield.slot, "back")
end

function TestLockerOpen:test_first_copy_shows_club()
    lu.assertTrue(self.test:Row(ROW.cattleman, "dynamic_list_item_status_icon_visible"))
    lu.assertTrue(Locker.IsHash(self.test.mock, self.test:Row(ROW.cattleman, "dynamic_list_item_status_icon_texture"), "CLUB"))
end

function TestLockerOpen:test_second_copy_shows_diamond()
    lu.assertTrue(self.test:Row(ROW.cattleman2, "dynamic_list_item_status_icon_visible"))
    lu.assertTrue(Locker.IsHash(self.test.mock, self.test:Row(ROW.cattleman2, "dynamic_list_item_status_icon_texture"), "DIAMOND"))
end

function TestLockerOpen:test_single_weapon_shows_no_mark()
    lu.assertFalse(self.test:Row(ROW.volcanic, "dynamic_list_item_status_icon_visible"))
end

function TestLockerOpen:test_kept_sidearm_prompts_are_off()
    local test = self.test

    lu.assertFalse(test:Row(ROW.cattleman, "dynamic_list_item_prompt_toggle_enabled"))
    lu.assertFalse(test:Row(ROW.cattleman, "dynamic_list_item_prompt_option_enabled"))
    lu.assertFalse(test:Row(ROW.cattleman, "dynamic_list_item_prompt_dleft_enabled"))
    lu.assertFalse(test:Row(ROW.cattleman, "dynamic_list_item_prompt_dright_enabled"))
end

function TestLockerOpen:test_store_prompt_has_game_text_and_hash()
    local test = self.test

    lu.assertTrue(Locker.IsHash(test.mock, test:Row(ROW.cattleman, "dynamic_list_item_prompt_dleft_label"), "WL_STORE_IN_LOCKER"))
    lu.assertTrue(Locker.IsHash(test.mock, test:Row(ROW.cattleman, "dynamic_list_item_prompt_dleft_hash"), STORE))
end

function TestLockerOpen:test_rows_send_on_locker_channel()
    lu.assertTrue(Locker.IsHash(self.test.mock, self.test:Row(ROW.cattleman, "dynamic_list_item_event_channel_hash"), Locker.CHANNEL))
end

function TestLockerOpen:test_rows_have_no_select_prompt()
    lu.assertFalse(self.test:Row(ROW.cattleman, "dynamic_list_item_prompt_visible"))
end

function TestLockerOpen:test_off_hand_prompt_shows_with_holster_and_two_one_handed_guns()
    lu.assertTrue(self.test:Row(ROW.volcanic, "dynamic_list_item_prompt_option_visible"))
end

function TestLockerOpen:test_gun_on_horse_can_be_equipped_but_not_stowed()
    lu.assertTrue(self.test:Row(ROW.volcanic, "dynamic_list_item_prompt_toggle_enabled"))
    lu.assertFalse(self.test:Row(ROW.volcanic, "dynamic_list_item_prompt_dright_enabled"))
end

function TestLockerOpen:test_stored_gun_can_be_stowed_but_not_stored()
    lu.assertFalse(self.test:Row(ROW.pump, "dynamic_list_item_prompt_dleft_enabled"))
    lu.assertTrue(self.test:Row(ROW.pump, "dynamic_list_item_prompt_dright_enabled"))
end

function TestLockerOpen:test_long_arm_first_prompt_is_shoulder()
    local hash = self.test:Row(ROW.carbine, "dynamic_list_item_prompt_toggle_hash")

    lu.assertTrue(Locker.IsHash(self.test.mock, hash, SHOULDER))
end

function TestLockerOpen:test_long_arm_on_shoulder_can_go_on_back_only()
    lu.assertFalse(self.test:Row(ROW.carbine, "dynamic_list_item_prompt_toggle_enabled"))
    lu.assertTrue(self.test:Row(ROW.carbine, "dynamic_list_item_prompt_option_enabled"))
end

function TestLockerOpen:test_writes_weapon_stats_clamped_to_100()
    lu.assertEquals(self.test:Row(ROW.pump, "stat_damage"), 80)
    lu.assertEquals(self.test:Row(ROW.pump, "stat_reload"), 100)
end

function TestLockerOpen:test_bars_show_while_there_are_rows()
    lu.assertTrue(self.test.mock.get(PAGE .. ".weapon_stat_visible"))
end

function TestLockerOpen:test_focusing_row_fills_its_bars()
    Locker.Focus(self.test.mock, ROW.pump)

    lu.assertEquals(self.test.mock.get(PAGE .. ".WeaponPowerNew"), 80)
end

function TestLockerOpen:test_focus_event_carries_weapon_handle()
    Locker.Focus(self.test.mock, ROW.pump)

    lu.assertEquals(self.test:LastEvent("focus").weapon.id, "pump")
end

function TestLockerOpen:test_all_tab_footer_is_empty_for_stored_weapon()
    Locker.Focus(self.test.mock, ROW.pump)

    lu.assertEquals(self.test:Root("footer_text"), "")
end

function TestLockerOpen:test_empty_footer_gives_debug_warning()
    Locker.Focus(self.test.mock, ROW.pump)

    lu.assertStrContains(Fixture.GetLogSince(self.test.mock, self.test.logBefore), "divider shows over nothing")
end

function TestLockerOpen:test_sidearm_footer_says_it_must_stay()
    Locker.Focus(self.test.mock, ROW.cattleman)

    lu.assertEquals(self.test:Root("footer_text"), "You always need a Sidearm equipped")
end

-- ===================================================================
-- Tabs
-- ===================================================================

TestLockerTabs = newClass(Test.OpenSample)

function TestLockerTabs:test_has_four_tabs_starting_on_all()
    lu.assertEquals(self.test.mock.get(PAGE .. ".tabCount"), 4)
    lu.assertEquals(self.test.mock.get(PAGE .. ".tabName"), "All")
end

--- Turns the tab to the Locker tab, as the UI does.
function TestLockerTabs:TurnTab()
    local mock = self.test.mock
    mock.set(PAGE .. ".tabIndex", 1)
    mock.PostUiEvent(Locker.CHANNEL, {
        event = "TAB_PAGE_INCREMENT",
        hash = "WEAPON_LOCKER_UI_EVENT_WEAPONS_FILTER",
    })
    mock.ticks(2)
end

function TestLockerTabs:test_turning_tab_tells_listeners()
    self:TurnTab()

    lu.assertEquals(self.test:LastEvent("tab").tab, "locker")
end

function TestLockerTabs:test_locker_tab_shows_stored_weapons()
    self:TurnTab()

    lu.assertEquals(Locker.CountRows(self.test.mock), 2)
    lu.assertEquals(self.test.mock.get(PAGE .. ".tabName"), "Locker")
end

function TestLockerTabs:test_locker_footer_counts_stored_weapons()
    self:TurnTab()

    lu.assertEquals(self.test:Root("footer_text"), "2 stored in Weapon Locker")
end

function TestLockerTabs:test_SetTab_shows_horse_tab()
    self.test:SetTab("horse")

    lu.assertEquals(Locker.CountRows(self.test.mock), 1)
    lu.assertEquals(self.test.mock.get(PAGE .. ".tabIndex"), 2)
end

function TestLockerTabs:test_horse_footer_counts_its_weapons()
    self.test:SetTab("horse")

    lu.assertEquals(self.test:Root("footer_text"), "1 stowed on your horse")
end

function TestLockerTabs:test_prompt_without_game_text_reads_resource_own()
    self.test:SetTab("horse")

    lu.assertEquals(self.test.mock.text(self.test:Row(1, "dynamic_list_item_prompt_option_label")), "Equip Off-Hand Sidearm")
end

-- ===================================================================
-- Moves
-- ===================================================================

TestLockerMoves = newClass(Test.OpenSample)

function TestLockerMoves:test_storing_tells_listeners_with_weapon_handle()
    self.test:Move(1)

    local move = self.test:LastEvent("move")
    lu.assertEquals(move.action, "store")
    lu.assertEquals(move.weapon.id, "carbine")
end

function TestLockerMoves:test_stored_weapon_shows_locker_icon()
    self.test:Move(1)

    lu.assertTrue(self.test:HasIcon(ROW.carbine, "MENU_ICON_WEAPON_LOCKER"))
end

function TestLockerMoves:test_equipping_shows_holster_icon()
    self.test:Move(2)

    lu.assertTrue(self.test:HasIcon(ROW.springfield, "MENU_ICON_HOLSTER"))
end

function TestLockerMoves:test_equip_posts_ticker_with_game_struct_sizes()
    self.test:Move(2)

    lu.assertEquals(#self.test.game.tickers, 1)
    lu.assertEquals(self.test.game.tickerSizes[1], { 7 * 8, 3 * 8 })
end

function TestLockerMoves:test_equipping_over_weapon_moves_it_to_free_back()
    self.test:Move(3)

    local move = self.test:LastEvent("move")
    lu.assertEquals(#move.moves, 2)
    lu.assertEquals(move.moves[2].id, "springfield")
    lu.assertEquals(move.moves[2].slot, "back")
end

function TestLockerMoves:test_displaced_weapon_goes_on_horse_when_long_arm_slots_are_taken()
    self.test:Move(4)

    local move = self.test:LastEvent("move")
    lu.assertEquals(move.moves[2].id, "carbine")
    lu.assertEquals(move.moves[2].place, "horse")
end

function TestLockerMoves:test_displaced_weapon_takes_mover_old_slot()
    self.test:Move(5)

    local move = self.test:LastEvent("move")
    lu.assertEquals(move.moves[2].id, "pump")
    lu.assertEquals(move.moves[2].slot, "back")
end

function TestLockerMoves:test_old_sidearm_swaps_to_off_hand()
    self.test:Move(7)

    local move = self.test:LastEvent("move")
    lu.assertEquals(move.moves[1].slot, "sidearm")
    lu.assertEquals(move.moves[2].id, "cattleman")
    lu.assertEquals(move.moves[2].slot, "offhand")
end

function TestLockerMoves:test_prompt_not_offered_does_nothing()
    local test = self.test
    test:Move(7)
    local before = #test.events

    test:Use(ROW.volcanic, STORE)

    lu.assertEquals(#test.events, before)
end

function TestLockerMoves:test_refused_move_moves_nothing()
    self.test.refuseNext = "bow"

    self.test:Use(ROW.bow, STORE)

    lu.assertTrue(self.test:HasIcon(ROW.bow, "MENU_ICON_HOLSTER"))
end

function TestLockerMoves:test_Refuse_shows_reason_in_footer_without_color_tags()
    self.test.refuseNext = "bow"

    self.test:Use(ROW.bow, STORE)

    local footer = tostring(self.test:Root("footer_text"))
    lu.assertStrContains(footer, "Not that one.")
    lu.assertNotStrContains(footer, "~")
end

function TestLockerMoves:test_refusal_reason_goes_after_its_time()
    self.test.refuseNext = "bow"
    self.test:Use(ROW.bow, STORE)

    self.test.mock.ticks(260)

    lu.assertNotStrContains(tostring(self.test:Root("footer_text")), "Not that one.")
end

function TestLockerMoves:test_move_nobody_applies_is_sent_and_moves_nothing()
    self.test.applying = false

    self.test:Use(ROW.bow, STORE)

    lu.assertEquals(self.test:LastEvent("move").weapon.id, "bow")
    lu.assertTrue(self.test:HasIcon(ROW.bow, "MENU_ICON_HOLSTER"))
end

function TestLockerMoves:test_GetWeapons_gives_where_each_weapon_is()
    self.test:Move(7)

    local byId = self.test:WeaponsById()
    lu.assertEquals(byId.volcanic.slot, "sidearm")
    lu.assertEquals(byId.carbine.place, "horse")
end

-- ===================================================================
-- The weapon handles
-- ===================================================================

TestLockerHandles = newClass(Test.OpenSample)

function TestLockerHandles:test_UpdateWeapon_moves_weapon_and_changes_label()
    self.test:Api(function(api)
        api.UpdateWeapon("bow", { label = "Old Bow", place = "locker" })
    end)

    lu.assertTrue(self.test:HasIcon(ROW.bow, "MENU_ICON_WEAPON_LOCKER"))
    lu.assertEquals(self.test:Row(ROW.bow, "dynamic_list_item_raw_text_entry"), "Old Bow")
end

function TestLockerHandles:test_setter_sets_key()
    self.test:Weapon("bow", "SetLabel", "Hunting Bow")

    lu.assertEquals(self.test:Row(ROW.bow, "dynamic_list_item_raw_text_entry"), "Hunting Bow")
end

function TestLockerHandles:test_Set_with_table_sets_place_and_slot()
    self.test:Weapon("bow", "Set", { place = "locker" })

    self.test:Weapon("bow", "Set", { place = "equipped", slot = "back" })

    lu.assertTrue(self.test:HasIcon(ROW.bow, "MENU_ICON_HOLSTER"))
end

function TestLockerHandles:test_getter_gives_key_as_locker_shows_it()
    lu.assertEquals(self.test:Weapon("bow", "GetSlot"), "back")
end

function TestLockerHandles:test_unset_gives_key_back_to_game()
    self.test:Weapon("bow", "Set", "label", "Plain")

    self.test:Api(function(api)
        api.GetWeapon("bow"):Update({ label = api.unset })
    end)

    lu.assertNotEquals(self.test:Row(ROW.bow, "dynamic_list_item_raw_text_entry"), "Plain")
end

function TestLockerHandles:test_row_is_white_by_default()
    lu.assertTrue(Locker.IsHash(self.test.mock, self.test:Row(ROW.bow, "dynamic_list_item_main_color"), "COLOR_WHITE"))
end

function TestLockerHandles:test_SetColor_colors_row()
    self.test:Weapon("bow", "SetColor", "COLOR_YELLOW")

    lu.assertTrue(Locker.IsHash(self.test.mock, self.test:Row(ROW.bow, "dynamic_list_item_main_color"), "COLOR_YELLOW"))
end

--- Sets the bow's prompt keys and its place icon.
function TestLockerHandles:SetBowKeys()
    self.test:Weapon("bow", "Set", {
        prompts = { store = { enabled = false, visible = false }, toggle = { visible = false } },
        placeIcon = "MENU_ICON_ON_HORSE",
    })
end

function TestLockerHandles:test_prompts_key_hides_and_turns_off_store()
    self:SetBowKeys()

    lu.assertFalse(self.test:Row(ROW.bow, "dynamic_list_item_prompt_dleft_visible"))
    lu.assertFalse(self.test:Row(ROW.bow, "dynamic_list_item_prompt_dleft_enabled"))
end

function TestLockerHandles:test_prompts_key_hides_first_equip_prompt()
    self:SetBowKeys()

    lu.assertFalse(self.test:Row(ROW.bow, "dynamic_list_item_prompt_toggle_visible"))
end

function TestLockerHandles:test_placeIcon_sets_row_end_icon()
    self:SetBowKeys()

    lu.assertTrue(self.test:HasIcon(ROW.bow, "MENU_ICON_ON_HORSE"))
end

function TestLockerHandles:test_unset_gives_place_icon_back()
    self:SetBowKeys()

    self.test:Api(function(api)
        api.GetWeapon("bow"):Set({ prompts = api.unset, placeIcon = api.unset })
    end)

    lu.assertTrue(self.test:HasIcon(ROW.bow, "MENU_ICON_HOLSTER"))
end

function TestLockerHandles:test_weapon_footer_shows_while_focused()
    self.test:Weapon("bow", "SetFooter", "Grandpa's bow")

    Locker.Focus(self.test.mock, ROW.bow)

    lu.assertEquals(self.test:Root("footer_text"), "Grandpa's bow")
end

function TestLockerHandles:test_unset_footer_gives_tab_footer_back()
    self.test:Weapon("bow", "SetFooter", "Grandpa's bow")

    self.test:Api(function(api)
        api.GetWeapon("bow"):SetFooter(api.unset)
    end)
    Locker.Focus(self.test.mock, ROW.bow)

    lu.assertEquals(self.test:Root("footer_text"), "")
end

-- ===================================================================
-- Closing, reopening and interrupts
-- ===================================================================

TestLockerClosing = newClass(Test.OpenSample)

--- Opens the sample again without a horse or holster, on the Locker tab.
---@return boolean? ok
function TestLockerClosing:Reopen()
    return self.test:Open({ weapons = newSample(), horse = false, offhand = false, tab = "locker" })
end

--- Closes the locker as the consumer and runs two frames.
function TestLockerClosing:Close()
    self.test:Api(function(api)
        api.Close()
    end)
    self.test.mock.ticks(2)
end

function TestLockerClosing:test_Close_closes_with_script_reason()
    self:Close()

    lu.assertEquals(self.test:LastEvent("close").reason, "script")
    lu.assertFalse(self.test.app.running)
end

function TestLockerClosing:test_opens_again_on_asked_tab()
    self:Close()

    lu.assertTrue(self:Reopen())
    lu.assertEquals(self.test.mock.get(PAGE .. ".tabIndex"), 1)
end

function TestLockerClosing:test_without_horse_there_is_no_stow()
    self:Close()

    self:Reopen()

    lu.assertFalse(self.test:Row(1, "dynamic_list_item_prompt_dright_enabled"))
    lu.assertFalse(self.test:Row(1, "dynamic_list_item_prompt_dright_visible"))
end

function TestLockerClosing:test_without_holster_there_is_no_off_hand_prompt()
    self:Close()

    self:Reopen()

    lu.assertFalse(self.test:Row(1, "dynamic_list_item_prompt_option_visible"))
end

function TestLockerClosing:test_interrupt_closes_it_with_notice()
    local test = self.test
    local helpsBefore = test.game.helps

    test.mock.ped.dead = true
    test.mock.ticks(40)

    lu.assertEquals(test:LastEvent("close").reason, "interrupt")
    lu.assertEquals(test.game.helps - helpsBefore, 1)
end

function TestLockerClosing:test_opens_again_after_interrupt()
    local test = self.test
    test.mock.ped.dead = true
    test.mock.ticks(40)
    test.mock.ped.dead = nil

    lu.assertTrue(self:Reopen())
end

function TestLockerClosing:test_backing_out_closes_with_back_reason()
    self.test.app.running = false
    self.test.mock.ticks(2)

    lu.assertEquals(self.test:LastEvent("close").reason, "back")
end

function TestLockerClosing:test_stopping_opener_closes_locker()
    self.test.mock.stop(CONSUMER)
    self.test.mock.ticks(2)

    lu.assertFalse(self.test.app.running)
end

TestLockerEmpty = newClass(function(test)
    test:Open({
        weapons = {
            { weapon = "WEAPON_REVOLVER_CATTLEMAN", place = "equipped", slot = "sidearm" },
        },
        tab = "locker",
    })
end)

function TestLockerEmpty:test_locker_with_nothing_stored_opens()
    lu.assertTrue(self.test.app.running)
    lu.assertEquals(Locker.CountRows(self.test.mock), 0)
end

function TestLockerEmpty:test_empty_locker_tab_shows_its_line()
    lu.assertTrue(self.test.mock.get(PAGE .. ".weapon_list_hint_visible"))
end

function TestLockerEmpty:test_no_bars_without_rows()
    lu.assertFalse(self.test.mock.get(PAGE .. ".weapon_stat_visible"))
end

-- ===================================================================
-- A locker the server opens and decides
-- ===================================================================

TestLockerServer = newClass(function(test)
    local mock = test.mock
    test.decided = {}
    mock.callServerExport(nil, "native-locker", "SetMoveHandler", function(player, request)
        test.decided[#test.decided + 1] = request
        if request.action == "stow" then return false, "No horse here." end
        mock.callServerExport(nil, "native-locker", "ApplyMovesFor", player, request.moves)
        return true
    end)
    mock.callServerExport(nil, "native-locker", "OpenFor", mock.serverId, {
        weapons = {
            { id = 1, weapon = "WEAPON_REVOLVER_CATTLEMAN", place = "equipped", slot = "sidearm" },
            { id = 2, weapon = "WEAPON_RIFLE_VARMINT", place = "locker", label = "Varmint" },
        },
    })
    mock.ticks(5)
end)

--- Uses the Varmint's prompt and runs five more frames.
---@param prompt string
function TestLockerServer:UseVarmint(prompt)
    self.test:Use(2, prompt)
    self.test.mock.ticks(5)
end

function TestLockerServer:test_OpenFor_opens_locker_with_server_weapons()
    lu.assertTrue(self.test.app.running)
    lu.assertEquals(self.test:Row(2, "dynamic_list_item_raw_text_entry"), "Varmint")
end

function TestLockerServer:test_server_handler_decides_move()
    self:UseVarmint(STOW)

    lu.assertEquals(#self.test.decided, 1)
end

function TestLockerServer:test_refused_move_moves_nothing_and_shows_reason()
    self:UseVarmint(STOW)

    lu.assertTrue(self.test:HasIcon(2, "MENU_ICON_WEAPON_LOCKER"))
    lu.assertStrContains(tostring(self.test:Root("footer_text")), "No horse here.")
end

function TestLockerServer:test_allowed_move_moves_weapon()
    self:UseVarmint(STOW)

    self:UseVarmint(SHOULDER)

    lu.assertEquals(#self.test.decided, 2)
    lu.assertTrue(self.test:HasIcon(2, "MENU_ICON_HOLSTER"))
end

function TestLockerServer:test_CloseFor_closes_server_locker()
    self.test.mock.callServerExport(nil, "native-locker", "CloseFor", self.test.mock.serverId)
    self.test.mock.ticks(3)

    lu.assertFalse(self.test.app.running)
end

-- ===================================================================
-- Debug and /native_locker
-- ===================================================================

TestLockerCommand = newClass()

function TestLockerCommand:test_state_says_no_locker_is_open()
    local before = #self.test.mock.log

    Fixture.RunCommand(self.test.mock, "native_locker", { "state" }, 1)

    lu.assertStrContains(Fixture.GetLogSince(self.test.mock, before), "No weapon locker is open.")
end

function TestLockerCommand:test_state_prints_open_locker()
    self.test:OpenSample()
    local before = #self.test.mock.log

    Fixture.RunCommand(self.test.mock, "native_locker", { "state" }, 1)

    local log = Fixture.GetLogSince(self.test.mock, before)
    lu.assertStrContains(log, "The open weapon locker:")
    lu.assertStrContains(log, "Springfield")
end

function TestLockerCommand:test_SetDebug_off_stops_debug_warnings()
    self.test:Api(function(api)
        api.SetDebug(false)
    end)
    local before = #self.test.mock.log

    self.test:OpenSample()

    lu.assertNotStrContains(Fixture.GetLogSince(self.test.mock, before), "WEAPON_MELEE_KNIFE")
end

os.exit(lu.LuaUnit.run())
