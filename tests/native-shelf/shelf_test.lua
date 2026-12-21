-- Integration tests for native-shelf, run against the mock with two consumer
-- resources: items and their keys, the answers to the game's prompt requests,
-- the store mode, the examine card's fields, the shelf events, owners stopping,
-- a core restart and the command

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-shelf"
local API <const> = "resources/native-shelf/client/api.lua"

-- The prop the player looks at, and the player's ped as the mock has it
local PROP <const> = 4242
local PLAYER_PED <const> = 1

--- Starts native-lib, native-shelf and the consumers "first" and "second".
---@return table Mock
local function startShelf()
    local Mock = Fixture.NewMock()
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeShelf.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeShelf.
---@return any ... What body returns.
local function callApi(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeShelf", body)
end

--- Gets the calls of a native made by hash, from a call on.
---@param Mock table The mock.
---@param hash integer The native's hash.
---@param from integer? The call count before them; 0 when nil.
---@return table[] calls Each call's arguments.
local function getCalls(Mock, hash, from)
    local calls = {}
    for index = (from or 0) + 1, #(Mock.natives or {}) do
        local call = Mock.natives[index]
        if call.hash == hash then
            calls[#calls + 1] = call.args
        end
    end

    return calls
end

--- Asks for a prop's prompts as the game does, and reads the answer.
---@param Mock table The mock.
---@param item string The prop's item.
---@return table? answer Its fields from 0, or nil when nothing answered.
local function request(Mock, item)
    local from = #(Mock.natives or {})
    Mock.RaiseGameEvent("EVENT_ITEM_PROMPT_INFO_REQUEST", { PROP, Mock.joaat(item) })
    Mock.ticks(1)

    local calls = getCalls(Mock, 0xFD41D1D4350F6413, from) -- _INVENTORY_HANDLE_ITEM_PROMPT_INFO_REQUEST
    if #calls == 0 then return nil end

    local view = Mock.DataView.Wrap(calls[#calls][1])
    local fields = {}
    for index = 0, 11 do
        fields[index] = view:GetInt32(index * 8)
    end

    return fields
end

--- Raises one of the player's shelf interactions, then runs frames.
---@param Mock table The mock.
---@param item string The item.
---@param action integer 0 take, 1 take from the card, 2 steal, 3 examine.
---@param stage integer 0 start, 1 done, 2 put back.
---@param options table? ped, quantity and fromCard.
local function interact(Mock, item, action, stage, options)
    options = options or {}
    Mock.RaiseGameEvent("EVENT_OBJECT_INTERACTION", {
        options.ped or PLAYER_PED,
        PROP,
        Mock.joaat(item),
        options.quantity or 1,
        action,
        stage,
        0,
        options.fromCard and 1 or 0,
        0,
        0,
    })
    Mock.ticks(3)
end

--- Listens to every shelf event as "second", keeping each in events.
---@param Mock table The mock.
---@return table[] events { name, event }.
local function listen(Mock)
    local events = {}
    callApi(Mock, "second", function(api)
        for _, name in ipairs({ "examine", "putBack", "buy", "take", "steal" }) do
            api.AddEventHandler(name, function(event)
                events[#events + 1] = { name = name, event = event }
            end)
        end
    end)
    Mock.ticks(1)
    return events
end

--- Reads one of the examine card's fields.
---@param Mock table The mock.
---@param name string The field, under ShelfItemInspection.
---@return any
local function readCard(Mock, name)
    return Mock.get("ShelfItemInspection." .. name)
end

TestShelfStart = {}

function TestShelfStart:setUp()
    self.mock = startShelf()
end

function TestShelfStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShelfStart:test_runs_no_thread_when_started()
    lu.assertEquals(self.mock.liveThreads("native-shelf"), 0)
end

function TestShelfStart:test_answers_nothing_without_items()
    lu.assertNil(request(self.mock, "consumable_bread_roll"))
end

function TestShelfStart:test_writes_no_card_when_started()
    lu.assertNil(self.mock.get("ShelfItemInspection"))
end

TestShelfItems = {}

function TestShelfItems:setUp()
    self.mock = startShelf()
end

function TestShelfItems:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShelfItems:test_AddItem_returns_handle()
    local exists = callApi(self.mock, "first", function(api)
        return api.AddItem("consumable_bread_roll", { price = 0.25 }):Exists()
    end)

    lu.assertTrue(exists)
end

function TestShelfItems:test_AddItem_refuses_bad_key()
    local item = callApi(self.mock, "first", function(api)
        return api.AddItem("consumable_bread_roll", { price = -1 })
    end)
    Fixture.TakeLogLines(self.mock, "A shelf item was refused")

    lu.assertNil(item)
end

function TestShelfItems:test_AddItem_refuses_empty_name()
    local item = callApi(self.mock, "first", function(api)
        return api.AddItem("")
    end)
    Fixture.TakeLogLines(self.mock, "A shelf item was refused")

    lu.assertNil(item)
end

function TestShelfItems:test_AddItem_takes_hash()
    callApi(self.mock, "first", function(api)
        api.AddItem(self.mock.joaat("consumable_crackers"), { price = 1 })
    end)
    self.mock.ticks(1)

    lu.assertNotNil(request(self.mock, "consumable_crackers"))
end

function TestShelfItems:test_GetItem_finds_item_another_resource_added()
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll", { price = 0.25 })
    end)

    local price = callApi(self.mock, "second", function(api)
        return api.GetItem("consumable_bread_roll"):GetPrice()
    end)

    lu.assertEquals(price, 0.25)
end

function TestShelfItems:test_GetItem_returns_nil_for_unknown_item()
    local item = callApi(self.mock, "second", function(api)
        return api.GetItem("consumable_bread_roll")
    end)

    lu.assertNil(item)
end

function TestShelfItems:test_GetItems_lists_every_item()
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll")
        api.AddItem("consumable_crackers")
    end)

    local count = callApi(self.mock, "second", function(api)
        return #api.GetItems()
    end)

    lu.assertEquals(count, 2)
end

function TestShelfItems:test_SetPrice_changes_key()
    local price = callApi(self.mock, "first", function(api)
        local item = api.AddItem("consumable_bread_roll")
        item:SetPrice(3)
        return item:GetPrice()
    end)

    lu.assertEquals(price, 3)
end

function TestShelfItems:test_Set_refuses_unknown_key()
    local ok = callApi(self.mock, "first", function(api)
        return api.AddItem("consumable_bread_roll"):Set("colour", 1)
    end)
    Fixture.TakeLogLines(self.mock, "A value was refused")

    lu.assertFalse(ok)
end

function TestShelfItems:test_Update_with_unset_gives_default_back()
    local price = callApi(self.mock, "first", function(api)
        local item = api.AddItem("consumable_bread_roll", { price = 2 })
        item:Update({ price = api.unset })
        return item:GetPrice()
    end)

    lu.assertEquals(price, 0)
end

function TestShelfItems:test_Remove_removes_item()
    local exists = callApi(self.mock, "first", function(api)
        local item = api.AddItem("consumable_bread_roll")
        item:Remove()
        return item:Exists()
    end)

    lu.assertFalse(exists)
end

function TestShelfItems:test_ClearItems_removes_only_own_items()
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll")
    end)
    callApi(self.mock, "second", function(api)
        api.AddItem("consumable_crackers")
        api.ClearItems()
    end)

    local count = callApi(self.mock, "second", function(api)
        return #api.GetItems()
    end)

    lu.assertEquals(count, 1)
end

function TestShelfItems:test_change_asks_props_again()
    local from = #(self.mock.natives or {})
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll", { price = 1 })
    end)
    self.mock.ticks(2)

    lu.assertEquals(#getCalls(self.mock, 0x9B4E793B1CB6550A, from), 1) -- _INVENTORY_REFRESH_ITEM_PROMPT_INFO
end

TestShelfAnswer = {}

function TestShelfAnswer:setUp()
    self.mock = startShelf()
end

function TestShelfAnswer:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Adds the bread roll with keys as "first", then asks for its prompts.
---@param keys table The item's keys.
---@return table? answer
function TestShelfAnswer:Answer(keys)
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll", keys)
    end)
    self.mock.ticks(1)
    return request(self.mock, "consumable_bread_roll")
end

function TestShelfAnswer:test_gives_prop_back()
    lu.assertEquals(self:Answer({})[0], PROP)
end

function TestShelfAnswer:test_names_item_shown()
    lu.assertEquals(self:Answer({})[2], self.mock.i32(self.mock.joaat("consumable_bread_roll")))
end

function TestShelfAnswer:test_shows_price_in_cents()
    lu.assertEquals(self:Answer({ price = 1.25 })[5], 125)
end

function TestShelfAnswer:test_gives_price_as_default_cost()
    lu.assertEquals(self:Answer({ price = 1.25 })[4], 125)
end

function TestShelfAnswer:test_shows_gold_price_whole()
    lu.assertEquals(self:Answer({ price = 3, gold = true })[5], 3)
end

function TestShelfAnswer:test_flags_gold_price()
    lu.assertEquals(self:Answer({ gold = true })[6] & 32, 32)
end

function TestShelfAnswer:test_shows_buy_and_examine_by_default()
    lu.assertEquals(self:Answer({})[6], 1 | 2 | 16)
end

function TestShelfAnswer:test_hides_buy()
    lu.assertEquals(self:Answer({ buy = false })[6] & 1, 0)
end

function TestShelfAnswer:test_dims_buy()
    lu.assertEquals(self:Answer({ buyEnabled = false })[6] & 4, 4)
end

function TestShelfAnswer:test_hides_examine()
    lu.assertEquals(self:Answer({ examine = false })[6], 1)
end

function TestShelfAnswer:test_dims_examine()
    lu.assertEquals(self:Answer({ examineEnabled = false })[6] & 8, 8)
end

function TestShelfAnswer:test_answers_as_plain_shelf_item()
    lu.assertEquals(self:Answer({})[7], 1)
end

function TestShelfAnswer:test_answers_nothing_for_other_item()
    self:Answer({})

    lu.assertNil(request(self.mock, "consumable_crackers"))
end

TestShelfMode = {}

function TestShelfMode:setUp()
    self.mock = startShelf()
end

function TestShelfMode:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Sets the mode as "first", then reads what the ped got last frame.
---@param mode string? The mode.
---@return integer? value The ped's store mode; nil when none was set.
function TestShelfMode:SetMode(mode)
    callApi(self.mock, "first", function(api)
        api.SetMode(mode)
    end)
    self.mock.ticks(1)

    local from = #(self.mock.natives or {})
    self.mock.ticks(1)
    local calls = getCalls(self.mock, 0x9E58207B194488AC, from) -- _INVENTORY_SET_SHOP_MODE
    return calls[1] and calls[1][2]
end

function TestShelfMode:test_buy_sets_ped_buy_mode_each_frame()
    lu.assertEquals(self:SetMode("buy"), 21)
end

function TestShelfMode:test_steal_sets_ped_steal_mode()
    lu.assertEquals(self:SetMode("steal"), 18)
end

function TestShelfMode:test_nil_leaves_ped_alone()
    self:SetMode("buy")

    lu.assertNil(self:SetMode(nil))
end

function TestShelfMode:test_GetMode_reads_mode_another_resource_set()
    self:SetMode("steal")

    local mode = callApi(self.mock, "second", function(api)
        return api.GetMode()
    end)

    lu.assertEquals(mode, "steal")
end

function TestShelfMode:test_refuses_unknown_mode()
    local ok = callApi(self.mock, "first", function(api)
        return api.SetMode("haggle")
    end)
    Fixture.TakeLogLines(self.mock, "A value was refused")

    lu.assertFalse(ok)
end

function TestShelfMode:test_stops_thread_when_nothing_is_set()
    self:SetMode("buy")
    self:SetMode(nil)
    self.mock.ticks(2)

    lu.assertEquals(self.mock.liveThreads("native-shelf"), 0)
end

TestShelfCard = {}

function TestShelfCard:setUp()
    self.mock = startShelf()
end

function TestShelfCard:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Adds the bread roll with keys as "first", then examines it.
---@param keys table The item's keys.
function TestShelfCard:Examine(keys)
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll", keys)
    end)
    self.mock.ticks(1)
    interact(self.mock, "consumable_bread_roll", 3, 0)
end

function TestShelfCard:test_hides_ammo_line_by_default()
    self:Examine({})

    lu.assertFalse(readCard(self.mock, "ammoVisible"))
end

function TestShelfCard:test_shows_ammo_line()
    self:Examine({ ammo = { current = 12, max = 50 } })

    lu.assertTrue(readCard(self.mock, "ammoVisible"))
end

function TestShelfCard:test_writes_ammo_count()
    self:Examine({ ammo = { current = 12, max = 50 } })

    lu.assertEquals(readCard(self.mock, "ammoCurrent"), 12)
end

function TestShelfCard:test_writes_ammo_max()
    self:Examine({ ammo = { current = 12, max = 50 } })

    lu.assertEquals(readCard(self.mock, "ammoMax"), 50)
end

function TestShelfCard:test_writes_ammo_image_dictionary()
    self:Examine({ ammo = { current = 1, max = 2, image = { "inventory_items", "ammo_pistol" } } })

    lu.assertEquals(readCard(self.mock, "ammoTextureDictionary"), "inventory_items")
end

function TestShelfCard:test_writes_ammo_image_texture()
    self:Examine({ ammo = { current = 1, max = 2, image = { "inventory_items", "ammo_pistol" } } })

    lu.assertEquals(readCard(self.mock, "ammoTexture"), "ammo_pistol")
end

function TestShelfCard:test_refuses_ammo_without_counts()
    local item = callApi(self.mock, "first", function(api)
        return api.AddItem("consumable_bread_roll", { ammo = { current = 1 } })
    end)
    Fixture.TakeLogLines(self.mock, "A shelf item was refused")

    lu.assertNil(item)
end

function TestShelfCard:test_footer_shows_price_in_cents()
    self:Examine({ price = 1.25 })

    lu.assertEquals(readCard(self.mock, "price_details.purchasePrice"), 125)
end

function TestShelfCard:test_footer_shows_gold_price()
    self:Examine({ price = 4, gold = true })

    lu.assertTrue(readCard(self.mock, "price_details.isGoldPrice"))
end

function TestShelfCard:test_footer_key_shows_old_price()
    self:Examine({ price = 1, footer = { cash = 1, was = 2 } })

    lu.assertEquals(readCard(self.mock, "price_details.purchaseModifiedPrice"), 200)
end

function TestShelfCard:test_footer_false_hides_footer()
    self:Examine({ footer = false })

    lu.assertFalse(readCard(self.mock, "price_details.visible"))
end

function TestShelfCard:test_refuses_footer_text()
    local item = callApi(self.mock, "first", function(api)
        return api.AddItem("consumable_bread_roll", { footer = "cheap" })
    end)
    Fixture.TakeLogLines(self.mock, "A shelf item was refused")

    lu.assertNil(item)
end

function TestShelfCard:test_next_card_drops_ammo_line()
    self:Examine({ ammo = { current = 12, max = 50 } })
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_crackers")
    end)
    self.mock.ticks(1)
    interact(self.mock, "consumable_crackers", 3, 0)

    lu.assertNil(readCard(self.mock, "ammoCurrent"))
end

function TestShelfCard:test_stopping_core_removes_card()
    self:Examine({})
    self.mock.stop("native-shelf")

    lu.assertNil(self.mock.get("ShelfItemInspection"))
end

TestShelfEvents = {}

function TestShelfEvents:setUp()
    self.mock = startShelf()
    self.events = listen(self.mock)
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll", { price = 0.25 })
    end)
    self.mock.ticks(1)
end

function TestShelfEvents:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Gets the names of the events that arrived.
---@return string[]
function TestShelfEvents:Names()
    local names = {}
    for _, entry in ipairs(self.events) do
        names[#names + 1] = entry.name
    end

    return names
end

function TestShelfEvents:test_examine_sends_examine()
    interact(self.mock, "consumable_bread_roll", 3, 0)

    lu.assertEquals(self:Names(), { "examine" })
end

function TestShelfEvents:test_examine_gives_item_handle()
    interact(self.mock, "consumable_bread_roll", 3, 0)

    lu.assertEquals(self.events[1].event.item:GetPrice(), 0.25)
end

function TestShelfEvents:test_examine_gives_prop()
    interact(self.mock, "consumable_bread_roll", 3, 0)

    lu.assertEquals(self.events[1].event.entity, PROP)
end

function TestShelfEvents:test_put_back_sends_putBack()
    interact(self.mock, "consumable_bread_roll", 3, 2)

    lu.assertEquals(self:Names(), { "putBack" })
end

function TestShelfEvents:test_take_in_buy_mode_sends_buy()
    callApi(self.mock, "first", function(api)
        api.SetMode("buy")
    end)
    interact(self.mock, "consumable_bread_roll", 0, 1)

    lu.assertEquals(self:Names(), { "buy" })
end

function TestShelfEvents:test_buy_gives_price()
    callApi(self.mock, "first", function(api)
        api.SetMode("buy")
    end)
    interact(self.mock, "consumable_bread_roll", 0, 1)

    lu.assertEquals(self.events[1].event.price, 0.25)
end

function TestShelfEvents:test_buy_gives_quantity()
    callApi(self.mock, "first", function(api)
        api.SetMode("buy")
    end)
    interact(self.mock, "consumable_bread_roll", 0, 1, { quantity = 3 })

    lu.assertEquals(self.events[1].event.quantity, 3)
end

function TestShelfEvents:test_take_from_card_marks_examined()
    callApi(self.mock, "first", function(api)
        api.SetMode("buy")
    end)
    interact(self.mock, "consumable_bread_roll", 1, 1)

    lu.assertTrue(self.events[1].event.examined)
end

function TestShelfEvents:test_take_from_shelf_is_not_examined()
    interact(self.mock, "consumable_bread_roll", 0, 1)

    lu.assertFalse(self.events[1].event.examined)
end

function TestShelfEvents:test_take_without_mode_sends_take()
    interact(self.mock, "consumable_bread_roll", 0, 1)

    lu.assertEquals(self:Names(), { "take" })
end

function TestShelfEvents:test_steal_sends_steal()
    interact(self.mock, "consumable_bread_roll", 2, 1)

    lu.assertEquals(self:Names(), { "steal" })
end

function TestShelfEvents:test_steal_put_away_from_card_marks_examined()
    interact(self.mock, "consumable_bread_roll", 2, 1, { fromCard = true })

    lu.assertTrue(self.events[1].event.examined)
end

function TestShelfEvents:test_start_of_take_sends_nothing()
    interact(self.mock, "consumable_bread_roll", 0, 0)

    lu.assertEquals(self:Names(), {})
end

function TestShelfEvents:test_other_ped_sends_nothing()
    interact(self.mock, "consumable_bread_roll", 0, 1, { ped = 99 })

    lu.assertEquals(self:Names(), {})
end

function TestShelfEvents:test_unknown_item_sends_nothing()
    interact(self.mock, "consumable_crackers", 0, 1)

    lu.assertEquals(self:Names(), {})
end

TestShelfOwners = {}

function TestShelfOwners:setUp()
    self.mock = startShelf()
end

function TestShelfOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShelfOwners:test_owner_stopping_removes_its_items()
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll")
    end)
    self.mock.stop("first")

    local count = callApi(self.mock, "second", function(api)
        return #api.GetItems()
    end)

    lu.assertEquals(count, 0)
end

function TestShelfOwners:test_owner_stopping_gives_its_keys_back_to_defaults()
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll", { price = 1 })
    end)
    callApi(self.mock, "second", function(api)
        api.GetItem("consumable_bread_roll"):SetPrice(5)
    end)
    self.mock.stop("second")

    local price = callApi(self.mock, "first", function(api)
        return api.GetItem("consumable_bread_roll"):GetPrice()
    end)

    lu.assertEquals(price, 0)
end

function TestShelfOwners:test_owner_stopping_clears_its_mode()
    callApi(self.mock, "first", function(api)
        api.SetMode("buy")
    end)
    self.mock.stop("first")

    local mode = callApi(self.mock, "second", function(api)
        return api.GetMode()
    end)

    lu.assertNil(mode)
end

function TestShelfOwners:test_core_restart_gets_items_back()
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll", { price = 2 })
        api.SetMode("steal")
    end)
    self.mock.stop("native-shelf")
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)

    local price = callApi(self.mock, "second", function(api)
        return api.GetItem("consumable_bread_roll"):GetPrice()
    end)

    lu.assertEquals(price, 2)
end

function TestShelfOwners:test_core_restart_gets_mode_back()
    callApi(self.mock, "first", function(api)
        api.SetMode("steal")
    end)
    self.mock.stop("native-shelf")
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)

    local mode = callApi(self.mock, "second", function(api)
        return api.GetMode()
    end)

    lu.assertEquals(mode, "steal")
end

function TestShelfOwners:test_calls_before_core_runs_return_nothing()
    self.mock.stop("native-shelf")

    local item, mode = callApi(self.mock, "first", function(api)
        return api.AddItem("consumable_bread_roll"), api.GetMode()
    end)

    lu.assertNil(item)
    lu.assertNil(mode)
end

TestShelfCommand = {}

function TestShelfCommand:setUp()
    self.mock = startShelf()
end

function TestShelfCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShelfCommand:test_state_prints_items()
    callApi(self.mock, "first", function(api)
        api.AddItem("consumable_bread_roll", { price = 0.25 })
        api.SetMode("buy")
    end)
    local from = #self.mock.log
    Fixture.RunCommand(self.mock, "native_shelf", { "state" })

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "consumable_bread_roll")
end

function TestShelfCommand:test_prints_usage()
    local from = #self.mock.log
    Fixture.RunCommand(self.mock, "native_shelf", {})

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Usage")
end

function TestShelfCommand:test_SetDebug_runs()
    callApi(self.mock, "first", function(api)
        api.SetDebug(true)
    end)

    lu.assertTrue(true)
end

os.exit(lu.LuaUnit.run())
