-- Unit tests for native-lib's UIPROMPT natives layer
-- (client/natives/ui_prompt.lua): each function calls its native with the
-- converted arguments and gives its result back as a Lua value

local lu = require("luaunit")
local Natives = require("support.natives")

TestNativesUiPrompt = {}

-- The prompt handle the tests pass
local PROMPT <const> = 5

function TestNativesUiPrompt:setUp()
    self.env = Natives.NewEnvironment()
    self.UiPrompt = Natives.Load(self.env, "ui_prompt").UiPrompt
    self.Util = self.env.NativeLib.Util
end

--- Gets the last native call.
---@return table call { name, arguments, count }
function TestNativesUiPrompt:LastCall()
    return Natives.GetLastCall(self.env)
end

-- ===================================================================
-- Calls that pass their arguments on
-- ===================================================================

--- Marks an expected argument that is the hash of a name.
---@param name string The name.
---@return table marker
local function hash(name)
    return { hash = name }
end

-- Each entry: the function, its arguments, the native called by name and the
-- arguments that native gets

local PASS_ON <const> = {
    { "RegisterEnd", { PROMPT }, "UiPromptRegisterEnd", { PROMPT } },
    { "Delete", { PROMPT }, "UiPromptDelete", { PROMPT } },
    {
        "SetControlAction",
        { PROMPT, "INPUT_CONTEXT_A" },
        "UiPromptSetControlAction",
        { PROMPT, hash("INPUT_CONTEXT_A") },
    },
    { "SetControlAction", { PROMPT, 77 }, "UiPromptSetControlAction", { PROMPT, 77 } },
    {
        "SetAllowedAction",
        { PROMPT, "INPUT_MOVE_UD" },
        "UiPromptSetAllowedAction",
        { PROMPT, hash("INPUT_MOVE_UD") },
    },
    { "SetText", { PROMPT, "varstring" }, "UiPromptSetText", { PROMPT, "varstring" } },
    {
        "SetTag",
        { PROMPT, "SHOP_BUY_PROMPT_TAG" },
        "UiPromptSetTag",
        { PROMPT, "SHOP_BUY_PROMPT_TAG" },
    },
    { "SetPriority", { PROMPT, 3 }, "UiPromptSetPriority", { PROMPT, 3 } },
    { "SetTransportMode", { PROMPT, 1 }, "UiPromptSetTransportMode", { PROMPT, 1 } },
    { "SetType", { PROMPT, 0 }, "UiPromptSetType", { PROMPT, 0 } },
    { "SetAttribute", { PROMPT, 18, true }, "UiPromptSetAttribute", { PROMPT, 18, true } },
    { "SetVisible", { PROMPT, false }, "UiPromptSetVisible", { PROMPT, false } },
    { "SetEnabled", { PROMPT, true }, "UiPromptSetEnabled", { PROMPT, true } },
    {
        "SetUrgentPulsingEnabled",
        { PROMPT, true },
        "UiPromptSetUrgentPulsingEnabled",
        { PROMPT, true },
    },
    { "RestartModes", { PROMPT }, "UiPromptRestartModes", { PROMPT } },
    { "SetManualResolved", { PROMPT, 1 }, "UiPromptSetManualResolved", { PROMPT, 1 } },
    { "SetOrderingAsInputType", { PROMPT, 1 }, "UiPromptSetOrderingAsInputType", { PROMPT, 1 } },
    { "SetStandardMode", { PROMPT, true }, "UiPromptSetStandardMode", { PROMPT, true } },
    { "SetPressedTimedMode", { PROMPT, 800 }, "UiPromptSetPressedTimedMode", { PROMPT, 800 } },
    { "SetHoldMode", { PROMPT, 570 }, "UiPromptSetHoldMode", { PROMPT, 570 } },
    {
        "SetStandardizedHoldMode",
        { PROMPT, "MEDIUM_TIMED_EVENT" },
        "UiPromptSetStandardizedHoldMode",
        { PROMPT, hash("MEDIUM_TIMED_EVENT") },
    },
    { "SetHoldIndefinitelyMode", { PROMPT }, "UiPromptSetHoldIndefinitelyMode", { PROMPT } },
    { "SetMashMode", { PROMPT, 10 }, "UiPromptSetMashMode", { PROMPT, 10 } },
    { "SetMashIndefinitelyMode", { PROMPT }, "UiPromptSetMashIndefinitelyMode", { PROMPT } },
    {
        "SetMashAutoFillMode",
        { PROMPT, 4000, 10 },
        "UiPromptSetMashAutoFillMode",
        { PROMPT, 4000, 10 },
    },
    {
        "SetMashWithResistanceMode",
        { PROMPT, 10, 4, 0 },
        "UiPromptSetMashWithResistanceMode",
        { PROMPT, 10, 4.0, 0.0 },
    },
    {
        "SetMashWithResistanceCanFailMode",
        { PROMPT, 10, 7, 1 },
        "UiPromptSetMashWithResistanceCanFailMode",
        { PROMPT, 10, 7.0, 1.0 },
    },
    {
        "SetMashManualMode",
        { PROMPT, 1, 2, 0, 0 },
        "UiPromptSetMashManualMode",
        { PROMPT, 1.0, 2.0, 0.0, 0 },
    },
    {
        "SetMashManualCanFailMode",
        { PROMPT, 1, 2, 0, 0 },
        "UiPromptSetMashManualCanFailMode",
        { PROMPT, 1.0, 2.0, 0.0, 0 },
    },
    {
        "SetMashManualModeIncreasePerPress",
        { PROMPT, 1 },
        "UiPromptSetMashManualModeIncreasePerPress",
        { PROMPT, 1.0 },
    },
    {
        "SetMashManualModeDecaySpeed",
        { PROMPT, 1 },
        "UiPromptSetMashManualModeDecaySpeed",
        { PROMPT, 1.0 },
    },
    {
        "SetMashManualModePressedGrowthSpeed",
        { PROMPT, 1 },
        "UiPromptSetMashManualModePressedGrowthSpeed",
        { PROMPT, 1.0 },
    },
    { "SetRotateMode", { PROMPT, 1, true }, "UiPromptSetRotateMode", { PROMPT, 1.0, true } },
    { "SetTargetMode", { PROMPT, 1, 2, 0 }, "UiPromptSetTargetMode", { PROMPT, 1.0, 2.0, 0 } },
    {
        "SetTargetModeTarget",
        { PROMPT, 1, 2 },
        "UiPromptSetTargetModeTarget",
        { PROMPT, 1.0, 2.0 },
    },
    { "SetTargetModeProgress", { PROMPT, 1 }, "UiPromptSetTargetModeProgress", { PROMPT, 1.0 } },
    { "SetBeatMode", { PROMPT, true }, "UiPromptSetBeatMode", { PROMPT, true } },
    { "SetBeatModeGrayedOut", { PROMPT, 1 }, "UiPromptSetBeatModeGrayedOut", { PROMPT, 1 } },
    { "SetSpinnerSpeed", { PROMPT, 2 }, "UiPromptSetSpinnerSpeed", { PROMPT, 2 } },
    { "SetSpinnerPosition", { PROMPT, 2 }, "UiPromptSetSpinnerPosition", { PROMPT, 2 } },
    { "ContextSetVolume", { PROMPT, 9 }, "UiPromptContextSetVolume", { PROMPT, 9 } },
    {
        "ContextSetPoint",
        { PROMPT, 1, 2, 3 },
        "UiPromptContextSetPoint",
        { PROMPT, 1.0, 2.0, 3.0 },
    },
    { "ContextSetRadius", { PROMPT, 2 }, "UiPromptContextSetRadius", { PROMPT, 2.0 } },
    { "SetGroup", { PROMPT, "GROUP", 2 }, "UiPromptSetGroup", { PROMPT, hash("GROUP"), 2 } },
    { "SetGroup", { PROMPT, 1234 }, "UiPromptSetGroup", { PROMPT, 1234, 0 } },
    { "RemoveGroup", { PROMPT }, "UiPromptRemoveGroup", { PROMPT, 0 } },
    { "RemoveGroup", { PROMPT, 1 }, "UiPromptRemoveGroup", { PROMPT, 1 } },
    { "AddGroupLink", { 1, PROMPT, 2 }, "UiPromptAddGroupLink", { 1, PROMPT, 2 } },
    { "AddGroupReturnLink", { 1, PROMPT }, "UiPromptAddGroupReturnLink", { 1, PROMPT } },
    { "EnablePromptTypeThisFrame", { 0 }, "UiPromptEnablePromptTypeThisFrame", { 0 } },
    { "DisablePromptTypeThisFrame", { 6 }, "UiPromptDisablePromptTypeThisFrame", { 6 } },
    { "DisablePromptsThisFrame", {}, "UiPromptDisablePromptsThisFrame", {} },
    { "FilterClear", {}, "UiPromptFilterClear", {} },
    { "SetPromptPriorityPreference", { 42 }, "UiPromptSetPromptPriorityPreference", { 42 } },
    { "ClearPromptPriorityPreference", {}, "UiPromptClearPromptPriorityPreference", {} },
    { "ClearHorizontalOrientation", { 3 }, "UiPromptClearHorizontalOrientation", { 3 } },
}

--- Replaces the hash markers in expected arguments with the hashes.
---@param expected table The expected arguments.
---@return table arguments
function TestNativesUiPrompt:Resolve(expected)
    local resolved = {}
    for index, value in ipairs(expected) do
        resolved[index] = type(value) == "table" and self.Util.ToHash(value.hash) or value
    end

    return resolved
end

function TestNativesUiPrompt:test_each_function_calls_its_native_with_converted_arguments()
    for _, case in ipairs(PASS_ON) do
        local name, arguments, native, expected = table.unpack(case)

        self.UiPrompt[name](table.unpack(arguments))

        local call = self:LastCall()
        lu.assertEquals(call.name, native, name)
        lu.assertEquals(call.arguments, self:Resolve(expected), name)
        for index, value in ipairs(expected) do
            if math.type(value) == "float" then
                lu.assertEquals(math.type(call.arguments[index]), "float", name .. " argument " .. index)
            end
        end
    end
end

-- ===================================================================
-- Calls that give a Lua value back
-- ===================================================================

-- Each entry: the function, its arguments, the native called by name and the
-- arguments that native gets. Every one is tried with a native result of 1 and 0
local BOOLEANS <const> = {
    { "IsValid", { PROMPT }, "UiPromptIsValid", { PROMPT } },
    { "IsActive", { PROMPT }, "UiPromptIsActive", { PROMPT } },
    { "IsEnabled", { PROMPT }, "UiPromptIsEnabled", { PROMPT } },
    { "GetUrgentPulsingEnabled", { PROMPT }, "UiPromptGetUrgentPulsingEnabled", { PROMPT } },
    { "HasStandardModeCompleted", { PROMPT }, "UiPromptHasStandardModeCompleted", { PROMPT, 0 } },
    {
        "HasPressedTimedModeCompleted",
        { PROMPT },
        "UiPromptHasPressedTimedModeCompleted",
        { PROMPT },
    },
    { "HasPressedTimedModeFailed", { PROMPT }, "UiPromptHasPressedTimedModeFailed", { PROMPT } },
    { "HasHoldAutoFillMode", { PROMPT }, "UiPromptHasHoldAutoFillMode", { PROMPT } },
    { "HasHoldMode", { PROMPT }, "UiPromptHasHoldMode", { PROMPT } },
    { "IsHoldModeRunning", { PROMPT }, "UiPromptIsHoldModeRunning", { PROMPT } },
    { "HasHoldModeCompleted", { PROMPT }, "UiPromptHasHoldModeCompleted", { PROMPT } },
    { "HasManualMashMode", { PROMPT }, "UiPromptHasManualMashMode", { PROMPT } },
    { "HasMashMode", { PROMPT }, "UiPromptHasMashMode", { PROMPT } },
    { "HasMashModeJustPressed", { PROMPT }, "UiPromptHasMashModeJustPressed", { PROMPT } },
    { "HasMashModeCompleted", { PROMPT }, "UiPromptHasMashModeCompleted", { PROMPT } },
    { "HasMashModeFailed", { PROMPT }, "UiPromptHasMashModeFailed", { PROMPT } },
    {
        "WasBeatModePressedInTimeWindow",
        { PROMPT },
        "UiPromptWasBeatModePressedInTimeWindow",
        { PROMPT },
    },
    { "IsPressed", { PROMPT }, "UiPromptIsPressed", { PROMPT } },
    { "IsJustPressed", { PROMPT }, "UiPromptIsJustPressed", { PROMPT } },
    { "IsJustReleased", { PROMPT }, "UiPromptIsJustReleased", { PROMPT } },
    { "IsReleased", { PROMPT }, "UiPromptIsReleased", { PROMPT } },
    {
        "IsControlActionActive",
        { "INPUT_CONTEXT_A" },
        "UiPromptIsControlActionActive",
        { hash("INPUT_CONTEXT_A") },
    },
    { "DoesAmbientGroupExist", { "GROUP" }, "UiPromptDoesAmbientGroupExist", { hash("GROUP") } },
}

function TestNativesUiPrompt:test_each_check_gives_a_real_boolean()
    for _, case in ipairs(BOOLEANS) do
        local name, arguments, native, expected = table.unpack(case)

        self.env.results[native] = 1
        lu.assertIsTrue(self.UiPrompt[name](table.unpack(arguments)), name)
        lu.assertEquals(self:LastCall().arguments, self:Resolve(expected), name)

        self.env.results[native] = 0
        lu.assertIsFalse(self.UiPrompt[name](table.unpack(arguments)), name)

        self.env.results[native] = true
        lu.assertIsTrue(self.UiPrompt[name](table.unpack(arguments)), name)
    end
end

-- Each entry: the function, its arguments, the native and the arguments it gets;
-- the result comes back as it is
local VALUES <const> = {
    { "GetProgress", { PROMPT }, "UiPromptGetProgress", { PROMPT }, 0.25 },
    { "GetMashModeProgress", { PROMPT }, "UiPromptGetMashModeProgress", { PROMPT }, 0.5 },
    { "GetGroupIdForTargetEntity", { 88 }, "UiPromptGetGroupIdForTargetEntity", { 88 }, 123 },
    { "GetGroupIdForScenarioPoint", { 1, 2 }, "UiPromptGetGroupIdForScenarioPoint", { 1, 2 }, 456 },
    { "GetGroupActivePage", { "GROUP" }, "UiPromptGetGroupActivePage", { hash("GROUP") }, 2 },
    { "RegisterBegin", {}, "UiPromptRegisterBegin", {}, 7 },
    { "SetRegisterHorizontalOrientation", {}, "UiPromptSetRegisterHorizontalOrientation", {}, 4 },
}

function TestNativesUiPrompt:test_each_read_gives_the_natives_result()
    for _, case in ipairs(VALUES) do
        local name, arguments, native, expected, result = table.unpack(case)
        self.env.results[native] = result

        lu.assertEquals(self.UiPrompt[name](table.unpack(arguments)), result, name)
        lu.assertEquals(self:LastCall().name, native, name)
        lu.assertEquals(self:LastCall().arguments, self:Resolve(expected), name)
    end
end

-- ===================================================================
-- Special cases
-- ===================================================================

function TestNativesUiPrompt:test_Create_passes_the_defaults_the_scripts_pass()
    self.env.results.UiPromptCreate = 9

    local prompt = self.UiPrompt.Create("INPUT_CONTEXT_A", "label")

    lu.assertEquals(prompt, 9)
    lu.assertEquals(self:LastCall().name, "UiPromptCreate")
    lu.assertEquals(self:LastCall().arguments, {
        self.Util.ToHash("INPUT_CONTEXT_A"),
        "label",
        0,
        0,
        0,
        -1,
    })
end

function TestNativesUiPrompt:test_Create_passes_the_unknown_arguments_given()
    self.UiPrompt.Create(77, "label", 1, 2, 3, 4)

    lu.assertEquals(self:LastCall().arguments, { 77, "label", 1, 2, 3, 4 })
end

function TestNativesUiPrompt:test_HasStandardModeCompleted_sends_zero_as_the_control_index_by_default()
    self.UiPrompt.HasStandardModeCompleted(PROMPT)

    lu.assertEquals(self:LastCall().count, 2)
    lu.assertEquals(self:LastCall().arguments[2], 0)
end

function TestNativesUiPrompt:test_HasStandardModeCompleted_passes_the_control_index()
    self.UiPrompt.HasStandardModeCompleted(PROMPT, 1)

    lu.assertEquals(self:LastCall().arguments, { PROMPT, 1 })
end

function TestNativesUiPrompt:test_SetHoldAutoFillMode_calls_the_native_by_hash()
    self.UiPrompt.SetHoldAutoFillMode(PROMPT, 4000, 570)

    lu.assertEquals(self:LastCall().name, 0x3CE932E737C145D6)
    lu.assertEquals(self:LastCall().arguments, { PROMPT, 4000, 570 })
end

function TestNativesUiPrompt:test_SetHoldAutoFillWithDecayMode_calls_the_native_by_hash()
    self.UiPrompt.SetHoldAutoFillWithDecayMode(PROMPT, 4000, 570)

    lu.assertEquals(self:LastCall().name, 0xA3F2149AA24F3D8E)
    lu.assertEquals(self:LastCall().arguments, { PROMPT, 4000, 570 })
end

function TestNativesUiPrompt:test_SetActiveGroupThisFrame_calls_the_native_by_hash_with_its_defaults()
    self.UiPrompt.SetActiveGroupThisFrame("GROUP", "title")

    local call = self:LastCall()
    lu.assertEquals(call.name, 0xC65A45D4453C2627)
    lu.assertEquals(call.arguments, { self.Util.ToHash("GROUP"), "title", 1, 0, 0, 0 })
end

function TestNativesUiPrompt:test_SetActiveGroupThisFrame_passes_tabs_and_the_prompt()
    self.UiPrompt.SetActiveGroupThisFrame(1234, "title", 3, 2, 4, PROMPT)

    lu.assertEquals(self:LastCall().arguments, { 1234, "title", 3, 2, 4, PROMPT })
end

function TestNativesUiPrompt:test_SetAmbientGroupThisFrame_calls_the_native_by_hash_with_a_float_radius()
    self.UiPrompt.SetAmbientGroupThisFrame(88, 3, 0, 1, "GROUP", "title", 2)

    local call = self:LastCall()
    lu.assertEquals(call.name, 0x315C81D760609108)
    lu.assertEquals(call.arguments, { 88, 3.0, 0, 1, self.Util.ToHash("GROUP"), "title", 2 })
    lu.assertEquals(math.type(call.arguments[2]), "float")
end

function TestNativesUiPrompt:test_RegisterInteractionLockonPrompt_passes_the_scripts_defaults()
    self.env.results.RegisterInteractionLockonPrompt = 1

    local registered = self.UiPrompt.RegisterInteractionLockonPrompt(88, "INTERACT_LOCKON", 2)

    lu.assertIsTrue(registered)
    lu.assertEquals(self:LastCall().name, "RegisterInteractionLockonPrompt")
    lu.assertEquals(self:LastCall().arguments, {
        88,
        "INTERACT_LOCKON",
        2.0,
        0.0,
        0,
        0.0,
        0.0,
        0,
        false,
        -1,
    })
end

function TestNativesUiPrompt:test_RegisterInteractionLockonPrompt_passes_the_unknown_arguments_given()
    self.env.results.RegisterInteractionLockonPrompt = 0

    local registered = self.UiPrompt.RegisterInteractionLockonPrompt(88, "INTERACT_LOCKON", 2, 1, 2, 3, 4, 5, true, 6)

    lu.assertIsFalse(registered)
    lu.assertEquals(self:LastCall().arguments, {
        88,
        "INTERACT_LOCKON",
        2.0,
        1.0,
        2,
        3.0,
        4.0,
        5,
        true,
        6,
    })
end

function TestNativesUiPrompt:test_UnregisterInteractionLockonPrompt_passes_the_entity()
    self.UiPrompt.UnregisterInteractionLockonPrompt(88)

    lu.assertEquals(self:LastCall().name, "UnregisterInteractionLockonPrompt")
    lu.assertEquals(self:LastCall().arguments, { 88 })
end

function TestNativesUiPrompt:test_the_constants_name_the_values_the_scripts_pass()
    lu.assertEquals(self.UiPrompt.TRANSPORT_MODE, { ANY = 0, ON_FOOT = 1, IN_VEHICLE = 2 })
    lu.assertEquals(self.UiPrompt.ATTRIBUTE.NO_GROUP_CHECK, 17)
    lu.assertEquals(self.UiPrompt.ATTRIBUTE.DEFAULT, 18)
    lu.assertEquals(self.UiPrompt.ATTRIBUTE.NO_BUTTON_RELEASE_CHECK, 10)
    lu.assertEquals(self.UiPrompt.ATTRIBUTE.HOLD_AUTO_FILL, 24)
    lu.assertEquals(self.UiPrompt.TYPE.DEFAULT, 0)
    lu.assertEquals(self.UiPrompt.HOLD_TYPE.MEDIUM_TIMED_EVENT, "MEDIUM_TIMED_EVENT")
end

function TestNativesUiPrompt:test_every_native_of_the_prompt_family_is_wrapped()
    local wrapped = 0
    for name, value in pairs(self.UiPrompt) do
        if type(value) == "function" then
            wrapped = wrapped + 1
        else
            lu.assertEquals(type(value), "table", name)
        end
    end

    -- One function per native of the family: 88 UIPROMPT natives and the two lockon
    -- natives
    lu.assertEquals(wrapped, 90)
end

os.exit(lu.LuaUnit.run())
