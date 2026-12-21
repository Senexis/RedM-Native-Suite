-- Integration tests for native-shop's server menus, run against the mock with
-- a consumer's server side: OpenFor, PickFor and CloseFor, handlers and
-- builders that run on the server, and how they end

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The server resource that sends the menus
local SERVER <const> = "srv"

-- The frames an OpenFor takes to open
local OPEN_FRAMES <const> = 12

-- The frames an OpenFor waits before it gives up, about 10 s, with some short
-- of and past it
local BEFORE_TIMEOUT_FRAMES <const> = 300
local PAST_TIMEOUT_FRAMES <const> = 400

-- The rows of the main menu, by their 0-based index
local RING_ROW <const> = 0
local REFUSE_ROW <const> = 1
local LIST_ROW <const> = 2
local INLINE_ROW <const> = 3
local REWARD_ROW <const> = 5
local PING_ROW <const> = 6

--- Starts the shop and a server side that sends the menus "main" and "list".
---@return table Mock
---@return table server What the server keeps: calls, opened, picked, closed,
--- and Open and Pick, which call OpenFor and PickFor.
local function startServerMenus()
    local Mock = ShopTest.Start()
    local env = ShopTest.StartServerSide(Mock, SERVER)
    local shop = env.NativeShop
    local server = { calls = {}, env = env }
    local main = {
        id = "main",
        title = "Server Menu",
        subtitle = "From the server",
        scene = "description",
        items = {
            {
                id = "ring",
                label = "Ring",
                tooltip = "Ring tip",
                data = { secret = 7 },
                onSelect = function(player, event)
                    server.calls.ring = {
                        player = player,
                        menu = event.menu,
                        item = event.item,
                        secret = event.data and event.data.secret,
                    }
                    return true, "Rang"
                end,
            },
            {
                id = "refuse",
                label = "Refuse",
                tooltip = "Refuse tip",
                onSelect = function()
                    return false, "No way"
                end,
            },
            { id = "list", label = "List", tooltip = "List tip", opens = "list" },
            {
                id = "inline",
                label = "Inline",
                tooltip = "Inline tip",
                menu = { title = "Inline", items = { { label = "Inner", tooltip = "Inner tip" } } },
            },
            { id = "focus", label = "Focus", tooltip = "Focus tip", onFocus = function() end },
            {
                id = "reward",
                label = "Reward",
                tooltip = "Reward tip",
                onSelect = function(player)
                    local id = shop.PickFor(player, {
                        id = "rewards",
                        title = "Rewards",
                        items = { { id = "hat", label = "Hat", tooltip = "Hat tip" } },
                    })
                    if not id then return false, "None" end
                    return true, "Took " .. id
                end,
            },
            { id = "ping", label = "Ping", tooltip = "Ping tip", serverAction = "ping" },
        },
    }
    local list = {
        id = "list",
        title = "List",
        scene = "description",
        items = function(player)
            return {
                {
                    id = "a",
                    label = "Built A",
                    tooltip = "A tip",
                    data = player * 10,
                    onSelect = function(_, event)
                        server.calls.took = event.data
                        return true, "Took A"
                    end,
                },
            }
        end,
    }
    Mock.run("server:" .. SERVER, function()
        shop.RegisterCallback("ping", function()
            return true, "Pong"
        end)
    end)

    --- Opens the menus for a player from a server thread, keeping what
    --- OpenFor answers in server.opened.
    ---@param options table? OpenFor's options.
    ---@param player integer? The player's server id; 1 when nil.
    function server.Open(options, player)
        Mock.spawn("server:" .. SERVER, function()
            server.opened = table.pack(shop.OpenFor(player or 1, { main, list }, options))
        end)
    end

    --- Shows a picker to player 1 from a server thread, keeping what PickFor
    --- answers in server.picked.
    function server.Pick()
        Mock.spawn("server:" .. SERVER, function()
            server.picked = table.pack(shop.PickFor(1, {
                id = "pick",
                title = "Pick",
                items = { { id = "x", label = "X", tooltip = "X tip", data = "dx" } },
            }))
        end)
    end

    return Mock, server
end

--- Calls the server resource's menus callback from the consumer, as a
--- modified client could, to run a handler.
---@param Mock table The mock.
---@param handler string The handler, as "menu|row|onSelect".
---@return boolean? ok What the call answered first.
local function runHandler(Mock, handler)
    local results
    Mock.spawn(ShopTest.CONSUMER, function()
        local shop = Mock.resources[ShopTest.CONSUMER].env.NativeShop
        results = table.pack(shop.Request(SERVER .. ":_menus", "run", handler, {}))
    end)
    ShopTest.Settle(Mock, 2)
    return results and results[1]
end

--- Checks whether the shop is open.
---@param Mock table The mock.
---@return boolean
local function isOpen(Mock)
    return ShopTest.Call(Mock, function(shop)
        return shop.IsOpen()
    end)
end

--- Opens a menu of the consumer's own, "Blocker".
---@param Mock table The mock.
local function openBlocker(Mock)
    ShopTest.Call(Mock, function(shop)
        local blocker = shop.CreateMenu({
            id = "blocker",
            title = "Blocker",
            items = { { label = "Row" } },
        })
        blocker:Open()
    end)
    ShopTest.Settle(Mock)
end

--- Closes the shop from the consumer.
---@param Mock table The mock.
---@param frames integer? 6 when nil.
local function closeShop(Mock, frames)
    ShopTest.Call(Mock, function(shop)
        shop.Close()
    end)
    ShopTest.Settle(Mock, frames)
end

TestShopOpenFor = {}

function TestShopOpenFor:setUp()
    self.mock, self.server = startServerMenus()
    local server = self.server
    server.Open({
        allowWalking = true,
        onClose = function(player, reason)
            server.closed = { player = player, reason = reason }
        end,
    })
    ShopTest.Settle(self.mock, OPEN_FRAMES)
end

function TestShopOpenFor:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Presses Select on a row of the open menu, then runs frames.
---@param index integer
---@param frames integer? 6 when nil.
function TestShopOpenFor:SelectRow(index, frames)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
    self.mock.player.press("select")
    ShopTest.Settle(self.mock, frames)
end

function TestShopOpenFor:test_answers_true_once_menu_opens()
    lu.assertTrue(self.server.opened[1])
end

function TestShopOpenFor:test_shows_server_menu_with_its_rows()
    lu.assertEquals(self.mock.player.title(), "Server Menu")
    lu.assertEquals(self.mock.player.rowLabel(RING_ROW), "Ring")
end

function TestShopOpenFor:test_warns_about_key_server_cannot_answer()
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "can't have onFocus"), 1)
end

function TestShopOpenFor:test_server_handler_text_shows_on_row()
    self:SelectRow(RING_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Rang")
end

function TestShopOpenFor:test_server_handler_gets_player_menu_row_and_data()
    self:SelectRow(RING_ROW)

    local ring = self.server.calls.ring
    lu.assertEquals(ring, { player = self.mock.serverId, menu = "main", item = "ring", secret = 7 })
end

function TestShopOpenFor:test_server_handler_refusal_shows_in_red()
    self:SelectRow(REFUSE_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "~COLOR_RED~No way")
end

function TestShopOpenFor:test_row_opens_menu_sent_with_it_built_on_server()
    self:SelectRow(LIST_ROW)

    lu.assertEquals(self.mock.player.title(), "List")
    lu.assertEquals(self.mock.player.rowLabel(0), "Built A")
end

function TestShopOpenFor:test_built_row_runs_handler_on_server_with_its_data()
    self:SelectRow(LIST_ROW)

    self:SelectRow(0)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Took A")
    lu.assertEquals(self.server.calls.took, 10)
end

function TestShopOpenFor:test_row_opens_inline_menu()
    self:SelectRow(INLINE_ROW)

    lu.assertEquals(self.mock.player.title(), "Inline")
end

function TestShopOpenFor:test_PickFor_shows_picker_over_open_menu()
    self.server.Pick()
    ShopTest.Settle(self.mock)

    lu.assertEquals(self.mock.player.title(), "Pick")
end

function TestShopOpenFor:test_PickFor_answers_row_picked_with_data_and_menu()
    self.server.Pick()
    ShopTest.Settle(self.mock)

    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    local picked = self.server.picked
    lu.assertEquals({ picked[1], picked[2], picked[3] }, { "x", "dx", "pick" })
end

function TestShopOpenFor:test_menu_is_back_and_works_after_PickFor()
    self.server.Pick()
    ShopTest.Settle(self.mock)
    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    self:SelectRow(RING_ROW)

    lu.assertEquals(self.mock.player.title(), "Server Menu")
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Rang")
end

function TestShopOpenFor:test_handler_PickFor_shows_picker_however_long()
    self:SelectRow(REWARD_ROW, 700)

    lu.assertEquals(self.mock.player.title(), "Rewards")
end

function TestShopOpenFor:test_handler_answers_with_pick_past_ten_seconds()
    self:SelectRow(REWARD_ROW, 700)

    self.mock.player.press("select")
    ShopTest.Settle(self.mock, 8)

    lu.assertEquals(self.mock.player.title(), "Server Menu")
    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Took hat")
end

function TestShopOpenFor:test_serverAction_calls_resource_own_callback()
    self:SelectRow(PING_ROW)

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "Pong")
end

function TestShopOpenFor:test_refuses_handler_player_was_not_sent()
    lu.assertFalse(runHandler(self.mock, "other|row|onSelect"))
end

function TestShopOpenFor:test_closing_shop_runs_onClose_with_reason()
    closeShop(self.mock)

    lu.assertEquals(self.server.closed.reason, "script")
end

function TestShopOpenFor:test_handlers_stop_once_shop_closes()
    closeShop(self.mock)

    lu.assertFalse(runHandler(self.mock, "main|ring|onSelect"))
end

TestShopPickFor = {}

function TestShopPickFor:setUp()
    self.mock, self.server = startServerMenus()
    self.server.Pick()
    ShopTest.Settle(self.mock)
end

function TestShopPickFor:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopPickFor:test_opens_shop_on_its_picker()
    lu.assertEquals(self.mock.player.title(), "Pick")
end

function TestShopPickFor:test_going_back_picks_nothing_and_closes_shop()
    self.mock.player.back()
    ShopTest.Settle(self.mock)

    lu.assertNil(self.server.picked[1])
    lu.assertFalse(isOpen(self.mock))
end

TestShopCloseFor = {}

function TestShopCloseFor:setUp()
    self.mock, self.server = startServerMenus()
    local server = self.server
    server.Open({
        onClose = function(_, reason)
            server.closed = reason
        end,
    })
    ShopTest.Settle(self.mock)
end

function TestShopCloseFor:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopCloseFor:test_closes_menu_server_opened_with_onClose()
    local server = self.server
    lu.assertTrue(isOpen(self.mock))

    self.mock.run("server:" .. SERVER, function()
        server.env.NativeShop.CloseFor(1)
    end)
    ShopTest.Settle(self.mock)

    lu.assertFalse(isOpen(self.mock))
    lu.assertEquals(server.closed, "script")
end

function TestShopCloseFor:test_menus_sent_again_replace_ones_sent_before()
    local server = self.server
    self.mock.run("server:" .. SERVER, function()
        server.env.NativeShop.CloseFor(1)
    end)
    ShopTest.Settle(self.mock)

    server.Open()
    ShopTest.Settle(self.mock, OPEN_FRAMES)

    lu.assertEquals(self.mock.player.title(), "Server Menu")
    lu.assertTrue(runHandler(self.mock, "main|ring|onSelect"))
end

TestShopOpenForInOpenShop = {}

function TestShopOpenForInOpenShop:setUp()
    self.mock, self.server = startServerMenus()
    openBlocker(self.mock)
end

function TestShopOpenForInOpenShop:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the server's menus in the open shop, keeping the onClose reason in
--- server.closed.
---@param options table? More OpenFor options.
function TestShopOpenForInOpenShop:OpenServerMenus(options)
    local server = self.server
    options = options or {}
    options.onClose = function(_, reason)
        server.closed = reason
    end
    server.Open(options)
    ShopTest.Settle(self.mock, OPEN_FRAMES)
end

function TestShopOpenForInOpenShop:test_opens_server_menu_in_open_shop()
    self:OpenServerMenus()

    lu.assertTrue(self.server.opened[1])
    lu.assertEquals(self.mock.player.title(), "Server Menu")
end

function TestShopOpenForInOpenShop:test_runs_handlers_in_open_shop()
    self:OpenServerMenus()

    lu.assertTrue(runHandler(self.mock, "main|ring|onSelect"))
end

function TestShopOpenForInOpenShop:test_Back_comes_back_to_shop_menu_without_ending_server_menus()
    self:OpenServerMenus()

    self.mock.player.back()
    ShopTest.Settle(self.mock, 8)

    lu.assertEquals(self.mock.player.title(), "Blocker")
    lu.assertNil(self.server.closed)
end

function TestShopOpenForInOpenShop:test_row_opens_built_menu_in_open_shop()
    self:OpenServerMenus()
    self.mock.player.focus(LIST_ROW)
    ShopTest.Settle(self.mock, 30)

    self.mock.player.press("select")
    ShopTest.Settle(self.mock)

    lu.assertEquals(self.mock.player.title(), "List")
    lu.assertEquals(self.mock.player.rowLabel(0), "Built A")
end

function TestShopOpenForInOpenShop:test_menus_sent_again_over_shown_ones_replace_them()
    self:OpenServerMenus()

    self:OpenServerMenus()

    lu.assertEquals(self.mock.player.title(), "Server Menu")
    lu.assertTrue(runHandler(self.mock, "main|ring|onSelect"))
end

function TestShopOpenForInOpenShop:test_closing_shop_ends_server_menus_with_onClose()
    self:OpenServerMenus()
    self.mock.player.back()
    ShopTest.Settle(self.mock, 8)

    closeShop(self.mock, 4)

    lu.assertEquals(self.server.closed, "script")
    lu.assertFalse(runHandler(self.mock, "main|ring|onSelect"))
end

function TestShopOpenForInOpenShop:test_replace_opens_in_place_of_open_shop()
    self:OpenServerMenus({ replace = true })

    lu.assertTrue(self.server.opened[1])
    lu.assertEquals(self.mock.player.title(), "Server Menu")
end

function TestShopOpenForInOpenShop:test_Back_closes_replacing_menu_with_nothing_behind_it()
    self:OpenServerMenus({ replace = true })

    self.mock.player.back()
    ShopTest.Settle(self.mock, 8)

    lu.assertFalse(isOpen(self.mock))
end

TestShopOpenForNoAnswer = {}

function TestShopOpenForNoAnswer:setUp()
    self.mock, self.server = startServerMenus()
    -- A player the mock has no client for, who never answers
    self.server.Open(nil, 2)
end

function TestShopOpenForNoAnswer:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopOpenForNoAnswer:test_waits_for_client_answer()
    ShopTest.Settle(self.mock, BEFORE_TIMEOUT_FRAMES)

    lu.assertNil(self.server.opened)
end

function TestShopOpenForNoAnswer:test_gives_up_after_ten_seconds()
    ShopTest.Settle(self.mock, BEFORE_TIMEOUT_FRAMES + PAST_TIMEOUT_FRAMES)

    lu.assertEquals(self.server.opened[2], "no answer")
end

os.exit(lu.LuaUnit.run())
