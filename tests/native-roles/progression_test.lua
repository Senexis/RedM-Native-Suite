-- Integration tests for native-roles' role progression app, run against the
-- mock with a consumer resource and its server side: role, rank and kit item
-- handles, the datastore fields of the role cards and a role's page, every
-- action as an event that changes nothing until a handler sets it, the
-- rank-up toast, opening and closing, interrupts, the game's own launches,
-- the server API, removing and an owner stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Support = require("support.roles")

local API <const> = "resources/native-roles/client/api.lua"
local SERVER_API <const> = "resources/native-roles/server/api.lua"
local CONSUMER <const> = "consumer"

local SELECT <const> = Support.SELECT
local PAGE <const> = Support.PAGE
local CHANNEL <const> = Support.CHANNEL

-- The events the consumer listens to
local EVENTS <const> = {
    "open",
    "close",
    "focus",
    "page",
    "unlock",
    "claim",
    "buy",
    "tokens",
    "start",
}

-- The Trader most tests add: five kit items over the first two tabs
local TRADER <const> = {
    id = "trader",
    style = "trader",
    rankCount = 7,
    ranks = {
        [1] = {
            label = "Butcher Table",
            icon = { "inventory_items_mp", "upgrade_camp_butcher_table" },
            image = { "roles_large", "table" },
        },
        [3] = { label = "$50" },
    },
    kit = {
        { id = "apple", rank = 1, label = "Apple" },
        { id = "knife", rank = 1, label = "Knife", price = { cash = 25 }, retail = 40 },
        { id = "satchel", rank = 2, label = "Satchel", price = false, tokens = 2 },
        { id = "watch", rank = 3, label = "Watch", price = { gold = 2 }, tokens = 1 },
        { id = "lantern", rank = 6, label = "Lantern", price = { cash = 10 } },
    },
}

-- The locked Collector with a gold unlock price
local COLLECTOR <const> = {
    id = "collector",
    style = "collector",
    rankCount = 5,
    locked = true,
    lockedTooltip = "Hold Unlock to become a Collector.",
    unlockPrice = { gold = 15 },
}

-- ===================================================================
-- Fixture
-- ===================================================================

local Roles = Support.NewClass()

--- Starts native-lib, native-roles and the consumer with its server side. The
--- consumer records every event it hears and runs the answer set for it.
---@return table roles The fixture.
local function startRoles()
    local self = Support.Start(Roles)
    self.heard = {}
    self.answers = {}
    self.mock.start(CONSUMER, { API })
    self.server = self.mock.startServer(CONSUMER, { SERVER_API })

    for _, name in ipairs(EVENTS) do
        self:Api("AddEventHandler", name, function(event)
            self.heard[name] = self.heard[name] or {}
            self.heard[name][#self.heard[name] + 1] = event
            if self.answers[name] then
                self.answers[name](event)
            end
        end)
    end

    return self
end

--- Calls a NativeRoles function as the consumer.
---@param name string The function.
---@param ... any Its arguments.
---@return any ...
function Roles:Api(name, ...)
    local arguments = table.pack(...)
    return Fixture.CallApi(self.mock, CONSUMER, "NativeRoles", function(api)
        return api[name](table.unpack(arguments, 1, arguments.n))
    end)
end

--- Calls a method of a handle as the consumer.
---@param handle table The handle.
---@param method string The method.
---@param ... any Its arguments.
---@return any ...
function Roles:Call(handle, method, ...)
    return self:CallAs(CONSUMER, handle, method, ...)
end

--- Gets a role's rank handle as the consumer.
---@param role table The role's handle.
---@param number integer The rank.
---@return table? rank
function Roles:Rank(role, number)
    return self:Call(role, "GetRank", number)
end

--- Gets a role's kit item handle as the consumer.
---@param role table The role's handle.
---@param id string The item's id.
---@return table? item
function Roles:Item(role, id)
    return self:Call(role, "GetKitItem", id)
end

--- Adds the Trader.
---@return table trader
function Roles:AddTrader()
    self.trader = self:Api("AddRole", TRADER)
    return self.trader
end

--- Adds the Trader and the locked Collector.
function Roles:AddBoth()
    self:AddTrader()
    self.collector = self:Api("AddRole", COLLECTOR)
end

--- Opens the app as the consumer.
---@param options table?
---@return boolean ok
---@return string? reason
function Roles:Open(options)
    return self:OpenAs(CONSUMER, options)
end

--- Closes the app as the consumer and runs two frames.
function Roles:Close()
    self:Api("Close")
    self.mock.ticks(2)
end

--- Gets the last event the consumer heard by a name.
---@param name string
---@return table? event
function Roles:Last(name)
    local list = self.heard[name]
    return list and list[#list]
end

--- Counts the events the consumer heard by a name.
---@param name string
---@return integer
function Roles:Count(name)
    return self.heard[name] and #self.heard[name] or 0
end

--- Adds both roles with the Trader at rank 3, new, a quarter through its bar,
--- and opens the cards.
function Roles:OpenCards()
    self:AddBoth()
    self:Call(self.trader, "Update", {
        rank = 3,
        new = true,
        progressMin = 0,
        progressMax = 1000,
        progress = 250,
    })
    self.mock.ticks(1)
    lu.assertTrue(self:Open())
end

--- Opens the cards, sets the Trader's ranks and kit, and accepts its card.
--- Ranks 1-3 are complete with rank 1's reward given, rank 4 is current, the
--- apple is owned and every item but the lantern unlocked.
function Roles:OpenTraderPage()
    self:OpenCards()
    local trader = self.trader
    self:Call(self:Rank(trader, 1), "Update", {
        status = "complete",
        given = true,
        progressMax = 1000,
        progress = 1000,
    })
    self:Call(self:Rank(trader, 2), "SetStatus", "complete")
    self:Call(self:Rank(trader, 3), "SetStatus", "complete")
    self:Call(self:Rank(trader, 4), "Update", {
        status = "current",
        progressMin = 3000,
        progressMax = 4000,
        progress = 3250,
    })
    self:Call(trader, "SetTotalText", "Trader Progress - 3250/10000XP")
    self:Call(self:Item(trader, "apple"), "Update", { unlocked = true, owned = true })
    for _, id in ipairs({ "knife", "satchel", "watch" }) do
        self:Call(self:Item(trader, id), "SetUnlocked", true)
    end
    self:Send("ITEM_SELECTED", "RP_UI_EVENT_ROLE_CARD", SELECT .. ".role_card_1")
end

--- Moves the Trader's page to its second tab.
function Roles:NextTab()
    self.mock.set(PAGE .. ".tabIndex", 1)
    self:Send("TAB_PAGE_INCREMENT", "RP_UI_EVENT_TAB_FILTER_ROLE_SUBGROUP")
end

--- Counts the log lines that contain a text.
---@param text string
---@return integer
function Roles:CountLog(text)
    local count = 0
    for _, line in ipairs(self.mock.log) do
        if line:find(text, 1, true) then
            count = count + 1
        end
    end

    return count
end

--- Makes a test class whose tests start from a fresh fixture, with setup run
--- on it.
---@param setup function? Gets the fixture.
---@return table class
local function newClass(setup)
    local class = {}
    function class:setUp()
        self.roles = startRoles()
        if setup then
            setup(self.roles)
        end
    end
    function class:tearDown()
        local mock = self.roles.mock
        -- The class outlives its tests: let the mock go
        self.roles = nil
        Fixture.AssertNoErrors(mock)
    end
    return class
end

-- ===================================================================
-- Handles
-- ===================================================================

TestRolesStart = newClass()

function TestRolesStart:test_Open_refuses_with_no_roles()
    local ok, reason = self.roles:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "noRoles")
end

function TestRolesStart:test_config_names_only_library_settings()
    lu.assertEquals(self.roles:CountLog("NativeLib.Set"), 0)
end

TestRolesHandles = newClass(Roles.AddTrader)

function TestRolesHandles:test_AddRole_returns_role_handle()
    lu.assertEquals(self.roles.trader.id, "trader")
end

function TestRolesHandles:test_GetRole_finds_role_by_id()
    lu.assertEquals(self.roles:Api("GetRole", "trader").id, "trader")
    lu.assertNil(self.roles:Api("GetRole", "nope"))
end

function TestRolesHandles:test_role_starts_unlocked_at_rank_zero_without_star()
    local roles = self.roles
    local trader = roles.trader

    lu.assertFalse(roles:Call(trader, "GetLocked"))
    lu.assertEquals(roles:Call(trader, "Get", "rank"), 0)
    lu.assertFalse(roles:Call(trader, "GetNew"))
end

function TestRolesHandles:test_ranks_round_up_to_full_tab_of_five()
    lu.assertNotNil(self.roles:Rank(self.roles.trader, 10))
    lu.assertNil(self.roles:Rank(self.roles.trader, 11))
end

function TestRolesHandles:test_rank_has_its_reward_and_starts_locked()
    local roles = self.roles
    local rank = roles:Rank(roles.trader, 1)

    lu.assertEquals(roles:Call(rank, "GetLabel"), "Butcher Table")
    lu.assertEquals(roles:Call(rank, "GetStatus"), "locked")
    lu.assertFalse(roles:Call(rank, "GetGiven"))
end

function TestRolesHandles:test_kit_item_without_price_is_free()
    local roles = self.roles
    local apple = roles:Item(roles.trader, "apple")

    lu.assertEquals(#roles:Call(roles.trader, "GetKitItems"), 5)
    lu.assertEquals(roles:Call(apple, "GetPrice"), {})
end

function TestRolesHandles:test_kit_item_starts_locked_and_not_owned()
    local roles = self.roles
    local apple = roles:Item(roles.trader, "apple")

    lu.assertFalse(roles:Call(apple, "GetUnlocked"))
    lu.assertFalse(roles:Call(apple, "GetOwned"))
end

function TestRolesHandles:test_AddRole_refuses_role_without_id()
    lu.assertNil(self.roles:Api("AddRole", { id = "" }))
end

function TestRolesHandles:test_AddRole_refuses_unknown_key()
    lu.assertNil(self.roles:Api("AddRole", { id = "x", colour = 1 }))
end

function TestRolesHandles:test_AddRole_refuses_unknown_style()
    lu.assertNil(self.roles:Api("AddRole", { id = "x", style = "lawman" }))
end

function TestRolesHandles:test_AddRole_refuses_more_than_200_ranks()
    lu.assertNil(self.roles:Api("AddRole", { id = "x", rankCount = 201 }))
end

function TestRolesHandles:test_AddRole_refuses_kit_item_past_last_rank()
    lu.assertNil(self.roles:Api("AddRole", { id = "x", kit = { { id = "far", rank = 6 } } }))
end

function TestRolesHandles:test_AddRole_refuses_rank_past_last()
    lu.assertNil(self.roles:Api("AddRole", { id = "x", ranks = { [9] = {} } }))
end

function TestRolesHandles:test_AddRole_warns_about_refused_definition()
    self.roles:Api("AddRole", { id = "x", style = "lawman" })

    lu.assertEquals(self.roles:CountLog("A value was refused"), 1)
end

function TestRolesHandles:test_setter_refuses_wrong_type()
    lu.assertFalse(self.roles:Call(self.roles.trader, "SetLocked", "yes"))
end

function TestRolesHandles:test_setter_refuses_unknown_key()
    lu.assertFalse(self.roles:Call(self.roles.trader, "SetNope", 1))
end

function TestRolesHandles:test_SetRankCount_refuses_fewer_ranks_than_kit_item_rank()
    lu.assertFalse(self.roles:Call(self.roles.trader, "SetRankCount", 4))
end

function TestRolesHandles:test_SetStatus_refuses_unknown_status()
    local rank = self.roles:Rank(self.roles.trader, 1)

    lu.assertFalse(self.roles:Call(rank, "SetStatus", "done"))
end

function TestRolesHandles:test_SetPrice_refuses_two_currencies()
    local watch = self.roles:Item(self.roles.trader, "watch")

    lu.assertFalse(self.roles:Call(watch, "SetPrice", { cash = 1, gold = 1 }))
end

function TestRolesHandles:test_SetTokens_refuses_zero()
    local watch = self.roles:Item(self.roles.trader, "watch")

    lu.assertFalse(self.roles:Call(watch, "SetTokens", 0))
end

TestRolesOrder = newClass(Roles.AddBoth)

function TestRolesOrder:test_GetRoles_returns_roles_in_order_added()
    local list = self.roles:Api("GetRoles")

    lu.assertEquals(#list, 2)
    lu.assertEquals(list[1].id, "trader")
end

function TestRolesOrder:test_SetOrder_sorts_roles()
    self.roles:Call(self.roles.collector, "SetOrder", -1)

    lu.assertEquals(self.roles:Api("GetRoles")[1].id, "collector")
end

-- ===================================================================
-- The role cards
-- ===================================================================

TestRolesCards = newClass(Roles.OpenCards)

function TestRolesCards:test_launches_app_with_default_entry()
    lu.assertTrue(self.roles.app.running)
    lu.assertEquals(self.roles.app.entry, self.roles:Hash("default"))
end

function TestRolesCards:test_open_is_heard()
    lu.assertEquals(self.roles:Count("open"), 1)
end

function TestRolesCards:test_IsOpen_returns_true()
    lu.assertTrue(self.roles:Api("IsOpen"))
end

function TestRolesCards:test_list_holds_one_card_per_role()
    local cards = self.roles:List(SELECT .. ".RoleCardList")

    lu.assertEquals(#cards, 2)
    lu.assertEquals(cards[1].template, "role_card_entry")
end

function TestRolesCards:test_cards_show_game_role_names()
    local roles = self.roles

    lu.assertEquals(roles:Label(roles:Card(1, "label")), "Trader")
    lu.assertEquals(roles:Label(roles:Card(2, "label")), "Collector")
end

function TestRolesCards:test_styled_card_shows_game_description()
    local description = self.roles:Label(self.roles:Card(1, "description"))

    lu.assertStrContains(description, "Traders manage their very own businesses")
end

function TestRolesCards:test_card_picture_is_written_as_hashes()
    local roles = self.roles

    lu.assertEquals(roles:Card(1, "textureTxd"), roles.mock.joaat("pm_roles_mp_index"))
    lu.assertEquals(roles:Card(1, "textureName"), roles.mock.joaat("MP_ROLES_OVERVIEW_TRADER"))
end

function TestRolesCards:test_card_shows_role_badge()
    lu.assertEquals(self.roles:Card(1, "levelTextureName"), self.roles.mock.joaat("MP_ROLES_TRADER_TIER"))
end

function TestRolesCards:test_card_shows_rank_and_tier()
    lu.assertEquals(self.roles:Card(1, "level"), "3")
    lu.assertEquals(self.roles:Label(self.roles:Card(1, "levelName")), "Novice")
end

function TestRolesCards:test_card_bar_is_progress_past_minimum()
    local roles = self.roles

    lu.assertEquals(roles:Card(1, "levelXPText"), "250/1000XP")
    lu.assertEquals(roles:Card(1, "levelXPValue"), 250)
    lu.assertEquals(roles:Card(1, "levelXPMax"), 1000)
end

function TestRolesCards:test_bar_minimum_and_maximum_can_be_anything()
    local roles = self.roles

    roles:Call(roles.trader, "SetProgressMin", 200)
    roles:Call(roles.trader, "SetProgressMax", 300)
    roles.mock.ticks(1)

    lu.assertEquals(roles:Card(1, "levelXPValue"), 50)
    lu.assertEquals(roles:Card(1, "levelXPMax"), 100)
end

function TestRolesCards:test_SetProgressText_sets_bar_text()
    self.roles:Call(self.roles.trader, "SetProgressText", "3 of 5 Medals")
    self.roles.mock.ticks(1)

    lu.assertEquals(self.roles:Card(1, "levelXPText"), "3 of 5 Medals")
end

function TestRolesCards:test_star_is_new_property()
    lu.assertFalse(self.roles:Card(1, "locked"))
    lu.assertTrue(self.roles:Card(1, "new"))
end

function TestRolesCards:test_locked_role_has_lock()
    lu.assertTrue(self.roles:Card(2, "locked"))
    lu.assertFalse(self.roles:Card(2, "new"))
end

function TestRolesCards:test_locked_role_with_price_has_unlock_prompt()
    lu.assertTrue(self.roles:Card(2, "prompt_option_held_visible"))
    lu.assertEquals(self.roles:Card(2, "prompt_option_held_raw_text"), "~COLOR_VIP~Unlock (~BLIP_GOLD~15)~s~")
end

function TestRolesCards:test_unlocked_role_has_no_unlock_prompt()
    lu.assertFalse(self.roles:Card(1, "prompt_option_held_visible"))
end

function TestRolesCards:test_unlock_prompt_keys_show_and_disable_it()
    local roles = self.roles

    roles:Call(roles.trader, "Update", {
        unlockVisible = true,
        unlockEnabled = false,
        unlockText = "Earn It",
    })
    roles.mock.ticks(1)

    lu.assertTrue(roles:Card(1, "prompt_option_held_visible"))
    lu.assertFalse(roles:Card(1, "prompt_option_held_enabled"))
    lu.assertEquals(roles:Card(1, "prompt_option_held_raw_text"), "Earn It")
end

function TestRolesCards:test_level_text_and_enabled_keys_set_card_fields()
    local roles = self.roles

    roles:Call(roles.trader, "Update", { levelText = "IX", enabled = false })
    roles.mock.ticks(1)

    lu.assertEquals(roles:Card(1, "level"), "IX")
    lu.assertFalse(roles:Card(1, "dynamic_list_item_enabled"))
end

function TestRolesCards:test_nil_gives_card_fields_back_to_rules()
    local roles = self.roles
    roles:Call(roles.trader, "Update", {
        unlockVisible = true,
        unlockEnabled = false,
        unlockText = "Earn It",
        levelText = "IX",
        enabled = false,
    })
    roles:Call(roles.trader, "Update", {
        unlockVisible = false,
        unlockEnabled = false,
        unlockText = false,
        levelText = false,
        enabled = false,
    })

    for _, key in ipairs({ "unlockVisible", "unlockEnabled", "levelText", "enabled" }) do
        roles:Call(roles.trader, "Set", key, nil)
    end
    roles.mock.ticks(1)

    lu.assertFalse(roles:Card(1, "prompt_option_held_visible"))
    lu.assertEquals(roles:Card(1, "level"), "3")
    lu.assertTrue(roles:Card(1, "dynamic_list_item_enabled"))
end

function TestRolesCards:test_accepting_card_sends_card_hash_on_app_channel()
    local roles = self.roles

    lu.assertEquals(roles:Card(1, "dynamic_list_item_select_hash"), roles.mock.joaat("RP_UI_EVENT_ROLE_CARD"))
    lu.assertEquals(roles:Card(1, "dynamic_list_item_event_channel_hash"), roles.mock.joaat(CHANNEL))
end

function TestRolesCards:test_focused_card_shows_game_tooltip()
    self.roles:Send("ITEM_FOCUSED", 0, SELECT .. ".role_card_1")

    lu.assertEquals(self.roles:Root("tooltip_raw_text"), "View your character Role progression")
    lu.assertFalse(self.roles:Root("tooltip_lock_visible"))
end

function TestRolesCards:test_focus_is_heard_with_role()
    self.roles:Send("ITEM_FOCUSED", 0, SELECT .. ".role_card_1")

    local event = self.roles:Last("focus")
    lu.assertEquals(event.role.id, "trader")
    lu.assertNil(event.rank)
end

function TestRolesCards:test_focusing_changes_nothing()
    self.roles:Send("ITEM_FOCUSED", 0, SELECT .. ".role_card_1")

    lu.assertTrue(self.roles:Call(self.roles.trader, "GetNew"))
end

function TestRolesCards:test_locked_card_shows_locked_tooltip_with_lock()
    self.roles:Send("ITEM_FOCUSED", 0, SELECT .. ".role_card_2")

    lu.assertEquals(self.roles:Root("tooltip_raw_text"), "Hold Unlock to become a Collector.")
    lu.assertTrue(self.roles:Root("tooltip_lock_visible"))
end

-- ===================================================================
-- Unlocking from a card
-- ===================================================================

TestRolesUnlock = newClass(Roles.OpenCards)

--- Holds the unlock prompt on the Collector's card.
function TestRolesUnlock:Unlock()
    self.roles:Send("ITEM_SELECTED", "RP_UI_EVENT_ROLE_CARD_UNLOCK_ROLE", SELECT .. ".role_card_2")
end

function TestRolesUnlock:test_unlock_is_heard_with_role()
    self:Unlock()

    lu.assertEquals(self.roles:Last("unlock").role.id, "collector")
end

function TestRolesUnlock:test_refused_unlock_shows_why_and_changes_nothing()
    self.roles.answers.unlock = function(event)
        event:Refuse("You can't afford this.")
    end

    self:Unlock()

    lu.assertTrue(self.roles:Call(self.roles.collector, "GetLocked"))
    lu.assertEquals(self.roles:Root("tooltip_raw_text"), "~COLOR_RED~You can't afford this.")
end

function TestRolesUnlock:test_handler_unlocking_role_redraws_card()
    self.roles.answers.unlock = function(event)
        event.role:SetLocked(false)
        event.role:SetNew(true)
    end

    self:Unlock()

    lu.assertFalse(self.roles:Card(2, "locked"))
    lu.assertTrue(self.roles:Card(2, "new"))
    lu.assertFalse(self.roles:Card(2, "prompt_option_held_visible"))
end

function TestRolesUnlock:test_unlocked_role_stale_prompt_sends_nothing()
    self.roles.answers.unlock = function(event)
        event.role:SetLocked(false)
    end
    self:Unlock()
    self.roles.answers.unlock = nil

    self:Unlock()

    lu.assertEquals(self.roles:Count("unlock"), 1)
end

-- ===================================================================
-- A role's page
-- ===================================================================

TestRolesPage = newClass(Roles.OpenTraderPage)

function TestRolesPage:test_accepting_card_shows_role_on_tab_after_its_rank()
    lu.assertEquals(self.roles:Page("roleGoogleName"), "Trader")
    lu.assertEquals(self.roles:Page("tabIndex"), 0)
end

function TestRolesPage:test_page_is_heard_with_role()
    lu.assertEquals(self.roles:Last("page").role.id, "trader")
end

function TestRolesPage:test_title_shows_role_and_rank()
    lu.assertEquals(self.roles:Page("roleName"), "Trader - Rank 3")
end

function TestRolesPage:test_tab_shows_tier_focused_on_next_rank()
    local roles = self.roles

    lu.assertEquals(roles:Page("tabCount"), 2)
    lu.assertEquals(roles:Page("tabName"), "Novice")
    lu.assertEquals(roles:Page("startRank"), 3)
end

function TestRolesPage:test_kit_heading_is_game_text()
    lu.assertEquals(self.roles:Label(self.roles:Page("rank_kit_label")), "Novice Kit")
end

function TestRolesPage:test_rank_list_holds_tab_five_ranks()
    local list = self.roles:List(PAGE .. ".rank_reward_list")

    lu.assertEquals(#list, 5)
    lu.assertEquals(list[1].template, "rank_reward_entry")
end

function TestRolesPage:test_kit_list_holds_items_on_tab_ranks()
    local list = self.roles:List(PAGE .. ".rank_kit_list")

    lu.assertEquals(#list, 4)
    lu.assertEquals(list[1].template, "rank_kit_entry")
end

function TestRolesPage:test_ruler_shows_ranks_up_to_role_rank()
    local roles = self.roles

    lu.assertEquals(roles:Page("rank_slot_0"), "0")
    lu.assertEquals(roles:Page("rank_slot_3"), "3")
    lu.assertTrue(roles:Page("rank_slot_3_enabled"))
    lu.assertFalse(roles:Page("rank_slot_4_enabled"))
end

function TestRolesPage:test_total_line_is_text_set()
    lu.assertEquals(self.roles:Page("rank_total_xp_text"), "Trader Progress - 3250/10000XP")
    lu.assertTrue(self.roles:Page("rank_total_xp_visible"))
end

function TestRolesPage:test_plays_screen_effect()
    lu.assertTrue(self.roles.effects.MP_RewardsExposureLoop)
end

function TestRolesPage:test_complete_given_rank_shows_tick()
    lu.assertTrue(self.roles:Page("rank_item_1.unlocked"))
    lu.assertTrue(self.roles:Page("rank_item_1.owned"))
end

function TestRolesPage:test_rank_shows_reward_icon()
    lu.assertEquals(self.roles:Page("rank_item_1.textureName"), self.roles.mock.joaat("upgrade_camp_butcher_table"))
end

function TestRolesPage:test_rank_meter_is_progress_past_minimum()
    local roles = self.roles

    lu.assertEquals(roles:Page("rank_item_4.xpValue"), 250)
    lu.assertEquals(roles:Page("rank_item_4.xpMax"), 1000)
end

function TestRolesPage:test_unreached_rank_with_reward_shows_lock()
    local roles = self.roles

    roles:Call(roles:Rank(roles.trader, 4), "SetLabel", "Wagon")
    roles.mock.ticks(1)

    lu.assertFalse(roles:Page("rank_item_4.unlocked"))
end

function TestRolesPage:test_rank_without_reward_shows_no_lock()
    lu.assertTrue(self.roles:Page("rank_item_4.unlocked"))
    lu.assertTrue(self.roles:Page("rank_item_5.unlocked"))
end

function TestRolesPage:test_given_rank_without_reward_shows_no_tick()
    local roles = self.roles

    roles:Call(roles:Rank(roles.trader, 2), "SetGiven", true)
    roles.mock.ticks(1)

    lu.assertFalse(roles:Page("rank_item_2.owned"))
end

function TestRolesPage:test_ranks_have_no_prompt()
    lu.assertFalse(self.roles:Page("rank_item_1.dynamic_list_item_prompt_visible"))
end

function TestRolesPage:test_owned_item_has_tick_and_no_prompts()
    lu.assertTrue(self.roles:Page("kit_item_1.owned"))
    lu.assertFalse(self.roles:Page("kit_item_1.dynamic_list_item_prompt_visible"))
end

function TestRolesPage:test_unlocked_item_accept_prompt_says_price()
    local roles = self.roles

    lu.assertTrue(roles:Page("kit_item_2.dynamic_list_item_prompt_visible"))
    lu.assertEquals(roles:Label(roles:Page("kit_item_2.dynamic_list_item_prompt_text")), "Buy ($25.00)")
end

function TestRolesPage:test_item_without_price_has_only_held_prompt()
    lu.assertFalse(self.roles:Page("kit_item_3.dynamic_list_item_prompt_visible"))
    lu.assertTrue(self.roles:Page("kit_item_3.dynamic_list_item_prompt_option_visible"))
end

function TestRolesPage:test_item_with_price_and_tokens_shows_both()
    local roles = self.roles

    lu.assertEquals(roles:Label(roles:Page("kit_item_4.dynamic_list_item_prompt_text")), "Buy (2 Gold Bars)")
    lu.assertEquals(roles:Page("kit_item_4.item_token_count"), "1")
    lu.assertTrue(roles:Page("kit_item_4.item_token_visible"))
end

function TestRolesPage:test_held_prompt_has_game_text()
    lu.assertStrContains(self.roles:Page("kit_item_4.dynamic_list_item_prompt_option_raw_text"), "Unlock")
end

function TestRolesPage:test_locked_item_shows_only_lock()
    local roles = self.roles

    roles:Call(roles:Item(roles.trader, "watch"), "SetUnlocked", false)
    roles.mock.ticks(1)

    lu.assertFalse(roles:Page("kit_item_4.unlocked"))
    lu.assertFalse(roles:Page("kit_item_4.item_token_visible"))
end

function TestRolesPage:test_item_prompts_send_game_hashes()
    local roles = self.roles

    lu.assertEquals(roles:Page("kit_item_4.dynamic_list_item_select_hash"), roles.mock.joaat("RP_UI_EVENT_KIT_INVENTORY_ITEM"))
    lu.assertEquals(roles:Page("kit_item_4.dynamic_list_item_prompt_option_select_hash"), roles.mock.joaat("RP_UI_EVENT_SELECT_UNLOCK_INVENTORY_ITEM_VIA_TOKEN"))
end

function TestRolesPage:test_title_and_total_line_keys_set_fields()
    local roles = self.roles

    roles:Call(roles.trader, "Update", { title = "My Trader", totalVisible = false })
    roles.mock.ticks(1)

    lu.assertEquals(roles:Page("roleName"), "My Trader")
    lu.assertFalse(roles:Page("rank_total_xp_visible"))
end

function TestRolesPage:test_rank_unlocked_and_prompt_keys_set_fields()
    local roles = self.roles

    roles:Call(roles:Rank(roles.trader, 1), "Update", { unlocked = false, promptVisible = true })
    roles.mock.ticks(1)

    lu.assertFalse(roles:Page("rank_item_1.unlocked"))
    lu.assertTrue(roles:Page("rank_item_1.dynamic_list_item_prompt_visible"))
end

function TestRolesPage:test_nil_gives_page_fields_back_to_rules()
    local roles = self.roles
    local rank = roles:Rank(roles.trader, 1)
    roles:Call(roles.trader, "Update", { title = "My Trader", totalVisible = false })
    roles:Call(rank, "Update", { unlocked = false, promptVisible = true })

    roles:Call(roles.trader, "Set", "title", nil)
    roles:Call(roles.trader, "Set", "totalVisible", nil)
    roles:Call(rank, "Set", "unlocked", nil)
    roles:Call(rank, "Set", "promptVisible", nil)
    roles.mock.ticks(1)

    lu.assertEquals(roles:Page("roleName"), "Trader - Rank 3")
    lu.assertTrue(roles:Page("rank_total_xp_visible"))
    lu.assertTrue(roles:Page("rank_item_1.unlocked"))
    lu.assertFalse(roles:Page("rank_item_1.dynamic_list_item_prompt_visible"))
end

function TestRolesPage:test_change_redraws_page_in_place()
    local roles = self.roles

    roles:Call(roles.trader, "SetRank", 6)
    roles.mock.ticks(1)

    lu.assertEquals(roles:Page("roleName"), "Trader - Rank 6")
end

TestRolesPageFocus = newClass(Roles.OpenTraderPage)

function TestRolesPageFocus:test_focused_rank_shows_reward_and_status_line()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_1")

    lu.assertEquals(self.roles:Page("label"), "Butcher Table")
    lu.assertEquals(self.roles:Page("rank_xp_text"), "Rank 1 Complete")
end

function TestRolesPageFocus:test_given_reward_says_so()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_1")

    lu.assertEquals(self.roles:Root("tooltip_raw_text"), "You earned this reward.")
end

function TestRolesPageFocus:test_focus_is_heard_with_rank()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_1")

    local event = self.roles:Last("focus")
    lu.assertEquals(event.rank.number, 1)
    lu.assertNil(event.item)
end

function TestRolesPageFocus:test_focused_reward_picture_fades_in()
    local roles = self.roles
    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_1")

    roles.mock.ticks(20)

    lu.assertEquals(roles:Page("largeTextureTxd"), roles.mock.joaat("roles_large"))
    lu.assertEquals(roles:Page("largeTextureName"), roles.mock.joaat("table"))
    lu.assertEquals(roles:Page("largeTextureAlpha"), 100)
end

function TestRolesPageFocus:test_current_rank_shows_progress()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_4")

    lu.assertEquals(self.roles:Page("rank_xp_text"), "Rank 4 Progress - 250/1000XP")
    lu.assertTrue(self.roles:Page("rank_xp_enabled"))
end

function TestRolesPageFocus:test_SetProgressText_sets_rank_line()
    local roles = self.roles
    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_4")

    roles:Call(roles:Rank(roles.trader, 4), "SetProgressText", "Win 2 more races")
    roles.mock.ticks(1)

    lu.assertEquals(roles:Page("rank_xp_text"), "Win 2 more races")
end

function TestRolesPageFocus:test_current_rank_reward_says_its_rank_with_lock()
    local roles = self.roles
    roles:Call(roles:Rank(roles.trader, 4), "SetLabel", "Wagon")
    roles.mock.ticks(1)

    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_4")

    lu.assertEquals(roles:Root("tooltip_raw_text"), "Unlocks when you reach Trader Rank 4")
    lu.assertTrue(roles:Root("tooltip_lock_visible"))
end

function TestRolesPageFocus:test_complete_reward_not_given_is_on_its_way()
    local roles = self.roles

    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_3")

    lu.assertEquals(roles:Root("tooltip_raw_text"), "This reward is on its way.")
    lu.assertFalse(roles:Root("tooltip_lock_visible"))
end

function TestRolesPageFocus:test_locked_role_rank_reward_says_unlock_role()
    local roles = self.roles
    roles:Call(roles.trader, "SetLocked", true)
    roles:Call(roles:Rank(roles.trader, 4), "SetLabel", "Wagon")
    roles.mock.ticks(1)

    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_4")

    lu.assertEquals(roles:Root("tooltip_raw_text"), "Unlock the Trader Role first.")
    lu.assertTrue(roles:Root("tooltip_lock_visible"))
end

function TestRolesPageFocus:test_rank_without_reward_own_tooltip_has_no_lock()
    local roles = self.roles
    roles:Call(roles:Rank(roles.trader, 5), "SetTooltip", "Keep going")
    roles.mock.ticks(1)

    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_5")

    lu.assertEquals(roles:Root("tooltip_raw_text"), "Keep going")
    lu.assertFalse(roles:Root("tooltip_lock_visible"))
end

function TestRolesPageFocus:test_locked_rank_says_so()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_5")

    lu.assertEquals(self.roles:Page("rank_xp_text"), "Rank 5 Locked")
    lu.assertFalse(self.roles:Page("rank_xp_enabled"))
end

function TestRolesPageFocus:test_focused_item_shows_name_and_retail_line()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".kit_item_2")

    lu.assertEquals(self.roles:Page("label"), "Knife")
    lu.assertEquals(self.roles:Page("retail_price"), "$40.00 Retail")
end

function TestRolesPageFocus:test_buyable_item_tooltip_says_price()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".kit_item_2")

    lu.assertEquals(self.roles:Root("tooltip_raw_text"), "Buy this item for $25.00.")
end

function TestRolesPageFocus:test_focus_is_heard_with_item()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".kit_item_2")

    lu.assertEquals(self.roles:Last("focus").item.id, "knife")
end

function TestRolesPageFocus:test_owned_item_tooltip_is_game_text()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".kit_item_1")

    lu.assertEquals(self.roles:Root("tooltip_raw_text"), "Owned")
end

function TestRolesPageFocus:test_item_without_picture_fades_old_one_out()
    local roles = self.roles
    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".rank_item_1")
    roles.mock.ticks(20)

    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".kit_item_1")
    roles.mock.ticks(20)

    lu.assertEquals(roles:Page("largeTextureAlpha"), 0)
    lu.assertEquals(roles:Page("largeTextureName"), 0)
end

-- ===================================================================
-- Taking kit items
-- ===================================================================

TestRolesKit = newClass(Roles.OpenTraderPage)

--- Accepts a kit item's prompt.
---@param index integer The item's position.
function TestRolesKit:Take(index)
    self.roles:Send("ITEM_SELECTED", "RP_UI_EVENT_KIT_INVENTORY_ITEM", PAGE .. ".kit_item_" .. index)
end

--- Holds a kit item's token prompt.
---@param index integer The item's position.
function TestRolesKit:UseTokens(index)
    self.roles:Send("ITEM_SELECTED", "RP_UI_EVENT_SELECT_UNLOCK_INVENTORY_ITEM_VIA_TOKEN", PAGE .. ".kit_item_" .. index)
end

function TestRolesKit:test_buy_is_heard_with_role_and_item()
    self:Take(4)

    local event = self.roles:Last("buy")
    lu.assertEquals(event.item.id, "watch")
    lu.assertEquals(event.role.id, "trader")
end

function TestRolesKit:test_refused_buy_shows_why_and_changes_nothing()
    local roles = self.roles
    roles.answers.buy = function(event)
        event:Refuse("You can't afford this.")
    end

    self:Take(4)

    lu.assertFalse(roles:Call(roles:Item(roles.trader, "watch"), "GetOwned"))
    lu.assertEquals(roles:Root("tooltip_raw_text"), "You can't afford this.")
end

function TestRolesKit:test_refusal_on_page_drops_markup()
    local roles = self.roles
    roles.answers.buy = function(event)
        event:Refuse("~COLOR_YELLOW~You can't~s~ afford this.")
    end

    self:Take(4)

    lu.assertEquals(roles:Root("tooltip_raw_text"), "You can't afford this.")
    lu.assertFalse(roles:Root("tooltip_lock_visible"))
end

function TestRolesKit:test_moving_focus_clears_refusal()
    local roles = self.roles
    roles.answers.buy = function(event)
        event:Refuse("You can't afford this.")
    end
    self:Take(4)

    roles:Send("ITEM_FOCUSED", 0, PAGE .. ".kit_item_3")

    lu.assertNotStrContains(roles:Root("tooltip_raw_text"), "afford")
end

function TestRolesKit:test_tokens_is_heard_from_held_prompt()
    self:UseTokens(4)

    lu.assertEquals(self.roles:Last("tokens").item.id, "watch")
end

function TestRolesKit:test_handler_owning_item_redraws_it_without_prompts()
    local roles = self.roles
    roles.answers.tokens = function(event)
        event.item:SetOwned(true)
    end

    self:UseTokens(4)

    lu.assertTrue(roles:Page("kit_item_4.owned"))
    lu.assertFalse(roles:Page("kit_item_4.dynamic_list_item_prompt_visible"))
    lu.assertFalse(roles:Page("kit_item_4.item_token_visible"))
end

function TestRolesKit:test_handler_owning_items_plays_take_sound_each_time()
    local roles = self.roles
    roles.answers.tokens = function(event)
        event.item:SetOwned(true)
    end
    roles.answers.buy = roles.answers.tokens

    self:UseTokens(4)
    self:Take(2)

    local take = "season_reward_minor_update@Season_Rewards_Sounds"
    lu.assertEquals(roles.mock.sounds, { take, take })
end

function TestRolesKit:test_owned_item_stale_prompt_sends_nothing()
    local roles = self.roles
    roles.answers.tokens = function(event)
        event.item:SetOwned(true)
    end
    self:UseTokens(4)

    self:Take(4)

    lu.assertEquals(roles:Count("buy"), 0)
end

function TestRolesKit:test_free_item_accept_prompt_sends_claim()
    local roles = self.roles
    local apple = roles:Item(roles.trader, "apple")
    roles.answers.claim = function(event)
        event.item:SetOwned(true)
    end
    roles:Call(apple, "SetOwned", false)
    roles.mock.ticks(1)

    self:Take(1)

    lu.assertEquals(roles:Last("claim").item.id, "apple")
    lu.assertTrue(roles:Call(apple, "GetOwned"))
end

function TestRolesKit:test_item_without_tokens_sends_nothing_from_held_prompt()
    self:UseTokens(2)

    lu.assertEquals(self.roles:Count("tokens"), 0)
end

--- Sets every key of the watch's prompts and badge.
function TestRolesKit:SetWatchKeys()
    local roles = self.roles
    roles:Call(roles:Item(roles.trader, "watch"), "Update", {
        tokenText = "x2",
        tokenVisible = true,
        takeVisible = true,
        takeEnabled = false,
        takeText = "Earn",
        tokenPromptText = "Trade",
        tokenPromptVisible = true,
    })
    roles.mock.ticks(1)
end

function TestRolesKit:test_token_badge_keys_set_fields()
    self:SetWatchKeys()

    lu.assertEquals(self.roles:Page("kit_item_4.item_token_count"), "x2")
    lu.assertTrue(self.roles:Page("kit_item_4.item_token_visible"))
end

function TestRolesKit:test_accept_prompt_keys_set_fields()
    local roles = self.roles

    self:SetWatchKeys()

    lu.assertTrue(roles:Page("kit_item_4.dynamic_list_item_prompt_visible"))
    lu.assertFalse(roles:Page("kit_item_4.dynamic_list_item_prompt_enabled"))
    lu.assertEquals(roles:Label(roles:Page("kit_item_4.dynamic_list_item_prompt_text")), "Earn")
end

function TestRolesKit:test_held_prompt_keys_set_fields()
    self:SetWatchKeys()

    lu.assertEquals(self.roles:Page("kit_item_4.dynamic_list_item_prompt_option_raw_text"), "Trade")
    lu.assertTrue(self.roles:Page("kit_item_4.dynamic_list_item_prompt_option_visible"))
end

function TestRolesKit:test_nil_gives_kit_item_fields_back_to_rules()
    local roles = self.roles
    self:SetWatchKeys()
    roles:Call(roles:Item(roles.trader, "watch"), "SetOwned", true)
    local watch = roles:Item(roles.trader, "watch")

    for _, key in ipairs({
        "tokenText",
        "tokenVisible",
        "takeVisible",
        "takeEnabled",
        "takeText",
        "tokenPromptText",
        "tokenPromptVisible",
    }) do
        roles:Call(watch, "Set", key, nil)
    end
    roles.mock.ticks(1)

    lu.assertFalse(roles:Page("kit_item_4.item_token_visible"))
    lu.assertFalse(roles:Page("kit_item_4.dynamic_list_item_prompt_visible"))
end

-- ===================================================================
-- Changing tab
-- ===================================================================

TestRolesTabs = newClass(function(roles)
    roles:OpenTraderPage()
    roles:NextTab()
end)

function TestRolesTabs:test_tab_moves_to_next_tier()
    local roles = self.roles

    lu.assertEquals(roles:Page("tabName"), "Promising")
    lu.assertEquals(roles:Label(roles:Page("rank_kit_label")), "Promising Kit")
end

function TestRolesTabs:test_kit_list_is_filled_again_for_tier()
    lu.assertEquals(#self.roles:List(PAGE .. ".rank_kit_list"), 1)
    lu.assertFalse(self.roles:Page("kit_item_1.unlocked"))
end

function TestRolesTabs:test_ruler_starts_at_rank_before_tab()
    lu.assertEquals(self.roles:Page("rank_slot_0"), "5")
end

function TestRolesTabs:test_locked_item_says_its_rank()
    self.roles:Send("ITEM_FOCUSED", 0, PAGE .. ".kit_item_1")

    lu.assertEquals(self.roles:Root("tooltip_raw_text"), "Unlocks when you reach Trader Rank 6")
    lu.assertTrue(self.roles:Root("tooltip_lock_visible"))
end

function TestRolesTabs:test_locked_item_stale_prompt_sends_nothing()
    self.roles:Send("ITEM_SELECTED", "RP_UI_EVENT_KIT_INVENTORY_ITEM", PAGE .. ".kit_item_1")

    lu.assertEquals(self.roles:Count("buy"), 0)
end

function TestRolesTabs:test_unlocking_item_redraws_it_in_place()
    local roles = self.roles

    roles:Call(roles:Item(roles.trader, "lantern"), "SetUnlocked", true)
    roles.mock.ticks(1)

    lu.assertTrue(roles:Page("kit_item_1.unlocked"))
end

function TestRolesTabs:test_item_added_to_tab_fills_list_again()
    local roles = self.roles

    roles:Call(roles.trader, "AddKitItem", { id = "rope", rank = 7, label = "Rope" })
    roles.mock.ticks(1)

    lu.assertEquals(#roles:List(PAGE .. ".rank_kit_list"), 2)
end

-- ===================================================================
-- The rank-up toast
-- ===================================================================

TestRolesToast = newClass(function(roles)
    roles:AddTrader()
    roles.toastsBefore = #roles.mock.toasts
    roles.shown = roles:Call(roles.trader, "ShowRankUp", 6)
end)

function TestRolesToast:test_ShowRankUp_shows_game_rank_up_toast()
    local roles = self.roles
    local toast = roles.mock.toasts[#roles.mock.toasts]

    lu.assertTrue(roles.shown)
    lu.assertEquals(#roles.mock.toasts, roles.toastsBefore + 1)
    lu.assertEquals(toast.title, "Trader Rank Up")
    lu.assertEquals(toast.text, "Rank 6")
end

function TestRolesToast:test_toast_prompt_sends_role_and_rank_to_app()
    local roles = self.roles
    local toast = roles.mock.toasts[#roles.mock.toasts]

    lu.assertEquals(toast.hash, roles:Hash("NATIVE_ROLES_RANK_UP:trader"))
    lu.assertEquals(toast.int, 6)
    lu.assertEquals(toast.app, roles:Hash("role_progression"))
end

function TestRolesToast:test_toast_has_style_icon_and_app_entry()
    local roles = self.roles
    local toast = roles.mock.toasts[#roles.mock.toasts]

    lu.assertEquals(toast.iconDict, roles:Hash("toasts_mp_generic"))
    lu.assertEquals(toast.iconTexture, roles:Hash("MP_ROLES_TRADER"))
    lu.assertEquals(toast.entry, roles:Hash("default"))
end

function TestRolesToast:test_new_toast_takes_last_one_off_screen()
    local roles = self.roles
    local first = roles.mock.toasts[#roles.mock.toasts]

    roles:Call(roles.trader, "ShowRankUp", 7)

    lu.assertEquals(roles.mock.removedToasts, { first.id })
end

function TestRolesToast:test_toast_changes_nothing()
    lu.assertEquals(self.roles:Call(self.roles.trader, "Get", "rank"), 0)
end

-- ===================================================================
-- Backing out and the toast's prompt
-- ===================================================================

TestRolesBackOut = newClass(function(roles)
    roles:OpenTraderPage()
    roles:Send("ITEM_SELECTED", "RP_UI_EVENT_PROGRESSION_BACK_OUT")
end)

function TestRolesBackOut:test_backing_out_stops_drawing_page()
    local roles = self.roles

    roles:Call(roles.trader, "SetRank", 6)
    roles.mock.ticks(1)

    lu.assertEquals(roles:Page("roleName"), "Trader - Rank 3")
end

function TestRolesBackOut:test_screen_effect_stops_on_cards()
    self.roles.mock.ticks(2)

    lu.assertNil(self.roles.effects.MP_RewardsExposureLoop)
end

function TestRolesBackOut:test_toast_prompt_shows_role_on_its_rank()
    local roles = self.roles
    roles:Call(roles.trader, "SetRank", 6)

    roles:Send("FEED_MESSAGE_INTERACTED", "NATIVE_ROLES_RANK_UP:trader", nil, 6)

    lu.assertEquals(roles:Page("roleGoogleName"), "Trader")
    lu.assertEquals(roles:Page("tabName"), "Promising")
    lu.assertEquals(roles:Page("startRank"), 0)
end

-- ===================================================================
-- Opening and closing
-- ===================================================================

TestRolesClosing = newClass(function(roles)
    roles:AddBoth()
    lu.assertTrue(roles:Open())
end)

function TestRolesClosing:test_player_closing_app_ends_session()
    self.roles.app.running = false
    self.roles.mock.ticks(2)

    lu.assertEquals(self.roles:Last("close").reason, "back")
    lu.assertFalse(self.roles:Api("IsOpen"))
end

function TestRolesClosing:test_Close_closes_app_and_says_why()
    self.roles:Close()

    lu.assertEquals(self.roles:Last("close").reason, "script")
    lu.assertFalse(self.roles.app.running)
end

function TestRolesClosing:test_Open_refuses_when_open()
    local ok, reason = self.roles:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "open")
end

function TestRolesClosing:test_Open_on_role_writes_page_and_moves_app_to_it()
    local roles = self.roles
    roles:Close()

    lu.assertTrue(roles:Open({ role = "collector" }))

    lu.assertEquals(roles:Page("roleGoogleName"), "Collector")
    lu.assertEquals(roles.app.transitions[#roles.app.transitions], roles:Hash("to_role_details"))
end

function TestRolesClosing:test_page_is_heard_when_opening_on_role()
    self.roles:Close()

    self.roles:Open({ role = "collector" })

    lu.assertEquals(self.roles:Last("page").role.id, "collector")
end

function TestRolesClosing:test_Open_refuses_unknown_role()
    self.roles:Close()

    local ok, reason = self.roles:Open({ role = "nope" })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "unknownRole")
end

TestRolesTransitioning = newClass(function(roles)
    roles:AddBoth()
    roles.transitioning = true
    local isTransitioning = roles.mock.globals.IsUiappTransitioningByHash
    roles.mock.globals.IsUiappTransitioningByHash = function(...)
        if roles.transitioning then return 1 end
        return isTransitioning(...)
    end
    roles.transitionsBefore = #roles.app.transitions
    roles.opened = roles:Open({ role = "trader" })
    roles.mock.ticks(3)
end)

function TestRolesTransitioning:test_opens_on_role_while_app_transitions()
    lu.assertTrue(self.roles.opened)
end

function TestRolesTransitioning:test_link_to_page_waits_while_app_cannot_take_it()
    lu.assertEquals(#self.roles.app.transitions, self.roles.transitionsBefore)
end

function TestRolesTransitioning:test_link_follows_once_app_can_take_it()
    local roles = self.roles

    roles.transitioning = false
    roles.mock.ticks(1)

    lu.assertEquals(#roles.app.transitions, roles.transitionsBefore + 1)
    lu.assertEquals(roles.app.transitions[#roles.app.transitions], roles:Hash("to_role_details"))
end

-- ===================================================================
-- Interrupts
-- ===================================================================

TestRolesInterrupts = newClass(Roles.AddBoth)

function TestRolesInterrupts:test_interrupt_keeps_it_from_opening()
    self.roles.mock.ped.dead = true

    local ok, reason = self.roles:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "dead")
end

function TestRolesInterrupts:test_opens_once_interrupt_ends()
    self.roles.mock.ped.dead = true
    self.roles:Open()
    self.roles.mock.ped.dead = nil

    lu.assertTrue(self.roles:Open())
end

function TestRolesInterrupts:test_damage_closes_it()
    local roles = self.roles
    roles:Open()

    roles.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", { 1, 0, 0, 0, 0, 0, 0, 0, 0 })
    roles.mock.ticks(3)

    lu.assertEquals(roles:Last("close").reason, "interrupt")
    lu.assertFalse(roles.app.running)
end

function TestRolesInterrupts:test_turning_suite_uis_off_closes_it()
    local roles = self.roles
    roles:Open()

    roles.mock.run("native-roles", function()
        roles.mock.resources["native-roles"].env.NativeLib.Interrupts.Disable("Cutscene")
    end)
    roles.mock.ticks(3)

    lu.assertEquals(roles:Last("close").reason, "disabled")
    lu.assertFalse(roles.app.running)
end

function TestRolesInterrupts:test_opens_once_suite_uis_are_turned_on_again()
    local roles = self.roles
    local env = roles.mock.resources["native-roles"].env
    roles.mock.run("native-roles", env.NativeLib.Interrupts.Disable, "Cutscene")
    roles.mock.ticks(3)

    roles.mock.run("native-roles", env.NativeLib.Interrupts.Enable)
    roles.mock.ticks(10)

    lu.assertTrue(roles:Open())
end

-- ===================================================================
-- The game launching the app itself
-- ===================================================================

TestRolesGameLaunch = newClass(Roles.AddBoth)

--- Launches the app as the game does and runs ten frames.
function TestRolesGameLaunch:Launch()
    self.roles.app.running = true
    self.roles.app.active = true
    self.roles.mock.ticks(10)
end

function TestRolesGameLaunch:test_toast_launch_starts_session_without_launching_again()
    local roles = self.roles
    local launches = roles.app.launches
    roles.mock.PostUiEvent(CHANNEL, {
        event = "FEED_MESSAGE_INTERACTED",
        hash = "NATIVE_ROLES_RANK_UP:collector",
        intParam = 1,
    })

    self:Launch()

    lu.assertTrue(roles:Api("IsOpen"))
    lu.assertEquals(roles.app.launches, launches)
end

function TestRolesGameLaunch:test_toast_launch_opens_on_toast_role()
    local roles = self.roles
    roles.mock.PostUiEvent(CHANNEL, {
        event = "FEED_MESSAGE_INTERACTED",
        hash = "NATIVE_ROLES_RANK_UP:collector",
        intParam = 1,
    })

    self:Launch()

    lu.assertEquals(roles:Page("roleGoogleName"), "Collector")
    lu.assertEquals(roles.app.transitions[#roles.app.transitions], roles:Hash("to_role_details"))
end

function TestRolesGameLaunch:test_game_launch_closes_when_interrupt_applies()
    local roles = self.roles
    roles.mock.ped.dead = true

    self:Launch()

    lu.assertFalse(roles:Api("IsOpen"))
    lu.assertFalse(roles.app.running)
end

-- ===================================================================
-- The server API
-- ===================================================================

TestRolesServer = newClass(Roles.AddBoth)

--- Calls a server NativeRoles function as the consumer's server side.
---@param name string
---@param ... any
function TestRolesServer:CallServer(name, ...)
    self.roles.mock.run("server:" .. CONSUMER, self.roles.server.NativeRoles[name], ...)
end

function TestRolesServer:test_OpenFor_opens_role_page_on_player_screen()
    self:CallServer("OpenFor", self.roles.mock.serverId, { role = "trader" })
    self.roles.mock.ticks(10)

    lu.assertTrue(self.roles:Api("IsOpen"))
    lu.assertEquals(self.roles:Page("roleGoogleName"), "Trader")
end

function TestRolesServer:test_CloseFor_closes_it()
    self:CallServer("OpenFor", self.roles.mock.serverId, { role = "trader" })
    self.roles.mock.ticks(10)

    self:CallServer("CloseFor", self.roles.mock.serverId)
    self.roles.mock.ticks(3)

    lu.assertFalse(self.roles:Api("IsOpen"))
end

-- ===================================================================
-- Removing and stopping
-- ===================================================================

TestRolesRemoving = newClass(Roles.AddBoth)

function TestRolesRemoving:test_kit_item_can_be_removed()
    local roles = self.roles

    lu.assertTrue(roles:Call(roles:Item(roles.trader, "apple"), "Remove"))
    lu.assertNil(roles:Item(roles.trader, "apple"))
end

function TestRolesRemoving:test_role_can_be_removed()
    local roles = self.roles

    lu.assertTrue(roles:Call(roles.collector, "Remove"))
    lu.assertNil(roles:Api("GetRole", "collector"))
end

function TestRolesRemoving:test_cards_follow_removed_role()
    local roles = self.roles
    roles:Call(roles.collector, "Remove")
    roles.mock.ticks(1)

    roles:Open()

    lu.assertEquals(#roles:List(SELECT .. ".RoleCardList"), 1)
end

function TestRolesRemoving:test_stopped_resource_roles_are_removed()
    local roles = self.roles

    roles.mock.stop(CONSUMER)
    roles.mock.ticks(1)
    roles.mock.start("second", { API })

    local ok, reason = Fixture.CallApi(roles.mock, "second", "NativeRoles", function(api)
        return api.Open()
    end)
    lu.assertFalse(ok)
    lu.assertEquals(reason, "noRoles")
end

function TestRolesRemoving:test_stopping_core_closes_app()
    local roles = self.roles
    roles:Open()

    roles.mock.stop("native-roles")

    lu.assertFalse(roles.app.running)
end

TestRolesPauseMenu = newClass(function(roles)
    roles.mock.globals.IsPauseMenuActive = function()
        return 1
    end
end)

function TestRolesPauseMenu:test_pause_menu_launch_with_no_roles_is_refused()
    local roles = self.roles

    roles.app.running = true
    roles.mock.ticks(5)

    lu.assertFalse(roles.app.running)
    lu.assertFalse(roles:Api("IsOpen"))
end

function TestRolesPauseMenu:test_pause_menu_launch_with_no_roles_is_refused_again()
    local roles = self.roles
    roles.app.running = true
    roles.mock.ticks(75)

    roles.app.running = true
    roles.mock.ticks(5)

    lu.assertFalse(roles.app.running)
    lu.assertFalse(roles:Api("IsOpen"))
end

os.exit(lu.LuaUnit.run())
