-- Unit tests for native-lib's UILOG natives layer (client/natives/ui_log.lua):
-- each function calls its native with the converted arguments and gives its
-- result back as a Lua value

local lu = require("luaunit")
local Natives = require("support.natives")

TestNativesUiLog = {}

function TestNativesUiLog:setUp()
    self.env = Natives.NewEnvironment()
    self.UiLog = Natives.Load(self.env, "ui_log").UiLog
    self.Util = self.env.NativeLib.Util
end

-- ===================================================================
-- Entries
-- ===================================================================

function TestNativesUiLog:test_IsEntryRegistered_hashes_the_id_when_given_a_name()
    self.env.results.UilogIsEntryRegistered = 1

    local isRegistered = self.UiLog.IsEntryRegistered(3, "CABR01")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogIsEntryRegistered")
    lu.assertEquals(call.arguments, { 3, self.Util.ToHash("CABR01") })
    lu.assertIsTrue(isRegistered)
end

function TestNativesUiLog:test_IsEntryRegistered_returns_false_when_native_gives_zero()
    self.env.results.UilogIsEntryRegistered = 0

    local isRegistered = self.UiLog.IsEntryRegistered(1, 123)

    lu.assertIsFalse(isRegistered)
    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { 1, 123 })
end

function TestNativesUiLog:test_AddEntryHash_passes_floats_and_hashes_when_given_names()
    self.UiLog.AddEntryHash(3, "CABR01", 1, 2, 3, "COL_TH_TITLE", 77, nil)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogAddEntryHash")
    lu.assertEquals(call.arguments[1], 3)
    lu.assertEquals(call.arguments[2], self.Util.ToHash("CABR01"))
    lu.assertEquals(math.type(call.arguments[3]), "float")
    lu.assertEquals(math.type(call.arguments[4]), "float")
    lu.assertEquals(math.type(call.arguments[5]), "float")
    lu.assertEquals(call.arguments[6], self.Util.ToHash("COL_TH_TITLE"))
    lu.assertEquals(call.arguments[7], 77)
    lu.assertEquals(call.arguments[8], 0)
end

function TestNativesUiLog:test_AddEntryHash_passes_flags_when_given()
    self.UiLog.AddEntryHash(1, 5, 0.0, 0.0, 0.0, 6, 7, 4)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.arguments[8], 4)
end

function TestNativesUiLog:test_RemoveEntry_hashes_the_id_when_given_a_name()
    self.UiLog.RemoveEntry(3, "CABR01")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogRemoveEntry")
    lu.assertEquals(call.arguments, { 3, self.Util.ToHash("CABR01") })
end

function TestNativesUiLog:test_SetEntryIconTexture_hashes_texture_and_dictionary()
    self.UiLog.SetEntryIconTexture(3, "CABR01", "TOAST_MEDAL_BRONZE", "HUD_TOASTS")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogSetEntryIconTexture")
    lu.assertEquals(call.arguments, {
        3,
        self.Util.ToHash("CABR01"),
        self.Util.ToHash("TOAST_MEDAL_BRONZE"),
        self.Util.ToHash("HUD_TOASTS"),
    })
end

function TestNativesUiLog:test_SetEntryBriefTexture_keeps_hashes_when_given_numbers()
    self.UiLog.SetEntryBriefTexture(8, 10, 11, 12)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogSetEntryBriefTexture")
    lu.assertEquals(call.arguments, { 8, 10, 11, 12 })
end

function TestNativesUiLog:test_UpdateEntrySubheader_passes_the_text()
    self.UiLog.UpdateEntrySubheader(3, "CABR01", "3 of 12 Found")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogUpdateEntrySubheader")
    lu.assertEquals(call.arguments, { 3, self.Util.ToHash("CABR01"), "3 of 12 Found" })
end

function TestNativesUiLog:test_UpdateEntryProgressText_invokes_the_hash_with_hashed_id()
    self.UiLog.UpdateEntryProgressText(7, "STEW", "2 of 4")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x763637F9B838B0A7)
    lu.assertEquals(call.arguments, { 7, self.Util.ToHash("STEW"), "2 of 4" })
end

function TestNativesUiLog:test_SetEntryPinned_passes_a_boolean()
    self.UiLog.SetEntryPinned(3, 55, true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogSetEntryPinned")
    lu.assertEquals(call.arguments, { 3, 55, true })
end

function TestNativesUiLog:test_SetEntryPinned_passes_false_when_nil()
    self.UiLog.SetEntryPinned(3, 55, nil)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { 3, 55, false })
end

-- ===================================================================
-- State & Rating
-- ===================================================================

function TestNativesUiLog:test_MarkMissionCompleted_hashes_the_id()
    self.UiLog.MarkMissionCompleted("CABR01")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogMarkMissionCompleted")
    lu.assertEquals(call.arguments, { self.Util.ToHash("CABR01") })
end

function TestNativesUiLog:test_MarkEntryAvailability_passes_state_and_empty_reason_by_default()
    self.UiLog.MarkEntryAvailability(1, "M1", 2)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogMarkEntryAvailability")
    lu.assertEquals(call.arguments, { 1, self.Util.ToHash("M1"), 2, "" })
end

function TestNativesUiLog:test_MarkEntryAvailability_passes_the_reason_when_given()
    self.UiLog.MarkEntryAvailability(1, 9, 1, "why")

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { 1, 9, 1, "why" })
end

function TestNativesUiLog:test_SetDisplayCompletionRating_passes_a_boolean()
    self.UiLog.SetDisplayCompletionRating(10, "M1", true)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogSetDisplayCompletionRating")
    lu.assertEquals(call.arguments, { 10, self.Util.ToHash("M1"), true })
end

-- ===================================================================
-- Objectives
-- ===================================================================

function TestNativesUiLog:test_AddOrUpdateObjective_hashes_ids_and_passes_booleans()
    self.UiLog.AddOrUpdateObjective(3, "CABR01", "OBJ_1", "text", true, true, false)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogAddOrUpdateObjective")
    lu.assertEquals(call.arguments, {
        3,
        self.Util.ToHash("CABR01"),
        self.Util.ToHash("OBJ_1"),
        "text",
        true,
        true,
        false,
    })
end

function TestNativesUiLog:test_AddOrUpdateObjective_passes_zero_when_objective_id_is_nil()
    self.UiLog.AddOrUpdateObjective(7, 5, nil, "header", false, nil, nil)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, {
        7,
        5,
        0,
        "header",
        false,
        false,
        false,
    })
end

-- ===================================================================
-- Cached Objective
-- ===================================================================

function TestNativesUiLog:test_SetCachedObjective_passes_the_text()
    self.UiLog.SetCachedObjective("Go north")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogSetCachedObjective")
    lu.assertEquals(call.arguments, { "Go north" })
end

function TestNativesUiLog:test_ClearCachedObjective_calls_the_native()
    self.UiLog.ClearCachedObjective()

    lu.assertEquals(Natives.GetLastCall(self.env).name, "UilogClearCachedObjective")
end

function TestNativesUiLog:test_GetCachedObjective_returns_the_native_text()
    self.env.results.UilogGetCachedObjective = "Go north"

    local text = self.UiLog.GetCachedObjective()

    lu.assertEquals(text, "Go north")
    lu.assertEquals(Natives.GetLastCall(self.env).name, "UilogGetCachedObjective")
end

function TestNativesUiLog:test_HasDisplayedCachedObjective_returns_true_when_native_gives_one()
    self.env.results.UilogHasDisplayedCachedObjective = 1

    local hasDisplayed = self.UiLog.HasDisplayedCachedObjective()

    lu.assertIsTrue(hasDisplayed)
end

function TestNativesUiLog:test_HasDisplayedCachedObjective_returns_false_when_native_gives_zero()
    self.env.results.UilogHasDisplayedCachedObjective = 0

    local hasDisplayed = self.UiLog.HasDisplayedCachedObjective()

    lu.assertIsFalse(hasDisplayed)
end

function TestNativesUiLog:test_SetHasDisplayedCachedObjective_calls_the_native()
    self.UiLog.SetHasDisplayedCachedObjective()

    lu.assertEquals(Natives.GetLastCall(self.env).name, "UilogSetHasDisplayedCachedObjective")
end

function TestNativesUiLog:test_ClearHasDisplayedCachedObjective_calls_the_native()
    self.UiLog.ClearHasDisplayedCachedObjective()

    lu.assertEquals(Natives.GetLastCall(self.env).name, "UilogClearHasDisplayedCachedObjective")
end

-- ===================================================================
-- Details & Notifications
-- ===================================================================

function TestNativesUiLog:test_SetPendingDetailsId_hashes_the_id()
    self.UiLog.SetPendingDetailsId(1, "CABR01")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogSetPendingDetailsId")
    lu.assertEquals(call.arguments, { 1, self.Util.ToHash("CABR01") })
end

function TestNativesUiLog:test_PostNotification_passes_the_buffer_of_the_view()
    local view = self.env.NativeLib.DataView.ArrayBuffer(48)
    view:SetInt32(32, 1)

    self.UiLog.PostNotification(view)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x49E58FE6EF40B987)
    lu.assertEquals(call.count, 1)
    lu.assertEquals(call.arguments[1], view:Buffer())
end

-- ===================================================================
-- Total Take
-- ===================================================================

function TestNativesUiLog:test_AddTotalTakeEntry_hashes_texture_dictionary_and_style()
    self.UiLog.AddTotalTakeEntry("HEADSHOT_ARTHUR", 1997120069, "header", "body", "KTOTALTAKEENTRYNORMAL")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogAddTotalTakeEntry")
    lu.assertEquals(call.arguments, {
        self.Util.ToHash("HEADSHOT_ARTHUR"),
        1997120069,
        "header",
        "body",
        self.Util.ToHash("KTOTALTAKEENTRYNORMAL"),
    })
end

function TestNativesUiLog:test_SetTotalTakeSummary_passes_both_lines()
    self.UiLog.SetTotalTakeSummary("Total Take", "Total Gang Savings")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UilogSetTotalTakeSummary")
    lu.assertEquals(call.arguments, { "Total Take", "Total Gang Savings" })
end

os.exit(lu.LuaUnit.run())
