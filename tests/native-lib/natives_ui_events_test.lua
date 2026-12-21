-- Unit tests for native-lib's UI events natives (client/natives/ui_events.lua):
-- which native each function calls and with which converted arguments

local lu = require("luaunit")
local Natives = require("support.natives")

TestNativesUiEvents = {}

function TestNativesUiEvents:setUp()
    self.env = Natives.NewEnvironment()
    self.UiEvents = Natives.Load(self.env, "ui_events").UiEvents
    self.view = self.env.NativeLib.DataView.ArrayBuffer(32)
end

function TestNativesUiEvents:test_IsPending_hashes_the_channel_and_returns_true_when_native_gives_1()
    self.env.results.EventsUiIsPending = 1

    local pending = self.UiEvents.IsPending("GENERIC_SHOP_UI_EVENTS")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "EventsUiIsPending")
    lu.assertEquals(call.arguments, { self.env.joaat("GENERIC_SHOP_UI_EVENTS") })
    lu.assertIs(pending, true)
end

function TestNativesUiEvents:test_IsPending_returns_false_when_native_gives_0()
    self.env.results.EventsUiIsPending = 0

    local pending = self.UiEvents.IsPending(295954112)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { 295954112 })
    lu.assertIs(pending, false)
end

function TestNativesUiEvents:test_PeekMessage_invokes_peek_with_channel_hash_and_buffer()
    self.env.results[0x90237103F27F7937] = 1

    local read = self.UiEvents.PeekMessage("GENERIC_SHOP_UI_EVENTS", self.view)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x90237103F27F7937)
    lu.assertEquals(call.arguments[1], self.env.joaat("GENERIC_SHOP_UI_EVENTS"))
    lu.assertEquals(call.arguments[2], self.view:Buffer())
    lu.assertIs(read, true)
end

function TestNativesUiEvents:test_PeekMessage_returns_false_when_native_gives_0()
    self.env.results[0x90237103F27F7937] = 0

    local read = self.UiEvents.PeekMessage("GENERIC_SHOP_UI_EVENTS", self.view)

    lu.assertIs(read, false)
end

function TestNativesUiEvents:test_GetMessage_invokes_get_with_channel_hash_and_buffer()
    self.env.results[0xE24E957294241444] = 1

    local read = self.UiEvents.GetMessage(295954112, self.view)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xE24E957294241444)
    lu.assertEquals(call.arguments[1], 295954112)
    lu.assertEquals(call.arguments[2], self.view:Buffer())
    lu.assertIs(read, true)
end

function TestNativesUiEvents:test_PopMessage_hashes_the_channel()
    self.UiEvents.PopMessage("GENERIC_SHOP_UI_EVENTS")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "EventsUiPopMessage")
    lu.assertEquals(call.arguments, { self.env.joaat("GENERIC_SHOP_UI_EVENTS") })
end

os.exit(lu.LuaUnit.run())
