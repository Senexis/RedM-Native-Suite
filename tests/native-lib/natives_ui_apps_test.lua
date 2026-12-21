-- Unit tests for native-lib's UI apps natives (client/natives/ui_apps.lua): which
-- native each function calls and with which converted arguments

local lu = require("luaunit")
local Natives = require("support.natives")

TestNativesUiApps = {}

function TestNativesUiApps:setUp()
    self.env = Natives.NewEnvironment()
    self.UiApps = Natives.Load(self.env, "ui_apps").UiApps
end

-- ===================================================================
-- Launching
-- ===================================================================

function TestNativesUiApps:test_Launch_calls_launch_by_hash_when_no_entry()
    self.env.results.LaunchUiappByHash = 1

    local result = self.UiApps.Launch("SHOP_MENU")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "LaunchUiappByHash")
    lu.assertEquals(call.arguments, { self.env.joaat("SHOP_MENU") })
    lu.assertEquals(result, 1)
end

function TestNativesUiApps:test_Launch_passes_hash_unchanged_when_app_is_a_number()
    self.UiApps.Launch(1234)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.arguments, { 1234 })
end

function TestNativesUiApps:test_Launch_calls_launch_with_entry_by_names_when_entry_is_given()
    self.env.results.LaunchUiappWithEntry = 0

    local result = self.UiApps.Launch("shop_menu", "generic_shop")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "LaunchUiappWithEntry")
    lu.assertEquals(call.arguments, { "shop_menu", "generic_shop" })
    lu.assertEquals(result, 0)
end

function TestNativesUiApps:test_Launch_lower_cases_the_name_when_entry_is_given()
    self.UiApps.Launch("TRADER", "default")

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { "trader", "default" })
end

function TestNativesUiApps:test_CanLaunch_calls_can_launch_by_hash_when_no_entry()
    self.env.results.CanLaunchUiappByHash = 1

    local canLaunch = self.UiApps.CanLaunch("SHOP_MENU")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "CanLaunchUiappByHash")
    lu.assertEquals(call.arguments, { self.env.joaat("SHOP_MENU") })
    lu.assertIs(canLaunch, true)
end

function TestNativesUiApps:test_CanLaunch_hashes_app_and_entry_when_entry_is_given()
    self.env.results.CanLaunchUiappByHashWithEntry = 0

    local canLaunch = self.UiApps.CanLaunch("SHOP_MENU", "GENERIC_SHOP")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "CanLaunchUiappByHashWithEntry")
    lu.assertEquals(call.arguments, { self.env.joaat("SHOP_MENU"), self.env.joaat("GENERIC_SHOP") })
    lu.assertIs(canLaunch, false)
end

-- ===================================================================
-- Closing
-- ===================================================================

function TestNativesUiApps:test_Close_calls_close_by_name()
    self.UiApps.Close("shop_menu")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "CloseUiapp")
    lu.assertEquals(call.arguments, { "shop_menu" })
end

function TestNativesUiApps:test_CloseImmediate_calls_close_immediate_by_name()
    self.UiApps.CloseImmediate("shop_menu")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "CloseUiappImmediate")
    lu.assertEquals(call.arguments, { "shop_menu" })
end

function TestNativesUiApps:test_Close_lower_cases_the_name()
    self.UiApps.Close("CRAFTING")

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { "crafting" })
end

function TestNativesUiApps:test_CloseImmediate_lower_cases_the_name()
    self.UiApps.CloseImmediate("FAST_TRAVEL_MENU")

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { "fast_travel_menu" })
end

function TestNativesUiApps:test_CloseAll_calls_close_all_without_arguments()
    self.UiApps.CloseAll()

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "CloseAllUiapps")
    lu.assertEquals(call.count, 0)
end

function TestNativesUiApps:test_CloseAllImmediate_calls_close_all_immediate_without_arguments()
    self.UiApps.CloseAllImmediate()

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "CloseAllUiappsImmediate")
    lu.assertEquals(call.count, 0)
end

-- ===================================================================
-- State
-- ===================================================================

function TestNativesUiApps:test_IsRunning_passes_the_name_and_returns_true_when_native_gives_1()
    self.env.results.IsUiappRunning = 1

    local running = self.UiApps.IsRunning("shop_menu")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "IsUiappRunning")
    lu.assertEquals(call.arguments, { "shop_menu" })
    lu.assertIs(running, true)
end

function TestNativesUiApps:test_IsRunning_lower_cases_the_name()
    self.env.results.IsUiappRunning = 1

    local running = self.UiApps.IsRunning("TRANSLATION_OVERLAY")

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { "translation_overlay" })
    lu.assertIs(running, true)
end

function TestNativesUiApps:test_IsRunning_returns_false_when_native_gives_0()
    self.env.results.IsUiappRunning = 0

    local running = self.UiApps.IsRunning("shop_menu")

    lu.assertIs(running, false)
end

function TestNativesUiApps:test_IsAnyRunning_returns_boolean_from_native()
    self.env.results.IsAnyUiappRunning = 1

    local running = self.UiApps.IsAnyRunning()

    lu.assertEquals(Natives.GetLastCall(self.env).name, "IsAnyUiappRunning")
    lu.assertIs(running, true)
end

function TestNativesUiApps:test_IsActive_hashes_the_name_and_returns_boolean()
    self.env.results.IsUiappActiveByHash = 0

    local active = self.UiApps.IsActive("PLAYER_MENU")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "IsUiappActiveByHash")
    lu.assertEquals(call.arguments, { self.env.joaat("PLAYER_MENU") })
    lu.assertIs(active, false)
end

function TestNativesUiApps:test_IsAnyActive_returns_boolean_from_native()
    self.env.results.IsAnyUiappActive = 1

    local active = self.UiApps.IsAnyActive()

    lu.assertEquals(Natives.GetLastCall(self.env).name, "IsAnyUiappActive")
    lu.assertIs(active, true)
end

function TestNativesUiApps:test_IsTransitioning_hashes_the_name_and_returns_boolean()
    self.env.results.IsUiappTransitioningByHash = 1

    local transitioning = self.UiApps.IsTransitioning("SHOP_MENU")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "IsUiappTransitioningByHash")
    lu.assertEquals(call.arguments, { self.env.joaat("SHOP_MENU") })
    lu.assertIs(transitioning, true)
end

function TestNativesUiApps:test_GetCurrentActivity_returns_unsigned_hash_when_native_gives_negative()
    self.env.results.GetUiappCurrentActivityByHash = -1

    local activity = self.UiApps.GetCurrentActivity("ABILITIES")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "GetUiappCurrentActivityByHash")
    lu.assertEquals(call.arguments, { self.env.joaat("ABILITIES") })
    lu.assertEquals(activity, 0xFFFFFFFF)
end

-- ===================================================================
-- Transitions
-- ===================================================================

function TestNativesUiApps:test_RequestTransition_hashes_both_names_and_returns_boolean()
    self.env.results.RequestUiappTransitionByHash = 1

    local requested = self.UiApps.RequestTransition("SHOP_MENU", "NEXT_SCENE")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "RequestUiappTransitionByHash")
    lu.assertEquals(call.arguments, { self.env.joaat("SHOP_MENU"), self.env.joaat("NEXT_SCENE") })
    lu.assertIs(requested, true)
end

os.exit(lu.LuaUnit.run())
