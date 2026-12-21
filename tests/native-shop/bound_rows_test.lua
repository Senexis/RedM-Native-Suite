-- Integration tests for native-shop's bound rows, run against the mock: stores,
-- keys bound to functions, bind, polls, builders that read a store, refreshOn
-- and refreshEvery

local lu = require("luaunit")
local Fixture = require("support.fixture")
local ShopTest = require("support.native_shop")

-- The rows of the bound menu, by their 0-based index
local GOLD_ROW <const> = 0
local GOD_ROW <const> = 1
local VOLUME_ROW <const> = 2
local PLAYERS_ROW <const> = 4
local EVENTS_ROW <const> = 5
local HIDDEN_ROW <const> = 6

-- The frames builders take to show their rows
local BUILD_FRAMES <const> = 10

-- About a second of frames
local SECOND_FRAMES <const> = 60

TestShopBoundRows = {}

function TestShopBoundRows:setUp()
    self.mock = ShopTest.Start()
    local counts = { polled = 0, builds = 0, eventBuilds = 0, timedBuilds = 0 }
    self.counts = counts
    self.store, self.menu, self.timedMenu, self.stopPoll = ShopTest.Call(self.mock, function(shop)
        local store = shop.CreateStore({
            gold = 5,
            god = false,
            settings = { volume = 3 },
            players = { "Arthur", "John" },
            distance = 0,
        })
        local stopPoll = store:Poll("distance", function()
            counts.polled = counts.polled + 1
            return counts.polled * 10
        end, 100)

        local menu = shop.CreateMenu({
            id = "bound",
            title = function()
                return ("GOLD %d"):format(store.gold)
            end,
            store = store,
            scene = "description",
            items = {
                {
                    id = "gold",
                    label = function()
                        return ("Gold: %d"):format(store.gold)
                    end,
                    tooltip = function(event)
                        return ("%s, %d"):format(event.item.id, event.data.rank)
                    end,
                    data = { rank = 2 },
                },
                { id = "god", label = "God Mode", toggle = true, bind = "god" },
                {
                    id = "volume",
                    label = "Volume",
                    range = { min = 0, max = 10 },
                    bind = "settings.volume",
                },
                {
                    id = "distance",
                    label = "Distance",
                    rightText = function()
                        return ("%d m"):format(store.distance)
                    end,
                },
                { id = "players", label = "Players", opens = "bound_players" },
                { id = "events", label = "Events", opens = "bound_events" },
                {
                    id = "hidden",
                    label = "Hidden",
                    visible = function()
                        return store.gold > 10
                    end,
                },
            },
        })
        shop.CreateMenu({
            id = "bound_players",
            title = "Players",
            parent = "bound",
            items = function()
                counts.builds = counts.builds + 1
                local rows = {}
                for index, name in ipairs(store.players) do
                    rows[index] = { id = name, label = name }
                end

                return rows
            end,
        })
        shop.CreateMenu({
            id = "bound_events",
            title = "Events",
            parent = "bound",
            refreshOn = { "bound:changed" },
            refreshEvery = 500,
            items = function()
                counts.eventBuilds = counts.eventBuilds + 1
                return { { id = "count", label = ("Built %d"):format(counts.eventBuilds) } }
            end,
        })
        local timedMenu = shop.CreateMenu({
            id = "bound_timed",
            title = "Timed",
            refreshEvery = 200,
            items = function()
                counts.timedBuilds = counts.timedBuilds + 1
                return { { id = "count", label = ("Built %d"):format(counts.timedBuilds) } }
            end,
        })
        return store, menu, timedMenu, stopPoll
    end)
end

function TestShopBoundRows:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the bound menu.
function TestShopBoundRows:Open()
    local menu = self.menu
    ShopTest.Call(self.mock, function()
        menu:Open()
    end)
    ShopTest.Settle(self.mock)
end

--- Writes the store as the consumer, then runs frames.
---@param write function Gets the store.
---@param frames integer? 6 when nil.
function TestShopBoundRows:Write(write, frames)
    local store = self.store
    ShopTest.Call(self.mock, function()
        write(store)
    end)
    ShopTest.Settle(self.mock, frames)
end

--- Reads the store as the consumer.
---@param read function Gets the store; what it returns is returned.
---@return any
function TestShopBoundRows:Read(read)
    local store = self.store
    return ShopTest.Call(self.mock, function()
        return read(store)
    end)
end

--- Gets a key of a row of the bound menu.
---@param id string The row.
---@param key string
---@return any
function TestShopBoundRows:GetKey(id, key)
    local menu = self.menu
    return ShopTest.Call(self.mock, function()
        return menu:GetItem(id):Get(key)
    end)
end

--- Presses Select on a row of the bound menu, then runs frames.
---@param index integer
---@param frames integer? 6 when nil.
function TestShopBoundRows:SelectRow(index, frames)
    self.mock.player.focus(index)
    ShopTest.Settle(self.mock)
    self.mock.player.press("select")
    ShopTest.Settle(self.mock, frames)
end

--- Fires the event the events menu refreshes on, as the consumer.
---@param count integer The times to fire it in one frame.
function TestShopBoundRows:FireChanged(count)
    ShopTest.Call(self.mock, function()
        for _ = 1, count do
            self.mock.globals.TriggerEvent("bound:changed")
        end
    end)
    ShopTest.Settle(self.mock, 4)
end

function TestShopBoundRows:test_poll_does_not_run_while_no_menu_reads_its_key()
    self.mock.ticks(30)

    lu.assertEquals(self.counts.polled, 0)
end

function TestShopBoundRows:test_bound_label_has_value_before_menu_opens()
    lu.assertEquals(self:GetKey("gold", "label"), "Gold: 5")
end

function TestShopBoundRows:test_bind_gives_row_store_value()
    lu.assertFalse(self:GetKey("god", "value"))
end

function TestShopBoundRows:test_bound_title_and_label_show()
    self:Open()

    lu.assertEquals(self.mock.player.title(), "GOLD 5")
    lu.assertEquals(self.mock.player.rowLabel(GOLD_ROW), "Gold: 5")
end

function TestShopBoundRows:test_bound_functions_get_item_and_its_data()
    self:Open()

    lu.assertEquals(ShopTest.ReadTooltip(self.mock), "gold, 2")
end

function TestShopBoundRows:test_bound_visible_hides_row()
    self:Open()

    lu.assertNil(self.mock.player.rowLabel(HIDDEN_ROW))
end

function TestShopBoundRows:test_poll_runs_once_menu_reading_its_key_shows()
    self:Open()

    lu.assertTrue(self.counts.polled >= 1)
end

function TestShopBoundRows:test_writing_store_updates_label_title_and_visible()
    self:Open()

    self:Write(function(store)
        store.gold = 20
        store.gold = 25
    end)

    lu.assertEquals(self.mock.player.rowLabel(GOLD_ROW), "Gold: 25")
    lu.assertEquals(self.mock.player.title(), "GOLD 25")
    lu.assertEquals(self.mock.player.rowLabel(HIDDEN_ROW), "Hidden")
end

function TestShopBoundRows:test_poll_keeps_running_while_menu_shows()
    self:Open()
    local before = self.counts.polled

    self.mock.ticks(40)

    lu.assertTrue(self.counts.polled > before)
end

function TestShopBoundRows:test_poll_write_reaches_readers_next_frame()
    self:Open()
    local polledAt = self.counts.polled
    for _ = 1, 10 do
        if self.counts.polled ~= polledAt then
            break
        end
        self.mock.ticks(1)
    end

    self.mock.ticks(1)

    lu.assertEquals(self:GetKey("distance", "rightText"), ("%d m"):format(self.counts.polled * 10))
end

function TestShopBoundRows:test_bound_toggle_writes_store()
    self:Open()

    self:SelectRow(GOD_ROW)

    lu.assertTrue(self:Read(function(store)
        return store.god
    end))
end

function TestShopBoundRows:test_store_writes_bound_toggle()
    self:Open()
    self:SelectRow(GOD_ROW)

    self:Write(function(store)
        store.god = false
    end)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, GOD_ROW), "Off")
end

function TestShopBoundRows:test_bind_follows_path_into_store_tables()
    self:Open()
    self.mock.player.focus(VOLUME_ROW)
    ShopTest.Settle(self.mock)

    self.mock.player.adjust(1)
    ShopTest.Settle(self.mock)

    lu.assertEquals(
        self:Read(function(store)
            return store.settings.volume
        end),
        4
    )
end

function TestShopBoundRows:test_new_table_on_bound_path_updates_row()
    self:Open()

    self:Write(function(store)
        store.settings = { volume = 8 }
    end)

    lu.assertEquals(ShopTest.GetStepperText(self.mock, VOLUME_ROW), "8")
end

function TestShopBoundRows:test_builder_reads_store()
    self:Open()

    self:SelectRow(PLAYERS_ROW, BUILD_FRAMES)

    lu.assertEquals(self.mock.player.rowLabel(1), "John")
end

function TestShopBoundRows:test_adding_to_list_builder_went_through_runs_it_again_once()
    self:Open()
    self:SelectRow(PLAYERS_ROW, BUILD_FRAMES)
    local before = self.counts.builds

    self:Write(function(store)
        table.insert(store.players, "Sadie")
    end, BUILD_FRAMES)

    lu.assertEquals(self.counts.builds, before + 1)
    lu.assertEquals(self.mock.player.rowLabel(2), "Sadie")
end

function TestShopBoundRows:test_changing_row_builder_read_runs_it_again()
    self:Open()
    self:SelectRow(PLAYERS_ROW, BUILD_FRAMES)

    self:Write(function(store)
        store.players[1] = "Dutch"
    end, BUILD_FRAMES)

    lu.assertEquals(self.mock.player.rowLabel(0), "Dutch")
end

function TestShopBoundRows:test_builder_whose_menu_is_not_on_screen_waits()
    self:Open()
    self:SelectRow(PLAYERS_ROW, BUILD_FRAMES)
    self.mock.player.back()
    ShopTest.Settle(self.mock, BUILD_FRAMES)
    local before = self.counts.builds

    self:Write(function(store)
        store.players[2] = "Hosea"
    end, BUILD_FRAMES)

    lu.assertEquals(self.counts.builds, before)
end

function TestShopBoundRows:test_refreshOn_runs_builder_again_once_a_frame()
    self:Open()
    self:SelectRow(EVENTS_ROW, BUILD_FRAMES)
    local before = self.counts.eventBuilds

    self:FireChanged(2)

    lu.assertEquals(self.counts.eventBuilds, before + 1)
end

function TestShopBoundRows:test_refreshOn_does_nothing_while_menu_is_not_on_screen()
    self:Open()
    self:SelectRow(EVENTS_ROW, BUILD_FRAMES)
    self.mock.player.back()
    ShopTest.Settle(self.mock, BUILD_FRAMES)
    local before = self.counts.eventBuilds

    self:FireChanged(1)

    lu.assertEquals(self.counts.eventBuilds, before)
end

function TestShopBoundRows:test_refreshEvery_runs_builder_on_timer_and_rows_show()
    local timedMenu = self.timedMenu
    ShopTest.Call(self.mock, function()
        timedMenu:Open({ replace = true })
    end)
    ShopTest.Settle(self.mock, BUILD_FRAMES)
    local before = self.counts.timedBuilds

    self.mock.ticks(SECOND_FRAMES)

    local runs = self.counts.timedBuilds - before
    lu.assertTrue(runs >= 3 and runs <= 6, ("%d runs"):format(runs))
    lu.assertEquals(self.mock.player.rowLabel(0), ("Built %d"):format(self.counts.timedBuilds))
end

function TestShopBoundRows:test_refreshEvery_and_polls_stop_once_shop_closes()
    self:Open()
    local timedMenu = self.timedMenu
    ShopTest.Call(self.mock, function()
        timedMenu:Open({ replace = true })
    end)
    ShopTest.Settle(self.mock, BUILD_FRAMES)
    ShopTest.Call(self.mock, function(shop)
        shop.Close()
    end)
    ShopTest.Settle(self.mock, BUILD_FRAMES)
    local timedBefore = self.counts.timedBuilds
    local polledBefore = self.counts.polled

    self.mock.ticks(SECOND_FRAMES)

    lu.assertEquals(self.counts.timedBuilds, timedBefore)
    lu.assertEquals(self.counts.polled, polledBefore)
end

function TestShopBoundRows:test_key_set_by_hand_ends_its_binding()
    local menu = self.menu

    self:Write(function(store)
        menu:GetItem("gold"):Set("label", "Fixed")
        store.gold = 30
    end)

    lu.assertEquals(self:GetKey("gold", "label"), "Fixed")
end

function TestShopBoundRows:test_key_bound_with_Update_follows_store()
    local menu = self.menu

    self:Write(function(store)
        menu:GetItem("gold"):Update({
            rightText = function()
                return ("$%d"):format(store.gold)
            end,
        })
        store.gold = 30
    end)

    lu.assertEquals(self:GetKey("gold", "rightText"), "$30")
end

function TestShopBoundRows:test_menu_Get_reads_store()
    local menu = self.menu

    local same = self:Read(function(store)
        return menu:Get("store") == store
    end)

    lu.assertTrue(same)
end

function TestShopBoundRows:test_ToPlain_gives_plain_table_behind_store()
    local plain = ShopTest.Call(self.mock, function(shop)
        local plain = shop.ToPlain(self.store)
        return { players = type(plain.players), metatable = getmetatable(plain) }
    end)

    lu.assertEquals(plain, { players = "table" })
end

function TestShopBoundRows:test_failing_bound_function_keeps_key_last_value_and_prints_error()
    local menu = self.menu

    self:Write(function(store)
        menu:GetItem("gold"):Update({
            tooltip = function()
                if store.gold > 40 then
                    error("too rich")
                end
                return "Fine"
            end,
        })
        store.gold = 50
    end)

    lu.assertTrue(Fixture.TakeLogLines(self.mock, "too rich") >= 1)
    lu.assertEquals(self:GetKey("gold", "tooltip"), "Fine")
end

function TestShopBoundRows:test_removed_menu_bound_keys_stop()
    self:Open()
    ShopTest.Call(self.mock, function(shop)
        shop.Close()
    end)
    ShopTest.Settle(self.mock)
    local from = #self.mock.log
    local menu = self.menu
    local stopPoll = self.stopPoll

    self:Write(function(store)
        stopPoll()
        menu:Remove()
        store.gold = 60
    end)

    Fixture.AssertNoWarnings(self.mock, from)
end

os.exit(lu.LuaUnit.run())
