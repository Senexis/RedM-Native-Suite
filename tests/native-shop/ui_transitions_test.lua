-- Integration tests for native-shop against a UI that misbehaves: transitions
-- it refuses or never turns, a list whose rows it does not ask for, and a
-- collection it drops before the script reads its event

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The UI event a focused list entry sends
local ITEM_FOCUSED <const> = 0xF8D8E7EA

-- ===================================================================
-- Transitions
-- ===================================================================

TestShopRefusedTransition = {}

function TestShopRefusedTransition:setUp()
    local Mock = Shop.Start()
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "stuck_target",
            title = "Target",
            subtitle = "Rows",
            items = { { id = "row", label = "Row", tooltip = "Row" } },
        })
        api.CreateMenu({
            id = "stuck_from",
            title = "From",
            subtitle = "Rows",
            items = { { id = "go", label = "Go", tooltip = "Go", opens = "stuck_target" } },
        }):Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
end

function TestShopRefusedTransition:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Selects the row that opens the target menu, with the UI refusing a number
--- of transitions first.
---@param Mock table The mock.
---@param refusals integer
---@param frames integer The frames to run after the press.
local function selectWithRefusals(Mock, refusals, frames)
    Mock.shopApp.refuse = refusals
    Mock.player.press("select")
    Mock.ticks(frames)
    Mock.shopApp.refuse = 0
end

function TestShopRefusedTransition:test_Few_refusals_are_retried_until_accepted()
    selectWithRefusals(self.mock, 5, 12)

    lu.assertEquals(self.mock.player.title(), "Target")
end

function TestShopRefusedTransition:test_Back_works_after_retries()
    selectWithRefusals(self.mock, 5, 12)

    self.mock.player.back()
    self.mock.ticks(8)

    lu.assertEquals(self.mock.player.title(), "From")
end

function TestShopRefusedTransition:test_Transition_refused_for_good_stays_and_warns()
    selectWithRefusals(self.mock, 1000, 140)

    lu.assertEquals(self.mock.player.title(), "From")
    lu.assertTrue(Shop.HasLog(self.mock, "did not accept the transition 'next_scene'"))
end

function TestShopRefusedTransition:test_Transition_refused_for_good_leaves_stack_as_it_was()
    selectWithRefusals(self.mock, 1000, 140)

    local Nav = Shop.GetCore(self.mock).NativeShop.Nav
    lu.assertNil(Nav.session.requested)
    lu.assertEquals(#Nav.session.stack, 0)
end

function TestShopRefusedTransition:test_Going_to_menu_works_after_refusal()
    selectWithRefusals(self.mock, 1000, 140)

    self.mock.player.press("select")
    self.mock.ticks(8)

    lu.assertEquals(self.mock.player.title(), "Target")
end

--- Goes to the target menu, then presses Back with the UI dropping the page.
---@param Mock table The mock.
local function backWithDroppedPage(Mock)
    Mock.player.press("select")
    Mock.ticks(8)
    Mock.shopApp.dropPages = true
    Mock.player.back()
    Mock.ticks(320)
    Mock.shopApp.dropPages = nil
end

function TestShopRefusedTransition:test_Back_never_turned_stays_and_warns()
    backWithDroppedPage(self.mock)

    lu.assertEquals(self.mock.player.title(), "Target")
    lu.assertTrue(Shop.HasLog(self.mock, "did not turn the page"))
end

function TestShopRefusedTransition:test_Back_never_turned_puts_stack_back()
    backWithDroppedPage(self.mock)

    lu.assertEquals(#Shop.GetCore(self.mock).NativeShop.Nav.session.stack, 1)
end

function TestShopRefusedTransition:test_Back_works_after_page_never_turned()
    backWithDroppedPage(self.mock)

    self.mock.player.back()
    self.mock.ticks(8)

    lu.assertEquals(self.mock.player.title(), "From")
end

function TestShopRefusedTransition:test_Close_after_page_never_turned_closes_shop()
    backWithDroppedPage(self.mock)

    Shop.Close(self.mock)

    lu.assertFalse(Shop.IsOpen(self.mock))
end

-- ===================================================================
-- The list and the collection
-- ===================================================================

TestShopListReset = {}

function TestShopListReset:setUp()
    local Mock = Shop.Start()
    self.menu = Shop.Call(Mock, function(api)
        local menu = api.CreateMenu({
            id = "mute",
            title = "Mute",
            subtitle = "Rows",
            items = {
                { id = "a", label = "A", tooltip = "A" },
                { id = "b", label = "B", tooltip = "B" },
            },
        })
        menu:Open()
        return menu
    end)
    Mock.ticks(6)
    self.mock = Mock
end

function TestShopListReset:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.TakeLogLines(Mock, "did not ask for the list's rows")
    Fixture.AssertNoErrors(Mock)
end

--- Changes the rows while the UI asks for none.
---@param test table The test, with mock and menu.
local function setItemsWhileMute(test)
    test.mock.shopApp.mute = true
    Shop.Call(test.mock, function()
        test.menu:SetItems({ { id = "c", label = "C", tooltip = "C" } })
    end)
    test.mock.ticks(200)
    test.mock.shopApp.mute = nil
end

function TestShopListReset:test_Stalled_list_is_reported()
    setItemsWhileMute(self)

    lu.assertTrue(Shop.HasLog(self.mock, "did not ask for the list's rows"))
end

function TestShopListReset:test_Stalled_list_is_reset_again()
    local resets = self.mock.resets or 0

    setItemsWhileMute(self)

    lu.assertTrue((self.mock.resets or 0) > resets + 1)
end

function TestShopListReset:test_Rows_come_back_once_UI_asks()
    setItemsWhileMute(self)

    Shop.Call(self.mock, function()
        self.menu:SetItems({
            { id = "d", label = "D", tooltip = "D" },
            { id = "e", label = "E", tooltip = "E" },
        })
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.rowLabel(0), "D")
end

TestShopDroppedCollection = {}

function TestShopDroppedCollection:setUp()
    local Mock = Shop.Start()
    self.menu = Shop.Call(Mock, function(api)
        local menu = api.CreateMenu({
            id = "dropped",
            title = "Dropped",
            subtitle = "Rows",
            items = {
                { id = "a", label = "A", tooltip = "A" },
                { id = "b", label = "B", tooltip = "B" },
                { id = "c", label = "C", tooltip = "C" },
            },
        })
        menu:Open()
        return menu
    end)
    Mock.ticks(6)
    Shop.Call(Mock, function()
        self.menu:Focus("b")
    end)
    Mock.ticks(6)

    -- An id the mock's UI never made, as when the UI drops a collection
    -- before the script reads its event
    Mock.post(1, ITEM_FOCUSED, 0, 0x7FFF0000)
    Mock.ticks(6)
    self.mock = Mock
end

function TestShopDroppedCollection:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopDroppedCollection:test_Focus_goes_to_entry_index()
    lu.assertEquals(self.mock.get("GenericShop.ItemListEntryIndex"), 1)
end

function TestShopDroppedCollection:test_Focus_move_writes_entry_index()
    Shop.Call(self.mock, function()
        self.menu:Focus("c")
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.get("GenericShop.ItemListEntryIndex"), 2)
end

function TestShopDroppedCollection:test_Close_after_dropped_collection_closes_shop()
    Shop.Close(self.mock)

    lu.assertFalse(Shop.IsOpen(self.mock))
end

os.exit(lu.LuaUnit.run())
