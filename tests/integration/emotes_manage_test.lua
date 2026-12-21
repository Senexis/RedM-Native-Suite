-- Integration tests for example-emotes' Manage menu, run against the mock with
-- native-shop's own menu and native-emotes: favoring an emote, turning gun
-- spinning off and equipping its tricks

local lu = require("luaunit")
local Fixture = require("support.fixture")

local EXAMPLE <const> = "resources/[examples]/example-emotes"

-- The example's storage keys
local FAVORITES_KVP <const> = "example_emotes:favorites"
local TRICKS_KVP <const> = "example_emotes:spin_tricks"
local OFF_KVP <const> = "example_emotes:spin_off"

-- The Manage menu's rows: the taunts slot and gun spinning
local TAUNTS_ROW <const> = 1
local GUN_SPINNING_ROW <const> = 4

-- The running test's mock
local Mock

--- Starts native-lib, native-shop, native-emotes and example-emotes, with the
--- shop's own menu mock.
---@return table Mock
local function startExample()
    local NewMock = Fixture.NewShopMock()
    require("mocks.emotes").Install(NewMock)
    Fixture.StartLibrary(NewMock)
    NewMock.start("native-shop", Fixture.GetScriptFiles("resources/native-shop", "client"))
    Fixture.StartResource(NewMock, "resources/native-emotes")
    NewMock.ticks(3)
    Fixture.StartResource(NewMock, EXAMPLE)
    NewMock.ticks(2)
    return NewMock
end

--- Gets what the example keeps under a storage key.
---@param key string
---@return string?
local function getStored(key)
    return (Mock.kvp["example-emotes"] or {})[key]
end

--- Opens the Manage menu as the wheel's Manage prompt does, and lets it settle.
local function openManage()
    Fixture.CallApi(Mock, "example-emotes", "NativeShop", function(api)
        api.Open("emotes_manage")
    end)
    Mock.ticks(10)
end

--- Focuses a row and lets it settle.
---@param index integer The row, from 0.
local function focusRow(index)
    Mock.player.focus(index)
    Mock.ticks(3)
end

--- Selects a row and lets the menu it opens settle.
---@param index integer The row, from 0.
local function selectRow(index)
    focusRow(index)
    Mock.player.press("select")
    Mock.ticks(8)
end

--- Gets the focused row's tooltip.
---@return string?
local function getTooltip()
    return Mock.get("GenericShop.Scene.ItemTooltip")
end

TestEmotesManage = {}

function TestEmotesManage:setUp()
    Mock = startExample()
    self.mock = Mock
end

function TestEmotesManage:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
    Mock = nil
end

function TestEmotesManage.test_manage_lists_four_slots_and_gun_spinning()
    openManage()

    lu.assertEquals(Mock.player.title(), "EMOTES")
    lu.assertEquals(Mock.shopApp.size, 5)
    lu.assertEquals(Mock.player.rowLabel(GUN_SPINNING_ROW), "Gun Spinning")
end

function TestEmotesManage.test_slot_row_tells_its_favorite()
    openManage()

    focusRow(TAUNTS_ROW)

    lu.assertStrContains(getTooltip() or "", "favorite Taunt")
end

function TestEmotesManage.test_favoring_emote_saves_it()
    openManage()
    selectRow(TAUNTS_ROW)
    focusRow(0)

    Mock.player.press("option")
    Mock.ticks(5)

    lu.assertEquals(Mock.player.prompt("option").label, "Unfavor")
    lu.assertNotNil(getStored(FAVORITES_KVP))
end

function TestEmotesManage.test_slot_row_tells_favorite_after_favoring()
    openManage()
    selectRow(TAUNTS_ROW)
    focusRow(0)
    local label = Mock.player.rowLabel(0)
    Mock.player.press("option")
    Mock.ticks(5)

    Mock.player.back()
    Mock.ticks(8)
    focusRow(TAUNTS_ROW)

    lu.assertEquals(getTooltip(), ("Your favorite Taunt is %s."):format(label))
end

function TestEmotesManage.test_gun_spinning_menu_lists_toggle_and_six_tricks()
    openManage()

    selectRow(GUN_SPINNING_ROW)

    lu.assertEquals(Mock.player.title(), "GUN SPINNING")
    lu.assertEquals(Mock.shopApp.size, 7)
end

function TestEmotesManage.test_turning_gun_spinning_off_saves_it()
    openManage()
    selectRow(GUN_SPINNING_ROW)
    focusRow(0)

    Mock.player.press(Mock.player.prompt("toggle") and "toggle" or "select")
    Mock.ticks(5)

    lu.assertNotNil(getStored(OFF_KVP))
end

function TestEmotesManage.test_tricks_gray_out_when_gun_spinning_off()
    openManage()
    selectRow(GUN_SPINNING_ROW)
    focusRow(0)
    Mock.player.press(Mock.player.prompt("toggle") and "toggle" or "select")
    Mock.ticks(5)

    focusRow(1)

    lu.assertFalse(Mock.player.prompt("select").enabled)
end

function TestEmotesManage.test_selecting_trick_toggles_it_and_saves_tricks()
    openManage()
    selectRow(GUN_SPINNING_ROW)
    focusRow(1)
    local before = Mock.player.row(1).equipped == true

    Mock.player.press("select")
    Mock.ticks(5)

    lu.assertEquals(Mock.player.row(1).equipped == true, not before)
    lu.assertNotNil(getStored(TRICKS_KVP))
end

os.exit(lu.LuaUnit.run())
