-- Integration tests for native-quickselect's item wheel, run against the mock
-- with example-quickselect putting items in it and a resource "other" that
-- listens: wheels, slots, highlights, selects, item counts, putting the rod
-- away, blocks, interrupts, the horse panel, the fishing wheel and restarts

local lu = require("luaunit")
local Fixture = require("support.fixture")
local QuickSelect = require("support.quickselect")

local API <const> = "resources/native-quickselect/client/api.lua"

-- Where the horse panel's fields are
local HORSE_PANEL <const> = "quick_select.target_horse_info."

--- Creates a test class with a fresh mock: native-quickselect, its example and
--- "other", which hears every resource's events.
---@return table class
local function newClass()
    local class = {}

    function class:setUp()
        self.mock = Fixture.NewMock()
        self.game = QuickSelect.Start(self.mock)
        self.mock.start("other", { API })
        self.mock.ticks(2)
        self.heard = QuickSelect.ListenToAll(self.mock, "other")
        self.bread = self.mock.u32(self.mock.joaat("CONSUMABLE_BREAD_ROLL"))
        self.carrot = self.mock.u32(self.mock.joaat("CONSUMABLE_CARROT"))
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Calls body as a resource, with its NativeQuickSelect.
    ---@param resource string? The resource; "other" when nil.
    ---@param body function Gets NativeQuickSelect.
    ---@return any ... What body returns.
    function class:CallApi(resource, body)
        return Fixture.CallApi(self.mock, resource or "other", "NativeQuickSelect", body)
    end

    --- Calls an API function as "other".
    ---@param name string The function's name.
    ---@param ... any Its arguments.
    ---@return any ... What it returns.
    function class:Call(name, ...)
        local arguments = table.pack(...)
        return self:CallApi("other", function(api)
            return api[name](table.unpack(arguments, 1, arguments.n))
        end)
    end

    --- Gets the last event "other" heard by a name.
    ---@param name string The event's name.
    ---@return table? event
    function class:Last(name)
        local list = self.heard[name]
        return list[#list]
    end

    --- Posts a UI event on the wheel's channel.
    ---@param event string The event's kind.
    ---@param hash string|integer Its hash parameter.
    ---@param index integer? Its index.
    function class:Post(event, hash, index)
        QuickSelect.Post(self.mock, event, hash, index)
    end

    --- Opens the wheel as the game does.
    function class:OpenWheel()
        QuickSelect.OpenWheel(self.mock, self.game)
    end

    --- Lets the wheel key go until the wheel closed.
    function class:Release()
        QuickSelect.Release(self.mock, self.game)
    end

    --- Checks whether the wheel is open, as "other" sees it.
    ---@return boolean
    function class:IsOpen()
        return self:Call("IsOpen")
    end

    --- Checks whether the wheel is blocked, as the example sees it.
    ---@return boolean
    function class:IsBlocked()
        return self:CallApi("example-quickselect", function(api)
            return api.IsBlocked()
        end)
    end

    --- Gets how many times the wheel key was disabled.
    ---@return integer
    function class:GetKeyDisables()
        return self.game.disabledCalls[self.game.openControl] or 0
    end

    --- Reads a field of the horse panel.
    ---@param name string The field's name.
    ---@return any
    function class:GetPanel(name)
        return self.mock.get(HORSE_PANEL .. name)
    end

    --- Reads the horse panel's bonding icon, as an unsigned hash.
    ---@return integer
    function class:GetBondingIcon()
        return self.mock.u32(self:GetPanel("bondingRankTexture"))
    end

    --- Gets a name's unsigned hash.
    ---@param name string The name.
    ---@return integer
    function class:Hash(name)
        return self.mock.u32(self.mock.joaat(name))
    end

    --- Opens the wheel on the horse item wheel.
    function class:OpenHorseWheel()
        self:OpenWheel()
        self:Post("ITEM_FOCUSED", "SATCHEL_HORSE_ITEM_WHEEL")
        self.mock.ticks(2)
    end

    return class
end

TestQuickSelectItems = newClass()

function TestQuickSelectItems:test_example_puts_its_items_in_inventory()
    lu.assertEquals(self.game.inventory[self.bread], 3)
    lu.assertEquals(self.game.inventory[self.carrot], 4)
end

function TestQuickSelectItems:test_GetItems_returns_counts_of_own_items()
    local items = self:CallApi("example-quickselect", function(api)
        return api.GetItems()
    end)

    lu.assertEquals(items.CONSUMABLE_BREAD_ROLL, 3)
end

function TestQuickSelectItems:test_SetItem_adds_items()
    local ok = self:Call("SetItem", "CONSUMABLE_PEACH", 2)

    lu.assertTrue(ok)
    lu.assertEquals(self.game.inventory[self:Hash("CONSUMABLE_PEACH")], 2)
end

function TestQuickSelectItems:test_SetItem_adds_more_when_count_grows()
    self:Call("SetItem", "CONSUMABLE_PEACH", 2)

    self:Call("SetItem", "CONSUMABLE_PEACH", 5)

    lu.assertEquals(self.game.inventory[self:Hash("CONSUMABLE_PEACH")], 5)
end

function TestQuickSelectItems:test_SetItem_takes_out_when_count_shrinks()
    self:Call("SetItem", "CONSUMABLE_PEACH", 5)

    self:Call("SetItem", "CONSUMABLE_PEACH", 1)

    lu.assertEquals(self.game.inventory[self:Hash("CONSUMABLE_PEACH")], 1)
    lu.assertEquals(self:Call("GetItems").CONSUMABLE_PEACH, 1)
end

function TestQuickSelectItems:test_SetItem_adds_food_in_satchel_slot()
    self:Call("SetItem", "CONSUMABLE_PEACH", 2)

    lu.assertEquals(self.game.slots[self:Hash("CONSUMABLE_PEACH")], self:Hash("SLOTID_SATCHEL"))
end

function TestQuickSelectItems:test_SetItem_adds_tackle_in_upgrade_slot()
    local worm = self:Hash("UPGRADE_FSH_BAIT_WORM")
    self.game.inventory[worm] = 0

    self:Call("SetItem", "UPGRADE_FSH_BAIT_WORM", 4)

    lu.assertEquals(self.game.inventory[worm], 4)
    lu.assertEquals(self.game.slots[worm], self:Hash("SLOTID_UPGRADE"))
end

function TestQuickSelectItems:test_SetItem_refuses_negative_count()
    local ok = self:Call("SetItem", "CONSUMABLE_PEACH", -1)

    lu.assertFalse(ok)
end

function TestQuickSelectItems:test_SetItem_refuses_table_item()
    local ok = self:Call("SetItem", {}, 1)

    lu.assertFalse(ok)
end

function TestQuickSelectItems:test_opening_puts_counts_back_when_inventory_changed()
    local peach = self:Hash("CONSUMABLE_PEACH")
    self:Call("SetItem", "CONSUMABLE_PEACH", 1)
    self.game.inventory[peach] = 0

    self:OpenWheel()

    lu.assertEquals(self.game.inventory[peach], 1)
end

function TestQuickSelectItems:test_takes_items_out_when_their_resource_stops()
    self:Call("SetItem", "CONSUMABLE_PEACH", 1)

    self.mock.stop("other")

    lu.assertEquals(self.game.inventory[self:Hash("CONSUMABLE_PEACH")], 0)
end

TestQuickSelectWheel = newClass()

function TestQuickSelectWheel:test_opens_when_key_is_held()
    self:OpenWheel()

    lu.assertTrue(self:IsOpen())
end

function TestQuickSelectWheel:test_raises_open_once()
    self:OpenWheel()

    lu.assertEquals(#self.heard.open, 1)
end

function TestQuickSelectWheel:test_raises_wheel_for_weapon_wheel()
    self:OpenWheel()

    lu.assertEquals(self:Last("wheel").wheel, "weapons")
    lu.assertEquals(self:Call("GetWheel"), "weapons")
end

function TestQuickSelectWheel:test_raises_slot_naming_weapon_slot_and_index()
    self:OpenWheel()

    self:Post("ITEM_FOCUSED", "WEAPONS_SIDEARMS", 2)
    self.mock.ticks(2)

    lu.assertEquals(self:Last("slot").slot, "sidearms")
    lu.assertEquals(self:Last("slot").index, 2)
end

function TestQuickSelectWheel:test_raises_slot_as_hash_when_slot_is_unknown()
    self:OpenWheel()

    self:Post("ITEM_FOCUSED", 12345)
    self.mock.ticks(2)

    lu.assertEquals(self:Last("slot").slot, 12345)
end

function TestQuickSelectWheel:test_raises_wheel_naming_previous_when_item_wheel_comes_in()
    self:OpenWheel()

    self:Post("ITEM_UNFOCUSED", "WEAPON_WHEEL")
    self:Post("ITEM_FOCUSED", "SATCHEL_ITEM_WHEEL")
    self.mock.ticks(2)

    lu.assertEquals(self:Last("wheel").wheel, "items")
    lu.assertEquals(self:Last("wheel").previous, "weapons")
end

function TestQuickSelectWheel:test_stops_item_preview_on_unfocus()
    self:OpenWheel()
    local stops = self.game.previewStops

    self:Post("ITEM_UNFOCUSED", "WEAPON_WHEEL")
    self.mock.ticks(2)

    lu.assertTrue(self.game.previewStops > stops)
end

function TestQuickSelectWheel:test_closes_when_key_is_let_go()
    self:OpenWheel()
    self:Post("ITEM_FOCUSED", "SATCHEL_ITEM_WHEEL")
    self.mock.ticks(2)

    self:Release()

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(self:Last("close").reason, "released")
    lu.assertEquals(self:Last("close").wheel, "items")
end

TestQuickSelectLetGo = newClass()

--- Lets the key go on a highlighted long arm while the app still runs.
function TestQuickSelectLetGo:LetGoOnWeapon()
    self:OpenWheel()
    self:Post("ITEM_FOCUSED", "WEAPONS_LONGARMS_AND_BOWS", 3)
    self.game.highlighted = 0x3333
    self.mock.ticks(3)
    self.mock.pressed[self.game.openControl] = nil
    self.mock.ticks(2)
end

--- Stops the app, with the closing wheel's last event after it.
function TestQuickSelectLetGo:StopApp()
    self.mock.GetApp("hud_quick_select").running = false
    self:Post("ITEM_FOCUSED", "SATCHEL_ITEM_WHEEL")
    self.mock.ticks(3)
end

function TestQuickSelectLetGo:test_stays_open_while_app_runs()
    self:LetGoOnWeapon()

    lu.assertTrue(self:IsOpen())
end

function TestQuickSelectLetGo:test_closes_once_app_stops()
    self:LetGoOnWeapon()

    self:StopApp()

    lu.assertFalse(self:IsOpen())
end

function TestQuickSelectLetGo:test_selects_weapon_under_pointer()
    self:LetGoOnWeapon()

    self:StopApp()

    local event = self:Last("select")
    lu.assertEquals(event.item, 0x3333)
    lu.assertEquals(event.slot, "longarms")
    lu.assertTrue(event.released)
end

function TestQuickSelectLetGo:test_last_event_of_closed_wheel_opens_nothing()
    self:LetGoOnWeapon()

    self:StopApp()

    lu.assertEquals(#self.heard.open, 1)
end

function TestQuickSelectLetGo:test_raises_one_select_to_listeners_to_all_and_own()
    local own = 0
    self:Call("AddEventHandler", "select", function()
        own = own + 1
    end)
    self:LetGoOnWeapon()

    self:StopApp()

    lu.assertEquals(#self.heard.select, 1)
    lu.assertEquals(own, 1)
end

function TestQuickSelectLetGo:test_selects_and_uses_item_under_pointer()
    local before = self.game.inventory[self.bread]
    self:OpenWheel()
    self:Post("ITEM_FOCUSED", "SATCHEL_ITEM_WHEEL")
    self.game.highlighted = self.mock.joaat("CONSUMABLE_BREAD_ROLL")
    self.mock.ticks(3)

    self:Release()

    local event = self:Last("select")
    lu.assertEquals(event.wheel, "items")
    lu.assertEquals(event.item.id, "CONSUMABLE_BREAD_ROLL")
    lu.assertTrue(event.released)
    lu.assertEquals(self.game.inventory[self.bread], before - 1)
end

TestQuickSelectHighlight = newClass()

--- Opens the item wheel with the bread roll under the pointer.
function TestQuickSelectHighlight:HighlightBread()
    self:OpenWheel()
    self:Post("ITEM_FOCUSED", "SATCHEL_ITEM_WHEEL")
    self.game.highlighted = self.mock.joaat("CONSUMABLE_BREAD_ROLL")
    self.mock.ticks(3)
end

function TestQuickSelectHighlight:test_raises_item_of_another_resource_with_owner()
    self:HighlightBread()

    local item = self:Last("highlight").item
    lu.assertEquals(item, { resource = "example-quickselect", id = "CONSUMABLE_BREAD_ROLL" })
end

function TestQuickSelectHighlight:test_GetHighlighted_returns_own_item_id()
    self:HighlightBread()

    local highlighted = self:CallApi("example-quickselect", function(api)
        return api.GetHighlighted()
    end)

    lu.assertEquals(highlighted, "CONSUMABLE_BREAD_ROLL")
end

function TestQuickSelectHighlight:test_raises_game_item_as_hash_with_previous()
    self:HighlightBread()

    self.game.highlighted = 0x1111
    self.mock.ticks(2)

    lu.assertEquals(self:Last("highlight").item, 0x1111)
    lu.assertEquals(type(self:Last("highlight").previous), "table")
end

function TestQuickSelectHighlight:test_select_on_item_wheel_uses_item()
    self:HighlightBread()

    self:Post("ITEM_SELECTED", "CONSUMABLE_BREAD_ROLL", 0)
    self.mock.ticks(3)

    lu.assertEquals(self.game.inventory[self.bread], 2)
    lu.assertEquals(self:Last("select").wheel, "items")
end

function TestQuickSelectHighlight:test_select_on_weapon_slot_names_slot_and_weapon()
    self:OpenWheel()
    self.game.highlighted = 0x2222

    self:Post("ITEM_SELECTED", "WEAPONS_LONGARMS_AND_BOWS", 1)
    self.mock.ticks(3)

    lu.assertEquals(self:Last("select").slot, "longarms")
    lu.assertEquals(self:Last("select").item, 0x2222)
end

function TestQuickSelectHighlight:test_select_on_horse_wheel_uses_highlighted_item()
    self:OpenHorseWheel()
    self.game.highlighted = self.mock.joaat("CONSUMABLE_CARROT")
    self.mock.ticks(2)

    self:Post("ITEM_SELECTED", "SATCHEL_HORSE_ITEM_WHEEL")
    self.mock.ticks(3)

    lu.assertEquals(self.game.inventory[self.carrot], 3)
    lu.assertEquals(self:Last("select").wheel, "horse")
end

TestQuickSelectPutAway = newClass()

--- Opens the fishing wheel and selects putting the rod away.
function TestQuickSelectPutAway:PutAway()
    self:OpenWheel()
    self:Post("ITEM_FOCUSED", "FISHING_WHEEL")
    self.mock.ticks(2)
    self.game.currentWeapon = nil
    self:Post("ITEM_SELECTED", "PUT_AWAY_FISHING_ROD")
    self.mock.ticks(3)
end

--- Makes "other" cancel putting the rod away.
function TestQuickSelectPutAway:CancelPutAway()
    self:Call("AddEventHandler", "putAway", function()
        return false
    end, { phase = "before" })
end

function TestQuickSelectPutAway:test_keeps_rod_and_wheel_when_before_handler_cancels()
    self:CancelPutAway()

    self:PutAway()

    lu.assertNil(self.game.currentWeapon)
    lu.assertTrue(self:IsOpen())
    lu.assertEquals(#self.heard.putAway, 0)
end

function TestQuickSelectPutAway:test_puts_rod_away_when_before_handler_is_removed()
    local off = self:Call("AddEventHandler", "putAway", function()
        return false
    end, { phase = "before" })
    self:CallApi("other", function()
        off()
    end)

    self:PutAway()

    lu.assertEquals(self.game.currentWeapon, self:Hash("WEAPON_UNARMED"))
end

function TestQuickSelectPutAway:test_puts_rod_away()
    self:PutAway()

    lu.assertEquals(self.game.currentWeapon, self:Hash("WEAPON_UNARMED"))
    lu.assertEquals(#self.heard.putAway, 1)
end

function TestQuickSelectPutAway:test_closes_wheel_and_app_when_rod_is_put_away()
    self:PutAway()

    lu.assertFalse(self:IsOpen())
    lu.assertFalse(self.mock.GetApp("hud_quick_select").running)
    lu.assertEquals(self:Last("close").reason, "putAway")
end

function TestQuickSelectPutAway:test_holds_key_shut_while_still_held()
    self:PutAway()
    local disables = self:GetKeyDisables()

    self.mock.ticks(2)

    lu.assertTrue(self:GetKeyDisables() > disables)
end

function TestQuickSelectPutAway:test_frees_key_once_let_go()
    self:PutAway()
    self:Release()
    local disables = self:GetKeyDisables()

    self.mock.ticks(3)

    lu.assertTrue(self:GetKeyDisables() <= disables + 1)
end

TestQuickSelectBlock = newClass()

function TestQuickSelectBlock:test_SetBlocked_closes_open_wheel()
    self:OpenWheel()

    self:Call("SetBlocked", true)
    self.mock.ticks(3)

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(self:Last("close").reason, "blocked")
end

function TestQuickSelectBlock:test_IsBlocked_returns_true_when_blocked()
    self:Call("SetBlocked", true)

    lu.assertTrue(self:Call("IsBlocked"))
end

function TestQuickSelectBlock:test_disables_key_every_frame_while_blocked()
    self:Call("SetBlocked", true)
    self.mock.ticks(1)
    local disables = self:GetKeyDisables()

    self.mock.ticks(3)

    lu.assertTrue(self:GetKeyDisables() >= disables + 3)
end

function TestQuickSelectBlock:test_wheel_does_not_open_while_blocked()
    self:Call("SetBlocked", true)
    self.mock.ticks(3)

    self:OpenWheel()

    lu.assertFalse(self:IsOpen())
end

function TestQuickSelectBlock:test_SetBlocked_false_leaves_key_alone()
    self:Call("SetBlocked", true)
    self.mock.ticks(3)

    self:Call("SetBlocked", false)
    self.mock.ticks(2)
    local disables = self:GetKeyDisables()
    self.mock.ticks(3)

    lu.assertFalse(self:Call("IsBlocked"))
    lu.assertEquals(self:GetKeyDisables(), disables)
end

function TestQuickSelectBlock:test_block_ends_when_its_resource_stops()
    self:Call("SetBlocked", true)

    self.mock.stop("other")

    lu.assertFalse(self:IsBlocked())
end

function TestQuickSelectBlock:test_closes_and_blocks_when_suite_uis_are_turned_off()
    self:OpenWheel()

    self.mock.run("example-quickselect", function()
        self.mock.resources["example-quickselect"].env.NativeLib.Interrupts.Disable("busy")
    end)
    self.mock.ticks(3)

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(self:Last("close").reason, "disabled")
    lu.assertTrue(self:IsBlocked())
end

function TestQuickSelectBlock:test_unblocks_when_suite_uis_are_on_again()
    local env = self.mock.resources["example-quickselect"].env
    self.mock.run("example-quickselect", env.NativeLib.Interrupts.Disable, "busy")
    self.mock.ticks(3)

    self.mock.run("example-quickselect", env.NativeLib.Interrupts.Enable)
    self.mock.ticks(3)

    lu.assertFalse(self:IsBlocked())
end

TestQuickSelectInterrupts = newClass()

--- Sets an interrupt check as native-quickselect's config.lua would.
---@param check string The check.
---@param mode boolean|string The mode.
function TestQuickSelectInterrupts:SetInterrupt(check, mode)
    local env = self.mock.resources["native-quickselect"].env
    self.mock.run("native-quickselect", env.NativeLib.SetInterrupt, check, mode)
end

function TestQuickSelectInterrupts:test_close_only_check_leaves_wheel_opening()
    self:SetInterrupt("water", "close")

    self:OpenWheel()

    lu.assertTrue(self:IsOpen())
end

function TestQuickSelectInterrupts:test_close_only_check_closes_wheel_when_it_starts()
    self:SetInterrupt("water", "close")
    self:OpenWheel()

    self.mock.ped.swimming = true
    self.mock.ticks(30)

    lu.assertFalse(self:IsOpen())
    lu.assertEquals(self:Last("close").reason, "interrupt")
end

function TestQuickSelectInterrupts:test_opening_check_closes_wheel_at_once()
    self:SetInterrupt("water", true)
    self.mock.ped.swimming = true

    self:OpenWheel()

    lu.assertFalse(self:IsOpen())
end

function TestQuickSelectInterrupts:test_wheel_stays_open_when_check_is_off()
    self:SetInterrupt("water", false)
    self.mock.ped.swimming = true

    self:OpenWheel()

    lu.assertTrue(self:IsOpen())
end

TestQuickSelectHorsePanel = newClass()

local setUpWheel = TestQuickSelectHorsePanel.setUp

function TestQuickSelectHorsePanel:setUp()
    setUpWheel(self)
    self.game.horse = 50
end

--- Names horse 50 as "other", owned, with its coat and handling.
function TestQuickSelectHorsePanel:NameHorse()
    self:CallApi("other", function(api)
        api.SetHorseInfo(50, {
            name = "Buttercup",
            coat = api.GetGameText("COAT_PALDAP"),
            handling = "HORSE_HANDLING_STANDARD",
            owned = true,
        })
    end)
end

function TestQuickSelectHorsePanel:test_shows_name_coat_and_handling()
    self:NameHorse()

    self:OpenHorseWheel()

    lu.assertTrue(self:GetPanel("visible"))
    lu.assertEquals(self:GetPanel("horseName"), "Buttercup")
    lu.assertEquals(self:GetPanel("horseCoat"), "COAT_PALDAP")
    lu.assertEquals(self:GetPanel("horseHandling"), "HORSE_HANDLING_STANDARD")
end

function TestQuickSelectHorsePanel:test_shows_owned_bonding_icon()
    self:NameHorse()

    self:OpenHorseWheel()

    lu.assertEquals(self:GetBondingIcon(), self:Hash("BLIP_HORSE_OWNED_BONDING_2"))
end

function TestQuickSelectHorsePanel:test_shows_speed_bars_from_ranks()
    self:NameHorse()

    self:OpenHorseWheel()

    lu.assertEquals(self:GetPanel("horseSpeedValue"), 4)
    lu.assertEquals(self:GetPanel("horseSpeedEquipmentValue"), 6)
    lu.assertEquals(self:GetPanel("horseSpeedCapacityValue"), 6)
end

function TestQuickSelectHorsePanel:test_caps_acceleration_bars_at_ten()
    self:NameHorse()

    self:OpenHorseWheel()

    lu.assertEquals(self:GetPanel("horseAccValue"), 10)
    lu.assertEquals(self:GetPanel("horseAccEquipmentValue"), 10)
    lu.assertEquals(self:GetPanel("horseAccMaxValue"), 10)
end

function TestQuickSelectHorsePanel:test_shows_bars_and_bonding_set_by_resource()
    self:Call("SetHorseInfo", 50, {
        name = "Buttercup",
        owned = true,
        speed = { 3, 5, 9 },
        acceleration = { 1, 2, 12 },
        bonding = 4,
    })

    self:OpenHorseWheel()

    lu.assertEquals(self:GetPanel("horseSpeedValue"), 3)
    lu.assertEquals(self:GetPanel("horseSpeedCapacityValue"), 9)
    lu.assertEquals(self:GetPanel("horseAccCapacityValue"), 10)
    lu.assertEquals(self:GetBondingIcon(), self:Hash("BLIP_HORSE_OWNED_BONDING_4"))
end

function TestQuickSelectHorsePanel:test_shows_temporary_icon_and_no_name_when_horse_is_unnamed()
    self:NameHorse()
    self:Call("SetHorseInfo", 50, nil)

    self:OpenHorseWheel()

    lu.assertEquals(self:GetPanel("horseName"), "")
    lu.assertEquals(self:GetBondingIcon(), self:Hash("BLIP_HORSE_TEMP_BONDING_2"))
end

function TestQuickSelectHorsePanel:test_forgets_horse_that_is_gone()
    self:NameHorse()
    self.game.horse = 60
    self:Call("SetHorseInfo", 60, { name = "Other" })

    self.game.horse = 50
    self:OpenHorseWheel()

    lu.assertEquals(self:GetPanel("horseName"), "")
end

function TestQuickSelectHorsePanel:test_hides_panel_for_donkey()
    self.game.horseModel = self.mock.joaat("A_C_DONKEY_01")

    self:OpenHorseWheel()

    lu.assertFalse(self:GetPanel("visible"))
end

function TestQuickSelectHorsePanel:test_SetHorsePanel_false_leaves_panel_alone()
    local ok = self:Call("SetHorsePanel", false)

    self:OpenHorseWheel()

    lu.assertTrue(ok)
    lu.assertEquals(self:Call("Get", "horsePanel"), false)
    lu.assertNotEquals(self:GetPanel("visible"), true)
    lu.assertNil(self:GetPanel("horseName"))
end

function TestQuickSelectHorsePanel:test_SetHorsePanel_nil_fills_panel_again()
    self:Call("SetHorsePanel", false)
    self:OpenHorseWheel()
    self:Release()

    self:Call("SetHorsePanel", nil)
    self:OpenHorseWheel()

    lu.assertTrue(self:GetPanel("visible"))
end

function TestQuickSelectHorsePanel:test_SetHorseInfo_refuses_horse_that_is_not_entity()
    local ok = self:Call("SetHorseInfo", 0, nil)

    lu.assertFalse(ok)
end

TestQuickSelectFishing = newClass()

function TestQuickSelectFishing:test_shows_put_away_prompt()
    lu.assertTrue(self.mock.get("Fishing.put_away_fishingrod_visible"))
end

function TestQuickSelectFishing:test_example_puts_tackle_in_inventory_for_its_slots()
    local worm = self:Hash("UPGRADE_FSH_BAIT_WORM")
    local lure = self:Hash("UPGRADE_FSH_BAIT_LURE_RIVER")

    lu.assertEquals(self.game.inventory[worm], 10)
    lu.assertEquals(self.game.inventory[lure], 1)
    lu.assertEquals(self.game.slots[worm], self:Hash("SLOTID_UPGRADE"))
    lu.assertEquals(self.game.slots[lure], self:Hash("SLOTID_UPGRADE"))
end

function TestQuickSelectFishing:test_selecting_example_lure_marks_lure_without_using_it()
    local lure = self:Hash("UPGRADE_FSH_BAIT_LURE_RIVER")
    self:OpenWheel()
    self:Post("ITEM_FOCUSED", "FISHING_WHEEL")

    self:Post("ITEM_SELECTED", "UPGRADE_FSH_BAIT_LURE_RIVER")
    self.mock.ticks(2)

    lu.assertEquals(self:Last("select").wheel, "fishing")
    lu.assertEquals(self.mock.u32(self.mock.get("Fishing.LureTexture")), self:Hash("FISHING_TYPE_LURE"))
    lu.assertEquals(self.game.inventory[lure], 1)
end

function TestQuickSelectFishing:test_selecting_example_worms_marks_bait()
    self:Call("SetTackle", "lure")
    self:OpenWheel()
    self:Post("ITEM_FOCUSED", "FISHING_WHEEL")

    self:Post("ITEM_SELECTED", "UPGRADE_FSH_BAIT_WORM")
    self.mock.ticks(2)

    lu.assertEquals(self.mock.u32(self.mock.get("Fishing.LureTexture")), self:Hash("FISHING_TYPE_BOBBER"))
    lu.assertEquals(self.game.inventory[self:Hash("UPGRADE_FSH_BAIT_WORM")], 10)
end

function TestQuickSelectFishing:test_example_shows_bait()
    lu.assertEquals(self.mock.u32(self.mock.get("Fishing.LureTexture")), self:Hash("FISHING_TYPE_BOBBER"))
end

function TestQuickSelectFishing:test_SetTackle_shows_lure()
    self:Call("SetTackle", "lure")

    lu.assertEquals(self.mock.u32(self.mock.get("Fishing.LureTexture")), self:Hash("FISHING_TYPE_LURE"))
end

function TestQuickSelectFishing:test_SetTackle_refuses_other_kind()
    local ok = self:Call("SetTackle", "worm")

    lu.assertFalse(ok)
end

function TestQuickSelectFishing:test_SetTackle_nil_shows_neither()
    self:Call("SetTackle", nil)

    lu.assertEquals(self.mock.get("Fishing.LureTexture"), 0)
end

function TestQuickSelectFishing:test_SetPutAway_false_hides_prompt()
    self:Call("SetPutAway", false)

    lu.assertFalse(self.mock.get("Fishing.put_away_fishingrod_visible"))
    lu.assertFalse(self:Call("GetPutAway"))
end

function TestQuickSelectFishing:test_Set_nil_gives_prompt_back_to_config()
    self:Call("SetPutAway", false)

    self:Call("Set", "putAway", nil)

    lu.assertTrue(self.mock.get("Fishing.put_away_fishingrod_visible"))
end

TestQuickSelectSetters = newClass()

function TestQuickSelectSetters:test_Set_sets_key()
    self:Call("Set", "tackle", "lure")

    lu.assertEquals(self.mock.u32(self.mock.get("Fishing.LureTexture")), self:Hash("FISHING_TYPE_LURE"))
    lu.assertEquals(self:Call("GetTackle"), "lure")
end

function TestQuickSelectSetters:test_Set_sets_keys_when_given_table()
    self:Call("Set", "tackle", "lure")

    self:Call("Set", { tackle = "bait" })

    lu.assertEquals(self.mock.u32(self.mock.get("Fishing.LureTexture")), self:Hash("FISHING_TYPE_BOBBER"))
end

function TestQuickSelectSetters:test_Update_sets_keys()
    self:Call("Update", { tackle = "lure" })

    lu.assertEquals(self:Call("Get", "tackle"), "lure")
end

function TestQuickSelectSetters:test_Set_refuses_unknown_key()
    local ok = self:Call("Set", "colour", 1)

    lu.assertFalse(ok)
end

function TestQuickSelectSetters:test_Get_returns_nil_when_key_is_cleared()
    self:Call("Set", "tackle", "lure")

    self:Call("Set", "tackle", nil)

    lu.assertNil(self:Call("Get", "tackle"))
end

function TestQuickSelectSetters:test_GetBlocked_returns_false_when_not_blocked()
    lu.assertFalse(self:Call("GetBlocked"))
end

TestQuickSelectRestart = newClass()

function TestQuickSelectRestart:test_takes_every_item_out_when_core_stops()
    self.mock.stop("native-quickselect")

    lu.assertEquals(self.game.inventory[self.bread], 0)
end

function TestQuickSelectRestart:test_example_gives_items_again_when_core_restarts()
    self.mock.stop("native-quickselect")
    self.mock.GetApp("hud_quick_select").running = true

    Fixture.StartResource(self.mock, "resources/native-quickselect")
    self.mock.ticks(3)

    lu.assertEquals(self.game.inventory[self.bread], 3)
end

function TestQuickSelectRestart:test_listeners_hear_again_when_core_restarts()
    self.mock.stop("native-quickselect")
    Fixture.StartResource(self.mock, "resources/native-quickselect")
    self.mock.ticks(3)

    self:OpenWheel()

    lu.assertEquals(#self.heard.open, 1)
end

function TestQuickSelectRestart:test_shows_horse_info_again_when_core_restarts()
    self.game.horse = 50
    self:Call("SetHorseInfo", 50, { name = "Buttercup", owned = true })
    self.mock.stop("native-quickselect")
    Fixture.StartResource(self.mock, "resources/native-quickselect")
    self.mock.ticks(3)

    self:OpenHorseWheel()

    lu.assertEquals(self.mock.get(HORSE_PANEL .. "horseName"), "Buttercup")
end

os.exit(lu.LuaUnit.run())
