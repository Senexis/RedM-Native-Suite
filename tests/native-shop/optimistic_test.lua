-- Integration tests for native-shop's optimistic changes, run against the mock
-- with a consumer's server side: value rows show a change at once and roll it
-- back when it is refused, and failed server calls offer Retry

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The frames a server call waits before it gives up, about 10 s, and some
local TIMEOUT_FRAMES <const> = 700

-- The rows of the menu, by their 0-based index
local LAMP_ROW <const> = 0
local WAGER_ROW <const> = 1
local FLAKY_ROW <const> = 2
local SIZE_ROW <const> = 3
local SHUTTERS_ROW <const> = 4
local BROKEN_ROW <const> = 5
local LOST_ROW <const> = 6
local MISSING_ROW <const> = 7
local ASK_ROW <const> = 8
local ROOM_ROW <const> = 9

TestShopOptimistic = {}

function TestShopOptimistic:setUp()
    self.mock = ShopTest.Start()
    local Mock = self.mock
    local env = ShopTest.StartServerSide(Mock, ShopTest.CONSUMER)
    local server = { calls = {}, failing = true }
    self.server = server
    Mock.run("server:" .. ShopTest.CONSUMER, function()
        local shop = env.NativeShop
        shop.RegisterCallback("lamp", function(_, on)
            server.calls[#server.calls + 1] = { name = "lamp", value = on }
            return true
        end)
        shop.RegisterCallback("wager", function(_, tableName, amount)
            server.calls[#server.calls + 1] = { name = "wager", table = tableName, value = amount }
            if amount > 50 then return false, "The house limit is $50" end
        end)
        shop.RegisterCallback("flaky", function(_, on)
            server.calls[#server.calls + 1] = { name = "flaky", value = on }
            if server.failing then
                error("flaky fails")
            end
        end)
    end)

    local changes = {}
    self.changes = changes
    self.store, self.menu = ShopTest.Call(Mock, function(shop)
        local store = shop.CreateStore({ shutters = false })
        shop.AddEventHandler("change", function(event)
            changes[#changes + 1] = {
                id = event.item:Get("id"),
                value = event.value,
                rolledBack = event.rolledBack,
            }
        end)
        local menu = shop.CreateMenu({
            id = "optimistic",
            title = "Optimistic",
            scene = "description",
            items = {
                { id = "lamp", label = "Lamp", toggle = true, serverAction = "lamp" },
                {
                    id = "wager",
                    label = "Wager",
                    range = { min = 0, max = 100, step = 50 },
                    value = 50,
                    serverAction = "wager",
                    serverArgs = { "poker" },
                },
                { id = "flaky", label = "Flaky", toggle = true, serverAction = "flaky" },
                {
                    id = "size",
                    label = "Size",
                    options = { "Small", "Large" },
                    onChange = function()
                        Mock.globals.Wait(100)
                        return false, "Out of stock"
                    end,
                },
                {
                    id = "shutters",
                    label = "Shutters",
                    toggle = true,
                    bind = "shutters",
                    store = store,
                    onChange = function()
                        return false
                    end,
                },
                {
                    id = "broken",
                    label = "Broken",
                    toggle = true,
                    onChange = function()
                        error("broken on purpose")
                    end,
                },
                {
                    id = "lost",
                    label = "Lost",
                    tooltip = "Lost tip",
                    serverAction = "nowhere:ping",
                },
                { id = "missing", label = "Missing", toggle = true, serverAction = "missing" },
                {
                    id = "ask",
                    label = "Ask",
                    tooltip = "Ask tip",
                    prompts = { select = "Buy", option = "Ask" },
                    onSelect = function() end,
                    onOption = function()
                        local ok, reason = shop.Request("nowhere:ping")
                        if not ok then return false, reason end
                    end,
                },
                {
                    id = "room",
                    label = "Room",
                    options = { "Single", "Double" },
                    serverAction = "lamp",
                },
            },
        })
        menu:Open({ focus = "lamp" })
        return store, menu
    end)
    ShopTest.Settle(Mock)
end

function TestShopOptimistic:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Focuses a row, then lets the screen follow.
---@param index integer
function TestShopOptimistic:Focus(index)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
end

--- Presses a prompt, then runs frames.
---@param name string
---@param frames integer? 6 when nil.
function TestShopOptimistic:Press(name, frames)
    self.mock.player.press(name)
    ShopTest.Settle(self.mock, frames)
end

--- Steps the focused row, then runs frames.
---@param delta integer
---@param frames integer? 6 when nil.
function TestShopOptimistic:Adjust(delta, frames)
    self.mock.player.adjust(delta)
    ShopTest.Settle(self.mock, frames)
end

--- Gets the last call the server's callbacks got.
---@return table? call { name, value, table }
function TestShopOptimistic:GetLastCall()
    return self.server.calls[#self.server.calls]
end

function TestShopOptimistic:test_toggle_change_shows_at_once()
    self:Press("select", 1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, LAMP_ROW), "On")
end

function TestShopOptimistic:test_toggle_serverAction_gets_new_value_and_keeps_it()
    self:Press("select", 1)
    ShopTest.Settle(self.mock)

    lu.assertTrue(self.server.calls[1].value)
    lu.assertEquals(ShopTest.GetStepperText(self.mock, LAMP_ROW), "On")
end

function TestShopOptimistic:test_stepper_with_serverAction_has_no_Select()
    self:Focus(ROOM_ROW)

    lu.assertNil(self.mock.player.prompt("select"))
end

function TestShopOptimistic:test_stepper_serverAction_gets_option_position_and_keeps_it()
    self:Focus(ROOM_ROW)

    self:Adjust(1)

    lu.assertEquals(self:GetLastCall().value, 2)
    lu.assertEquals(ShopTest.GetStepperText(self.mock, ROOM_ROW), "Double")
end

function TestShopOptimistic:test_range_shows_new_value_at_once()
    self:Focus(WAGER_ROW)

    self:Adjust(1, 1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, WAGER_ROW), "100")
end

function TestShopOptimistic:test_serverAction_gets_serverArgs_then_new_value()
    self:Focus(WAGER_ROW)

    self:Adjust(1)

    local last = self:GetLastCall()
    lu.assertEquals({ last.table, last.value }, { "poker", 100 })
end

function TestShopOptimistic:test_refused_change_rolls_back_with_reason_and_error_sound()
    self:Focus(WAGER_ROW)

    self:Adjust(1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, WAGER_ROW), "50")
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~The house limit is $50")
    lu.assertEquals(ShopTest.GetLastSound(self.mock), ShopTest.ERROR_SOUND)
end

function TestShopOptimistic:test_refused_change_rolls_back_row_value()
    self:Focus(WAGER_ROW)

    self:Adjust(1)

    local menu = self.menu
    local value = ShopTest.Call(self.mock, function()
        return menu:GetItem("wager"):Get("value")
    end)
    lu.assertEquals(value, 50)
end

function TestShopOptimistic:test_refusal_offers_no_Retry()
    self:Focus(WAGER_ROW)

    self:Adjust(1)

    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Type")
end

function TestShopOptimistic:test_rollback_fires_change_with_rolledBack_and_old_value()
    self:Focus(WAGER_ROW)

    self:Adjust(1)

    local rolled = self.changes[#self.changes]
    lu.assertEquals({ rolled.rolledBack, rolled.value }, { true, 50 })
end

function TestShopOptimistic:test_failed_call_rolls_back_says_so_and_offers_Retry()
    self:Focus(FLAKY_ROW)

    self:Press("select")

    Fixture.TakeLogLines(self.mock, "flaky fails")
    lu.assertEquals(ShopTest.GetStepperText(self.mock, FLAKY_ROW), "Off")
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Something went wrong.")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Retry")
end

function TestShopOptimistic:test_Retry_shows_value_again_at_once()
    self:Focus(FLAKY_ROW)
    self:Press("select")
    Fixture.TakeLogLines(self.mock, "flaky fails")
    self.server.failing = false

    self:Press("select", 1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, FLAKY_ROW), "On")
end

function TestShopOptimistic:test_Retry_sends_same_call_again()
    self:Focus(FLAKY_ROW)
    self:Press("select")
    Fixture.TakeLogLines(self.mock, "flaky fails")
    self.server.failing = false
    local sent = #self.server.calls

    self:Press("select")

    lu.assertEquals(#self.server.calls, sent + 1)
    lu.assertTrue(self:GetLastCall().value)
end

function TestShopOptimistic:test_Retry_that_works_keeps_value_and_ends_Retry()
    self:Focus(FLAKY_ROW)
    self:Press("select")
    Fixture.TakeLogLines(self.mock, "flaky fails")
    self.server.failing = false

    self:Press("select")

    lu.assertEquals(ShopTest.GetStepperText(self.mock, FLAKY_ROW), "On")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Disable")
    lu.assertNotEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Something went wrong.")
end

function TestShopOptimistic:test_options_change_at_once()
    self:Focus(SIZE_ROW)

    self:Adjust(1, 1)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, SIZE_ROW), "Large")
end

function TestShopOptimistic:test_client_handler_refusing_after_wait_rolls_back_with_reason()
    self:Focus(SIZE_ROW)

    self:Adjust(1, 21)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, SIZE_ROW), "Small")
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Out of stock")
end

function TestShopOptimistic:test_older_refusal_does_not_undo_newer_change()
    self:Focus(SIZE_ROW)

    self:Adjust(1, 1)
    self:Adjust(-1, 20)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, SIZE_ROW), "Small")
end

function TestShopOptimistic:test_bound_row_and_its_store_roll_back()
    self:Focus(SHUTTERS_ROW)

    self:Press("select", 4)

    local store = self.store
    local shutters = ShopTest.Call(self.mock, function()
        return store.shutters
    end)
    lu.assertEquals(ShopTest.GetStepperText(self.mock, SHUTTERS_ROW), "Off")
    lu.assertFalse(shutters)
end

function TestShopOptimistic:test_handler_error_rolls_back_without_Retry()
    self:Focus(BROKEN_ROW)

    self:Press("select")

    lu.assertTrue(Fixture.TakeLogLines(self.mock, "broken on purpose") >= 1)
    lu.assertEquals(ShopTest.GetStepperText(self.mock, BROKEN_ROW), "Off")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Enable")
end

function TestShopOptimistic:test_missing_callback_rolls_back_without_Retry()
    self:Focus(MISSING_ROW)

    self:Press("select")

    lu.assertEquals(ShopTest.GetStepperText(self.mock, MISSING_ROW), "Off")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Enable")
end

function TestShopOptimistic:test_unanswered_action_says_so_and_offers_Retry()
    self:Focus(LOST_ROW)

    self:Press("select", TIMEOUT_FRAMES)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~The server didn't answer. Try again.")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Retry")
end

function TestShopOptimistic:test_Retry_sends_unanswered_call_again_and_clears_red_line()
    self:Focus(LOST_ROW)
    self:Press("select", TIMEOUT_FRAMES)
    local sent = #self.mock.serverEvents

    self:Press("select", 2)

    lu.assertEquals(#self.mock.serverEvents, sent + 1)
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Lost tip")
end

function TestShopOptimistic:test_second_miss_offers_Retry_again()
    self:Focus(LOST_ROW)
    self:Press("select", TIMEOUT_FRAMES)

    self:Press("select", 2 + TIMEOUT_FRAMES)

    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Retry")
end

function TestShopOptimistic:test_Retry_goes_on_prompt_that_made_call()
    self:Focus(ASK_ROW)

    self:Press("option", TIMEOUT_FRAMES)

    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "option"), "Retry")
    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Buy")
end

function TestShopOptimistic:test_prompt_Retry_sends_call_again()
    self:Focus(ASK_ROW)
    self:Press("option", TIMEOUT_FRAMES)
    local sent = #self.mock.serverEvents

    self:Press("option", 2)

    lu.assertEquals(#self.mock.serverEvents, sent + 1)
end

function TestShopOptimistic:test_leaving_menu_forgets_Retry()
    self:Focus(LOST_ROW)
    self:Press("select", TIMEOUT_FRAMES)

    local menu = self.menu
    ShopTest.Call(self.mock, function(shop)
        shop.Close()
    end)
    ShopTest.Settle(self.mock, 2)
    ShopTest.Call(self.mock, function()
        menu:Open({ focus = "lost" })
    end)
    ShopTest.Settle(self.mock)

    lu.assertEquals(ShopTest.GetPromptLabel(self.mock, "select"), "Select")
end

os.exit(lu.LuaUnit.run())
