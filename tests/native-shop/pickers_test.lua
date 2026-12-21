-- Integration tests for native-shop's pickers, Confirm and Ask dialogs, and
-- the canEnter and canLeave route guards, in an open shop and from gameplay

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local CONSUMER <const> = "picker"
local TOOLTIP <const> = "GenericShop.Scene.ItemTooltip"
local CANCEL <const> = "INPUT_GAME_MENU_CANCEL"

-- The home menu's rows, by position
local ROW <const> = {
    choose = 0,
    confirm = 1,
    ask = 2,
    locked = 3,
    editor = 4,
    confirmFooter = 5,
    askFooter = 6,
}

--- Creates the menus: the horse picker and its sub-menu, a menu that guards
--- entering, one that guards leaving, one whose guard breaks, and the home menu
--- whose rows pick, confirm, ask and go to the guarded menus.
---@param env table The consumer's globals; the handlers write to it.
---@param api table Its NativeShop.
local function createMenus(env, api)
    api.AddEventHandler("close", function(event)
        env.closes[#env.closes + 1] = event.reason
    end)
    env.horses = api.CreateMenu({
        id = "horses",
        title = "Horses",
        subtitle = "Pick",
        items = {
            { id = "buell", label = "Buell", data = { breed = "Morgan" } },
            { id = "kentucky", label = "Kentucky", data = { breed = "Saddler" } },
            { id = "more", label = "More", opens = "more_horses" },
        },
    })
    api.CreateMenu({
        id = "more_horses",
        title = "Horses",
        subtitle = "More",
        items = { {
            id = "arabian",
            label = "Arabian",
            onSelect = function()
                env.ranOwn = true
            end,
        } },
    })
    api.CreateMenu({
        id = "locked",
        title = "Locked",
        items = { { id = "x", label = "X" } },
        canEnter = function(event)
            env.enterEvent = event
            if env.lockOpen then return true end
            return false, "Locked for now"
        end,
    })
    api.CreateMenu({
        id = "editor",
        title = "Editor",
        items = { { id = "name", label = "Name" } },
        canLeave = function(event)
            env.leaveEvent = event
            if env.leaveReason then return false, env.leaveReason end
            if env.dirty then return api.Confirm("Discard Changes?") end
        end,
    })
    api.CreateMenu({
        id = "broken",
        title = "Broken",
        items = { { id = "x", label = "X" } },
        canLeave = function()
            error("guard broke")
        end,
    })
    env.home = api.CreateMenu({
        id = "pick_home",
        title = "Stable",
        subtitle = "Home",
        items = {
            {
                id = "choose",
                label = "Choose",
                onSelect = function()
                    local item, data = env.horses:Pick()
                    env.picked = item and item.id or false
                    env.pickedData = data
                    env.pickedMenu = item and item.menu.id
                    if item then return true, "Picked" end
                end,
            },
            {
                id = "confirm",
                label = "Confirm",
                onSelect = function()
                    env.confirmed = api.Confirm("Sell Buell?")
                end,
            },
            {
                id = "ask",
                label = "Ask",
                onSelect = function()
                    env.asked, env.choice = api.Ask("Which Saddle?", {
                        "Hunter",
                        { label = "Ranch", tooltip = "Sturdy" },
                    })
                end,
            },
            { id = "locked", label = "Locked", opens = "locked" },
            { id = "editor", label = "Editor", opens = "editor" },
            {
                id = "confirm_footer",
                label = "Confirm With Footer",
                onSelect = function()
                    env.confirmed = api.Confirm("Sell Buell?", {
                        description = "Gone for good.",
                        tooltip = "Sell or keep Buell",
                    })
                end,
            },
            {
                id = "ask_footer",
                label = "Ask With Footer",
                onSelect = function()
                    env.asked = api.Ask("Which Saddle?", {
                        "Hunter",
                        { label = "Ranch", tooltip = "Sturdy" },
                    }, { tooltip = "Fits any horse" })
                end,
            },
        },
    })
end

--- Calls body as the consumer, with its NativeShop.
---@param test table The test, with mock and env.
---@param body function Gets NativeShop.
---@return any ... What body returns.
local function call(test, body)
    return test.mock.run(CONSUMER, body, test.env.NativeShop)
end

--- Opens the home menu.
---@param test table The test, with mock and env.
local function openHome(test)
    call(test, function()
        test.env.home:Open()
    end)
    test.mock.ticks(6)
end

--- Opens a menu by id as the shop's first menu.
---@param test table The test, with mock and env.
---@param id string
local function openMenu(test, id)
    call(test, function(api)
        api.Open(id)
    end)
    test.mock.ticks(6)
end

--- Focuses a row and selects it.
---@param test table The test, with mock and env.
---@param index integer The row's position, from 0.
---@param frames integer The frames to run after the press.
local function selectRow(test, index, frames)
    test.mock.player.focus(index)
    test.mock.ticks(2)
    test.mock.player.press("select")
    test.mock.ticks(frames)
end

--- Presses select and runs frames.
---@param test table The test, with mock.
---@param frames integer
local function pressSelect(test, frames)
    test.mock.player.press("select")
    test.mock.ticks(frames)
end

--- Presses Back and runs frames.
---@param test table The test, with mock.
---@param frames integer
local function pressBack(test, frames)
    test.mock.player.back()
    test.mock.ticks(frames)
end

--- Holds Back down for some frames, then lets it go when asked.
---@param test table The test, with mock.
---@param frames integer
---@param release boolean Whether to let Back go afterwards.
local function holdBack(test, frames, release)
    test.mock.pressed[test.mock.u32(test.mock.joaat(CANCEL))] = true
    test.mock.ticks(frames)
    if release then
        test.mock.pressed = {}
    end
end

--- Asks the consumer's NativeShop whether a menu is busy.
---@param test table The test, with mock and env.
---@return boolean
local function isBusy(test)
    return call(test, function(api)
        return api.IsBusy()
    end)
end

--- Gets a prompt that shows, or nil.
---@param Mock table The mock.
---@param name string
---@return table?
local function getPrompt(Mock, name)
    return Mock.player.prompt(name)
end

TestShopPickers = {}

function TestShopPickers:setUp()
    self.mock = Shop.Start()
    self.env = Shop.StartConsumer(self.mock, CONSUMER)
    self.env.closes = {}
    call(self, function(api)
        createMenus(self.env, api)
    end)
end

function TestShopPickers:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

-- ===================================================================
-- Pick in the open shop
-- ===================================================================

function TestShopPickers:test_Pick_shows_picker_with_select_enabled()
    openHome(self)

    selectRow(self, ROW.choose, 8)

    lu.assertEquals(self.mock.player.title(), "Horses")
    lu.assertTrue(getPrompt(self.mock, "select").enabled)
end

function TestShopPickers:test_Pick_returns_selected_row_and_data()
    openHome(self)
    selectRow(self, ROW.choose, 8)

    selectRow(self, 1, 10)

    lu.assertEquals(self.mock.player.title(), "Stable")
    lu.assertEquals(self.env.picked, "kentucky")
    lu.assertEquals(self.env.pickedData.breed, "Saddler")
end

function TestShopPickers:test_Pick_caller_result_shows_on_its_row()
    openHome(self)
    selectRow(self, ROW.choose, 8)

    selectRow(self, 1, 10)

    lu.assertEquals(self.mock.get(TOOLTIP), "Picked")
    lu.assertFalse(isBusy(self))
end

function TestShopPickers:test_Back_from_picker_picks_nothing()
    openHome(self)
    selectRow(self, ROW.choose, 8)

    pressBack(self, 10)

    lu.assertEquals(self.mock.player.title(), "Stable")
    lu.assertFalse(self.env.picked)
end

function TestShopPickers:test_Pick_goes_to_submenu_of_picker()
    openHome(self)
    selectRow(self, ROW.choose, 8)

    selectRow(self, 2, 8)

    lu.assertEquals(self.mock.player.subtitle(), "More")
end

function TestShopPickers:test_Pick_takes_submenu_row_instead_of_its_onSelect()
    openHome(self)
    selectRow(self, ROW.choose, 8)
    selectRow(self, 2, 8)

    pressSelect(self, 10)

    lu.assertEquals(self.mock.player.title(), "Stable")
    lu.assertEquals(self.env.picked, "arabian")
    lu.assertEquals(self.env.pickedMenu, "more_horses")
    lu.assertNil(self.env.ranOwn)
end

function TestShopPickers:test_Pick_from_submenu_cuts_stack_back_to_first_menu()
    openHome(self)
    selectRow(self, ROW.choose, 8)
    selectRow(self, 2, 8)
    pressSelect(self, 10)

    pressBack(self, 4)

    lu.assertFalse(self.mock.shopApp.running)
end

function TestShopPickers:test_Stopping_consumer_during_pick_closes_shop()
    openHome(self)
    selectRow(self, ROW.choose, 8)

    self.mock.stop(CONSUMER)
    self.mock.ticks(6)

    lu.assertFalse(self.mock.shopApp.running)
    lu.assertFalse(Shop.IsOpen(self.mock))
end

-- ===================================================================
-- Confirm and Ask
-- ===================================================================

function TestShopPickers:test_Confirm_asks_over_menu_with_its_title()
    openHome(self)

    selectRow(self, ROW.confirm, 8)

    lu.assertEquals(self.mock.player.title(), "Stable")
    lu.assertEquals(self.mock.player.subtitle(), "Sell Buell?")
    lu.assertEquals(self.mock.player.rowLabel(0), "Yes")
    lu.assertEquals(self.mock.player.rowLabel(1), "No")
end

function TestShopPickers:test_Confirm_Yes_returns_true()
    openHome(self)
    selectRow(self, ROW.confirm, 8)

    pressSelect(self, 10)

    lu.assertTrue(self.env.confirmed)
end

function TestShopPickers:test_Confirm_No_returns_false()
    openHome(self)
    selectRow(self, ROW.confirm, 8)

    selectRow(self, 1, 10)

    lu.assertFalse(self.env.confirmed)
end

function TestShopPickers:test_Confirm_Back_returns_false()
    openHome(self)
    selectRow(self, ROW.confirm, 8)

    pressBack(self, 10)

    lu.assertFalse(self.env.confirmed)
end

function TestShopPickers:test_Confirm_footer_defaults_on_both_rows()
    openHome(self)

    selectRow(self, ROW.confirm, 8)
    local yes = self.mock.get(TOOLTIP)
    self.mock.player.focus(1)
    self.mock.ticks(2)

    lu.assertEquals(yes, "Choose an answer")
    lu.assertEquals(self.mock.get(TOOLTIP), "Choose an answer")
    lu.assertTrue(self.mock.get("GenericShop.Scene.SplitterVisible"))
end

function TestShopPickers:test_Confirm_tooltip_sets_footer_under_description()
    openHome(self)

    selectRow(self, ROW.confirmFooter, 8)

    lu.assertEquals(self.mock.get(TOOLTIP), "Sell or keep Buell")
    lu.assertTrue(self.mock.get("GenericShop.Scene.ItemTooltipVisible"))
    lu.assertTrue(self.mock.get("GenericShop.Scene.SplitterVisible"))
end

function TestShopPickers:test_Ask_footer_defaults_and_choice_tooltip_wins()
    openHome(self)

    selectRow(self, ROW.ask, 8)
    local hunter = self.mock.get(TOOLTIP)
    self.mock.player.focus(1)
    self.mock.ticks(2)

    lu.assertEquals(hunter, "Choose an answer")
    lu.assertEquals(self.mock.get(TOOLTIP), "Sturdy")
end

function TestShopPickers:test_Ask_tooltip_sets_footer_of_choices_without_one()
    openHome(self)

    selectRow(self, ROW.askFooter, 8)
    local hunter = self.mock.get(TOOLTIP)
    self.mock.player.focus(1)
    self.mock.ticks(2)

    lu.assertEquals(hunter, "Fits any horse")
    lu.assertEquals(self.mock.get(TOOLTIP), "Sturdy")
end

function TestShopPickers:test_Ask_shows_choice_given_as_row()
    openHome(self)

    selectRow(self, ROW.ask, 8)

    lu.assertEquals(self.mock.player.rowLabel(1), "Ranch")
end

function TestShopPickers:test_Ask_returns_position_and_choice()
    openHome(self)
    selectRow(self, ROW.ask, 8)

    selectRow(self, 1, 10)

    lu.assertEquals(self.env.asked, 2)
    lu.assertEquals(self.env.choice.label, "Ranch")
end

-- ===================================================================
-- canEnter and canLeave
-- ===================================================================

function TestShopPickers:test_canEnter_refusal_keeps_player_out_with_reason()
    openHome(self)

    selectRow(self, ROW.locked, 8)

    lu.assertEquals(self.mock.player.title(), "Stable")
    lu.assertEquals(self.mock.get(TOOLTIP), "~COLOR_RED~Locked for now")
    lu.assertEquals(self.env.enterEvent.from.id, "pick_home")
end

function TestShopPickers:test_canEnter_lets_player_in()
    openHome(self)
    selectRow(self, ROW.locked, 8)
    self.env.lockOpen = true

    pressSelect(self, 8)

    lu.assertEquals(self.mock.player.title(), "Locked")
end

function TestShopPickers:test_canLeave_returning_nothing_lets_player_go()
    openHome(self)
    selectRow(self, ROW.editor, 8)
    local title = self.mock.player.title()

    pressBack(self, 8)

    lu.assertEquals(title, "Editor")
    lu.assertEquals(self.mock.player.title(), "Stable")
    lu.assertEquals(self.env.leaveEvent.to.id, "pick_home")
end

function TestShopPickers:test_canLeave_Confirm_asks_to_confirm()
    openHome(self)
    selectRow(self, ROW.editor, 8)
    self.env.dirty = true

    pressBack(self, 8)

    lu.assertEquals(self.mock.player.subtitle(), "Discard Changes?")
end

function TestShopPickers:test_canLeave_Confirm_No_keeps_player()
    openHome(self)
    selectRow(self, ROW.editor, 8)
    self.env.dirty = true
    pressBack(self, 8)

    selectRow(self, 1, 12)

    lu.assertEquals(self.mock.player.title(), "Editor")
    lu.assertFalse(isBusy(self))
end

function TestShopPickers:test_canLeave_Confirm_Yes_leaves()
    openHome(self)
    selectRow(self, ROW.editor, 8)
    self.env.dirty = true
    pressBack(self, 8)
    selectRow(self, 1, 12)
    pressBack(self, 8)

    pressSelect(self, 16)

    lu.assertEquals(self.mock.player.title(), "Stable")
end

--- Opens the editor as the first menu, with a guard that refuses to leave.
---@param test table The test, with mock and env.
local function openRefusingEditor(test)
    openMenu(test, "editor")
    test.env.leaveReason = "Save first"
end

function TestShopPickers:test_canLeave_on_first_menu_Back_keeps_shop_open()
    openRefusingEditor(self)

    pressBack(self, 4)

    lu.assertTrue(self.mock.shopApp.running)
    lu.assertEquals(self.mock.get(TOOLTIP), "~COLOR_RED~Save first")
    lu.assertTrue(self.env.leaveEvent.closing)
end

function TestShopPickers:test_Holding_Back_asks_canLeave()
    openRefusingEditor(self)
    pressBack(self, 4)

    holdBack(self, 90, false)

    lu.assertTrue(self.mock.shopApp.running)
end

function TestShopPickers:test_Same_hold_needs_Back_let_go_to_close()
    openRefusingEditor(self)
    pressBack(self, 4)
    holdBack(self, 90, false)

    self.mock.ticks(90)

    lu.assertTrue(self.mock.shopApp.running)
end

function TestShopPickers:test_Close_skips_canLeave()
    openRefusingEditor(self)
    pressBack(self, 4)
    holdBack(self, 180, true)
    self.mock.ticks(2)

    call(self, function(api)
        api.Close()
    end)
    self.mock.ticks(4)

    lu.assertFalse(self.mock.shopApp.running)
    lu.assertEquals(self.env.closes[#self.env.closes], "script")
end

--- Opens the editor as the first menu with changes, and holds Back until its
--- guard asks to confirm.
---@param test table The test, with mock and env.
local function holdBackOnDirtyEditor(test)
    openMenu(test, "editor")
    test.env.dirty = true
    holdBack(test, 90, false)
end

function TestShopPickers:test_Holding_Back_asks_guard_to_confirm()
    holdBackOnDirtyEditor(self)

    lu.assertEquals(self.mock.player.subtitle(), "Discard Changes?")
end

function TestShopPickers:test_Same_hold_does_not_close_confirmation()
    holdBackOnDirtyEditor(self)

    self.mock.ticks(120)

    lu.assertTrue(self.mock.shopApp.running)
end

function TestShopPickers:test_Back_reported_as_hold_is_let_go_does_nothing()
    holdBackOnDirtyEditor(self)
    self.mock.ticks(120)
    self.mock.pressed = {}
    self.mock.tick()

    pressBack(self, 4)

    lu.assertEquals(self.mock.player.subtitle(), "Discard Changes?")
end

function TestShopPickers:test_New_Back_on_confirmation_keeps_editing()
    holdBackOnDirtyEditor(self)
    self.mock.ticks(120)
    self.mock.pressed = {}
    self.mock.tick()
    pressBack(self, 4)

    pressBack(self, 8)

    lu.assertEquals(self.mock.player.title(), "Editor")
end

function TestShopPickers:test_New_hold_closes_shop_while_guard_waits()
    holdBackOnDirtyEditor(self)
    self.mock.pressed = {}
    self.mock.ticks(2)

    holdBack(self, 90, true)
    self.mock.ticks(4)

    lu.assertFalse(self.mock.shopApp.running)
    lu.assertFalse(isBusy(self))
end

function TestShopPickers:test_Broken_guard_lets_player_go()
    openMenu(self, "broken")

    pressBack(self, 4)

    lu.assertFalse(self.mock.shopApp.running)
    lu.assertTrue(Fixture.TakeLogLines(self.mock, "guard broke") > 0)
end

function TestShopPickers:test_canEnter_of_first_menu_keeps_shop_closed()
    openMenu(self, "locked")

    lu.assertFalse(self.mock.shopApp.running)
    lu.assertEquals(#self.env.closes, 0)
end

-- ===================================================================
-- Pick from gameplay
-- ===================================================================

--- Picks from gameplay, with the shop closed, in a thread of the consumer.
---@param test table The test, with mock and env.
local function pickFromGameplay(test)
    test.mock.spawn(CONSUMER, function()
        local item = test.env.horses:Pick()
        test.env.gameplayPick = item and item.id or false
    end)
    test.mock.ticks(6)
end

function TestShopPickers:test_Gameplay_pick_opens_shop_on_picker()
    pickFromGameplay(self)

    lu.assertEquals(self.mock.player.title(), "Horses")
    lu.assertNotNil(getPrompt(self.mock, "back"))
end

function TestShopPickers:test_Gameplay_pick_closes_shop_once_picked()
    pickFromGameplay(self)

    selectRow(self, 0, 6)

    lu.assertFalse(self.mock.shopApp.running)
    lu.assertEquals(self.env.closes[#self.env.closes], "picked")
    lu.assertEquals(self.env.gameplayPick, "buell")
end

function TestShopPickers:test_Gameplay_pick_ends_with_nothing_on_close()
    pickFromGameplay(self)

    call(self, function(api)
        api.Close()
    end)
    self.mock.ticks(4)

    lu.assertFalse(self.env.gameplayPick)
end

os.exit(lu.LuaUnit.run())
