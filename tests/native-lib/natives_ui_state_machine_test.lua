-- Unit tests for native-lib's UI state machine natives
-- (client/natives/ui_state_machine.lua): which native each function calls and
-- with which converted arguments

local lu = require("luaunit")
local Natives = require("support.natives")

TestNativesUiStateMachine = {}

function TestNativesUiStateMachine:setUp()
    self.env = Natives.NewEnvironment()
    self.UiStateMachine = Natives.Load(self.env, "ui_state_machine").UiStateMachine
end

-- ===================================================================
-- Flow Blocks
-- ===================================================================

function TestNativesUiStateMachine:test_RequestFlowBlock_hashes_the_name_and_returns_the_handle()
    self.env.results.UiflowblockRequest = 77

    local block = self.UiStateMachine.RequestFlowBlock("SHOP_BROWSING_MAIN_FLOW")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiflowblockRequest")
    lu.assertEquals(call.arguments, { self.env.joaat("SHOP_BROWSING_MAIN_FLOW") })
    lu.assertEquals(block, 77)
end

function TestNativesUiStateMachine:test_RequestFlowBlock_passes_hash_unchanged_when_name_is_a_number()
    self.UiStateMachine.RequestFlowBlock(-119209833)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { -119209833 })
end

function TestNativesUiStateMachine:test_IsFlowBlockLoaded_returns_true_when_native_gives_1()
    self.env.results.UiflowblockIsLoaded = 1

    local loaded = self.UiStateMachine.IsFlowBlockLoaded(77)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiflowblockIsLoaded")
    lu.assertEquals(call.arguments, { 77 })
    lu.assertIs(loaded, true)
end

function TestNativesUiStateMachine:test_IsFlowBlockLoaded_returns_false_when_native_gives_0()
    self.env.results.UiflowblockIsLoaded = 0

    local loaded = self.UiStateMachine.IsFlowBlockLoaded(77)

    lu.assertIs(loaded, false)
end

function TestNativesUiStateMachine:test_EnterFlowBlock_hashes_the_entry_and_returns_boolean()
    self.env.results.UiflowblockEnter = 1

    local entered = self.UiStateMachine.EnterFlowBlock(77, "DEFAULT_CATALOG")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiflowblockEnter")
    lu.assertEquals(call.arguments, { 77, self.env.joaat("DEFAULT_CATALOG") })
    lu.assertIs(entered, true)
end

function TestNativesUiStateMachine:test_EnterFlowBlock_passes_zero_when_entry_is_nil()
    self.UiStateMachine.EnterFlowBlock(77, nil)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { 77, 0 })
end

function TestNativesUiStateMachine:test_ReleaseFlowBlock_invokes_release_with_an_initialized_pointer()
    self.UiStateMachine.ReleaseFlowBlock(77)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xF320A77DD5F781DF)
    lu.assertEquals(call.arguments, { { pointer = "int", value = 77 } })
end

-- ===================================================================
-- State Machines
-- ===================================================================

function TestNativesUiStateMachine:test_CreateStateMachine_hashes_the_name_and_passes_the_block()
    self.env.results.UiStateMachineCreate = 1

    local created = self.UiStateMachine.CreateStateMachine("ABILITIES", 77)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStateMachineCreate")
    lu.assertEquals(call.arguments, { self.env.joaat("ABILITIES"), 77 })
    lu.assertIs(created, true)
end

function TestNativesUiStateMachine:test_IsStateMachineCreated_hashes_the_name_and_returns_boolean()
    self.env.results.UiStateMachineExists = 0

    local exists = self.UiStateMachine.IsStateMachineCreated(1546991729)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStateMachineExists")
    lu.assertEquals(call.arguments, { 1546991729 })
    lu.assertIs(exists, false)
end

function TestNativesUiStateMachine:test_DestroyStateMachine_hashes_the_name()
    self.UiStateMachine.DestroyStateMachine("ABILITIES")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStateMachineDestroy")
    lu.assertEquals(call.arguments, { self.env.joaat("ABILITIES") })
end

-- ===================================================================
-- Transitions & Exit
-- ===================================================================

function TestNativesUiStateMachine:test_CanRequestTransition_hashes_the_name_and_returns_boolean()
    self.env.results.UiStateMachineCanRequestTransition = 1

    local canRequest = self.UiStateMachine.CanRequestTransition("SATCHEL")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStateMachineCanRequestTransition")
    lu.assertEquals(call.arguments, { self.env.joaat("SATCHEL") })
    lu.assertIs(canRequest, true)
end

function TestNativesUiStateMachine:test_RequestTransition_hashes_both_names_and_returns_nothing()
    self.env.results.UiStateMachineRequestTransition = 1

    local result = self.UiStateMachine.RequestTransition("SATCHEL", "TO_FOLDER")

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStateMachineRequestTransition")
    lu.assertEquals(call.arguments, { self.env.joaat("SATCHEL"), self.env.joaat("TO_FOLDER") })
    lu.assertNil(result)
end

function TestNativesUiStateMachine:test_RequestStateMachineExit_passes_zero_flags_when_none_given()
    self.UiStateMachine.RequestStateMachineExit(1546991729)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStateMachineRequestExit")
    lu.assertEquals(call.arguments, { 1546991729, 0 })
end

function TestNativesUiStateMachine:test_RequestStateMachineExit_passes_flags_when_given()
    self.UiStateMachine.RequestStateMachineExit("ABILITIES", 2)

    lu.assertEquals(Natives.GetLastCall(self.env).arguments, { self.env.joaat("ABILITIES"), 2 })
end

function TestNativesUiStateMachine:test_IsExiting_returns_true_when_native_gives_1()
    self.env.results.UiStateMachineIsExited = 1

    local stillExiting = self.UiStateMachine.IsExiting(1546991729)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "UiStateMachineIsExited")
    lu.assertEquals(call.arguments, { 1546991729 })
    lu.assertIs(stillExiting, true)
end

function TestNativesUiStateMachine:test_IsExiting_returns_false_when_native_gives_0()
    self.env.results.UiStateMachineIsExited = 0

    local stillExiting = self.UiStateMachine.IsExiting(1546991729)

    lu.assertIs(stillExiting, false)
end

os.exit(lu.LuaUnit.run())
