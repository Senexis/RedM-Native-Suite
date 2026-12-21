-- Integration tests for native-abilities' card, tier and slot handles, run
-- against the mock with a consumer: what shows outside the app from the start,
-- the defaults, setting keys, refusals, slots, the HUD and added cards

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Abilities = require("support.abilities")

--- Creates a test class with a fresh mock, native-abilities and the consumer.
---@return table class
local function newClass()
    local class = {}

    function class:setUp()
        self.mock = Fixture.NewMock()
        Abilities.Start(self.mock)
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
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

    --- Calls a method of a handle as the consumer.
    ---@param handle table The handle.
    ---@param method string The method's name.
    ---@param ... any Its arguments.
    ---@return any ... What it returns.
    function class:CallMethod(handle, method, ...)
        return Abilities.CallMethod(self.mock, handle, method, ...)
    end

    --- Reads a field of a loadout slot's container on the HUD.
    ---@param number integer The slot's number, 1-4.
    ---@param name string The field's name.
    ---@return any
    function class:GetSlotField(number, name)
        return Abilities.Field(self.mock, ("Loadout_Ability_Card_Root_%d.%s"):format(number - 1, name))
    end

    return class
end

TestAbilitiesStart = newClass()

function TestAbilitiesStart:test_turns_hud_card_display_on()
    lu.assertTrue(Abilities.Field(self.mock, "hudAbilityCardsVisible"))
end

function TestAbilitiesStart:test_turns_wheel_menu_prompt_on()
    lu.assertTrue(Abilities.Field(self.mock, "allowMenuAccess"))
end

function TestAbilitiesStart:test_fills_wheel_loadout_list_with_four_slots()
    local list = Abilities.Field(self.mock, "ability_card_loadout_collection")

    lu.assertEquals(#list.items, 4)
end

function TestAbilitiesStart:test_shows_every_slot_empty_and_unlocked()
    for number = 1, 4 do
        lu.assertFalse(self:GetSlotField(number, "ability_card_equipped"))
        lu.assertTrue(self:GetSlotField(number, "ability_card_loadout_unlocked"))
        lu.assertEquals(self:GetSlotField(number, "ability_card_loadout_index"), number - 1)
    end
end

TestAbilitiesHandles = newClass()

function TestAbilitiesHandles:test_GetCards_returns_game_cards()
    lu.assertEquals(#self:Call("GetCards"), 33)
end

function TestAbilitiesHandles:test_GetCard_returns_handle_by_id()
    lu.assertEquals(self:Call("GetCard", "paint_it_black").id, "paint_it_black")
end

function TestAbilitiesHandles:test_GetCard_returns_nil_when_card_is_unknown()
    lu.assertNil(self:Call("GetCard", "nope"))
end

function TestAbilitiesHandles:test_card_starts_not_owned_and_not_locked()
    local paint = self:Call("GetCard", "paint_it_black")

    lu.assertFalse(self:CallMethod(paint, "GetOwned"))
    lu.assertFalse(self:CallMethod(paint, "GetLocked"))
end

function TestAbilitiesHandles:test_card_starts_with_online_rank()
    local paint = self:Call("GetCard", "paint_it_black")

    lu.assertEquals(self:CallMethod(paint, "GetRank"), 2)
end

function TestAbilitiesHandles:test_card_starts_with_no_progress_bar()
    local paint = self:Call("GetCard", "paint_it_black")

    lu.assertEquals(self:CallMethod(paint, "GetProgressMax"), 0)
end

function TestAbilitiesHandles:test_GetTier_returns_handle_with_price()
    local paint = self:Call("GetCard", "paint_it_black")

    local tier = self:CallMethod(paint, "GetTier", 2)

    lu.assertEquals(self:CallMethod(tier, "GetPrice").cash, 350)
end

function TestAbilitiesHandles:test_GetTier_returns_nil_past_last_tier()
    local paint = self:Call("GetCard", "paint_it_black")

    lu.assertNil(self:CallMethod(paint, "GetTier", 4))
end

function TestAbilitiesHandles:test_slot_starts_empty_and_not_locked()
    local slot = self:Call("GetSlot", 1)

    lu.assertNil(self:CallMethod(slot, "GetCard"))
    lu.assertFalse(self:CallMethod(slot, "GetLocked"))
end

function TestAbilitiesHandles:test_GetSlot_returns_nil_for_slot_five()
    lu.assertNil(self:Call("GetSlot", 5))
end

function TestAbilitiesHandles:test_SetOwned_sets_owned()
    local paint = self:Call("GetCard", "paint_it_black")

    local ok = self:CallMethod(paint, "SetOwned", true)

    lu.assertTrue(ok)
    lu.assertTrue(self:CallMethod(paint, "GetOwned"))
end

function TestAbilitiesHandles:test_SetOwned_refuses_value_of_wrong_type()
    local paint = self:Call("GetCard", "paint_it_black")

    local ok = self:CallMethod(paint, "SetOwned", "yes")

    lu.assertFalse(ok)
end

function TestAbilitiesHandles:test_warns_once_when_value_is_refused()
    local paint = self:Call("GetCard", "paint_it_black")

    self:CallMethod(paint, "SetOwned", "yes")

    local _, count = Fixture.GetLogSince(self.mock):gsub("A value was refused", "")
    lu.assertEquals(count, 1)
end

function TestAbilitiesHandles:test_refuses_unknown_key()
    local paint = self:Call("GetCard", "paint_it_black")

    local ok = self:CallMethod(paint, "SetNope", 1)

    lu.assertFalse(ok)
end

function TestAbilitiesHandles:test_SetTier_refuses_tier_past_last()
    local paint = self:Call("GetCard", "paint_it_black")

    local ok = self:CallMethod(paint, "SetTier", 4)

    lu.assertFalse(ok)
end

function TestAbilitiesHandles:test_SetTier_sets_tier()
    local paint = self:Call("GetCard", "paint_it_black")

    local ok = self:CallMethod(paint, "SetTier", 2)

    lu.assertTrue(ok)
    lu.assertEquals(self:CallMethod(paint, "GetTier", 2).number, 2)
end

function TestAbilitiesHandles:test_SetCard_takes_card_handle()
    local paint = self:Call("GetCard", "paint_it_black")
    local slot = self:Call("GetSlot", 1)

    local ok = self:CallMethod(slot, "SetCard", paint)

    lu.assertTrue(ok)
    lu.assertEquals(self:CallMethod(slot, "GetCard").id, "paint_it_black")
end

function TestAbilitiesHandles:test_GetSlot_of_card_returns_its_slot()
    local paint = self:Call("GetCard", "paint_it_black")
    self:CallMethod(self:Call("GetSlot", 1), "SetCard", paint)

    local slot = self:CallMethod(paint, "GetSlot")

    lu.assertEquals(slot.number, 1)
end

function TestAbilitiesHandles:test_SetCard_moves_card_out_of_old_slot()
    local horseman = self:Call("GetCard", "horseman")
    self:CallMethod(horseman, "SetOwned", true)
    self:CallMethod(self:Call("GetSlot", 2), "SetCard", "horseman")

    self:CallMethod(self:Call("GetSlot", 3), "SetCard", "horseman")

    lu.assertNil(self:CallMethod(self:Call("GetSlot", 2), "GetCard"))
    lu.assertEquals(self:CallMethod(self:Call("GetSlot", 3), "GetCard").id, "horseman")
end

function TestAbilitiesHandles:test_locked_card_leaves_other_cards_unlocked()
    self:CallMethod(self:Call("GetCard", "slow_and_steady"), "SetLocked", true)

    local locked = self:CallMethod(self:Call("GetCard", "focus_fire"), "GetLocked")

    lu.assertFalse(locked)
end

function TestAbilitiesHandles:test_progress_takes_value_minimum_and_maximum()
    local paint = self:Call("GetCard", "paint_it_black")

    self:CallMethod(paint, "SetProgressMin", 0)
    self:CallMethod(paint, "SetProgressMax", 5)
    self:CallMethod(paint, "SetProgress", 3)

    lu.assertEquals(self:CallMethod(paint, "GetProgress"), 3)
    lu.assertEquals(self:CallMethod(paint, "GetProgressMax"), 5)
end

TestAbilitiesHud = newClass()

function TestAbilitiesHud:setUp()
    self.mock = Fixture.NewMock()
    Abilities.Start(self.mock)
    local paint = self:Call("GetCard", "paint_it_black")
    self:CallMethod(paint, "SetOwned", true)
    self:CallMethod(self:Call("GetSlot", 1), "SetCard", paint)
    self:CallMethod(self:Call("GetSlot", 4), "SetLocked", true)
    self.mock.ticks(20)
end

function TestAbilitiesHud:test_shows_card_put_in_slot_while_app_is_closed()
    lu.assertTrue(self:GetSlotField(1, "ability_card_equipped"))
end

function TestAbilitiesHud:test_shows_card_with_its_own_image()
    lu.assertNotEquals(self:GetSlotField(1, "ability_card_texture"), self:GetSlotField(2, "ability_card_texture"))
end

function TestAbilitiesHud:test_shows_slot_locked_while_app_is_closed()
    lu.assertFalse(self:GetSlotField(4, "ability_card_loadout_unlocked"))
end

TestAbilitiesAddCard = newClass()

function TestAbilitiesAddCard:test_AddCard_adds_card()
    local card = self:Call("AddCard", {
        id = "medic",
        category = "recovery",
        label = "Medic",
        image = { "ability_cards_set_b", "ability_card_iron_lung" },
        tiers = { { price = { gold = 5 }, description = "Heals." } },
    })

    lu.assertNotNil(card)
    lu.assertEquals(#self:Call("GetCards"), 34)
end

function TestAbilitiesAddCard:test_AddCard_refuses_unknown_category()
    local card = self:Call("AddCard", {
        id = "broken",
        category = "nope",
        image = { "a", "b" },
        tiers = { {} },
    })

    lu.assertNil(card)
end

function TestAbilitiesAddCard:test_AddCard_refuses_four_tiers()
    local card = self:Call("AddCard", {
        id = "broken",
        category = "combat",
        image = { "a", "b" },
        tiers = { {}, {}, {}, {} },
    })

    lu.assertNil(card)
end

os.exit(lu.LuaUnit.run())
