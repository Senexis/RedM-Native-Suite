-- Integration tests for native-hub, run against the mock with a consumer
-- resource: the hub's rewards tile and coupons tile, the coupons page's paged
-- list, card and footer, the use event that changes nothing until a handler sets
-- keys, the game launching a page itself, refusals, ownership and the core
-- restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-hub"
local CONSUMER <const> = "consumer"
local OTHER <const> = "other"
local API <const> = "resources/native-hub/client/api.lua"
local HUB <const> = "hub_root"
local CARD <const> = "hub_coupons_data"
local CHANNEL <const> = "ui_event_channel_offers"

-- The collection id the mocked UI gives the coupons list
local COLLECTION <const> = 0x1234

-- The events the consumer listens to
local EVENTS <const> = { "open", "close", "focus", "use", "start" }

-- Two coupons: one with every key, one locked with no prompt
local FULL <const> = {
    name = "Stable Coupon",
    description = "Half off a horse.",
    location = "Use it at a stable.",
    icon = { "inventory_items", "consumable_pineapples_can" },
    image = { "award_bundle", "award_bundle" },
    star = true,
    time = true,
    tooltip = "Expires in 2 days",
    tooltipTime = true,
    prompt = "Use",
}
local LOCKED <const> = {
    name = "Fence Coupon",
    description = "More for stolen goods.",
    locked = "Reach Rank 20.",
    icon = { "inventory_items", "consumable_lock_breaker" },
    enabled = false,
    tooltip = "Locked",
}

--- Installs a mocked coupons list: the virtual collection natives answer for
--- COLLECTION and hand every other id to the shop's mock.
---@param Mock table The mock.
---@return table list size, interest, rows (by 0-based index), resets.
local function mockCollection(Mock)
    local list = { size = 0, rows = {}, resets = 0 }
    local globals = Mock.globals
    local exists = globals.VirtualCollectionExists
    local setSize = globals.VirtualCollectionSetSize
    local setInterest = globals.VirtualCollectionSetInterestIndex
    local reset = globals.VirtualCollectionReset
    local add = globals.VirtualCollectionItemAdd

    globals.VirtualCollectionExists = function(id)
        if id == COLLECTION then return list.exists ~= false end
        return exists(id)
    end
    globals.VirtualCollectionSetSize = function(id, size)
        if id ~= COLLECTION then return setSize(id, size) end
        list.size = size
    end
    globals.VirtualCollectionSetInterestIndex = function(id, index)
        if id ~= COLLECTION then return setInterest(id, index) end
        list.interest = index
    end
    globals.VirtualCollectionReset = function(id)
        if id ~= COLLECTION then return reset(id) end
        list.resets = list.resets + 1
        list.rows = {}
        Mock.PostUiEvent(CHANNEL, { event = 0xF9307213, hash = COLLECTION })
    end
    globals.VirtualCollectionItemAdd = function(id, index, template, row)
        if id ~= COLLECTION then return add(id, index, template, row) end
        list.rows[index] = { template = template, row = row }
    end

    return list
end

--- Gives a test class a fresh mock with native-hub and the consumer for each
--- test, and the helpers its tests use.
---@param class table The test class.
---@param options table? coupons: add FULL and LOCKED; open: "hub" or "coupons".
local function useHub(class, options)
    options = options or {}

    function class:setUp()
        local Mock = Fixture.NewMock()
        self.mock = Mock
        self.list = mockCollection(Mock)
        Fixture.StartLibrary(Mock)
        -- The game makes the apps' state machines when they launch
        Mock.globals.UiStateMachineCreate("hub", 0)
        Mock.globals.UiStateMachineCreate("coupons", 0)
        self.hubApp = Mock.GetApp("hub")
        self.couponsApp = Mock.GetApp("coupons")
        Fixture.StartResource(Mock, CORE)
        Mock.start(CONSUMER, { API })
        Mock.start(OTHER, { API })

        self.heard = {}
        self.answers = {}
        self:Call(function(api)
            for _, name in ipairs(EVENTS) do
                api.AddEventHandler(name, function(event)
                    self.heard[name] = self.heard[name] or {}
                    table.insert(self.heard[name], event)
                    if self.answers[name] then
                        self.answers[name](event)
                    end
                end)
            end
        end)

        if options.coupons then
            self.full = self:Call(function(api)
                return api.AddCoupon(FULL)
            end)
            self.locked = self:Call(function(api)
                return api.AddCoupon(LOCKED)
            end)
        end

        if options.open then
            self.opened = self:Open({ page = options.open })
        end
    end

    function class:tearDown()
        self.mock.convars.native_hub_trace = nil
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Calls body as a consumer, with its NativeHub.
    ---@param body function Gets NativeHub.
    ---@param resource string? The consumer; CONSUMER by default.
    ---@return any ... What body returns.
    function class:Call(body, resource)
        return Fixture.CallApi(self.mock, resource or CONSUMER, "NativeHub", body)
    end

    --- Calls body as native-hub, with its copy of native-lib.
    ---@param body function Gets NativeLib.
    function class:CallLibrary(body)
        Fixture.CallApi(self.mock, "native-hub", "NativeLib", body)
    end

    --- Calls body as the consumer, then runs frames.
    ---@param body function Gets NativeHub.
    ---@return any result
    function class:Change(body)
        local result = self:Call(body)
        self.mock.ticks(2)
        return result
    end

    --- Opens a page as the consumer, in a thread, and runs frames until it
    --- returns.
    ---@param openOptions table?
    ---@return boolean ok
    ---@return string? reason
    function class:Open(openOptions)
        local results
        self.mock.spawn(CONSUMER, function()
            results = table.pack(self.mock.resources[CONSUMER].env.NativeHub.Open(openOptions))
        end)
        for _ = 1, 100 do
            self.mock.tick()
            if results then
                break
            end
        end

        lu.assertNotNil(results, "Open returns")
        self.mock.ticks(1)
        return table.unpack(results, 1, results.n)
    end

    --- Has the UI make the coupons list, as the page does when it shows.
    function class:MakeList()
        self.mock.PostUiEvent(CHANNEL, { event = 0xF8D8E7EA, hash = COLLECTION })
        self.mock.ticks(3)
    end

    --- Has the UI ask for a window of rows.
    ---@param start integer A 0-based index.
    ---@param range integer One less than the number of rows.
    function class:Request(start, range)
        self.mock.PostUiEvent(CHANNEL, { event = 0x15F05555, intParam = start, hash = range })
        self.mock.ticks(3)
    end

    --- Gets a row's container.
    ---@param index integer The 0-based index.
    ---@return table? record
    function class:Row(index)
        return self.mock.get(("%s.native_rows.row_%d"):format(CARD, index))
    end

    --- Reads a field of a row.
    ---@param index integer The 0-based index.
    ---@param name string The field.
    ---@return any
    function class:RowField(index, name)
        return self.mock.get(("%s.native_rows.row_%d.%s"):format(CARD, index, name))
    end

    --- Posts a UI event about a row to the coupons page.
    ---@param event string The event type.
    ---@param index integer The row's 0-based index.
    ---@param hash string? The hash parameter.
    function class:SendRow(event, index, hash)
        local row = self:Row(index)
        self.mock.PostUiEvent(CHANNEL, {
            event = event,
            intParam = index,
            hash = hash or 0,
            datastore = type(row) == "table" and row.id or 0,
        })
        self.mock.ticks(3)
    end

    --- Reads a field under hub_root.
    ---@param name string
    ---@return any
    function class:Hub(name)
        return self.mock.get(HUB .. "." .. name)
    end

    --- Reads a field under hub_coupons_data.
    ---@param name string
    ---@return any
    function class:Card(name)
        return self.mock.get(CARD .. "." .. name)
    end

    --- Reads a label field's text.
    ---@param name string The field under hub_coupons_data.
    ---@return string
    function class:CardLabel(name)
        return self.mock.globals.GetStringFromHashKey(self:Card(name))
    end

    --- Gets the last event the consumer heard by a name.
    ---@param name string
    ---@return table? event
    function class:Last(name)
        local list = self.heard[name]
        return list and list[#list]
    end

    --- Counts the events the consumer heard by a name.
    ---@param name string
    ---@return integer
    function class:Count(name)
        return self.heard[name] and #self.heard[name] or 0
    end

    --- Gets the hash of a name, as a hash field holds it.
    ---@param name string
    ---@return integer
    function class:Hash(name)
        return self.mock.joaat(name)
    end
end

-- ===================================================================
-- The Hub Page
-- ===================================================================

TestHubTile = {}
useHub(TestHubTile, { coupons = true, open = "hub" })

function TestHubTile:test_Open_launches_hub_app()
    lu.assertTrue(self.opened)
    lu.assertTrue(self.hubApp.running)
end

function TestHubTile:test_open_is_heard_with_page()
    lu.assertEquals(self:Last("open").page, "hub")
end

function TestHubTile:test_tile_starts_with_club_rewards_picture()
    lu.assertEquals(self:Hub("hubRewardsTileTextureDictionary"), self:Hash("pm_hub"))
    lu.assertEquals(self:Hub("hubRewardsTileTexture"), self:Hash("MULTIPLAYER_HUB_CLUB_REWARDS"))
end

function TestHubTile:test_tile_starts_enabled_white_and_without_vip()
    lu.assertTrue(self:Hub("hubRewardsTilePromptEnabled"))
    lu.assertEquals(self:Hub("hubRewardsTileRankTextColor"), self:Hash("COLOR_WHITE"))
    lu.assertFalse(self:Hub("hubRewardsTileHasVipPass"))
    lu.assertEquals(self:Hub("hubRewardsTileRankText"), "")
end

function TestHubTile:test_SetText_writes_rank_text()
    self:Change(function(api)
        api.GetTile():SetText("Rank 12")
    end)

    lu.assertEquals(self:Hub("hubRewardsTileRankText"), "Rank 12")
end

function TestHubTile:test_Update_writes_vip_color_and_enabled()
    self:Change(function(api)
        api.GetTile():Update({ vip = true, color = "COLOR_VIP", enabled = false })
    end)

    lu.assertTrue(self:Hub("hubRewardsTileHasVipPass"))
    lu.assertEquals(self:Hub("hubRewardsTileRankTextColor"), self:Hash("COLOR_VIP"))
    lu.assertFalse(self:Hub("hubRewardsTilePromptEnabled"))
end

function TestHubTile:test_SetImage_writes_tile_picture()
    self:Change(function(api)
        api.GetTile():SetImage({ "my_dict", "my_texture" })
    end)
    self.mock.ticks(3)

    lu.assertEquals(self:Hub("hubRewardsTileTextureDictionary"), self:Hash("my_dict"))
    lu.assertEquals(self:Hub("hubRewardsTileTexture"), self:Hash("my_texture"))
end

function TestHubTile:test_Get_reads_tile_key()
    self:Change(function(api)
        api.GetTile():SetText("Rank 3")
    end)

    lu.assertEquals(
        self:Call(function(api)
            return api.GetTile():GetText()
        end),
        "Rank 3"
    )
end

function TestHubTile:test_Set_refuses_wrong_color()
    local ok = self:Call(function(api)
        return api.GetTile():SetColor("red")
    end)

    lu.assertFalse(ok)
end

function TestHubTile:test_coupons_tile_lists_one_entry_per_coupon()
    local list = self:Hub("offer_tile_list")

    lu.assertEquals(#list.items, 2)
end

function TestHubTile:test_coupons_tile_entry_writes_coupon_icon_and_badges()
    lu.assertEquals(self:Hub("offer_tiles.offer_item_0.textureTxd"), self:Hash("inventory_items"))
    lu.assertEquals(self:Hub("offer_tiles.offer_item_0.textureName"), self:Hash("consumable_pineapples_can"))
    lu.assertTrue(self:Hub("offer_tiles.offer_item_0.enabled"))
    lu.assertTrue(self:Hub("offer_tiles.offer_item_0.star_icon_visible"))
    lu.assertTrue(self:Hub("offer_tiles.offer_item_0.time_icon_visible"))
end

function TestHubTile:test_coupons_tile_entry_writes_disabled_coupon_dimmed()
    lu.assertFalse(self:Hub("offer_tiles.offer_item_1.enabled"))
    lu.assertFalse(self:Hub("offer_tiles.offer_item_1.star_icon_visible"))
end

function TestHubTile:test_coupons_tile_shows_empty_coupon_when_there_are_none()
    self:Change(function(api)
        api.ClearCoupons()
    end)

    lu.assertEquals(#self:Hub("offer_tile_list").items, 1)
    lu.assertEquals(self:Hub("offer_tiles.offer_item_0.textureTxd"), self:Hash("mp_hub_coupons"))
    lu.assertEquals(self:Hub("offer_tiles.offer_item_0.textureName"), self:Hash("COUPON_OFFER_NO_VALUE"))
end

function TestHubTile:test_coupons_tile_shows_at_most_six()
    self:Change(function(api)
        for number = 1, 7 do
            api.AddCoupon({ name = "Coupon " .. number })
        end
    end)

    lu.assertEquals(#self:Hub("offer_tile_list").items, 6)
end

function TestHubTile:test_reassert_writes_tile_again_over_game_script()
    self:Change(function(api)
        api.GetTile():SetText("Rank 12")
    end)

    self.mock.set(HUB .. ".hubRewardsTileRankText", "RANK 1")
    self.mock.ticks(80)

    lu.assertEquals(self:Hub("hubRewardsTileRankText"), "Rank 12")
end

function TestHubTile:test_Open_refuses_when_hub_is_open()
    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "open")
end

function TestHubTile:test_IsOpen_tells_page_open()
    lu.assertTrue(self:Call(function(api)
        return api.IsOpen("hub") and api.IsOpen() and not api.IsOpen("coupons")
    end))
end

function TestHubTile:test_Close_closes_hub_and_is_heard()
    self:Change(function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertFalse(self.hubApp.running)
    lu.assertEquals(self:Last("close").page, "hub")
end

function TestHubTile:test_stopping_consumer_resets_tile_it_set()
    self:Change(function(api)
        api.GetTile():SetText("Rank 12")
    end)

    self.mock.stop(CONSUMER)
    self.mock.ticks(3)

    lu.assertEquals(self:Hub("hubRewardsTileRankText"), "")
end

function TestHubTile:test_stopping_consumer_removes_its_coupons()
    self.mock.stop(CONSUMER)
    self.mock.ticks(3)

    lu.assertEquals(self:Hub("offer_tiles.offer_item_0.textureName"), self:Hash("COUPON_OFFER_NO_VALUE"))
end

function TestHubTile:test_stopping_other_resource_keeps_tile()
    self:Change(function(api)
        api.GetTile():SetText("Rank 12")
    end)

    self.mock.stop(OTHER)
    self.mock.ticks(3)

    lu.assertEquals(self:Hub("hubRewardsTileRankText"), "Rank 12")
end

TestHubOpen = {}
useHub(TestHubOpen)

function TestHubOpen:test_Open_refuses_unknown_page()
    local ok, reason = self:Open({ page = "shop" })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "unknownPage")
end

function TestHubOpen:test_Open_refuses_when_app_cannot_launch()
    self.hubApp.launchResult = 1

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
end

function TestHubOpen:test_Open_refuses_when_interrupt_applies()
    self.mock.ped.dead = true

    local ok = self:Open()

    lu.assertFalse(ok)
end

function TestHubOpen:test_game_launch_takes_hub_over_without_launching_again()
    local launches = self.hubApp.launches

    self.hubApp.running = true
    self.mock.ticks(10)

    lu.assertTrue(self:Call(function(api)
        return api.IsOpen("hub")
    end))
    lu.assertEquals(self.hubApp.launches, launches)
end

function TestHubOpen:test_Open_refuses_while_suite_uis_are_off()
    self:CallLibrary(function(lib)
        lib.Interrupts.Disable("Cutscene")
    end)

    local ok, reason = self:Open()

    lu.assertFalse(ok)
    lu.assertEquals(reason, "disabled")
end

function TestHubOpen:test_game_launch_closes_hub_while_suite_uis_are_off()
    self:CallLibrary(function(lib)
        lib.Interrupts.Disable("Cutscene")
    end)

    self.hubApp.running = true
    self.mock.ticks(10)

    lu.assertFalse(self.hubApp.running)
end

function TestHubOpen:test_trace_prints_hub_events()
    self:Open()
    self.mock.convars.native_hub_trace = "1"

    self.mock.PostUiEvent("ui_event_channel_hub", { event = "ITEM_FOCUSED", intParam = 2 })
    self.mock.ticks(3)

    lu.assertStrContains(Fixture.GetLogSince(self.mock), "ITEM_FOCUSED")
end

function TestHubOpen:test_game_text_writes_its_label()
    self:Call(function(api)
        api.AddCoupon({ name = "A", description = api.GetGameText("COUPON_OFFER_NO_VALUE_DESC") })
    end)

    self:Open({ page = "coupons" })

    lu.assertEquals(self.mock.get(CARD .. ".item_description_label_hash"), self:Hash("COUPON_OFFER_NO_VALUE_DESC"))
end

function TestHubOpen:test_game_launch_closes_hub_when_interrupt_applies()
    self.mock.ped.dead = true

    self.hubApp.running = true
    self.mock.ticks(10)

    lu.assertFalse(self.hubApp.running)
end

function TestHubOpen:test_AddCoupon_refuses_wrong_key_and_returns_nil()
    local coupon = self:Call(function(api)
        return api.AddCoupon({ star = "yes" })
    end)

    lu.assertNil(coupon)
    Fixture.TakeLogLines(self.mock, "A coupon was refused")
end

function TestHubOpen:test_AddCoupon_puts_coupon_at_position()
    local names = self:Call(function(api)
        api.AddCoupon({ name = "B" })
        api.AddCoupon({ name = "A" }, 1)
        local result = {}
        for _, coupon in ipairs(api.GetCoupons()) do
            result[#result + 1] = coupon:GetName()
        end

        return result
    end)

    lu.assertEquals(names, { "A", "B" })
end

function TestHubOpen:test_Remove_removes_coupon_once()
    local first, second, exists = self:Call(function(api)
        local coupon = api.AddCoupon({ name = "A" })
        return coupon:Remove(), coupon:Remove(), coupon:Exists()
    end)

    lu.assertTrue(first)
    lu.assertFalse(second)
    lu.assertFalse(exists)
end

function TestHubOpen:test_Set_refuses_removed_coupon()
    local ok = self:Call(function(api)
        local coupon = api.AddCoupon({ name = "A" })
        coupon:Remove()
        return coupon:SetName("B")
    end)

    lu.assertFalse(ok)
end

function TestHubOpen:test_Set_nil_clears_text_key_to_false()
    local locked = self:Call(function(api)
        local coupon = api.AddCoupon({ name = "A", locked = "Locked" })
        coupon:SetLocked(nil)
        return coupon:GetLocked()
    end)

    lu.assertFalse(locked)
end

function TestHubOpen:test_ClearCoupons_removes_only_callers_coupons()
    self:Call(function(api)
        api.AddCoupon({ name = "Mine" })
    end)
    self:Call(function(api)
        api.AddCoupon({ name = "Theirs" })
    end, OTHER)

    local count = self:Call(function(api)
        return api.ClearCoupons()
    end)

    lu.assertEquals(count, 1)
    lu.assertEquals(#self:Call(function(api)
        return api.GetCoupons()
    end), 1)
end

function TestHubOpen:test_state_command_prints_tile_and_coupons()
    self:Call(function(api)
        api.AddCoupon({ name = "Stable Coupon" })
    end)
    local from = #self.mock.log

    Fixture.RunCommand(self.mock, "native_hub", { "state" }, 1)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Stable Coupon")
end

function TestHubOpen:test_command_without_state_prints_usage()
    local from = #self.mock.log

    Fixture.RunCommand(self.mock, "native_hub", {}, 1)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "/native_hub state")
end

function TestHubOpen:test_start_is_heard_when_core_restarts()
    self.mock.stop("native-hub")
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(3)

    lu.assertEquals(self:Count("start"), 1)
end

-- ===================================================================
-- The Coupons Page
-- ===================================================================

TestHubCoupons = {}
useHub(TestHubCoupons, { coupons = true, open = "coupons" })

--- Has the UI make the coupons list and ask for every row.
function TestHubCoupons:FillList()
    self:MakeList()
    self:Request(0, 10)
end

function TestHubCoupons:test_Open_launches_coupons_app()
    lu.assertTrue(self.opened)
    lu.assertTrue(self.couponsApp.running)
    lu.assertEquals(self:Last("open").page, "coupons")
end

function TestHubCoupons:test_list_is_sized_to_coupons_and_points_at_focus()
    self:MakeList()

    lu.assertEquals(self.list.size, 2)
    lu.assertEquals(self.list.interest, 0)
end

function TestHubCoupons:test_request_adds_each_row_under_coupon_entry()
    self:FillList()

    lu.assertEquals(self.list.rows[0].template, self.mock.joaat("coupon_entry"))
    lu.assertEquals(self.list.rows[1].row, self:Row(1).id)
end

function TestHubCoupons:test_request_writes_rows_tile_fields()
    self:FillList()

    lu.assertEquals(self:RowField(0, "textureTxd"), self:Hash("inventory_items"))
    lu.assertEquals(self:RowField(0, "textureName"), self:Hash("consumable_pineapples_can"))
    lu.assertTrue(self:RowField(0, "enabled"))
    lu.assertTrue(self:RowField(0, "star_icon_visible"))
    lu.assertTrue(self:RowField(0, "time_icon_visible"))
    lu.assertFalse(self:RowField(1, "enabled"))
end

function TestHubCoupons:test_request_writes_rows_prompt()
    self:FillList()

    lu.assertTrue(self:RowField(0, "dynamic_list_item_visible"))
    lu.assertTrue(self:RowField(0, "dynamic_list_item_prompt_visible"))
    lu.assertTrue(self:RowField(0, "dynamic_list_item_prompt_enabled"))
    lu.assertEquals(self:RowField(0, "dynamic_list_item_raw_text_entry"), "Use")
    lu.assertEquals(self:RowField(0, "dynamic_list_item_event_channel_hash"), self:Hash(CHANNEL))
    lu.assertEquals(self:RowField(0, "dynamic_list_item_select_hash"), self:Hash("HO_UI_EVENT_ITEM_COUPON"))
end

function TestHubCoupons:test_request_hides_prompt_of_coupon_without_one()
    self:FillList()

    lu.assertFalse(self:RowField(1, "dynamic_list_item_prompt_visible"))
    lu.assertFalse(self:RowField(1, "dynamic_list_item_prompt_enabled"))
    lu.assertEquals(self:RowField(1, "dynamic_list_item_raw_text_entry"), "")
end

function TestHubCoupons:test_request_wraps_past_last_row()
    self:MakeList()

    self:Request(1, 1)

    lu.assertNotNil(self.list.rows[1])
    lu.assertNotNil(self.list.rows[0])
end

function TestHubCoupons:test_card_writes_focused_coupon()
    lu.assertEquals(self:Card("item_name_raw_text"), "Stable Coupon")
    lu.assertEquals(self:CardLabel("item_description_label_hash"), "Half off a horse.")
    lu.assertEquals(self:CardLabel("item_use_location_label_hash"), "Use it at a stable.")
    lu.assertEquals(self:Card("item_locked_reason_label_hash"), 0)
    lu.assertTrue(self:Card("enabled"))
end

function TestHubCoupons:test_card_label_fields_that_show_lock_and_location_are_ints()
    local fields = self.mock.get(CARD).fields

    lu.assertEquals(fields.item_use_location_label_hash.kind, "int")
    lu.assertEquals(fields.item_locked_reason_label_hash.kind, "int")
end

function TestHubCoupons:test_card_shows_large_image()
    lu.assertEquals(self:Card("largeTextureTxd"), self:Hash("award_bundle"))
    lu.assertEquals(self:Card("largeTextureName"), self:Hash("award_bundle"))
end

function TestHubCoupons:test_card_writes_footer()
    lu.assertEquals(self:Card("tooltipRawText"), "Expires in 2 days")
    lu.assertTrue(self:Card("tooltip_time_icon_visible"))
end

function TestHubCoupons:test_focus_writes_card_of_focused_coupon()
    self:FillList()

    self:SendRow("ITEM_FOCUSED", 1)

    lu.assertEquals(self:Card("item_name_raw_text"), "Fence Coupon")
    lu.assertEquals(self:CardLabel("item_locked_reason_label_hash"), "Reach Rank 20.")
    lu.assertEquals(self:Card("item_use_location_label_hash"), 0)
    lu.assertFalse(self:Card("enabled"))
    lu.assertFalse(self:Card("tooltip_time_icon_visible"))
end

function TestHubCoupons:test_focus_shows_icon_when_coupon_has_no_image()
    self:FillList()

    self:SendRow("ITEM_FOCUSED", 1)

    lu.assertEquals(self:Card("largeTextureName"), self:Hash("consumable_lock_breaker"))
end

function TestHubCoupons:test_focus_without_row_finds_coupon_by_index()
    self:FillList()

    self.mock.PostUiEvent(CHANNEL, { event = "ITEM_FOCUSED", intParam = 1 })
    self.mock.ticks(3)

    lu.assertEquals(self:Card("item_name_raw_text"), "Fence Coupon")
end

function TestHubCoupons:test_focus_out_of_range_is_ignored()
    self:FillList()

    self.mock.PostUiEvent(CHANNEL, { event = "ITEM_FOCUSED", intParam = 7 })
    self.mock.ticks(3)

    lu.assertEquals(self:Card("item_name_raw_text"), "Stable Coupon")
end

function TestHubCoupons:test_picture_is_written_once_its_dictionary_loads()
    self.mock.missingDicts.slow_dict = true
    self:Change(function(api)
        api.GetTile():SetImage({ "slow_dict", "slow_texture" })
    end)
    lu.assertEquals(self.mock.get(HUB .. ".hubRewardsTileTexture"), 0)

    self.mock.missingDicts.slow_dict = nil
    self.mock.ticks(5)

    lu.assertEquals(self.mock.get(HUB .. ".hubRewardsTileTexture"), self:Hash("slow_texture"))
end

function TestHubCoupons:test_focus_is_heard_with_coupon()
    self:FillList()

    self:SendRow("ITEM_FOCUSED", 1)

    lu.assertEquals(self:Last("focus").coupon.id, self.locked.id)
end

function TestHubCoupons:test_focus_writes_card_again_over_game_script()
    self:FillList()
    self.mock.PostUiEvent(CHANNEL, {
        event = "ITEM_FOCUSED",
        intParam = 1,
        datastore = self:Row(1).id,
    })
    self.mock.tick()

    self.mock.set(CARD .. ".item_name_raw_text", "COUPON")
    self.mock.ticks(2)

    lu.assertEquals(self:Card("item_name_raw_text"), "Fence Coupon")
end

function TestHubCoupons:test_hold_prompt_is_heard_as_use()
    self:FillList()

    self:SendRow("ITEM_SELECTED", 0, "HO_UI_EVENT_ITEM_COUPON")

    lu.assertEquals(self:Last("use").coupon.id, self.full.id)
end

function TestHubCoupons:test_use_changes_nothing_by_itself()
    self:FillList()

    self:SendRow("ITEM_SELECTED", 0, "HO_UI_EVENT_ITEM_COUPON")
    self.mock.ticks(2)

    lu.assertTrue(self:Card("enabled"))
    lu.assertTrue(self:RowField(0, "dynamic_list_item_prompt_visible"))
end

function TestHubCoupons:test_use_is_not_sent_for_coupon_without_prompt()
    self:FillList()

    self:SendRow("ITEM_SELECTED", 1, "HO_UI_EVENT_ITEM_COUPON")

    lu.assertEquals(self:Count("use"), 0)
end

function TestHubCoupons:test_use_is_not_sent_for_disabled_prompt()
    self:Change(function(api)
        api.GetCoupons()[1]:SetPromptEnabled(false)
    end)
    self:FillList()

    self:SendRow("ITEM_SELECTED", 0, "HO_UI_EVENT_ITEM_COUPON")

    lu.assertEquals(self:Count("use"), 0)
    lu.assertFalse(self:RowField(0, "dynamic_list_item_prompt_enabled"))
end

function TestHubCoupons:test_select_with_other_hash_is_ignored()
    self:FillList()

    self:SendRow("ITEM_SELECTED", 0, "SOMETHING_ELSE")

    lu.assertEquals(self:Count("use"), 0)
end

function TestHubCoupons:test_handler_marking_coupon_used_writes_row_and_card()
    self:FillList()
    self.answers.use = function(event)
        event.coupon:Update({ enabled = false, prompt = false, tooltip = "Used" })
    end

    self:SendRow("ITEM_SELECTED", 0, "HO_UI_EVENT_ITEM_COUPON")
    self.mock.ticks(3)

    lu.assertFalse(self:RowField(0, "enabled"))
    lu.assertFalse(self:RowField(0, "dynamic_list_item_prompt_visible"))
    lu.assertFalse(self:Card("enabled"))
    lu.assertEquals(self:Card("tooltipRawText"), "Used")
end

function TestHubCoupons:test_adding_coupon_resets_list_with_new_size()
    self:FillList()

    self:Change(function(api)
        api.AddCoupon({ name = "Third" })
    end)

    lu.assertEquals(self.list.resets, 1)
    lu.assertEquals(self.list.size, 3)
end

function TestHubCoupons:test_removing_focused_last_coupon_moves_focus_back()
    self:FillList()
    self:SendRow("ITEM_FOCUSED", 1)

    self:Change(function(api)
        api.GetCoupons()[2]:Remove()
    end)

    lu.assertEquals(self:Card("item_name_raw_text"), "Stable Coupon")
end

function TestHubCoupons:test_card_shows_empty_coupon_when_there_are_none()
    self:Change(function(api)
        api.ClearCoupons()
    end)

    lu.assertEquals(self:Card("largeTextureTxd"), self:Hash("mp_hub_coupons"))
    lu.assertEquals(self:Card("largeTextureName"), self:Hash("COUPON_OFFER_NO_VALUE"))
    lu.assertFalse(self:Card("enabled"))
    lu.assertEquals(self:Card("tooltipRawText"), "")
    lu.assertFalse(self:Card("tooltip_time_icon_visible"))
    lu.assertEquals(self:Card("item_use_location_label_hash"), 0)
    lu.assertEquals(self:Card("item_locked_reason_label_hash"), 0)
    lu.assertNotNil(self:Card("item_description_label_hash"))
    lu.assertNotNil(self:Card("item_name_raw_text"))
end

function TestHubCoupons:test_request_on_empty_list_adds_no_rows()
    self:Change(function(api)
        api.ClearCoupons()
    end)
    self:MakeList()

    self:Request(0, 10)

    lu.assertNil(next(self.list.rows))
end

function TestHubCoupons:test_Close_closes_coupons_and_is_heard()
    self:Change(function(api)
        api.Close()
    end)
    self.mock.ticks(3)

    lu.assertFalse(self.couponsApp.running)
    lu.assertEquals(self:Last("close").page, "coupons")
end

function TestHubCoupons:test_stopping_core_removes_rows()
    self:FillList()

    self.mock.stop("native-hub")
    self.mock.ticks(2)

    lu.assertNil(self:Row(0))
end

TestHubCouponsLaunch = {}
useHub(TestHubCouponsLaunch, { coupons = true })

function TestHubCouponsLaunch:test_game_launch_takes_list_made_before_over()
    self:MakeList()

    self.couponsApp.running = true
    self.mock.ticks(10)

    lu.assertEquals(self.list.size, 2)
    lu.assertTrue(self:Call(function(api)
        return api.IsOpen("coupons")
    end))
end

function TestHubCouponsLaunch:test_game_launch_writes_card()
    self.couponsApp.running = true
    self.mock.ticks(10)

    lu.assertEquals(self:Card("item_name_raw_text"), "Stable Coupon")
end

function TestHubCouponsLaunch:test_game_launch_closes_coupons_when_interrupt_applies()
    self.mock.ped.dead = true
    self:MakeList()

    self.couponsApp.running = true
    self.mock.ticks(10)

    lu.assertFalse(self.couponsApp.running)
end

function TestHubCouponsLaunch:test_SetDebug_turns_debug_printing_on()
    self:Call(function(api)
        api.SetDebug(true)
    end)

    local on = Fixture.CallApi(self.mock, "native-hub", "NativeLib", function(lib)
        return lib.Util.IsDebug()
    end)

    lu.assertTrue(on)
end

os.exit(lu.LuaUnit.run())
