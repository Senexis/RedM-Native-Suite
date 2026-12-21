-- Unit tests for native-lib's UIFEED natives layer (client/natives/ui_feed.lua):
-- each function calls its native with the converted arguments, passes its
-- struct buffers and the integer result marker, and gives results back as Lua
-- values

local lu = require("luaunit")
local Natives = require("support.natives")

TestNativesUiFeed = {}

function TestNativesUiFeed:setUp()
    self.env = Natives.NewEnvironment()
    self.UiFeed = Natives.Load(self.env, "ui_feed").UiFeed
    self.Util = self.env.NativeLib.Util
    self.DataView = self.env.NativeLib.DataView
end

--- Makes a struct of the given slots, 8 bytes each.
---@param slots integer The slot count.
---@return table view The DataView.
function TestNativesUiFeed:NewStruct(slots)
    return self.DataView.ArrayBuffer(slots * 8)
end

-- ===================================================================
-- Posts
-- ===================================================================

function TestNativesUiFeed:test_PostToast_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)
    self.env.results[0x26e87218390e6729] = 786491

    local id = self.UiFeed.PostToast(data, display, true, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x26e87218390e6729)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostToast_passes_false_when_flags_are_false()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)

    self.UiFeed.PostToast(data, display, false, false)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.arguments[3], false)
    lu.assertEquals(call.count, 5)
end

function TestNativesUiFeed:test_PostCollectorToast_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)
    self.env.results[0xaff5be9ba496ce40] = 786491

    local id = self.UiFeed.PostCollectorToast(data, display, true, true, "WEEKLY_COLLECTABLES")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xaff5be9ba496ce40)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        self.Util.ToHash("WEEKLY_COLLECTABLES"),
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostCompendiumToast_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)
    self.env.results[0x38838a646fb30aae] = 786491

    local id = self.UiFeed.PostCompendiumToast(data, display, true, true, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x38838a646fb30aae)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostCompendiumToast_passes_false_when_flags_are_false()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)

    self.UiFeed.PostCompendiumToast(data, display, false, false, false)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.arguments[3], false)
    lu.assertEquals(call.count, 6)
end

function TestNativesUiFeed:test_PostDualLayerToast_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(10)
    self.env.results[0xc927890aa64e9661] = 786491

    local id = self.UiFeed.PostDualLayerToast(data, display, true, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xc927890aa64e9661)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostRankupToast_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)
    self.env.results[0x3f9fddba79117c69] = 786491

    local id = self.UiFeed.PostRankupToast(data, display, true, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x3f9fddba79117c69)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostTipToast_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)
    self.env.results[0x18d6869fbffec0f8] = 786491

    local id = self.UiFeed.PostTipToast(data, display, true, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x18d6869fbffec0f8)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostHelpText_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(2)
    self.env.results[0x49d5c615bd38bad] = 786491

    local id = self.UiFeed.PostHelpText(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x49d5c615bd38bad)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostHelpText_passes_false_when_flags_are_false()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)

    self.UiFeed.PostHelpText(data, display, false)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.arguments[3], false)
    lu.assertEquals(call.count, 4)
end

function TestNativesUiFeed:test_PostTicker_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(3)
    self.env.results[0xb2920b9760f0f36b] = 786491

    local id = self.UiFeed.PostTicker(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xb2920b9760f0f36b)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostObjective_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(2)
    self.env.results[0xcedbf17efcc0e4a4] = 786491

    local id = self.UiFeed.PostObjective(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xcedbf17efcc0e4a4)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostLocationShard_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(3)
    self.env.results[0xd05590c1ab38f068] = 786491

    local id = self.UiFeed.PostLocationShard(data, display, true, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xd05590c1ab38f068)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostMissionName_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(2)
    self.env.results[0x2024f4f333095fb1] = 786491

    local id = self.UiFeed.PostMissionName(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x2024f4f333095fb1)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostReticleMessage_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(3)
    self.env.results[0x893128cdb4b81fbb] = 786491

    local id = self.UiFeed.PostReticleMessage(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x893128cdb4b81fbb)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostOneTextShard_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(2)
    self.env.results[0x860ddfe97cc94df0] = 786491

    local id = self.UiFeed.PostOneTextShard(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x860ddfe97cc94df0)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostTwoTextShard_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(3)
    self.env.results[0xa6f4216ab10eb08e] = 786491

    local id = self.UiFeed.PostTwoTextShard(data, display, true, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xa6f4216ab10eb08e)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostThreeTextShard_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(4)
    self.env.results[0x2bcc0fe9eba3529] = 786491

    local id = self.UiFeed.PostThreeTextShard(data, display, true, true, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x2bcc0fe9eba3529)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        true,
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostGameUpdateShard_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(3)
    self.env.results[0x8d1249bd28791878] = 786491

    local id = self.UiFeed.PostGameUpdateShard(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x8d1249bd28791878)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostVoiceChatFeed_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(3)
    self.env.results[0xc48152bc6b3e821c] = 786491

    local id = self.UiFeed.PostVoiceChatFeed(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xc48152bc6b3e821c)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostTransaction_passes_buffers_flags_and_result_marker()
    local data = self:NewStruct(13)
    local display = self:NewStruct(7)
    self.env.results[0xb249ebcb30dd88e0] = 786491

    local id = self.UiFeed.PostTransaction(data, display, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xb249ebcb30dd88e0)
    lu.assertEquals(call.arguments, {
        data:Buffer(),
        display:Buffer(),
        true,
        { result = "integer" },
    })
    lu.assertEquals(id, 786491)
end

function TestNativesUiFeed:test_PostCollectorToast_keeps_a_hash_category_when_given_a_number()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)

    self.UiFeed.PostCollectorToast(data, display, true, true, 1234)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments[5], 1234)
end

function TestNativesUiFeed:test_PostTicker_returns_zero_when_game_refuses()
    local data = self:NewStruct(13)
    local display = self:NewStruct(3)
    self.env.results[0xB2920B9760F0F36B] = 0

    local id = self.UiFeed.PostTicker(data, display, true)

    lu.assertEquals(id, 0)
end

function TestNativesUiFeed:test_PostCompendiumToast_passes_a_false_last_flag()
    local data = self:NewStruct(13)
    local display = self:NewStruct(8)

    self.UiFeed.PostCompendiumToast(data, display, true, true, false)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments[5], false)
end

-- ===================================================================
-- Clearing & Finding
-- ===================================================================

function TestNativesUiFeed:test_ClearChannel_calls_the_global_with_the_channel_and_flags()
    self.UiFeed.ClearChannel(3, true, false)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiFeedClearChannel")
    lu.assertEquals(call.arguments, { 3, true, false })
end

function TestNativesUiFeed:test_ClearChannel_passes_false_when_flags_are_nil()
    self.UiFeed.ClearChannel(1)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { 1, false, false })
end

function TestNativesUiFeed:test_ClearAllChannels_calls_the_native_by_hash()
    self.UiFeed.ClearAllChannels()

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x6035E8FBCA32AC5E)
    lu.assertEquals(call.count, 0)
end

function TestNativesUiFeed:test_ClearMessage_calls_the_global_with_the_id_and_flag()
    self.UiFeed.ClearMessage(393266, false)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiFeedClearHelpTextFeed")
    lu.assertEquals(call.arguments, { 393266, false })
end

function TestNativesUiFeed:test_FindHelpText_passes_the_struct_and_result_marker()
    local struct = self:NewStruct(2)
    self.env.results[0x4E88A65968A55C78] = 55

    local id = self.UiFeed.FindHelpText(struct, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x4E88A65968A55C78)
    lu.assertEquals(call.arguments, { struct:Buffer(), true, { result = "integer" } })
    lu.assertEquals(id, 55)
end

function TestNativesUiFeed:test_FindMessage_passes_the_struct_and_result_marker()
    local struct = self:NewStruct(2)
    self.env.results[0x0FD07141AD048AAE] = 12

    local id = self.UiFeed.FindMessage(struct, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x0FD07141AD048AAE)
    lu.assertEquals(call.arguments, { struct:Buffer(), true, { result = "integer" } })
    lu.assertEquals(id, 12)
end

-- ===================================================================
-- State & Channels
-- ===================================================================

function TestNativesUiFeed:test_GetMessageState_returns_the_global_result()
    self.env.results.UiFeedGetMessageState = 4

    local state = self.UiFeed.GetMessageState(786491)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiFeedGetMessageState")
    lu.assertEquals(call.arguments, { 786491 })
    lu.assertEquals(state, 4)
end

function TestNativesUiFeed:test_GetCurrentMessage_returns_the_global_result()
    self.env.results.UiFeedGetCurrentMessage = 393266

    local id = self.UiFeed.GetCurrentMessage(6)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiFeedGetCurrentMessage")
    lu.assertEquals(call.arguments, { 6 })
    lu.assertEquals(id, 393266)
end

function TestNativesUiFeed:test_SetChannelValue_passes_the_channel_value_and_flag()
    self.UiFeed.SetChannelValue(10, 7, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x6D85126F6CCF02C9)
    lu.assertEquals(call.arguments, { 10, 7, true })
end

function TestNativesUiFeed:test_IsChannelReady_returns_true_when_native_gives_one()
    self.env.results[0xB7223B91CD6B7E07] = 1

    local isReady = self.UiFeed.IsChannelReady(11)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xB7223B91CD6B7E07)
    lu.assertEquals(call.arguments, { 11, { result = "integer" } })
    lu.assertIsTrue(isReady)
end

function TestNativesUiFeed:test_IsChannelReady_returns_false_when_native_gives_zero()
    self.env.results[0xB7223B91CD6B7E07] = 0

    local isReady = self.UiFeed.IsChannelReady(11)

    lu.assertIsFalse(isReady)
end

os.exit(lu.LuaUnit.run())
