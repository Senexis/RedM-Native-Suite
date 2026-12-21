-- Integration tests for native-shop menus whose rows come from a builder, run
-- against the mock: the open context, Refresh, and a builder that fails when
-- the player goes to its menu, when it refreshes and when it opens the shop

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

-- The tooltip a row gets when the menu it opens fails to build
local FAILED_TOOLTIP <const> = "~COLOR_RED~This menu could not be opened."

TestItemsBuilder = {}

function TestItemsBuilder:setUp()
    self.mock = Shop.Start()
    self.rowCount = 2
    self.menu = Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "built",
            title = "Built",
            items = function(event)
                local rows = {}
                for index = 1, self.rowCount do
                    rows[index] = { label = "B" .. index .. (event.context or "") }
                end

                return rows
            end,
        })
        menu:Open({ context = "!" })
        return menu
    end)
    Shop.Settle(self.mock)
end

function TestItemsBuilder:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestItemsBuilder:test_builder_gets_the_open_context()
    lu.assertEquals(self.mock.player.rowLabel(1), "B2!")
end

function TestItemsBuilder:test_Refresh_runs_the_builder_again()
    self.rowCount = 4

    Shop.Call(self.mock, function()
        self.menu:Refresh()
    end)
    Shop.Settle(self.mock, 4)

    lu.assertEquals(self.mock.shopApp.size, 4)
end

TestFailingBuilder = {}

function TestFailingBuilder:setUp()
    self.mock = Shop.Start()
    self.failBuilds = false
    self.child = Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "failParent",
            title = "Fail Parent",
            items = {
                { id = "fine", label = "Fine", tooltip = "Fine" },
                { id = "broken", label = "Broken", tooltip = "Its own tip", opens = "failChild" },
            },
        }):Open({ focus = "broken" })
        return api.CreateMenu({
            id = "failChild",
            title = "Fail Child",
            parent = "failParent",
            items = function()
                if self.failBuilds then
                    error("builder broke")
                end

                return { { id = "row", label = "Row", tooltip = "Row" } }
            end,
        })
    end)
    Shop.Settle(self.mock)
end

function TestFailingBuilder:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Counts the notices posted to the feed so far.
---@return integer
function TestFailingBuilder:CountNotices()
    local count = 0
    for _, call in ipairs(self.mock.natives or {}) do
        if call.hash == 0x049D5C615BD38BAD then -- _UI_FEED_POST_HELP_TEXT
            count = count + 1
        end
    end

    return count
end

--- Takes the builder's error out of the log, asserting it was printed.
function TestFailingBuilder:TakeBuilderError()
    lu.assertTrue(Fixture.TakeLogLines(self.mock, "builder broke") > 0, "the builder's error is printed")
end

--- Selects the focused row as the player.
function TestFailingBuilder:Select()
    self.mock.player.press("select")
    Shop.Settle(self.mock)
end

--- Selects the broken row while its menu's builder fails.
function TestFailingBuilder:SelectFailing()
    self.failBuilds = true
    self:Select()
    self:TakeBuilderError()
    self.failBuilds = false
end

--- Enters the child menu, then refreshes it while its builder fails.
function TestFailingBuilder:RefreshFailing()
    self:Select()
    self.failBuilds = true
    Shop.Call(self.mock, function()
        self.child:Refresh()
    end)
    Shop.Settle(self.mock)
    self:TakeBuilderError()
    self.failBuilds = false
end

function TestFailingBuilder:test_going_to_a_failing_menu_stays_on_the_parent()
    self:SelectFailing()

    lu.assertEquals(self.mock.player.title(), "Fail Parent")
end

function TestFailingBuilder:test_going_to_a_failing_menu_marks_the_row()
    self:SelectFailing()

    lu.assertEquals(self.mock.get("GenericShop.Scene.ItemTooltip"), FAILED_TOOLTIP)
end

function TestFailingBuilder:test_going_to_a_failing_menu_posts_no_notice()
    local notices = self:CountNotices()

    self:SelectFailing()

    lu.assertEquals(self:CountNotices(), notices)
end

function TestFailingBuilder:test_going_to_a_failing_menu_plays_one_error_sound()
    local sounds = #self.mock.sounds

    self:SelectFailing()

    lu.assertEquals(#self.mock.sounds, sounds + 1)
    lu.assertEquals(self.mock.sounds[#self.mock.sounds], "NAV_ERROR@HUD_SHOP_SOUNDSET")
end

function TestFailingBuilder:test_each_failed_go_to_plays_its_sound()
    local sounds = #self.mock.sounds

    self:SelectFailing()
    self:SelectFailing()

    lu.assertEquals(#self.mock.sounds, sounds + 2)
end

function TestFailingBuilder:test_menu_built_before_opens_again()
    self:Select()
    self.mock.player.back()
    Shop.Settle(self.mock)

    self:Select()

    lu.assertEquals(self.mock.player.title(), "Fail Child")
end

function TestFailingBuilder:test_menu_opens_once_its_builder_works()
    self:SelectFailing()

    self:Select()

    lu.assertEquals(self.mock.player.title(), "Fail Child")
end

function TestFailingBuilder:test_row_gets_its_own_tooltip_back_after_leaving()
    self:SelectFailing()
    self:Select()

    self.mock.player.back()
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.player.title(), "Fail Parent")
    lu.assertEquals(self.mock.get("GenericShop.Scene.ItemTooltip"), "Its own tip")
end

function TestFailingBuilder:test_failed_refresh_goes_back_to_the_opening_row()
    self:RefreshFailing()

    lu.assertEquals(self.mock.player.title(), "Fail Parent")
    lu.assertEquals(self.mock.get("GenericShop.Scene.ItemTooltip"), FAILED_TOOLTIP)
end

function TestFailingBuilder:test_failed_refresh_posts_no_notice()
    local notices = self:CountNotices()

    self:RefreshFailing()

    lu.assertEquals(self:CountNotices(), notices)
end

function TestFailingBuilder:test_failing_first_menu_does_not_open_the_shop()
    Shop.Close(self.mock)
    local notices = self:CountNotices()
    self.failBuilds = true

    Shop.Call(self.mock, function()
        self.child:Open()
    end)
    Shop.Settle(self.mock)

    self:TakeBuilderError()
    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertEquals(self:CountNotices(), notices + 1)
end

os.exit(lu.LuaUnit.run())
