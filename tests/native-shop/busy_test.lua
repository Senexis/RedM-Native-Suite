-- Integration tests for native-shop's busy menus and rows: the spinner and its
-- delay, prompts and rows hidden or grayed, cancel, timed busies and busies
-- the shop closing ends or leaves running

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local TOOLTIP <const> = "GenericShop.Scene.ItemTooltip"

--- Calls body as a consumer resource.
---@param Mock table The mock.
---@param resource string The consumer's name.
---@param body function
---@return any ... What body returns.
local function call(Mock, resource, body)
    return Mock.run(resource, body)
end

--- Gets the label of a prompt that shows, or nil.
---@param Mock table The mock.
---@param name string The prompt, such as "back".
---@return string?
local function getPromptLabel(Mock, name)
    local prompt = Mock.player.prompt(name)
    return prompt and prompt.label
end

--- Checks whether every control was turned off this frame or the one before.
---@param Mock table The mock.
---@return boolean
local function areControlsOff(Mock)
    return Mock.allControlsOffAt ~= nil and Mock.frame - Mock.allControlsOffAt <= 1
end

-- ===================================================================
-- Busy menus
-- ===================================================================

TestShopBusyMenu = {}

function TestShopBusyMenu:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "busy")
    local wait = Mock.globals.Wait
    env.count = 0
    call(Mock, "busy", function()
        env.menu = env.NativeShop.CreateMenu({
            id = "busy",
            title = "Busy",
            items = {
                {
                    id = "slow",
                    label = "Slow",
                    onSelect = function(event)
                        env.count = env.count + 1
                        env.during = env.NativeShop.IsBusy()
                        env.hasHandle = event.busy ~= nil
                        wait(1000)
                    end,
                },
                {
                    id = "fit",
                    label = "Fit",
                    busy = { scope = "menu", text = "Fitting", cancel = true },
                    onSelect = function(event)
                        for step = 1, 4 do
                            if event.busy:IsCanceled() then return false, "Stopped" end

                            event.busy:Set(step / 4)
                            wait(300)
                        end

                        env.fitted = true
                        return true, "Fitted"
                    end,
                },
                {
                    id = "free",
                    label = "Free",
                    busy = false,
                    onSelect = function()
                        env.free = (env.free or 0) + 1
                        wait(1000)
                    end,
                },
            },
            prompts = { gold = { label = "Use Gold", control = "INPUT_SHOP_CHANGE_CURRENCY" } },
        })
        env.menu:Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
end

function TestShopBusyMenu:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Presses select on the slow row, presses it again before the spinner's
--- delay, and runs frames until the menu shows as busy.
---@param Mock table The mock.
local function selectSlowRow(Mock)
    Mock.player.press("select")
    Mock.ticks(12)
    Mock.player.press("select")
    Mock.ticks(16)
end

--- Sets the core's spinner delay to 50 ms, so a spinner shows in a few frames.
---@param Mock table The mock.
local function shortenSpinnerDelay(Mock)
    Shop.GetCore(Mock).NativeShop.Config.busy.showDelayMs = 50
end

function TestShopBusyMenu:test_Open_shows_select_and_extra_prompt()
    lu.assertNotNil(self.mock.player.prompt("select"))
    lu.assertEquals(Shop.CountExtraPrompts(self.mock), 1)
end

function TestShopBusyMenu:test_Select_shows_no_spinner_before_delay()
    self.mock.player.press("select")
    self.mock.ticks(12)

    lu.assertNil(self.mock.spinner)
end

function TestShopBusyMenu:test_Select_keeps_rows_and_prompts_before_delay()
    self.mock.player.press("select")
    self.mock.ticks(12)

    lu.assertNotEquals(self.mock.player.row(1).itemEnabled, false)
    lu.assertNotNil(self.mock.player.prompt("select"))
end

function TestShopBusyMenu:test_Select_again_while_busy_does_nothing()
    selectSlowRow(self.mock)

    lu.assertEquals(self.env.count, 1)
end

function TestShopBusyMenu:test_Handler_sees_IsBusy_and_busy_handle()
    selectSlowRow(self.mock)

    lu.assertTrue(self.env.during)
    lu.assertTrue(self.env.hasHandle)
end

function TestShopBusyMenu:test_Busy_menu_hides_select_and_back()
    selectSlowRow(self.mock)

    lu.assertNil(self.mock.player.prompt("select"))
    lu.assertNil(self.mock.player.prompt("back"))
    lu.assertEquals(Shop.CountExtraPrompts(self.mock), 0)
end

function TestShopBusyMenu:test_Busy_menu_grays_every_row()
    selectSlowRow(self.mock)

    lu.assertFalse(self.mock.player.row(0).itemEnabled)
    lu.assertFalse(self.mock.player.row(1).itemEnabled)
end

function TestShopBusyMenu:test_Busy_menu_shows_Processing_and_turns_controls_off()
    selectSlowRow(self.mock)

    lu.assertEquals(self.mock.spinner, "Processing")
    lu.assertTrue(areControlsOff(self.mock))
end

function TestShopBusyMenu:test_Back_does_nothing_while_busy()
    selectSlowRow(self.mock)

    self.mock.player.back()
    self.mock.ticks(6)

    lu.assertTrue(self.mock.shopApp.running)
end

function TestShopBusyMenu:test_Busy_ends_when_handler_returns()
    selectSlowRow(self.mock)

    self.mock.ticks(70)

    lu.assertNil(self.mock.spinner)
    lu.assertNotNil(self.mock.player.prompt("select"))
    lu.assertTrue(self.mock.player.row(1).itemEnabled)
    lu.assertFalse(call(self.mock, "busy", function()
        return self.env.NativeShop.IsBusy()
    end))
end

--- Focuses the cancelable row and selects it.
---@param Mock table The mock.
local function selectFitRow(Mock)
    shortenSpinnerDelay(Mock)
    Mock.player.down()
    Mock.ticks(6)
    Mock.player.press("select")
    Mock.ticks(5)
end

function TestShopBusyMenu:test_Cancelable_busy_shows_its_text_and_progress()
    selectFitRow(self.mock)

    lu.assertEquals(self.mock.spinner, "Fitting 25%")
end

function TestShopBusyMenu:test_Cancelable_busy_shows_only_Back_as_Cancel()
    selectFitRow(self.mock)

    lu.assertNil(self.mock.player.prompt("select"))
    lu.assertEquals(getPromptLabel(self.mock, "back"), "Cancel")
end

function TestShopBusyMenu:test_Cancelable_busy_keeps_rows_and_controls()
    selectFitRow(self.mock)

    lu.assertNotEquals(self.mock.player.row(1).itemEnabled, false)
    lu.assertFalse(areControlsOff(self.mock))
end

function TestShopBusyMenu:test_Cancelable_busy_keeps_focus_on_its_row()
    selectFitRow(self.mock)

    self.mock.player.down()
    self.mock.ticks(2)

    lu.assertEquals(self.mock.shopApp.focus, 1)
    lu.assertTrue(call(self.mock, "busy", function()
        return self.env.menu:GetItem("fit"):IsFocused()
    end))
end

function TestShopBusyMenu:test_Back_cancels_busy_and_keeps_shop_open()
    selectFitRow(self.mock)

    self.mock.player.back()
    self.mock.ticks(30)

    lu.assertNil(self.mock.spinner)
    lu.assertTrue(self.mock.shopApp.running)
    lu.assertStrContains(tostring(self.mock.get(TOOLTIP)), "Stopped")
    lu.assertNil(self.env.fitted)
end

function TestShopBusyMenu:test_Busy_false_runs_every_press_without_spinner()
    shortenSpinnerDelay(self.mock)
    self.mock.player.down()
    self.mock.ticks(6)
    self.mock.player.down()
    self.mock.ticks(6)

    self.mock.player.press("select")
    self.mock.ticks(6)
    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertEquals(self.env.free, 2)
    lu.assertNil(self.mock.spinner)
end

function TestShopBusyMenu:test_StartBusy_shows_its_text_and_IsBusy()
    shortenSpinnerDelay(self.mock)

    call(self.mock, "busy", function()
        self.env.menu:StartBusy({ text = "Counting", durationMs = 480 })
    end)
    self.mock.ticks(4)

    lu.assertStrMatches(self.mock.spinner, "Counting.*")
    lu.assertTrue(call(self.mock, "busy", function()
        return self.env.menu:IsBusy()
    end))
end

function TestShopBusyMenu:test_StartBusy_with_duration_ends_by_itself()
    shortenSpinnerDelay(self.mock)
    call(self.mock, "busy", function()
        self.env.menu:StartBusy({
            text = "Counting",
            durationMs = 480,
            onDone = function()
                self.env.timedDone = true
            end,
        })
    end)
    self.mock.ticks(4)

    self.mock.ticks(40)

    lu.assertTrue(self.env.timedDone)
    lu.assertNil(self.mock.spinner)
end

function TestShopBusyMenu:test_StartBusy_without_text_shows_Processing()
    shortenSpinnerDelay(self.mock)

    call(self.mock, "busy", function()
        self.env.menu:StartBusy()
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.spinner, "Processing")
end

function TestShopBusyMenu:test_Close_ends_busy_menu_and_spinner()
    shortenSpinnerDelay(self.mock)
    local busy = call(self.mock, "busy", function()
        return self.env.menu:StartBusy()
    end)
    self.mock.ticks(6)

    call(self.mock, "busy", function()
        self.env.NativeShop.Close()
    end)
    self.mock.ticks(2)

    lu.assertFalse(call(self.mock, "busy", function()
        return busy:IsActive()
    end))
    lu.assertNil(self.mock.spinner)
    lu.assertFalse(Shop.IsOpen(self.mock))
end

function TestShopBusyMenu:test_Stopping_consumer_ends_its_busy_and_shop()
    shortenSpinnerDelay(self.mock)
    call(self.mock, "busy", function()
        self.env.menu:StartBusy()
    end)
    self.mock.ticks(6)

    self.mock.stop("busy")
    self.mock.ticks(6)

    lu.assertNil(self.mock.spinner)
    lu.assertFalse(Shop.IsOpen(self.mock))
end

-- ===================================================================
-- Busy rows
-- ===================================================================

TestShopBusyRow = {}

function TestShopBusyRow:setUp()
    local Mock = Shop.Start()
    Shop.GetCore(Mock).NativeShop.Config.busy.showDelayMs = 50
    local env = Shop.StartConsumer(Mock, "busyrows")
    local wait = Mock.globals.Wait
    call(Mock, "busyrows", function()
        env.menu = env.NativeShop.CreateMenu({
            id = "rows",
            title = "Rows",
            items = {
                {
                    id = "pack",
                    label = "Pack",
                    prompts = {
                        select = { label = "Pack", busy = { scope = "item", cancel = "Stop" } },
                    },
                    onSelect = function(event)
                        for crate = 1, 4 do
                            if event.busy:IsCanceled() then
                                return true, ("Packed %d"):format(crate - 1)
                            end

                            event.busy:Set(crate / 4, ("%d of 4"):format(crate))
                            wait(300)
                        end

                        return true, "Packed"
                    end,
                },
                {
                    id = "other",
                    label = "Other",
                    onSelect = function()
                        env.other = (env.other or 0) + 1
                    end,
                },
                { id = "shack", label = "Shack", style = "business", progress = 0.5 },
            },
        })
        env.menu:Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
end

function TestShopBusyRow:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Checks whether a row of the menu is busy.
---@param test table The test, with mock and env.
---@param id string The item id.
---@return boolean
local function isRowBusy(test, id)
    return call(test.mock, "busyrows", function()
        return test.env.menu:GetItem(id):IsBusy()
    end)
end

--- Selects the pack row twice and runs frames until it shows progress.
---@param Mock table The mock.
local function selectPackRow(Mock)
    Mock.player.press("select")
    Mock.ticks(2)
    Mock.player.press("select")
    Mock.ticks(4)
end

--- Closes the shop and opens the menu again with the pack row focused.
---@param test table The test, with mock and env.
local function reopenOnPack(test)
    call(test.mock, "busyrows", function()
        test.env.NativeShop.Close()
    end)
    test.mock.ticks(2)
    call(test.mock, "busyrows", function()
        test.env.menu:Open({ focus = "pack" })
    end)
end

function TestShopBusyRow:test_Cancelable_busy_row_hides_select_at_once()
    self.mock.player.press("select")
    self.mock.ticks(2)

    lu.assertNil(self.mock.player.prompt("select"))
    lu.assertEquals(getPromptLabel(self.mock, "back"), "Stop")
end

function TestShopBusyRow:test_Busy_row_shows_progress_as_right_text()
    selectPackRow(self.mock)

    lu.assertEquals(self.mock.player.row(0).rightRawText, "1 of 4")
    lu.assertNil(self.mock.player.prompt("select"))
    lu.assertEquals(getPromptLabel(self.mock, "back"), "Stop")
end

function TestShopBusyRow:test_Cancelable_busy_row_stays_ungrayed_without_spinner()
    selectPackRow(self.mock)

    lu.assertNotEquals(self.mock.player.row(0).itemEnabled, false)
    lu.assertNil(self.mock.spinner)
end

function TestShopBusyRow:test_Busy_row_leaves_menu_not_busy()
    selectPackRow(self.mock)

    lu.assertFalse(call(self.mock, "busyrows", function()
        return self.env.NativeShop.IsBusy()
    end))
    lu.assertTrue(isRowBusy(self, "pack"))
end

function TestShopBusyRow:test_Other_rows_work_while_a_row_is_busy()
    selectPackRow(self.mock)

    self.mock.player.down()
    self.mock.ticks(6)
    local hasSelect = self.mock.player.prompt("select") ~= nil
    self.mock.player.press("select")
    self.mock.ticks(6)

    lu.assertTrue(hasSelect)
    lu.assertEquals(self.env.other, 1)
end

function TestShopBusyRow:test_Back_cancels_busy_row_and_shows_result()
    selectPackRow(self.mock)

    self.mock.player.back()
    self.mock.ticks(30)

    lu.assertStrContains(tostring(self.mock.get(TOOLTIP)), "Packed")
    lu.assertTrue(self.mock.shopApp.running)
    lu.assertFalse(isRowBusy(self, "pack"))
    lu.assertNotNil(self.mock.player.prompt("select"))
end

--- Starts a timed busy on the other row, and focuses it.
---@param test table The test, with mock and env.
local function startTimedBusy(test)
    call(test.mock, "busyrows", function()
        test.env.menu:GetItem("other"):StartBusy({
            durationMs = 960,
            remaining = true,
            onDone = function(done)
                test.env.done = done.item.id
            end,
        })
    end)
    test.mock.player.down()
    test.mock.ticks(4)
end

function TestShopBusyRow:test_Timed_busy_row_shows_time_left_and_grays_out()
    startTimedBusy(self)

    lu.assertStrMatches(tostring(self.mock.player.row(1).rightRawText), ".*%d.*")
    lu.assertFalse(self.mock.player.row(1).itemEnabled)
    lu.assertNil(self.mock.player.prompt("select"))
    lu.assertNotEquals(getPromptLabel(self.mock, "back"), "Cancel")
end

function TestShopBusyRow:test_Timed_busy_row_outlives_shop()
    startTimedBusy(self)

    call(self.mock, "busyrows", function()
        self.env.NativeShop.Close()
    end)
    self.mock.ticks(2)

    lu.assertTrue(isRowBusy(self, "other"))
end

function TestShopBusyRow:test_Timed_busy_row_runs_onDone_once_time_is_up()
    startTimedBusy(self)
    call(self.mock, "busyrows", function()
        self.env.NativeShop.Close()
    end)
    self.mock.ticks(2)

    self.mock.ticks(70)

    lu.assertEquals(self.env.done, "other")
    lu.assertFalse(isRowBusy(self, "other"))
end

function TestShopBusyRow:test_Busy_row_without_progress_shows_Processing_spinner()
    reopenOnPack(self)
    call(self.mock, "busyrows", function()
        self.env.menu:GetItem("pack"):StartBusy()
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.spinner, "Processing")
    lu.assertNotEquals(self.mock.player.row(0).rightRawText, "Processing")
end

function TestShopBusyRow:test_Busy_row_spinner_shows_only_while_focused()
    reopenOnPack(self)
    call(self.mock, "busyrows", function()
        self.env.menu:GetItem("pack"):StartBusy()
    end)
    self.mock.ticks(6)

    self.mock.player.down()
    self.mock.ticks(6)
    local awaySpinner = self.mock.spinner
    self.mock.player.up()
    self.mock.ticks(1)

    lu.assertNil(awaySpinner)
    lu.assertEquals(self.mock.spinner, "Processing")
end

function TestShopBusyRow:test_Busy_row_progress_shows_on_row_instead_of_spinner()
    reopenOnPack(self)
    local busy = call(self.mock, "busyrows", function()
        return self.env.menu:GetItem("pack"):StartBusy()
    end)
    self.mock.ticks(6)

    call(self.mock, "busyrows", function()
        busy:Set(0.5)
    end)
    self.mock.ticks(6)

    lu.assertEquals(self.mock.player.row(0).rightRawText, "50%")
    lu.assertNil(self.mock.spinner)
end

function TestShopBusyRow:test_Busy_row_with_spinner_shows_it_while_focused()
    reopenOnPack(self)
    call(self.mock, "busyrows", function()
        self.env.cooking = self.env.menu:GetItem("pack"):StartBusy({
            spinner = true,
            text = "Cooking",
        })
    end)
    self.mock.ticks(6)
    local focusedSpinner = self.mock.spinner
    local rowText = self.mock.player.row(0).rightRawText

    self.mock.player.down()
    self.mock.ticks(6)
    local awaySpinner = self.mock.spinner
    self.mock.player.up()
    self.mock.ticks(6)

    lu.assertEquals(focusedSpinner, "Cooking")
    lu.assertNotEquals(rowText, "Cooking")
    lu.assertNil(awaySpinner)
    lu.assertEquals(self.mock.spinner, "Cooking")
end

function TestShopBusyRow:test_Finish_ends_busy_row_spinner()
    reopenOnPack(self)
    local busy = call(self.mock, "busyrows", function()
        return self.env.menu:GetItem("pack"):StartBusy({ spinner = true, text = "Cooking" })
    end)
    self.mock.ticks(6)

    call(self.mock, "busyrows", function()
        busy:Finish()
    end)
    self.mock.ticks(6)

    lu.assertNil(self.mock.spinner)
end

function TestShopBusyRow:test_Business_row_bar_shows_progress_then_own_value()
    local bar = call(self.mock, "busyrows", function()
        local busy = self.env.menu:GetItem("shack"):StartBusy({ max = 4 })
        busy:Set(1)
        return busy
    end)
    self.mock.ticks(6)
    local busyProgress = self.mock.player.row(2).Progress

    call(self.mock, "busyrows", function()
        bar:Finish()
    end)
    self.mock.ticks(6)

    lu.assertEquals(busyProgress, 0.25)
    lu.assertEquals(self.mock.player.row(2).Progress, 0.5)
end

os.exit(lu.LuaUnit.run())
