-- Integration tests for native-shop's sale and new marks: marks carried up
-- to the rows that open a menu, and rows that are new until the player sees
-- them

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Gets whether a row shows the sale and new marks.
---@param Mock table The mock.
---@param index integer The row, 0-based.
---@return boolean sale
---@return boolean new
local function getMarks(Mock, index)
    local row = Mock.player.row(index)
    return row.uiItemSale == true, row.uiItemNew == true
end

--- Makes the "marks" menu, whose rows open menus with new and sale rows, and
--- opens it.
---@param Mock table The mock.
local function openMarks(Mock)
    Shop.Call(Mock, function(api)
        api.CreateMenu({
            id = "m_deep",
            title = "Deep",
            items = { { id = "d", label = "D", sale = true } },
        })
        api.CreateMenu({
            id = "m_new",
            title = "New",
            items = { { id = "n", label = "N", new = true } },
        })
        api.CreateMenu({
            id = "m_both",
            title = "Both",
            items = { { label = "A", new = true }, { label = "B", opens = "m_deep" } },
        })
        api.CreateMenu({ id = "m_none", title = "None", items = { { label = "A" } } })
        api.CreateMenu({
            id = "marks",
            title = "Marks",
            items = {
                { id = "to_new", label = "To new", opens = "m_new" },
                { id = "to_both", label = "To both", opens = "m_both" },
                { id = "to_none", label = "To none", opens = "m_none" },
                { id = "own", label = "Own", opens = "m_new", new = false },
                { id = "loop", label = "Loop", opens = "marks" },
            },
        }):Open()
    end)
    Mock.ticks(6)
end

TestCarriedMarks = {}

function TestCarriedMarks:setUp()
    self.mock = Shop.Start()
    openMarks(self.mock)
end

function TestCarriedMarks:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCarriedMarks:test_row_opening_menu_with_new_row_shows_new()
    local sale, new = getMarks(self.mock, 0)

    lu.assertFalse(sale)
    lu.assertTrue(new)
end

function TestCarriedMarks:test_sale_two_menus_down_wins_over_new()
    local sale, new = getMarks(self.mock, 1)

    lu.assertTrue(sale)
    lu.assertFalse(new)
end

function TestCarriedMarks:test_row_shows_no_mark_when_nothing_to_carry()
    local sale, new = getMarks(self.mock, 2)

    lu.assertFalse(sale)
    lu.assertFalse(new)
end

function TestCarriedMarks:test_row_that_sets_new_keeps_it()
    local sale, new = getMarks(self.mock, 3)

    lu.assertFalse(sale)
    lu.assertFalse(new)
end

function TestCarriedMarks:test_menu_that_opens_itself_does_not_loop()
    lu.assertEquals(#(self.mock.errors or {}), 0)
end

function TestCarriedMarks:test_carried_new_goes_when_row_below_stops_being_new()
    Shop.Call(self.mock, function(api)
        api.GetMenu("m_new"):GetItem("n"):SetNew(false)
    end)
    self.mock.ticks(6)

    local sale, new = getMarks(self.mock, 0)
    lu.assertFalse(sale)
    lu.assertFalse(new)
end

function TestCarriedMarks:test_carried_sale_shows_when_row_below_goes_on_sale()
    Shop.Call(self.mock, function(api)
        api.GetMenu("m_new"):GetItem("n"):SetNew(false)
        api.GetMenu("m_new"):GetItem("n"):SetSale(true)
    end)
    self.mock.ticks(6)

    local sale, new = getMarks(self.mock, 0)
    lu.assertTrue(sale)
    lu.assertFalse(new)
end

--- Makes the "unseen" menu, with rows new until seen and a row opening
--- another such menu, listens to seen events and opens it.
---@param Mock table The mock.
---@return string[] seen The "menu:item" of each seen event.
local function openUnseen(Mock)
    local seen = {}
    Shop.Call(Mock, function(api)
        api.AddEventHandler("seen", function(event)
            seen[#seen + 1] = event.menu.id .. ":" .. event.item.id
        end)
        api.CreateMenu({
            id = "unseen_below",
            title = "Below",
            items = { { id = "deep", label = "Deep", new = "unseen" } },
        })
        api.CreateMenu({
            id = "unseen",
            title = "Unseen",
            items = {
                { id = "first", label = "First", new = "unseen" },
                { id = "second", label = "Second", new = "unseen" },
                { id = "below", label = "Below", opens = "unseen_below" },
            },
        }):Open()
    end)
    Mock.ticks(6)
    return seen
end

--- Focuses every row of "unseen", enters the last one and comes back.
---@param Mock table The mock.
local function seeEveryRow(Mock)
    Mock.player.down()
    Mock.ticks(6)
    Mock.player.down()
    Mock.ticks(6)
    Mock.player.press("select")
    Mock.ticks(6)
end

TestNewUntilSeen = {}

function TestNewUntilSeen:setUp()
    self.mock = Shop.Start()
    self.seen = openUnseen(self.mock)
end

function TestNewUntilSeen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestNewUntilSeen:test_focused_row_is_seen_at_once()
    lu.assertFalse(self.mock.player.row(0).uiItemNew)
end

function TestNewUntilSeen:test_next_row_keeps_its_star()
    lu.assertTrue(self.mock.player.row(1).uiItemNew)
end

function TestNewUntilSeen:test_unseen_row_below_carries_up()
    lu.assertTrue(self.mock.player.row(2).uiItemNew)
end

function TestNewUntilSeen:test_seen_event_gets_menu_and_item()
    lu.assertEquals(self.seen[1], "unseen:first")
end

function TestNewUntilSeen:test_core_sets_new_to_false_when_seen()
    local new = Shop.Call(self.mock, function(api)
        return api.GetMenu("unseen"):GetItem("first"):GetNew()
    end)

    lu.assertFalse(new)
end

function TestNewUntilSeen:test_focusing_row_clears_its_star()
    self.mock.player.down()
    self.mock.ticks(6)

    lu.assertFalse(self.mock.player.row(1).uiItemNew)
end

function TestNewUntilSeen:test_row_in_menu_below_is_seen_on_entering()
    seeEveryRow(self.mock)

    lu.assertFalse(self.mock.player.row(0).uiItemNew)
end

function TestNewUntilSeen:test_seen_row_below_no_longer_carries_up()
    seeEveryRow(self.mock)

    self.mock.player.back()
    self.mock.ticks(6)

    lu.assertFalse(self.mock.player.row(2).uiItemNew)
end

function TestNewUntilSeen:test_each_row_is_seen_once()
    seeEveryRow(self.mock)

    self.mock.player.back()
    self.mock.ticks(6)

    lu.assertEquals(#self.seen, 3)
end

function TestNewUntilSeen:test_focusing_seen_row_again_sends_nothing()
    seeEveryRow(self.mock)
    self.mock.player.back()
    self.mock.ticks(6)

    self.mock.player.focus(0)
    self.mock.ticks(6)

    lu.assertEquals(#self.seen, 3)
end

function TestNewUntilSeen:test_star_comes_back_when_set_unseen_again()
    seeEveryRow(self.mock)
    self.mock.player.back()
    self.mock.ticks(6)

    Shop.Call(self.mock, function(api)
        api.GetMenu("unseen"):GetItem("second"):SetNew("unseen")
    end)
    self.mock.ticks(6)

    lu.assertTrue(self.mock.player.row(1).uiItemNew)
end

TestSeenHandlerRemoved = {}

function TestSeenHandlerRemoved:setUp()
    self.mock = Shop.Start()
end

function TestSeenHandlerRemoved:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestSeenHandlerRemoved:test_removed_last_handler_gets_no_seen_events()
    local seen = 0
    Shop.Call(self.mock, function(api)
        local remove = api.AddEventHandler("seen", function()
            seen = seen + 1
        end)
        remove()
    end)

    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "unseen",
            title = "Unseen",
            items = { { id = "first", label = "First", new = "unseen" } },
        }):Open()
    end)
    self.mock.ticks(6)

    lu.assertEquals(seen, 0)
end

os.exit(lu.LuaUnit.run())
