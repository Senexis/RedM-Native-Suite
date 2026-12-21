-- Integration tests for native-shop's "before" event handlers: canceling
-- opens, prompts and changes, handlers that wait, events without that phase,
-- and handlers that hear every resource's menus

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Calls body as the hooks consumer.
---@param Mock table The mock.
---@param body function
---@return any ... What body returns.
local function callHooks(Mock, body)
    return Mock.run("hooks", body)
end

-- ===================================================================
-- Canceling
-- ===================================================================

TestShopBeforeCancel = {}

function TestShopBeforeCancel:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "hooks")
    local log = { selects = 0, changes = 0, prompts = 0 }
    callHooks(Mock, function()
        local api = env.NativeShop
        env.offs = {
            api.AddEventHandler("prompt", function(event)
                if event.item and event.item.id == "blocked" then return false end
                if event.item and event.item.id == "door" then
                    event:Cancel()
                end
            end, { phase = "before" }),
            api.AddEventHandler("change", function(event)
                log.beforeChange = event.previous
                if event.value == 3 then return false end
            end, { phase = "before" }),
            api.AddEventHandler("open", function(event)
                if event.menu.id == "locked" then return false end
            end, { phase = "before" }),
            api.AddEventHandler("prompt", function()
                log.prompts = log.prompts + 1
            end),
        }
        env.guarded = api.CreateMenu({
            id = "guarded",
            title = "Guarded",
            items = {
                {
                    id = "blocked",
                    label = "Blocked",
                    onSelect = function()
                        log.selects = log.selects + 1
                    end,
                },
                { id = "door", label = "Door", opens = "guarded_next" },
                {
                    id = "size",
                    label = "Size",
                    options = { "Small", "Medium", "Large" },
                    value = 1,
                    onChange = function(event)
                        log.changes = log.changes + 1
                        log.changed = event.value
                    end,
                },
                {
                    id = "free",
                    label = "Free",
                    onSelect = function()
                        log.selects = log.selects + 1
                    end,
                },
            },
        })
        api.CreateMenu({ id = "guarded_next", title = "Next", items = { { label = "Row" } } })
        api.CreateMenu({ id = "locked", title = "Locked", items = { { label = "Row" } } })
    end)
    self.mock = Mock
    self.env = env
    self.log = log
end

function TestShopBeforeCancel:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the guarded menu and runs frames until it shows.
---@param test table The test, with mock and env.
local function openGuarded(test)
    callHooks(test.mock, function()
        test.env.guarded:Open()
    end)
    test.mock.ticks(6)
end

--- Moves focus down a number of rows.
---@param Mock table The mock.
---@param count integer
local function moveDown(Mock, count)
    for _ = 1, count do
        Mock.player.down()
        Mock.ticks(6)
    end
end

function TestShopBeforeCancel:test_Open_canceled_fails_with_canceled()
    local ok, failure = callHooks(self.mock, function()
        return self.env.NativeShop.Open("locked")
    end)
    self.mock.ticks(6)

    lu.assertFalse(ok)
    lu.assertEquals(failure, "canceled")
    lu.assertFalse(callHooks(self.mock, self.env.NativeShop.IsOpen))
end

function TestShopBeforeCancel:test_Canceled_select_runs_no_handler_or_after_event()
    openGuarded(self)

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.log.selects, 0)
    lu.assertEquals(self.log.prompts, 0)
end

function TestShopBeforeCancel:test_Cancel_keeps_row_from_opening_its_menu()
    openGuarded(self)
    moveDown(self.mock, 1)

    self.mock.player.press("select")
    self.mock.ticks(8)

    lu.assertEquals(self.mock.player.title(), "Guarded")
end

function TestShopBeforeCancel:test_Allowed_change_runs_with_previous_value()
    openGuarded(self)
    moveDown(self.mock, 2)

    self.mock.player.adjust(1)
    self.mock.ticks(6)

    lu.assertEquals(self.log.changed, 2)
    lu.assertEquals(self.log.beforeChange, 1)
end

function TestShopBeforeCancel:test_Canceled_change_keeps_value_and_runs_no_onChange()
    openGuarded(self)
    moveDown(self.mock, 2)
    self.mock.player.adjust(1)
    self.mock.ticks(6)

    self.mock.player.adjust(1)
    self.mock.ticks(6)

    lu.assertEquals(self.log.changes, 1)
    lu.assertEquals(
        callHooks(self.mock, function()
            return self.env.guarded:GetItem("size"):Get("value")
        end),
        2
    )
end

function TestShopBeforeCancel:test_Allowed_select_runs_handler_and_prompt_event()
    openGuarded(self)
    moveDown(self.mock, 3)

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.log.selects, 1)
    lu.assertTrue(self.log.prompts >= 1)
end

function TestShopBeforeCancel:test_Removed_handlers_no_longer_cancel()
    openGuarded(self)

    callHooks(self.mock, function()
        for _, off in ipairs(self.env.offs) do
            off()
        end
    end)
    self.mock.player.focus(0)
    self.mock.ticks(6)
    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.log.selects, 1)
end

-- ===================================================================
-- Waiting handlers and phases
-- ===================================================================

TestShopBeforeWait = {}

function TestShopBeforeWait:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "hooks")
    local wait = Mock.globals.Wait
    env.selects = 0
    callHooks(Mock, function()
        local api = env.NativeShop
        env.waitOff = api.AddEventHandler("prompt", function()
            wait(0)
            return false
        end, { phase = "before" })
        env.badOff = api.AddEventHandler("close", function() end, { phase = "before" })
        api.CreateMenu({
            id = "waiting",
            items = {
                {
                    label = "Row",
                    onSelect = function()
                        env.selects = env.selects + 1
                    end,
                },
            },
        }):Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
end

function TestShopBeforeWait:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopBeforeWait:test_Handler_that_waits_cannot_cancel_and_warns()
    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.env.selects, 1)
    lu.assertTrue(Shop.HasLog(self.mock, 'A "before" handler must not Wait'))
end

function TestShopBeforeWait:test_Close_before_handler_warns_no_such_phase()
    lu.assertTrue(Shop.HasLog(self.mock, 'Only "open", "prompt" and "change" have a "before" phase'))
end

function TestShopBeforeWait:test_Removed_waiting_handler_stops_warning()
    callHooks(self.mock, function()
        self.env.waitOff()
        self.env.badOff()
    end)
    local from = #self.mock.log

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.env.selects, 1)
    lu.assertNotStrContains(Fixture.GetLogSince(self.mock, from), "must not Wait")
end

-- ===================================================================
-- Handlers for every resource's menus
-- ===================================================================

TestShopAllResourcesHandlers = {}

function TestShopAllResourcesHandlers:setUp()
    local Mock = Shop.Start()
    local watcher = Shop.StartConsumer(Mock, "watcher")
    local env = Shop.StartConsumer(Mock, "hooks")
    watcher.heard = {}
    Mock.run("watcher", function()
        local api = watcher.NativeShop
        api.AddEventHandler("open", function(event)
            watcher.heard.allOpen = event.menu.key
        end, { allResources = true })
        api.AddEventHandler("open", function(event)
            watcher.heard.ownOpen = event.menu.key
        end)
        api.AddEventHandler("prompt", function(event)
            watcher.heard.before = event.item and event.item.id
            if event.item and event.item.id == "watched" then return false end
        end, { phase = "before", allResources = true })
    end)
    env.selects = 0
    callHooks(Mock, function()
        env.NativeShop
            .CreateMenu({
                id = "watched",
                items = {
                    {
                        id = "watched",
                        label = "Watched",
                        onSelect = function()
                            env.selects = env.selects + 1
                        end,
                    },
                },
            })
            :Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
    self.watcher = watcher
end

function TestShopAllResourcesHandlers:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestShopAllResourcesHandlers:test_Another_resource_hears_open()
    lu.assertEquals(self.watcher.heard.allOpen, "hooks:watched")
end

function TestShopAllResourcesHandlers:test_Own_menu_handler_does_not_hear_other_resource()
    lu.assertNil(self.watcher.heard.ownOpen)
end

function TestShopAllResourcesHandlers:test_Another_resource_before_handler_cancels()
    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.watcher.heard.before, "watched")
    lu.assertEquals(self.env.selects, 0)
end

function TestShopAllResourcesHandlers:test_Stopped_resource_cancels_nothing()
    self.mock.stop("watcher")

    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.env.selects, 1)
end

os.exit(lu.LuaUnit.run())
