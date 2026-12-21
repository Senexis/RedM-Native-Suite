-- Integration tests for example-hub's /hub command, run against the mock with
-- native-hub: the sample tile and coupons, the subcommands that change them, and
-- the use handler that marks a coupon used

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CHANNEL <const> = "ui_event_channel_offers"
local COLLECTION <const> = 0x1234

TestHubCommand = {}

function TestHubCommand:setUp()
    local Mock = Fixture.NewMock()
    self.mock = Mock

    -- The coupons list the UI makes: sized and given rows for COLLECTION only
    self.list = { size = 0, rows = {} }
    local globals = Mock.globals
    globals.VirtualCollectionExists = function(id)
        return id == COLLECTION
    end
    globals.VirtualCollectionSetSize = function(_, size)
        self.list.size = size
    end
    globals.VirtualCollectionSetInterestIndex = function() end
    globals.VirtualCollectionReset = function()
        self.list.rows = {}
        Mock.PostUiEvent(CHANNEL, { event = 0xF9307213, hash = COLLECTION })
    end
    globals.VirtualCollectionItemAdd = function(_, index, _, row)
        self.list.rows[index] = row
    end

    Fixture.StartLibrary(Mock)
    Mock.globals.UiStateMachineCreate("hub", 0)
    Mock.globals.UiStateMachineCreate("coupons", 0)
    self.hubApp = Mock.GetApp("hub")
    self.couponsApp = Mock.GetApp("coupons")
    Fixture.StartResource(Mock, "resources/native-hub")
    Fixture.StartResource(Mock, "resources/[examples]/example-hub")
end

function TestHubCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /hub with arguments, then five frames.
---@param ... string Its arguments.
function TestHubCommand:RunHub(...)
    Fixture.RunCommand(self.mock, "hub", { ... }, 5)
end

--- Reads a field under hub_root.
---@param name string
---@return any
function TestHubCommand:Hub(name)
    return self.mock.get("hub_root." .. name)
end

--- Reads a field under hub_coupons_data.
---@param name string
---@return any
function TestHubCommand:Card(name)
    return self.mock.get("hub_coupons_data." .. name)
end

--- Opens the coupons page and has the UI make the list and ask for its rows.
function TestHubCommand:OpenCoupons()
    self:RunHub("coupons")
    self.mock.PostUiEvent(CHANNEL, { event = 0xF8D8E7EA, hash = COLLECTION })
    self.mock.ticks(3)
    self.mock.PostUiEvent(CHANNEL, { event = 0x15F05555, intParam = 0, hash = 10 })
    self.mock.ticks(3)
end

--- Holds a row's Use prompt.
---@param index integer The row's 0-based index.
function TestHubCommand:Use(index)
    self.mock.PostUiEvent(CHANNEL, {
        event = "ITEM_SELECTED",
        intParam = index,
        hash = "HO_UI_EVENT_ITEM_COUPON",
        datastore = self.list.rows[index],
    })
    self.mock.ticks(5)
end

function TestHubCommand:test_hub_opens_hub_with_rank_and_four_coupons()
    self:RunHub()

    lu.assertTrue(self.hubApp.running)
    lu.assertEquals(self:Hub("hubRewardsTileRankText"), "Rank 12")
    lu.assertEquals(#self:Hub("offer_tile_list").items, 4)
end

function TestHubCommand:test_coupons_opens_coupons_page_with_footer()
    self:OpenCoupons()

    lu.assertTrue(self.couponsApp.running)
    lu.assertEquals(self.list.size, 4)
    lu.assertEquals(self:Card("item_name_raw_text"), "Stable Coupon")
    lu.assertEquals(self:Card("tooltipRawText"), "Expires in 2 days")
end

function TestHubCommand:test_vip_toggles_vip_title_and_color()
    self:RunHub()

    self:RunHub("vip")

    lu.assertTrue(self:Hub("hubRewardsTileHasVipPass"))
    lu.assertEquals(self:Hub("hubRewardsTileRankTextColor"), self.mock.joaat("COLOR_VIP"))
end

function TestHubCommand:test_rank_sets_rank_line()
    self:RunHub()

    self:RunHub("rank", "30")

    lu.assertEquals(self:Hub("hubRewardsTileRankText"), "Rank 30")
end

function TestHubCommand:test_lock_turns_tile_prompt_off()
    self:RunHub()

    self:RunHub("lock")

    lu.assertFalse(self:Hub("hubRewardsTilePromptEnabled"))
end

function TestHubCommand:test_add_adds_bonus_coupon()
    self:RunHub()

    self:RunHub("add")

    lu.assertEquals(#self:Hub("offer_tile_list").items, 5)
end

function TestHubCommand:test_remove_removes_coupon_by_place()
    self:RunHub()

    self:RunHub("remove", "1")

    lu.assertEquals(#self:Hub("offer_tile_list").items, 3)
end

function TestHubCommand:test_remove_says_when_there_is_no_such_coupon()
    local from = #self.mock.log

    self:RunHub("remove", "9")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "There is no coupon 9.")
end

function TestHubCommand:test_clear_shows_empty_coupon()
    self:RunHub()

    self:RunHub("clear")

    lu.assertEquals(self:Hub("offer_tiles.offer_item_0.textureName"), self.mock.joaat("COUPON_OFFER_NO_VALUE"))
end

function TestHubCommand:test_reset_gives_sample_back()
    self:RunHub()
    self:RunHub("clear")

    self:RunHub("reset")

    lu.assertEquals(#self:Hub("offer_tile_list").items, 4)
end

function TestHubCommand:test_holding_use_marks_coupon_used()
    self:OpenCoupons()

    self:Use(0)

    lu.assertFalse(self:Card("enabled"))
    lu.assertEquals(self:Card("tooltipRawText"), "You used this coupon.")
end

function TestHubCommand:test_holding_use_says_coupon_was_used()
    self:OpenCoupons()
    local from = #self.mock.log

    self:Use(0)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "You used Stable Coupon.")
end

function TestHubCommand:test_use_marks_coupon_used_by_place()
    self:RunHub()

    self:RunHub("use", "1")

    lu.assertFalse(self:Hub("offer_tiles.offer_item_0.enabled"))
end

function TestHubCommand:test_off_closes_hub()
    self:RunHub()

    self:RunHub("off")

    lu.assertFalse(self.hubApp.running)
end

function TestHubCommand:test_unknown_subcommand_prints_usage()
    local from = #self.mock.log

    self:RunHub("dance")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "/hub [coupons")
end

os.exit(lu.LuaUnit.run())
