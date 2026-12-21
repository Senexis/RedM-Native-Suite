-- Integration tests for native-shop's server callbacks, run against the mock
-- with a consumer's server side: NativeShop.Request and its refusals, rate
-- limits, audits, a server that doesn't answer, and rows with serverAction

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The frames a request waits before it gives up, about 10 s, with some short
-- of and past it
local BEFORE_TIMEOUT_FRAMES <const> = 300
local PAST_TIMEOUT_FRAMES <const> = 400

-- The rows of the actions menu, by their 0-based index
local RING_ROW <const> = 0
local PAY_ROW <const> = 1
local CHECKED_ROW <const> = 2
local SLOW_ROW <const> = 3
local CANCEL_ROW <const> = 4

--- Starts the shop and the consumer's server side, which registers a callback
--- for each way a call can go.
---@return table Mock
---@return table server What the callbacks keep: audits, paid, slowCalls, and
--- badName and badLimit, what the bad registrations returned.
local function startServer()
    local Mock = ShopTest.Start()
    Mock.files.shop = { ["locales/en.lua"] = 'return { pay = { short = "You need ${amount}" } }' }
    local env = ShopTest.StartServerSide(Mock, "shop")
    local server = { audits = {}, slowCalls = 0 }
    Mock.run("server:shop", function()
        local shop = env.NativeShop
        env.AddEventHandler("native-lib:audit", function(entry)
            server.audits[#server.audits + 1] = entry
        end)
        shop.RegisterCallback("time", function(player, add)
            return true, 42 + (add or 0), "extra", player
        end)
        shop.RegisterCallback("ring", function()
            return true, "Rang"
        end, { audit = true })
        shop.RegisterCallback("pay", function(_, amount)
            return false, shop.GetText("pay.short", { amount = amount })
        end, {
            audit = function(entry)
                server.paid = entry
            end,
        })
        shop.RegisterCallback("staff", function()
            return true, "Staff did it"
        end, { ace = "shop.staff", reason = "Staff only" })
        shop.RegisterCallback("checked", function()
            return true, "Fine"
        end, {
            check = function(_, amount)
                return type(amount) == "number" and amount <= 10, "Too much"
            end,
        })
        shop.RegisterCallback("limited", function()
            return true, "Counted"
        end, { rateLimit = { count = 2, perMs = 10000 } })
        shop.RegisterCallback("slow", function()
            server.slowCalls = server.slowCalls + 1
            Mock.globals.Wait(500)
            return true, "Done"
        end)
        shop.RegisterCallback("broken", function()
            error("callback broke")
        end)
        shop.RegisterCallback("quiet", function() end)
        server.badName = shop.RegisterCallback("bad:name", function() end)
        server.badLimit = shop.RegisterCallback("badLimit", function() end, {
            rateLimit = { count = 0 },
        })
    end)
    return Mock, server
end

--- Calls NativeShop.Request in a thread of the consumer, then runs frames.
---@param Mock table The mock.
---@param frames integer? 2 when nil.
---@param ... any The callback's name and arguments.
---@return table? results What it returned, packed; nil while it waits.
local function request(Mock, frames, ...)
    local arguments = table.pack(...)
    local results
    Mock.spawn(ShopTest.CONSUMER, function()
        local shop = Mock.resources[ShopTest.CONSUMER].env.NativeShop
        results = table.pack(shop.Request(table.unpack(arguments, 1, arguments.n)))
    end)
    ShopTest.Settle(Mock, frames or 2)
    return results
end

--- Reads a text as the shop shows it.
---@param Mock table The mock.
---@param text any
---@return string
local function toString(Mock, text)
    return ShopTest.Call(Mock, function(shop)
        return shop.ToString(text)
    end)
end

TestShopRegisterCallback = {}

function TestShopRegisterCallback:setUp()
    self.mock, self.server = startServer()
end

function TestShopRegisterCallback:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopRegisterCallback:test_refuses_name_with_colon_and_warns()
    lu.assertFalse(self.server.badName)
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "needs a name without a colon"), 1)
end

function TestShopRegisterCallback:test_refuses_bad_rate_limit_and_warns()
    lu.assertFalse(self.server.badLimit)
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "rateLimit must be"), 1)
end

TestShopRequest = {}

function TestShopRequest:setUp()
    self.mock, self.server = startServer()
end

function TestShopRequest:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopRequest:test_answers_true_with_every_value_callback_returned()
    local results = request(self.mock, nil, "time", 8)

    lu.assertEquals({ results[1], results[2], results[3] }, { true, 50, "extra" })
end

function TestShopRequest:test_callback_gets_player_server_id_first()
    local results = request(self.mock, nil, "time", 8)

    lu.assertEquals(results[4], self.mock.serverId)
end

function TestShopRequest:test_answers_true_alone_when_callback_returns_nothing()
    local results = request(self.mock, nil, "quiet")

    lu.assertEquals(results.n, 1)
    lu.assertTrue(results[1])
end

function TestShopRequest:test_calls_resource_and_name()
    local results = request(self.mock, nil, "shop:time")

    lu.assertEquals(results[2], 42)
end

function TestShopRequest:test_missing_callback_answers_false_saying_something_went_wrong()
    local results = request(self.mock, nil, "missing")

    lu.assertFalse(results[1])
    lu.assertEquals(toString(self.mock, results[2]), "Something went wrong.")
end

function TestShopRequest:test_missing_callback_warns_on_server()
    request(self.mock, nil, "missing")

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "not registered"), 1)
end

function TestShopRequest:test_failing_callback_says_something_went_wrong_and_prints_error()
    local results = request(self.mock, nil, "broken")

    lu.assertEquals(toString(self.mock, results[2]), "Something went wrong.")
    lu.assertTrue(Fixture.TakeLogLines(self.mock, "callback broke") >= 1)
end

function TestShopRequest:test_player_without_ace_is_refused_with_reason()
    local results = request(self.mock, nil, "staff")

    lu.assertFalse(results[1])
    lu.assertEquals(toString(self.mock, results[2]), "Staff only")
end

function TestShopRequest:test_player_with_ace_runs_callback()
    self.mock.aces["shop.staff"] = true

    local results = request(self.mock, nil, "staff")

    lu.assertEquals(results[2], "Staff did it")
end

function TestShopRequest:test_check_refuses_with_its_reason()
    local results = request(self.mock, nil, "checked", 20)

    lu.assertEquals(toString(self.mock, results[2]), "Too much")
end

function TestShopRequest:test_check_lets_good_call_through()
    local results = request(self.mock, nil, "checked", 5)

    lu.assertEquals(results[2], "Fine")
end

function TestShopRequest:test_server_text_shows_in_client_language()
    local results = request(self.mock, nil, "pay", 5)

    lu.assertEquals(toString(self.mock, results[2]), "You need $5")
end

function TestShopRequest:test_call_past_rate_limit_says_how_long_to_wait()
    request(self.mock, nil, "limited")
    request(self.mock, nil, "limited")

    local results = request(self.mock, nil, "limited")

    lu.assertEquals(toString(self.mock, results[2]), "Wait 10 s before trying again.")
end

function TestShopRequest:test_call_without_audit_is_not_audited()
    request(self.mock, nil, "time")

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "Audit"), 0)
    lu.assertEquals(#self.server.audits, 0)
end

function TestShopRequest:test_audit_true_prints_call()
    request(self.mock, nil, "ring")

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "[Shop] Audit: Sim Player (1) used ring []: ok (Rang)"), 1)
end

function TestShopRequest:test_audit_function_gets_entry_outcome_and_arguments()
    request(self.mock, nil, "pay", 5)

    local paid = self.server.paid
    lu.assertEquals({ paid.name, paid.ok, paid.arguments[1] }, { "pay", false, 5 })
end

function TestShopRequest:test_audits_fire_native_lib_audit()
    request(self.mock, nil, "pay", 5)
    request(self.mock, nil, "ring")

    lu.assertEquals(#self.server.audits, 2)
end

function TestShopRequest:test_waits_for_server_that_does_not_answer()
    self.mock.serverOnline = false

    local results = request(self.mock, BEFORE_TIMEOUT_FRAMES, "time")

    lu.assertNil(results)
end

function TestShopRequest:test_gives_up_and_warns_when_server_does_not_answer()
    self.mock.serverOnline = false

    local results = request(self.mock, BEFORE_TIMEOUT_FRAMES + PAST_TIMEOUT_FRAMES, "time")

    lu.assertEquals(toString(self.mock, results[2]), "The server didn't answer. Try again.")
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "did not answer in time"), 1)
end

TestShopServerAction = {}

function TestShopServerAction:setUp()
    self.mock, self.server = startServer()
    local Mock = self.mock
    local calls = {}
    self.calls = calls
    self.menu = ShopTest.Call(Mock, function(shop)
        local menu = shop.CreateMenu({
            id = "actions",
            title = "Actions",
            scene = "description",
            items = {
                { id = "ring", label = "Ring", tooltip = "Ring tip", serverAction = "ring" },
                {
                    id = "pay",
                    label = "Pay",
                    tooltip = "Pay tip",
                    serverAction = "pay",
                    serverArgs = { 12 },
                },
                {
                    id = "checked",
                    label = "Checked",
                    tooltip = "Checked tip",
                    serverAction = "checked",
                    serverArgs = function(event)
                        calls.argsEvent = event
                        return { event.data.amount }
                    end,
                    data = { amount = 50 },
                },
                { id = "slow", label = "Slow", tooltip = "Slow tip", serverAction = "slow" },
                {
                    id = "cancel",
                    label = "Cancel",
                    tooltip = "Cancel tip",
                    serverAction = "ring",
                    serverArgs = function()
                        return nil
                    end,
                },
                {
                    id = "both",
                    label = "Both",
                    tooltip = "Both tip",
                    serverAction = "ring",
                    onSelect = function() end,
                },
            },
        })
        menu:Open({ focus = "ring" })
        return menu
    end)
    ShopTest.Settle(Mock)
end

function TestShopServerAction:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Presses Select on a row, then runs frames.
---@param index integer
---@param frames integer? 6 when nil.
function TestShopServerAction:SelectRow(index, frames)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
    self.mock.player.press("select")
    ShopTest.Settle(self.mock, frames)
end

--- Updates a row of the menu.
---@param id string
---@param patch table|function The patch, or a function that gets NativeShop
--- and returns it.
function TestShopServerAction:UpdateRow(id, patch)
    local menu = self.menu
    ShopTest.Call(self.mock, function(shop)
        menu:GetItem(id):Update(type(patch) == "function" and patch(shop) or patch)
    end)
end

function TestShopServerAction:test_row_with_server_action_has_Select()
    lu.assertNotNil(self.mock.player.prompt("select"))
end

function TestShopServerAction:test_Select_shows_answer_on_row()
    self:SelectRow(RING_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Rang")
end

function TestShopServerAction:test_refusal_shows_in_red_with_arguments_sent_and_error_sound()
    self:SelectRow(PAY_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~You need $12")
    lu.assertEquals(ShopTest.GetLastSound(self.mock), ShopTest.ERROR_SOUND)
end

function TestShopServerAction:test_serverArgs_function_gets_event()
    self:SelectRow(CHECKED_ROW)

    lu.assertEquals(self.calls.argsEvent.item.id, "checked")
end

function TestShopServerAction:test_serverArgs_function_result_goes_to_server()
    self:SelectRow(CHECKED_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~Too much")
end

function TestShopServerAction:test_new_data_sends_new_arguments()
    self:UpdateRow("checked", { data = { amount = 3 } })

    self:SelectRow(CHECKED_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Fine")
end

function TestShopServerAction:test_shop_is_busy_while_server_works()
    self:SelectRow(SLOW_ROW, 2)

    local busy = ShopTest.Call(self.mock, function(shop)
        return shop.IsBusy()
    end)
    lu.assertTrue(busy)
end

function TestShopServerAction:test_second_press_while_waiting_sends_nothing()
    self:SelectRow(SLOW_ROW, 2)

    self.mock.player.press("select")
    ShopTest.Settle(self.mock, 40)

    lu.assertEquals(self.server.slowCalls, 1)
end

function TestShopServerAction:test_slow_answer_shows_once_it_arrives()
    self:SelectRow(SLOW_ROW, 40)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Done")
end

function TestShopServerAction:test_serverArgs_returning_nil_sends_nothing()
    local sent = #self.mock.serverEvents

    self:SelectRow(CANCEL_ROW)

    lu.assertEquals(#self.mock.serverEvents, sent)
end

function TestShopServerAction:test_row_with_both_serverAction_and_onSelect_warns()
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "both serverAction and onSelect"), 1)
end

function TestShopServerAction:test_patched_serverAction_calls_new_callback()
    self:UpdateRow("ring", { serverAction = "checked", serverArgs = { 1 } })

    self:SelectRow(RING_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Fine")
end

function TestShopServerAction:test_unsetting_serverAction_removes_Select()
    self:UpdateRow("ring", function(shop)
        return { serverAction = shop.unset }
    end)
    ShopTest.Settle(self.mock)

    lu.assertNil(self.mock.player.prompt("select"))
end

os.exit(lu.LuaUnit.run())
