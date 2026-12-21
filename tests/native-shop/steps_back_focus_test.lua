-- Integration tests for native-shop's navigation history: menus gone to with
-- history = false that Back skips, back targets, and focus remembered per
-- context

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestShopStepsBackFocus = {}

function TestShopStepsBackFocus:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "flow")
    Mock.run("flow", function()
        local api = env.NativeShop
        local rows = {
            { id = "a", label = "A", tooltip = "A" },
            { id = "b", label = "B", tooltip = "B" },
            { id = "c", label = "C", tooltip = "C" },
        }
        for _, id in ipairs({ "flow_first", "flow_confirm", "flow_result", "flow_other" }) do
            api.CreateMenu({ id = id, title = id, subtitle = "Rows", items = rows })
        end

        api.CreateMenu({
            id = "flow_done",
            title = "flow_done",
            subtitle = "Rows",
            back = "flow_first",
            items = rows,
        })
        api.CreateMenu({
            id = "flow_horse",
            title = "flow_horse",
            subtitle = "Rows",
            items = function(event)
                env.horseContext = event.context
                return rows
            end,
        })
    end)
    self.mock = Mock
    self.env = env
end

function TestShopStepsBackFocus:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as the consumer, with its NativeShop.
---@param test table The test.
---@param body function Gets NativeShop.
local function call(test, body)
    return test.mock.run("flow", body, test.env.NativeShop)
end

--- Opens the shop on a menu.
---@param test table The test.
---@param id string The menu's id.
local function open(test, id)
    call(test, function(api)
        api.Open(id)
    end)
    test.mock.ticks(6)
end

--- Goes to a menu in the open shop and lets it show.
---@param test table The test.
---@param id string The menu's id.
---@param options table? Navigation options.
local function goTo(test, id, options)
    call(test, function(api)
        api.GoTo(id, options)
    end)
    test.mock.ticks(8)
end

--- Presses Back and lets the menu behind show.
---@param test table The test.
local function back(test)
    test.mock.player.back()
    test.mock.ticks(8)
end

--- Gets the label of the Back prompt.
---@param test table The test.
---@return string?
local function getBackLabel(test)
    local prompt = test.mock.player.prompt("back")
    return prompt and prompt.label
end

function TestShopStepsBackFocus:test_GoTo_without_history_shows_menu()
    open(self, "flow_first")

    goTo(self, "flow_confirm", { history = false })

    lu.assertEquals(self.mock.player.title(), "flow_confirm")
end

function TestShopStepsBackFocus:test_Back_from_step_without_history_goes_back()
    open(self, "flow_first")
    goTo(self, "flow_confirm", { history = false })

    back(self)

    lu.assertEquals(self.mock.player.title(), "flow_first")
end

function TestShopStepsBackFocus:test_Back_skips_step_without_history_once_moved_on()
    open(self, "flow_first")
    goTo(self, "flow_confirm", { history = false })
    goTo(self, "flow_result")
    local label = getBackLabel(self)

    back(self)

    lu.assertEquals(label, "Back")
    lu.assertEquals(self.mock.player.title(), "flow_first")
end

function TestShopStepsBackFocus:test_Back_skips_rebuilt_step_without_history()
    open(self, "flow_first")
    goTo(self, "flow_confirm", { history = false })
    local core = Shop.GetCore(self.mock)
    self.mock.run("native-shop", function()
        core.NativeShop.Nav.Rebuild()
    end)
    self.mock.ticks(8)
    goTo(self, "flow_result")

    back(self)

    lu.assertEquals(self.mock.player.title(), "flow_first")
end

function TestShopStepsBackFocus:test_Back_skips_resumed_step_without_history()
    open(self, "flow_first")
    goTo(self, "flow_confirm", { history = false })
    call(self, function(api)
        api.Hide()
    end)
    self.mock.ticks(2)
    call(self, function(api)
        api.Resume()
    end)
    self.mock.ticks(8)
    goTo(self, "flow_result")

    back(self)

    lu.assertEquals(self.mock.player.title(), "flow_first")
end

function TestShopStepsBackFocus:test_Back_goes_to_back_target_past_menus_between()
    open(self, "flow_first")
    goTo(self, "flow_other")
    goTo(self, "flow_result")
    goTo(self, "flow_done")

    back(self)

    lu.assertEquals(self.mock.player.title(), "flow_first")
end

function TestShopStepsBackFocus:test_Back_target_drops_stack_above_it()
    open(self, "flow_first")
    goTo(self, "flow_other")
    goTo(self, "flow_done")
    back(self)

    self.mock.player.back()
    self.mock.ticks(4)

    lu.assertFalse(Shop.IsOpen(self.mock))
end

function TestShopStepsBackFocus:test_Back_target_not_in_stack_reads_Back()
    open(self, "flow_done")

    lu.assertEquals(getBackLabel(self), "Back")
end

function TestShopStepsBackFocus:test_Back_target_not_in_stack_is_gone_to()
    open(self, "flow_done")

    back(self)

    lu.assertEquals(self.mock.player.title(), "flow_first")
    lu.assertEquals(getBackLabel(self), "Exit")
end

--- Goes to the horse menu with a context, moves the focus down a number of
--- rows and goes back.
---@param test table The test.
---@param horse integer? The context's horse, or nil for no context.
---@param downs integer
local function visitHorse(test, horse, downs)
    goTo(test, "flow_horse", horse and { context = { horse = horse } } or nil)
    for _ = 1, downs do
        test.mock.player.down()
        test.mock.ticks(6)
    end

    back(test)
end

function TestShopStepsBackFocus:test_New_context_starts_on_first_row()
    open(self, "flow_first")

    goTo(self, "flow_horse", { context = { horse = 1 } })

    lu.assertEquals(self.mock.shopApp.focus, 0)
end

function TestShopStepsBackFocus:test_Builder_gets_context()
    open(self, "flow_first")

    goTo(self, "flow_horse", { context = { horse = 1 } })

    lu.assertIsTable(self.env.horseContext)
    lu.assertEquals(self.env.horseContext.horse, 1)
end

function TestShopStepsBackFocus:test_Another_context_starts_on_first_row()
    open(self, "flow_first")
    visitHorse(self, 1, 2)

    goTo(self, "flow_horse", { context = { horse = 2 } })

    lu.assertEquals(self.mock.shopApp.focus, 0)
end

function TestShopStepsBackFocus:test_Focus_is_remembered_per_context()
    open(self, "flow_first")
    visitHorse(self, 1, 2)
    visitHorse(self, 2, 1)

    goTo(self, "flow_horse", { context = { horse = 1 } })
    local firstFocus = self.mock.shopApp.focus
    back(self)
    goTo(self, "flow_horse", { context = { horse = 2 } })

    lu.assertEquals(firstFocus, 2)
    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestShopStepsBackFocus:test_No_context_keeps_menu_own_focus()
    open(self, "flow_first")
    visitHorse(self, 1, 2)
    visitHorse(self, 2, 1)

    goTo(self, "flow_horse")

    lu.assertEquals(self.mock.shopApp.focus, 0)
end

os.exit(lu.LuaUnit.run())
