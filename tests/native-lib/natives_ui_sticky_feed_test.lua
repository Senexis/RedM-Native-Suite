-- Unit tests for native-lib's UISTICKYFEED natives layer
-- (client/natives/ui_sticky_feed.lua): each function calls its native with the
-- converted arguments, passes its struct buffers and the integer result marker,
-- and gives results back as Lua values

local lu = require("luaunit")
local Natives = require("support.natives")

TestNativesUiStickyFeed = {}

function TestNativesUiStickyFeed:setUp()
    self.env = Natives.NewEnvironment()
    self.UiStickyFeed = Natives.Load(self.env, "ui_sticky_feed").UiStickyFeed
    self.DataView = self.env.NativeLib.DataView
end

--- Makes a struct of the given slots, 8 bytes each.
---@param slots integer The slot count.
---@return table view The DataView.
function TestNativesUiStickyFeed:NewStruct(slots)
    return self.DataView.ArrayBuffer(slots * 8)
end

-- ===================================================================
-- Alerts
-- ===================================================================

function TestNativesUiStickyFeed:test_CreateErrorMessage_passes_buffers_flag_and_result_marker()
    local data = self:NewStruct(19)
    local display = self:NewStruct(3)
    self.env.results[0x9f2cc2439a04e7ba] = 262145

    local id = self.UiStickyFeed.CreateErrorMessage(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x9f2cc2439a04e7ba)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 262145)
end

function TestNativesUiStickyFeed:test_CreateErrorMessage_passes_false_when_flag_is_nil()
    local data = self:NewStruct(19)
    local display = self:NewStruct(3)

    self.UiStickyFeed.CreateErrorMessage(data, display)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments[3], false)
end

function TestNativesUiStickyFeed:test_CreateDeathFailMessage_passes_buffers_flag_and_result_marker()
    local data = self:NewStruct(19)
    local display = self:NewStruct(2)
    self.env.results[0x815c4065ae6e6071] = 262145

    local id = self.UiStickyFeed.CreateDeathFailMessage(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x815c4065ae6e6071)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 262145)
end

function TestNativesUiStickyFeed:test_CreateDeathFailMessage_passes_false_when_flag_is_nil()
    local data = self:NewStruct(19)
    local display = self:NewStruct(2)

    self.UiStickyFeed.CreateDeathFailMessage(data, display)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments[3], false)
end

function TestNativesUiStickyFeed:test_CreateWarningMessage_passes_buffers_flag_and_result_marker()
    local data = self:NewStruct(19)
    local display = self:NewStruct(4)
    self.env.results[0x339e16b41780fc35] = 262145

    local id = self.UiStickyFeed.CreateWarningMessage(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x339e16b41780fc35)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 262145)
end

function TestNativesUiStickyFeed:test_CreateWarningMessage_passes_false_when_flag_is_nil()
    local data = self:NewStruct(19)
    local display = self:NewStruct(4)

    self.UiStickyFeed.CreateWarningMessage(data, display)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments[3], false)
end

function TestNativesUiStickyFeed:test_UpdateMessage_passes_the_id_display_and_flag()
    local display = self:NewStruct(3)

    self.UiStickyFeed.UpdateMessage(262145, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xBC6F454E310124DA)
    lu.assertEquals(call.arguments, { 262145, display:Buffer(), true })
end

function TestNativesUiStickyFeed:test_ClearMessage_calls_the_global_with_the_id()
    self.UiStickyFeed.ClearMessage(262145)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStickyFeedClearMessage")
    lu.assertEquals(call.arguments, { 262145 })
end

-- ===================================================================
-- State
-- ===================================================================

function TestNativesUiStickyFeed:test_IsChannelActive_returns_true_when_native_gives_one()
    self.env.results[0xC5C395C60B542A3C] = 1

    local isActive = self.UiStickyFeed.IsChannelActive(2)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xC5C395C60B542A3C)
    lu.assertEquals(call.arguments, { 2, { result = "integer" } })
    lu.assertIsTrue(isActive)
end

function TestNativesUiStickyFeed:test_IsChannelActive_returns_false_when_native_gives_zero()
    self.env.results[0xC5C395C60B542A3C] = 0

    local isActive = self.UiStickyFeed.IsChannelActive(1)

    lu.assertIsFalse(isActive)
end

function TestNativesUiStickyFeed:test_IsAlertScreenActive_returns_true_when_native_gives_one()
    self.env.results.UiStickyFeedIsAlertScreenActive = 1

    local isActive = self.UiStickyFeed.IsAlertScreenActive()

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStickyFeedIsAlertScreenActive")
    lu.assertEquals(call.count, 0)
    lu.assertIsTrue(isActive)
end

function TestNativesUiStickyFeed:test_IsAlertScreenActive_returns_false_when_native_gives_zero()
    self.env.results.UiStickyFeedIsAlertScreenActive = 0

    local isActive = self.UiStickyFeed.IsAlertScreenActive()

    lu.assertIsFalse(isActive)
end

function TestNativesUiStickyFeed:test_GetMessageState_passes_the_id_and_result_marker()
    self.env.results[0x07954320D77F6A3D] = 3

    local state = self.UiStickyFeed.GetMessageState(262145)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x07954320D77F6A3D)
    lu.assertEquals(call.arguments, { 262145, { result = "integer" } })
    lu.assertEquals(state, 3)
end

os.exit(lu.LuaUnit.run())
