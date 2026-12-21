-- Integration tests for native-abilities' app, run against the mock with a
-- consumer: the pages' fields, changes while open, focus and the purchase line,
-- buying, categories, equipping, upgrades, closing, interrupts, the game's own
-- launch, another player's loadout, the server's calls, Reset and restarts

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Abilities = require("support.abilities")

-- The app's events and the parameters it posts them with
local LOAD <const> = "ABILITY_CARD_UI_EVENT_MENU_LOAD_LOCAL_PLAYER_EVENT"
local FOCUS <const> = "ABILITY_CARD_UI_EVENT_FOCUS_EVENT"
local BUY <const> = "ABILITY_CARD_UI_EVENT_BUY_CARD_EVENT"
local SELECT_SLOT <const> = "ABILITY_CARD_UI_EVENT_LOADOUT_CARD_SELECT_SLOT_EVENT"
local FILTER <const> = "ABILITY_CARD_UI_EVENT_CATEGORY_FILTER_EVENT"
local EQUIP <const> = "ABILITY_CARD_UI_EVENT_EQUIP_CARD_EVENT"
local REMOVE <const> = "ABILITY_CARD_UI_EVENT_LOADOUT_CARD_REMOVE_CARD_EVENT"
local SLOT_FOCUS <const> = "ABILITY_CARD_UI_EVENT_LOADOUT_CARD_FOCUS_EVENT"
local VIEW_UPGRADES <const> = "ABILITY_CARD_UI_EVENT_VIEW_UPGRADES_EVENT"
local UPGRADE_FOCUS <const> = "ABILITY_CARD_UI_EVENT_UPGRADE_CARD_FOCUS_EVENT"
local UPGRADE <const> = "ABILITY_CARD_UI_EVENT_UPGRADE_CARD_EVENT"

--- Creates a test class with a fresh mock, native-abilities and the consumer,
--- which sets a loadout: Paint It Black owned at tier II in slot 1 with
--- progress 3 of 5, Horseman owned, Slow and Steady locked, slot 4 locked at
--- rank 40 and a card of its own, Medic.
---@param opened boolean? Whether setUp opens the app and loads its pages.
---@return table class
local function newClass(opened)
    local class = {}

    function class:setUp()
        self.mock = Fixture.NewMock()
        self.app, self.machine, self.server = Abilities.Start(self.mock)
        self.heard, self.answers = Abilities.Listen(self.mock)
        self:SetLoadout()
        self.mock.ticks(20)
        if opened then
            self:Open()
            self:Send("NEW_PAGE", LOAD)
        end
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Sets the consumer's loadout.
    function class:SetLoadout()
        self.paint = self:Call("GetCard", "paint_it_black")
        self.focus = self:Call("GetCard", "focus_fire")
        self.horseman = self:Call("GetCard", "horseman")
        self.slotOne = self:Call("GetSlot", 1)
        self.slotTwo = self:Call("GetSlot", 2)
        self:CallMethod(self.paint, "SetOwned", true)
        self:CallMethod(self.paint, "SetTier", 2)
        self:CallMethod(self.slotOne, "SetCard", self.paint)
        self:CallMethod(self.horseman, "SetOwned", true)
        self:CallMethod(self:Call("GetSlot", 4), "SetLocked", true)
        self:CallMethod(self:Call("GetSlot", 4), "SetRank", 40)
        self:CallMethod(self:Call("GetCard", "slow_and_steady"), "SetLocked", true)
        self:CallMethod(self.paint, "SetProgressMin", 0)
        self:CallMethod(self.paint, "SetProgressMax", 5)
        self:CallMethod(self.paint, "SetProgress", 3)
        self:Call("AddCard", {
            id = "medic",
            category = "recovery",
            label = "Medic",
            image = { "ability_cards_set_b", "ability_card_iron_lung" },
            tiers = { { price = { gold = 5 }, description = "Heals." } },
        })
    end

    --- Calls an API function as the consumer.
    ---@param name string The function's name.
    ---@param ... any Its arguments.
    ---@return any ... What it returns.
    function class:Call(name, ...)
        local arguments = table.pack(...)
        return Abilities.CallApi(self.mock, function(api)
            return api[name](table.unpack(arguments, 1, arguments.n))
        end)
    end

    --- Calls a method of a handle as the consumer, then runs a frame for the
    --- change to show.
    ---@param handle table The handle.
    ---@param method string The method's name.
    ---@param ... any Its arguments.
    ---@return any ... What it returns.
    function class:Change(handle, method, ...)
        local results = table.pack(Abilities.CallMethod(self.mock, handle, method, ...))
        self.mock.ticks(1)
        return table.unpack(results, 1, results.n)
    end

    --- Calls a method of a handle as the consumer.
    ---@param handle table The handle.
    ---@param method string The method's name.
    ---@param ... any Its arguments.
    ---@return any ... What it returns.
    function class:CallMethod(handle, method, ...)
        return Abilities.CallMethod(self.mock, handle, method, ...)
    end

    --- Opens the app as the consumer, then runs two frames.
    ---@param options table? The options.
    ---@return boolean ok
    ---@return string? reason
    function class:Open(options)
        local ok, reason = self:Call("Open", options)
        self.mock.ticks(2)
        return ok, reason
    end

    --- Reads a datastore field under the app's root.
    ---@param path string The path under ability_card_data.
    ---@return any
    function class:Field(path)
        return Abilities.Field(self.mock, path)
    end

    --- Reads a field of a card's container in the browser.
    ---@param id string The card's id.
    ---@param name string The field's name.
    ---@return any
    function class:CardField(id, name)
        return self:Field(Abilities.CardPath(self.mock, id) .. "." .. name)
    end

    --- Reads a field of the browser's focus card.
    ---@param name string The field's name.
    ---@return any
    function class:FocusField(name)
        return self:Field("ability_card_focus_data." .. name)
    end

    --- Reads a field that holds a label key, as the game shows it.
    ---@param path string The path under ability_card_data.
    ---@return string text
    function class:LabelText(path)
        return self.mock.globals.GetStringFromHashKey(self:Field(path))
    end

    --- Posts a UI event to the app.
    ---@param event string The event's type.
    ---@param parameter string Its hash parameter.
    ---@param container string? The container's path under ability_card_data.
    function class:Send(event, parameter, container)
        Abilities.Send(self.mock, event, parameter, container)
    end

    --- Posts a UI event on a card's container.
    ---@param event string The event's type.
    ---@param parameter string Its hash parameter.
    ---@param id string The card's id.
    function class:SendOnCard(event, parameter, id)
        self:Send(event, parameter, Abilities.CardPath(self.mock, id))
    end

    --- Gets the last event the consumer heard by a name.
    ---@param name string The event's name.
    ---@return table? event
    function class:Last(name)
        local list = self.heard[name]
        return list[#list]
    end

    --- Checks whether the last transition asked for is one by name.
    ---@param name string The transition's name.
    ---@return boolean
    function class:IsLastTransition(name)
        return Abilities.LastTransition(self.machine) == self.mock.u32(self.mock.joaat(name))
    end

    --- Gets the browse list's entries.
    ---@return table[] items { template, entry }
    function class:GetBrowseList()
        local list = self:Field("ability_card_browse_collection")
        return type(list) == "table" and list.items or {}
    end

    --- Checks whether the app is open, as the consumer sees it.
    ---@return boolean
    function class:IsOpen()
        return self:Call("IsOpen")
    end

    return class
end

TestAbilitiesOpen = newClass(true)

function TestAbilitiesOpen:test_Open_launches_app_with_wheel_entry()
    lu.assertTrue(self.app.running)
    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("FromWheel")))
end

function TestAbilitiesOpen:test_load_event_proceeds()
    lu.assertTrue(self:IsLastTransition("proceed"))
end

function TestAbilitiesOpen:test_raises_open()
    lu.assertNotNil(self:Last("open"))
end

function TestAbilitiesOpen:test_starts_on_dead_eye_without_filter()
    lu.assertEquals(self:Field("ability_card_primary_title"), "NET_PLAYER_ABILITY_CATEGORY_TITLE_DEAD_EYE")
    lu.assertFalse(self:Field("ability_card_filter_display"))
end

function TestAbilitiesOpen:test_shows_card_of_active_slot()
    lu.assertEquals(self:Field("Loadout_Ability_Card_Root_0.ability_card_title"), "ABILITY_CARD_PAINT_IT_BLACK")
end

function TestAbilitiesOpen:test_shows_locked_slot_with_its_rank()
    lu.assertFalse(self:Field("Loadout_Ability_Card_Root_3.ability_card_loadout_unlocked"))
    lu.assertEquals(self:Field("Loadout_Ability_Card_Root_3.ability_card_loadout_rank_text"), "40")
end

function TestAbilitiesOpen:test_makes_unlocked_slot_selectable()
    lu.assertTrue(self:Field("Loadout_Ability_Card_Root_1.ability_card_loadout_selectable_visible"))
end

function TestAbilitiesOpen:test_lists_six_dead_eye_cards()
    lu.assertEquals(#self:GetBrowseList(), 6)
end

function TestAbilitiesOpen:test_lists_each_card_in_its_own_container()
    local item = self:GetBrowseList()[3]

    lu.assertEquals(item.template, "ability_card")
    lu.assertEquals(item.entry, Abilities.GetHandle(self.mock, Abilities.CardPath(self.mock, "paint_it_black")))
end

function TestAbilitiesOpen:test_shows_owned_card_with_tier_from_zero()
    lu.assertTrue(self:CardField("paint_it_black", "ability_card_owned"))
    lu.assertEquals(self:CardField("paint_it_black", "ability_card_tier"), 1)
end

function TestAbilitiesOpen:test_shows_face_of_owned_card()
    lu.assertEquals(self:CardField("paint_it_black", "ability_card_texture"), self.mock.joaat("ability_card_paint_it_black"))
end

function TestAbilitiesOpen:test_shows_back_of_card_not_owned()
    lu.assertEquals(self:CardField("focus_fire", "ability_card_texture"), self.mock.joaat("ability_card_back"))
end

function TestAbilitiesOpen:test_shows_locked_card_locked_and_others_not()
    lu.assertTrue(self:CardField("slow_and_steady", "ability_card_locked"))
    lu.assertFalse(self:CardField("focus_fire", "ability_card_locked"))
end

function TestAbilitiesOpen:test_shows_tier_one_price_of_card_not_owned()
    lu.assertTrue(self:CardField("focus_fire", "ability_card_buyable"))
    lu.assertEquals(self:CardField("focus_fire", "ability_card_price_dollar"), "50")
    lu.assertEquals(self:CardField("focus_fire", "ability_card_price_cents"), "00")
end

function TestAbilitiesOpen:test_shows_progress_value_and_maximum()
    lu.assertEquals(self:CardField("paint_it_black", "ability_card_current_xp"), 3)
    lu.assertEquals(self:CardField("paint_it_black", "ability_card_max_xp"), 5)
end

TestAbilitiesChanges = newClass(true)

function TestAbilitiesChanges:test_change_waits_for_next_frame()
    self:CallMethod(self.focus, "SetLocked", true)

    lu.assertFalse(self:CardField("focus_fire", "ability_card_locked"))
end

function TestAbilitiesChanges:test_change_shows_on_next_frame()
    self:Change(self.focus, "SetLocked", true)

    lu.assertTrue(self:CardField("focus_fire", "ability_card_locked"))
end

function TestAbilitiesChanges:test_Set_sets_keys_when_given_table()
    self:Change(self.focus, "Set", { locked = true })

    lu.assertTrue(self:CardField("focus_fire", "ability_card_locked"))
end

--- Sets every key that wins over the game's rules on Focus Fire.
function TestAbilitiesChanges:SetOverrides()
    local buyText = self:Call("GetGameText", "IB_REDEEM")
    self:Change(self.focus, "Set", {
        buyable = false,
        glint = true,
        buyText = buyText,
        pulseBuy = true,
    })
end

function TestAbilitiesChanges:test_buyable_wins_over_rules_with_price()
    self:SetOverrides()

    lu.assertFalse(self:CardField("focus_fire", "ability_card_buyable"))
    lu.assertFalse(self:CardField("focus_fire", "ability_card_buyable_with_money"))
end

function TestAbilitiesChanges:test_glint_sets_glint()
    self:SetOverrides()

    lu.assertTrue(self:CardField("focus_fire", "ability_card_glint_visible"))
end

function TestAbilitiesChanges:test_pulseBuy_sets_pulse()
    self:SetOverrides()

    lu.assertTrue(self:CardField("focus_fire", "ability_card_pulse_buy"))
end

function TestAbilitiesChanges:test_buyText_writes_game_text_as_key()
    self:SetOverrides()

    lu.assertEquals(self:CardField("focus_fire", "ability_card_buyable_text"), "IB_REDEEM")
end

function TestAbilitiesChanges:test_buyText_writes_other_text_as_own_label()
    self:Change(self.focus, "SetBuyText", "Take It")

    lu.assertEquals(self:LabelText(Abilities.CardPath(self.mock, "focus_fire") .. ".ability_card_buyable_text"), "Take It")
end

function TestAbilitiesChanges:test_nil_gives_field_back_to_rules()
    self:SetOverrides()

    self:CallMethod(self.focus, "SetBuyable", nil)
    self:CallMethod(self.focus, "SetGlint", nil)
    self:CallMethod(self.focus, "SetBuyText", nil)
    self:Change(self.focus, "SetPulseBuy", nil)

    lu.assertTrue(self:CardField("focus_fire", "ability_card_buyable"))
end

function TestAbilitiesChanges:test_owned_card_shows_category_tier_color()
    lu.assertEquals(self:CardField("paint_it_black", "ability_card_color"), self.mock.u32(self.mock.joaat("ABILITY_CARD_DEAD_EYE_TIER_2")))
end

function TestAbilitiesChanges:test_SetColor_sets_color()
    self:Change(self.paint, "SetColor", "COLOR_RED")

    lu.assertEquals(self:CardField("paint_it_black", "ability_card_color"), self.mock.u32(self.mock.joaat("COLOR_RED")))
end

function TestAbilitiesChanges:test_SetColor_false_gives_default_color_back()
    self:Change(self.paint, "SetColor", "COLOR_RED")

    self:Change(self.paint, "SetColor", false)

    lu.assertEquals(self:CardField("paint_it_black", "ability_card_color"), self.mock.u32(self.mock.joaat("ABILITY_CARD_DEAD_EYE_TIER_2")))
end

TestAbilitiesFocus = newClass(true)

function TestAbilitiesFocus:test_footer_says_locked_card_is_locked()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "slow_and_steady")

    lu.assertEquals(self:Field("ability_card_footer_text"), "NET_PLAYER_ABILITY_FOOTER_ABILITY_CARD_BUY_LOCKED")
end

function TestAbilitiesFocus:test_focus_card_shows_focused_card()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "slow_and_steady")

    lu.assertEquals(self:FocusField("ability_card_title"), "ABILITY_CARD_SLOW_AND_STEADY")
end

function TestAbilitiesFocus:test_raises_focus_with_card_and_page()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "slow_and_steady")

    lu.assertEquals(self:Last("focus").card.id, "slow_and_steady")
    lu.assertEquals(self:Last("focus").page, "browse")
end

function TestAbilitiesFocus:test_card_footer_replaces_game_footer()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "slow_and_steady")

    self:Change(self:Call("GetCard", "slow_and_steady"), "SetFooter", "Finish the tutorial first.")

    lu.assertEquals(self:Field("ability_card_footer_text"), "Finish the tutorial first.")
end

function TestAbilitiesFocus:test_focus_card_shows_progress_line()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")

    lu.assertEquals(self:FocusField("ability_card_focus_xp_text"), "NET_PLAYER_ABILITY_FOCUS_XP_INFO")
end

function TestAbilitiesFocus:test_progress_line_takes_any_text()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")

    self:Change(self.paint, "SetProgressText", "3 of 5 Medals")

    lu.assertEquals(self:FocusField("ability_card_focus_xp_text"), "3 of 5 Medals")
end

function TestAbilitiesFocus:test_owned_card_purchase_line_reads_upgrade()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")

    lu.assertEquals(self:FocusField("ability_card_focus_purchase_type_text"), "IB_UPGRADE")
end

function TestAbilitiesFocus:test_upgrade_not_ready_shows_xp_required_instead_of_price()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")

    lu.assertEquals(self:FocusField("ability_card_focus_secondary_text"), "NET_PLAYER_ABILITY_ADDITIONAL_XP_REQUIRED")
    lu.assertTrue(self:FocusField("ability_card_focus_secondary_text_visible"))
    lu.assertFalse(self:FocusField("ability_card_use_money_price"))
end

function TestAbilitiesFocus:test_ready_upgrade_shows_price()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")

    self:Change(self:CallMethod(self.paint, "GetTier", 3), "SetReady", true)

    lu.assertFalse(self:FocusField("ability_card_focus_secondary_text_visible"))
    lu.assertTrue(self:FocusField("ability_card_use_money_price"))
end

function TestAbilitiesFocus:test_tier_not_affordable_fades_price()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")
    local tier = self:CallMethod(self.paint, "GetTier", 3)
    self:Change(tier, "SetReady", true)

    self:Change(tier, "SetAffordable", false)

    lu.assertFalse(self:FocusField("ability_card_is_affordable"))
end

function TestAbilitiesFocus:test_free_upgrade_reads_upgrade_reward_free()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")
    local tier = self:CallMethod(self.paint, "GetTier", 3)
    self:Change(tier, "SetReady", true)

    self:Change(tier, "SetPrice", false)

    lu.assertEquals(self:FocusField("ability_card_focus_purchase_type_text"), "NET_PLAYER_ABILITY_PRICE_TYPE_UPGRADE_VOUCHER")
    lu.assertEquals(self:FocusField("ability_card_focus_secondary_text"), "IB_FREE")
    lu.assertFalse(self:FocusField("ability_card_use_money_price"))
end

function TestAbilitiesFocus:test_note_false_hides_line()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")

    self:Change(self:CallMethod(self.paint, "GetTier", 3), "SetNote", false)

    lu.assertFalse(self:FocusField("ability_card_focus_secondary_text_visible"))
end

function TestAbilitiesFocus:test_card_to_buy_reads_price_without_line()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "focus_fire")

    lu.assertEquals(self:FocusField("ability_card_focus_purchase_type_text"), "IB_PRICE")
    lu.assertFalse(self:FocusField("ability_card_focus_secondary_text_visible"))
end

function TestAbilitiesFocus:test_card_not_affordable_cannot_be_bought_and_price_fades()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "focus_fire")

    self:Change(self:CallMethod(self.focus, "GetTier", 1), "SetAffordable", false)

    lu.assertFalse(self:CardField("focus_fire", "ability_card_buy_affordable"))
    lu.assertFalse(self:FocusField("ability_card_is_affordable"))
end

function TestAbilitiesFocus:test_free_card_reads_reward_price_free()
    self:SendOnCard("ITEM_FOCUSED", FOCUS, "focus_fire")

    self:Change(self:CallMethod(self.focus, "GetTier", 1), "SetPrice", false)

    lu.assertEquals(self:FocusField("ability_card_focus_purchase_type_text"), "SHOP_REWARD_PRICE")
    lu.assertEquals(self:FocusField("ability_card_focus_secondary_text"), "IB_FREE")
end

TestAbilitiesBuy = newClass(true)

function TestAbilitiesBuy:test_raises_buy_with_card_and_tier_one()
    self:SendOnCard("ITEM_SELECTED", BUY, "focus_fire")

    lu.assertEquals(self:Last("buy").card.id, "focus_fire")
    lu.assertEquals(self:Last("buy").tier.number, 1)
end

function TestAbilitiesBuy:test_buy_changes_nothing_by_itself()
    self:SendOnCard("ITEM_SELECTED", BUY, "focus_fire")

    lu.assertFalse(self:CallMethod(self.focus, "GetOwned"))
    lu.assertFalse(self:CardField("focus_fire", "ability_card_owned"))
end

function TestAbilitiesBuy:test_shows_card_owned_when_handler_sets_owned()
    self.answers.buy = function(buy)
        buy.card:SetOwned(true)
    end

    self:SendOnCard("ITEM_SELECTED", BUY, "focus_fire")

    lu.assertTrue(self:CallMethod(self.focus, "GetOwned"))
    lu.assertTrue(self:CardField("focus_fire", "ability_card_owned"))
end

function TestAbilitiesBuy:test_shows_refusal_in_footer_as_warning()
    self.answers.buy = function(buy)
        buy:Refuse("You can't afford this.")
    end

    self:SendOnCard("ITEM_SELECTED", BUY, "a_moment_to_recuperate")

    lu.assertTrue(self:Field("ability_card_footer_warning_state"))
    lu.assertEquals(self:Field("ability_card_footer_text"), "You can't afford this.")
end

function TestAbilitiesBuy:test_moving_focus_clears_warning()
    self.answers.buy = function(buy)
        buy:Refuse("You can't afford this.")
    end
    self:SendOnCard("ITEM_SELECTED", BUY, "a_moment_to_recuperate")

    self:SendOnCard("ITEM_FOCUSED", FOCUS, "paint_it_black")

    lu.assertFalse(self:Field("ability_card_footer_warning_state"))
end

TestAbilitiesCategories = newClass(true)

function TestAbilitiesCategories:test_selecting_slot_opens_browser()
    self:Send("ITEM_SELECTED", SELECT_SLOT, "Loadout_Ability_Card_Root_1")

    lu.assertTrue(self:IsLastTransition("to_skillslot"))
end

function TestAbilitiesCategories:test_empty_passive_slot_opens_on_combat_with_filter()
    self:Send("ITEM_SELECTED", SELECT_SLOT, "Loadout_Ability_Card_Root_1")

    lu.assertEquals(self:Field("ability_card_primary_title"), "NET_PLAYER_ABILITY_CATEGORY_TITLE_COMBAT")
    lu.assertTrue(self:Field("ability_card_filter_display"))
end

function TestAbilitiesCategories:test_next_category_is_recovery()
    self:Send("ITEM_SELECTED", SELECT_SLOT, "Loadout_Ability_Card_Root_1")

    self:Send("TAB_PAGE_INCREMENT", FILTER)

    lu.assertEquals(self:Field("ability_card_primary_title"), "NET_PLAYER_ABILITY_CATEGORY_TITLE_RECOVERY")
    lu.assertEquals(self:Last("category").category, "recovery")
end

function TestAbilitiesCategories:test_filter_wraps_past_combat_to_defense()
    self:Send("ITEM_SELECTED", SELECT_SLOT, "Loadout_Ability_Card_Root_1")

    self:Send("TAB_PAGE_DECREMENT", FILTER)

    lu.assertEquals(self:Field("ability_card_primary_title"), "NET_PLAYER_ABILITY_CATEGORY_TITLE_DEFENSE")
end

function TestAbilitiesCategories:test_browser_keeps_card_containers()
    local before = Abilities.GetHandle(self.mock, Abilities.CardPath(self.mock, "horseman"))
    self:Send("ITEM_SELECTED", SELECT_SLOT, "Loadout_Ability_Card_Root_1")

    self:Send("TAB_PAGE_INCREMENT", FILTER)
    self:Send("TAB_PAGE_DECREMENT", FILTER)

    lu.assertEquals(Abilities.GetHandle(self.mock, Abilities.CardPath(self.mock, "horseman")), before)
end

TestAbilitiesEquip = newClass(true)

local setUpOpened = TestAbilitiesEquip.setUp

function TestAbilitiesEquip:setUp()
    setUpOpened(self)
    self:Send("ITEM_SELECTED", SELECT_SLOT, "Loadout_Ability_Card_Root_1")
end

--- Makes the consumer put the card in the slot on equip and empty it on unequip.
function TestAbilitiesEquip:AnswerEquips()
    self.answers.equip = function(equip)
        equip.slot:SetCard(equip.card)
    end
    self.answers.unequip = function(unequip)
        unequip.slot:SetCard(false)
    end
end

function TestAbilitiesEquip:test_raises_equip_with_card_and_selected_slot()
    self:SendOnCard("ITEM_SELECTED", EQUIP, "horseman")

    lu.assertEquals(self:Last("equip").card.id, "horseman")
    lu.assertEquals(self:Last("equip").slot.number, 2)
end

function TestAbilitiesEquip:test_equip_changes_nothing_and_stays_on_browser()
    local transitions = #self.machine.transitions

    self:SendOnCard("ITEM_SELECTED", EQUIP, "horseman")

    lu.assertNil(self:CallMethod(self.slotTwo, "GetCard"))
    lu.assertEquals(#self.machine.transitions, transitions)
end

function TestAbilitiesEquip:test_handler_that_sets_card_equips_it_and_goes_back()
    self:AnswerEquips()

    self:SendOnCard("ITEM_SELECTED", EQUIP, "horseman")

    lu.assertEquals(self:CallMethod(self.slotTwo, "GetCard").id, "horseman")
    lu.assertTrue(self:IsLastTransition("back"))
end

function TestAbilitiesEquip:test_raises_unequip_with_slot_and_card()
    self:AnswerEquips()
    self:SendOnCard("ITEM_SELECTED", EQUIP, "horseman")

    self:Send("ITEM_SELECTED", REMOVE, "Loadout_Ability_Card_Root_1")

    lu.assertEquals(self:Last("unequip").slot.number, 2)
    lu.assertEquals(self:Last("unequip").card.id, "horseman")
end

function TestAbilitiesEquip:test_handler_that_empties_slot_unequips_it()
    self:AnswerEquips()
    self:SendOnCard("ITEM_SELECTED", EQUIP, "horseman")

    self:Send("ITEM_SELECTED", REMOVE, "Loadout_Ability_Card_Root_1")

    lu.assertNil(self:CallMethod(self.slotTwo, "GetCard"))
end

function TestAbilitiesEquip:test_empty_slot_focus_clears_and_hides_focus_card()
    self:Send("ITEM_FOCUSED", SLOT_FOCUS, "Loadout_Ability_Card_Root_1")

    lu.assertFalse(self:Field("ability_card_loadout_focus_data.ability_card_display"))
    lu.assertEquals(self:Field("ability_card_loadout_focus_data.ability_card_title"), "")
    lu.assertFalse(self:Field("ability_card_loadout_focus_data.ability_card_focus_info_visible"))
end

TestAbilitiesUpgrades = newClass(true)

--- Opens the upgrade page of Paint It Black.
function TestAbilitiesUpgrades:ViewUpgrades()
    self:SendOnCard("ITEM_SELECTED", VIEW_UPGRADES, "paint_it_black")
end

--- Gets the upgrade page's entries.
---@return table[] items
function TestAbilitiesUpgrades:GetUpgradeItems()
    return self:Field("ability_card_upgrade_collection").items
end

function TestAbilitiesUpgrades:test_card_of_one_tier_shows_it_and_hides_others()
    self:Send("ITEM_SELECTED", SELECT_SLOT, "Loadout_Ability_Card_Root_1")
    self:Send("TAB_PAGE_INCREMENT", FILTER)

    self:SendOnCard("ITEM_SELECTED", VIEW_UPGRADES, "medic")

    lu.assertEquals(self:Field("Upgrade_Ability_Card_Root_0.ability_card_title"), "Medic")
    lu.assertFalse(self:Field("Upgrade_Ability_Card_Root_1.ability_card_display"))
    lu.assertFalse(self:Field("Upgrade_Ability_Card_Root_2.ability_card_display"))
end

function TestAbilitiesUpgrades:test_View_Upgrades_opens_upgrade_page()
    self:ViewUpgrades()

    lu.assertTrue(self:IsLastTransition("to_view_upgrades"))
end

function TestAbilitiesUpgrades:test_next_tier_cannot_be_bought_until_ready()
    self:ViewUpgrades()

    lu.assertTrue(self:Field("Upgrade_Ability_Card_Root_2.ability_card_upgradeable"))
    lu.assertFalse(self:Field("Upgrade_Ability_Card_Root_2.ability_card_upgrade_affordable"))
end

function TestAbilitiesUpgrades:test_tier_had_cannot_be_upgraded()
    self:ViewUpgrades()

    lu.assertFalse(self:Field("Upgrade_Ability_Card_Root_0.ability_card_upgradeable"))
end

function TestAbilitiesUpgrades:test_tier_note_shows_under_focus_card()
    self:ViewUpgrades()
    self:CallMethod(self:CallMethod(self.paint, "GetTier", 3), "SetNote", "Win 2 more medals.")

    self:Send("ITEM_FOCUSED", UPGRADE_FOCUS, "Upgrade_Ability_Card_Root_2")

    lu.assertEquals(self:LabelText("ability_card_upgrade_focus_data.ability_card_focus_secondary_text"), "Win 2 more medals.")
    lu.assertTrue(self:Field("ability_card_upgrade_focus_data.ability_card_focus_secondary_text_visible"))
end

function TestAbilitiesUpgrades:test_ready_tier_can_be_bought_and_card_glints()
    self:ViewUpgrades()

    self:Change(self:CallMethod(self.paint, "GetTier", 3), "SetReady", true)

    lu.assertTrue(self:Field("Upgrade_Ability_Card_Root_2.ability_card_upgrade_affordable"))
    lu.assertTrue(self:Field("Loadout_Ability_Card_Root_0.ability_card_glint_visible"))
end

function TestAbilitiesUpgrades:test_changed_buy_prompt_inserts_entries_again()
    self:ViewUpgrades()
    self:GetUpgradeItems()[3].old = true

    self:Change(self:CallMethod(self.paint, "GetTier", 3), "SetReady", true)

    lu.assertEquals(#self:GetUpgradeItems(), 3)
    lu.assertNil(self:GetUpgradeItems()[3].old)
end

function TestAbilitiesUpgrades:test_other_changes_leave_entries_in_place()
    self:ViewUpgrades()
    self:GetUpgradeItems()[3].old = true

    self:Change(self.paint, "SetProgressText", "4 of 5 Medals")

    lu.assertTrue(self:GetUpgradeItems()[3].old)
end

function TestAbilitiesUpgrades:test_raises_upgrade_with_card_and_tier()
    self:ViewUpgrades()

    self:Send("ITEM_SELECTED", UPGRADE, "Upgrade_Ability_Card_Root_2")

    lu.assertEquals(self:Last("upgrade").card.id, "paint_it_black")
    lu.assertEquals(self:Last("upgrade").tier.number, 3)
end

function TestAbilitiesUpgrades:test_upgrade_changes_nothing_by_itself()
    self:ViewUpgrades()

    self:Send("ITEM_SELECTED", UPGRADE, "Upgrade_Ability_Card_Root_2")

    lu.assertEquals(self:CallMethod(self.paint, "Get", "tier"), 2)
end

function TestAbilitiesUpgrades:test_tier_set_shows_card_face()
    self:ViewUpgrades()

    self:Change(self.paint, "SetTier", 3)

    lu.assertEquals(self:Field("Upgrade_Ability_Card_Root_2.ability_card_texture"), self.mock.joaat("ability_card_paint_it_black"))
end

TestAbilitiesClose = newClass(true)

function TestAbilitiesClose:test_player_closing_app_ends_session()
    self.app.running = false
    self.mock.ticks(2)

    lu.assertEquals(self:Last("close").reason, "back")
    lu.assertFalse(self:IsOpen())
end

function TestAbilitiesClose:test_Open_opens_again_after_player_closed_it()
    self.app.running = false
    self.mock.ticks(2)

    lu.assertTrue(self:Open())
end

function TestAbilitiesClose:test_Close_waits_for_loop()
    self:Call("Close")

    lu.assertTrue(self:IsOpen())
end

function TestAbilitiesClose:test_Close_closes_app_with_script_reason()
    self:Call("Close")
    self.mock.ticks(2)

    lu.assertEquals(self:Last("close").reason, "script")
    lu.assertFalse(self.app.running)
end

function TestAbilitiesClose:test_stopping_core_closes_app_at_once()
    self.mock.stop("native-abilities")

    lu.assertFalse(self.app.running)
end

TestAbilitiesInterrupts = newClass()

function TestAbilitiesInterrupts:test_config_names_only_library_settings()
    lu.assertNotStrContains(Fixture.GetLogSince(self.mock), "NativeLib.Set")
end

function TestAbilitiesInterrupts:test_open_check_keeps_app_from_opening()
    self.mock.ped.looting = true

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "looting")
end

function TestAbilitiesInterrupts:test_opens_once_open_check_ends()
    self.mock.ped.looting = true
    self:Open()
    self.mock.ped.looting = nil

    lu.assertTrue(self:Open())
end

function TestAbilitiesInterrupts:test_open_check_leaves_open_app_open()
    self:Open()

    self.mock.ped.looting = true
    self.mock.ticks(10)

    lu.assertTrue(self:IsOpen())
end

function TestAbilitiesInterrupts:test_interrupt_keeps_app_from_opening()
    self.mock.ped.dead = true

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "dead")
end

function TestAbilitiesInterrupts:test_Open_turns_interrupts_off_when_asked()
    self.mock.ped.dead = true

    local ok = self:Open({ interrupts = false })

    lu.assertTrue(ok)
end

function TestAbilitiesInterrupts:test_damage_closes_app()
    self:Open()

    self.mock.RaiseGameEvent("EVENT_ENTITY_DAMAGED", { 1, 0, 0, 0, 0, 0, 0, 0, 0 })
    self.mock.ticks(3)

    lu.assertEquals(self:Last("close").reason, "interrupt")
    lu.assertFalse(self.app.running)
end

--- Turns the suite's UIs off, as a resource with native-lib does.
function TestAbilitiesInterrupts:DisableSuite()
    local env = self.mock.resources["native-abilities"].env
    self.mock.run("native-abilities", env.NativeLib.Interrupts.Disable, "Cutscene")
    self.mock.ticks(3)
end

function TestAbilitiesInterrupts:test_turning_suite_uis_off_closes_app()
    self:Open()

    self:DisableSuite()

    lu.assertEquals(self:Last("close").reason, "disabled")
    lu.assertFalse(self.app.running)
end

function TestAbilitiesInterrupts:test_does_not_open_while_suite_uis_are_off()
    self:DisableSuite()

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "disabled")
end

function TestAbilitiesInterrupts:test_opens_again_when_suite_uis_are_on_again()
    self:DisableSuite()

    local env = self.mock.resources["native-abilities"].env
    self.mock.run("native-abilities", env.NativeLib.Interrupts.Enable)
    self.mock.ticks(3)

    lu.assertTrue(self:Open())
end

TestAbilitiesGameLaunch = newClass()

--- Launches the app as the game does from its wheel or pause menu.
function TestAbilitiesGameLaunch:LaunchAsGame()
    self.launches = self.app.launches
    self.app.running = true
    self.mock.PostUiEvent("abilities", { event = "NEW_PAGE", hash = LOAD })
    self.mock.ticks(20)
end

function TestAbilitiesGameLaunch:test_starts_session_without_launching_again()
    self:LaunchAsGame()

    lu.assertTrue(self:IsOpen())
    lu.assertEquals(self.app.launches, self.launches)
end

function TestAbilitiesGameLaunch:test_proceeds_once_pages_are_filled()
    self:LaunchAsGame()

    lu.assertTrue(self:IsLastTransition("proceed"))
    lu.assertEquals(self:Field("Loadout_Ability_Card_Root_0.ability_card_title"), "ABILITY_CARD_PAINT_IT_BLACK")
end

function TestAbilitiesGameLaunch:test_handles_ui_events()
    self:LaunchAsGame()

    self:Send("ITEM_SELECTED", SELECT_SLOT, "Loadout_Ability_Card_Root_1")

    lu.assertTrue(self:IsLastTransition("to_skillslot"))
end

function TestAbilitiesGameLaunch:test_player_closing_it_ends_session()
    self:LaunchAsGame()

    self.app.running = false
    self.mock.ticks(2)

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(self:Last("close").reason, "back")
end

function TestAbilitiesGameLaunch:test_exits_when_interrupt_applies()
    self.mock.ped.dead = true

    self:LaunchAsGame()

    lu.assertFalse(self:IsOpen())
    lu.assertTrue(self:IsLastTransition("exit"))
end

TestAbilitiesRemote = newClass()

local setUpClosed = TestAbilitiesRemote.setUp

function TestAbilitiesRemote:setUp()
    setUpClosed(self)
    self.ok = self:Open({ remote = "Arthur" })
end

function TestAbilitiesRemote:test_opens_with_player_menu_entry()
    lu.assertTrue(self.ok)
    lu.assertEquals(self.app.entry, self.mock.u32(self.mock.joaat("FromPlayerMenu")))
end

function TestAbilitiesRemote:test_slots_cannot_be_selected()
    lu.assertFalse(self:Field("Loadout_Ability_Card_Root_0.ability_card_loadout_selectable_visible"))
end

function TestAbilitiesRemote:test_footer_names_other_player_loadout()
    self:Send("ITEM_FOCUSED", SLOT_FOCUS, "Loadout_Ability_Card_Root_0")

    lu.assertEquals(self:Field("ability_card_footer_text"), "NET_PLAYER_ABILITY_FOOTER_LOADOUT_REMOTE_PLAYER_MODE")
end

function TestAbilitiesRemote:test_nothing_can_be_bought()
    self:SendOnCard("ITEM_SELECTED", BUY, "focus_fire")

    lu.assertEquals(#self.heard.buy, 0)
end

TestAbilitiesServer = newClass()

--- Calls a server API function as the consumer's server side.
---@param name string The function's name.
function TestAbilitiesServer:CallServer(name)
    self.mock.run("server:" .. Abilities.CONSUMER, self.server.NativeAbilities[name], self.mock.serverId)
    self.mock.ticks(2)
end

function TestAbilitiesServer:test_OpenFor_opens_app_on_player_screen()
    self:CallServer("OpenFor")

    lu.assertTrue(self:IsOpen())
end

function TestAbilitiesServer:test_CloseFor_closes_app()
    self:CallServer("OpenFor")

    self:CallServer("CloseFor")

    lu.assertFalse(self:IsOpen())
end

TestAbilitiesReset = newClass()

function TestAbilitiesReset:test_Reset_puts_defaults_back()
    self:Call("Reset")

    lu.assertFalse(self:CallMethod(self.paint, "GetOwned"))
    lu.assertNil(self:CallMethod(self.slotOne, "GetCard"))
    lu.assertNil(self:Call("GetCard", "medic"))
end

TestAbilitiesRestart = newClass()

--- Stops native-abilities with its app running and starts it again.
function TestAbilitiesRestart:Restart()
    self.mock.stop("native-abilities")
    self.app.running = true
    self.starts = #self.heard.start
    Fixture.StartResource(self.mock, "resources/native-abilities")
    self.mock.trigger("onClientResourceStart", "native-abilities")
    self.mock.ticks(2)
end

function TestAbilitiesRestart:test_stopping_closes_app()
    self:Open()

    self.mock.stop("native-abilities")

    lu.assertFalse(self.app.running)
end

--- Stops native-abilities and gets an entry it had, as last written.
---@param path string? The entry's path under ability_card_data; the root by
--- default.
---@return table record The mock's record of the entry.
function TestAbilitiesRestart:StopAndGetEntry(path)
    local handle = path and Abilities.GetHandle(self.mock, path) or self.mock.get("ability_card_data").id
    self.mock.stop("native-abilities")
    return self.mock.databinding.entries[handle]
end

function TestAbilitiesRestart:test_stopping_hides_hud_card_indicators()
    lu.assertTrue(self:Field("Loadout_Ability_Card_Root_0.ability_card_equipped"))

    local slot = self:StopAndGetEntry("Loadout_Ability_Card_Root_0")

    lu.assertFalse(slot.fields.ability_card_equipped.value)
    lu.assertFalse(slot.fields.ability_card_display.value)
end

function TestAbilitiesRestart:test_stopping_turns_hud_cards_and_menu_access_off()
    local root = self:StopAndGetEntry()

    lu.assertFalse(root.fields.hudAbilityCardsVisible.value)
    lu.assertFalse(root.fields.allowMenuAccess.value)
end

function TestAbilitiesRestart:test_stopping_empties_wheel_loadout()
    local list = self:StopAndGetEntry("ability_card_loadout_collection")

    lu.assertEquals(#list.items, 0)
end

function TestAbilitiesRestart:test_stopping_removes_datastore()
    self.mock.stop("native-abilities")

    lu.assertNil(self.mock.get("ability_card_data"))
end

function TestAbilitiesRestart:test_starting_again_shows_loadout_on_hud()
    self:Restart()
    self:SetLoadout()
    self.mock.ticks(20)

    lu.assertTrue(self:Field("Loadout_Ability_Card_Root_0.ability_card_equipped"))
    lu.assertEquals(#self:Field("ability_card_loadout_collection").items, 4)
end

function TestAbilitiesRestart:test_starting_closes_app_left_running()
    self:Restart()

    lu.assertFalse(self.app.running)
end

function TestAbilitiesRestart:test_consumer_hears_start_to_set_cards_again()
    self:Restart()

    lu.assertEquals(#self.heard.start, self.starts + 1)
end

os.exit(lu.LuaUnit.run())
