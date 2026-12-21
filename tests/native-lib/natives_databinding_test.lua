-- Unit tests for native-lib's DATABINDING natives layer
-- (client/natives/databinding.lua): each function calls its native, by global
-- name or hash, with converted arguments and gives back Lua values

local lu = require("luaunit")
local Natives = require("support.natives")

--- Sets up the layer in a recording environment for every test table below.
---@param test table The test table.
local function setUpLayer(test)
    test.env = Natives.NewEnvironment()
    test.Databinding = Natives.Load(test.env, "databinding").Databinding
end

--- Asserts the last call's native and arguments, the arguments without the
--- result marker a hash call ends with.
---@param test table The test table.
---@param name string|integer The native's global name or hash.
---@param arguments table The arguments expected.
local function assertCall(test, name, arguments)
    local call = Natives.GetLastCall(test.env)

    lu.assertEquals(call.name, name)
    lu.assertEquals(call.arguments, arguments)
end

local INTEGER <const> = { result = "integer" }
local STRING <const> = { result = "string" }

-- ===================================================================
-- Containers & Lookup
-- ===================================================================

TestNativesDatabindingContainers = {}

function TestNativesDatabindingContainers:setUp()
    setUpLayer(self)
end

function TestNativesDatabindingContainers:test_GetDataContainerFromPath_returns_entry_when_called()
    self.env.results.DatabindingGetDataContainerFromPath = 12

    local entry = self.Databinding.GetDataContainerFromPath("satchel_menu_items")

    lu.assertEquals(entry, 12)
    assertCall(self, "DatabindingGetDataContainerFromPath", { "satchel_menu_items" })
end

function TestNativesDatabindingContainers:test_GetDataContainerFromChildIndex_passes_list_and_index_when_called()
    self.env.results.DatabindingGetDataContainerFromChildIndex = 31

    local entry = self.Databinding.GetDataContainerFromChildIndex(7, 2)

    lu.assertEquals(entry, 31)
    assertCall(self, "DatabindingGetDataContainerFromChildIndex", { 7, 2 })
end

function TestNativesDatabindingContainers:test_AddDataContainerFromPath_passes_path_and_name_when_called()
    self.env.results.DatabindingAddDataContainerFromPath = 5

    local entry = self.Databinding.AddDataContainerFromPath("", "Root")

    lu.assertEquals(entry, 5)
    assertCall(self, "DatabindingAddDataContainerFromPath", { "", "Root" })
end

function TestNativesDatabindingContainers:test_AddDataContainer_passes_parent_and_name_when_called()
    self.env.results.DatabindingAddDataContainer = 6

    local entry = self.Databinding.AddDataContainer(5, "Row")

    lu.assertEquals(entry, 6)
    assertCall(self, "DatabindingAddDataContainer", { 5, "Row" })
end

function TestNativesDatabindingContainers:test_RemoveDataEntry_passes_entry_when_called()
    self.Databinding.RemoveDataEntry(9)

    assertCall(self, "DatabindingRemoveDataEntry", { 9 })
end

function TestNativesDatabindingContainers:test_IsEntryValid_returns_true_when_native_gives_one()
    self.env.results.DatabindingIsEntryValid = 1

    local isValid = self.Databinding.IsEntryValid(4)

    lu.assertIs(isValid, true)
    assertCall(self, "DatabindingIsEntryValid", { 4 })
end

function TestNativesDatabindingContainers:test_IsEntryValid_returns_false_when_native_gives_zero()
    self.env.results.DatabindingIsEntryValid = 0

    local isValid = self.Databinding.IsEntryValid(4)

    lu.assertIs(isValid, false)
end

-- ===================================================================
-- Fields
-- ===================================================================

TestNativesDatabindingFields = {}

function TestNativesDatabindingFields:setUp()
    setUpLayer(self)
end

function TestNativesDatabindingFields:test_AddDataBoolFromPath_passes_boolean_when_called()
    self.env.results.DatabindingAddDataBoolFromPath = 3

    local entry = self.Databinding.AddDataBoolFromPath("", "Visible", true)

    lu.assertEquals(entry, 3)
    assertCall(self, "DatabindingAddDataBoolFromPath", { "", "Visible", true })
end

function TestNativesDatabindingFields:test_AddDataBool_passes_false_when_value_is_nil()
    self.Databinding.AddDataBool(8, "Owned", nil)

    assertCall(self, "DatabindingAddDataBool", { 8, "Owned", false })
end

function TestNativesDatabindingFields:test_AddDataBool_passes_parent_name_and_value_when_called()
    self.env.results.DatabindingAddDataBool = 14

    local entry = self.Databinding.AddDataBool(8, "Owned", true)

    lu.assertEquals(entry, 14)
    assertCall(self, "DatabindingAddDataBool", { 8, "Owned", true })
end

function TestNativesDatabindingFields:test_AddDataInt_passes_value_when_called()
    self.env.results.DatabindingAddDataInt = 15

    local entry = self.Databinding.AddDataInt(8, "ItemIndex", 3)

    lu.assertEquals(entry, 15)
    assertCall(self, "DatabindingAddDataInt", { 8, "ItemIndex", 3 })
end

function TestNativesDatabindingFields:test_AddDataFloat_passes_float_when_value_is_integer()
    self.Databinding.AddDataFloat(8, "Progress", 1)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, "DatabindingAddDataFloat")
    lu.assertEquals(math.type(call.arguments[3]), "float")
    lu.assertEquals(call.arguments[3], 1.0)
end

function TestNativesDatabindingFields:test_AddDataFloat_returns_entry_when_called()
    self.env.results.DatabindingAddDataFloat = 16

    local entry = self.Databinding.AddDataFloat(8, "Progress", 0.5)

    lu.assertEquals(entry, 16)
end

function TestNativesDatabindingFields:test_AddDataHash_hashes_value_when_value_is_string()
    self.env.results.DatabindingAddDataHash = 17

    local entry = self.Databinding.AddDataHash(8, "itemLabel", "CONSUMABLE_APPLE")

    lu.assertEquals(entry, 17)
    assertCall(self, "DatabindingAddDataHash", {
        8,
        "itemLabel",
        self.env.joaat("CONSUMABLE_APPLE"),
    })
end

function TestNativesDatabindingFields:test_AddDataHash_keeps_value_when_value_is_number()
    self.Databinding.AddDataHash(8, "itemLabel", -1216765807)

    assertCall(self, "DatabindingAddDataHash", { 8, "itemLabel", -1216765807 })
end

function TestNativesDatabindingFields:test_AddDataHash_passes_zero_when_value_is_nil()
    self.Databinding.AddDataHash(8, "itemLabel", nil)

    assertCall(self, "DatabindingAddDataHash", { 8, "itemLabel", 0 })
end

function TestNativesDatabindingFields:test_AddDataStringFromPath_passes_text_when_called()
    self.env.results.DatabindingAddDataStringFromPath = 18

    local entry = self.Databinding.AddDataStringFromPath("", "capitale", "$10")

    lu.assertEquals(entry, 18)
    assertCall(self, "DatabindingAddDataStringFromPath", { "", "capitale", "$10" })
end

function TestNativesDatabindingFields:test_AddDataString_passes_text_when_called()
    self.env.results.DatabindingAddDataString = 19

    local entry = self.Databinding.AddDataString(8, "ammoTexture", "icon")

    lu.assertEquals(entry, 19)
    assertCall(self, "DatabindingAddDataString", { 8, "ammoTexture", "icon" })
end

function TestNativesDatabindingFields:test_AddDataGangId_passes_gang_id_when_called()
    self.env.results.DatabindingAddDataGangId = 20

    local entry = self.Databinding.AddDataGangId(8, "gang", 77)

    lu.assertEquals(entry, 20)
    assertCall(self, "DatabindingAddDataGangId", { 8, "gang", 77 })
end

function TestNativesDatabindingFields:test_AddDataPosseId_passes_posse_id_when_called()
    self.env.results.DatabindingAddDataPosseId = 21

    local entry = self.Databinding.AddDataPosseId(8, "posse", 78)

    lu.assertEquals(entry, 21)
    assertCall(self, "DatabindingAddDataPosseId", { 8, "posse", 78 })
end

function TestNativesDatabindingFields:test_AddDataGamerHandle_passes_buffer_and_result_marker_when_called()
    local handle = self.env.NativeLib.DataView.ArrayBuffer(16)
    self.env.results[0x294AF5323F44B053] = 22

    local entry = self.Databinding.AddDataGamerHandle(8, "dynamic_list_item_player_gamer_handle", handle)

    lu.assertEquals(entry, 22)
    assertCall(self, 0x294AF5323F44B053, {
        8,
        "dynamic_list_item_player_gamer_handle",
        handle:Buffer(),
        INTEGER,
    })
end

function TestNativesDatabindingFields:test_WriteDataBool_passes_boolean_when_called()
    self.Databinding.WriteDataBool(8, true)

    assertCall(self, 0xAB888B4B91046770, { 8, true })
end

function TestNativesDatabindingFields:test_WriteDataBool_passes_false_when_value_is_nil()
    self.Databinding.WriteDataBool(8, nil)

    assertCall(self, 0xAB888B4B91046770, { 8, false })
end

function TestNativesDatabindingFields:test_WriteDataBoolFromParent_passes_boolean_when_called()
    self.Databinding.WriteDataBoolFromParent(8, "Owned", true)

    assertCall(self, "DatabindingWriteDataBoolFromParent", { 8, "Owned", true })
end

function TestNativesDatabindingFields:test_WriteDataInt_passes_value_when_called()
    self.Databinding.WriteDataInt(8, 5)

    assertCall(self, 0x335C3F6B3766B8D9, { 8, 5 })
end

function TestNativesDatabindingFields:test_AddDataInt_converts_an_integral_float_to_an_integer()
    self.Databinding.AddDataInt(8, "ItemIndex", 5.0)

    local value = Natives.GetLastCall(self.env).arguments[3]

    lu.assertEquals(math.type(value), "integer")
    lu.assertEquals(value, 5)
end

function TestNativesDatabindingFields:test_WriteDataInt_converts_an_integral_float_to_an_integer()
    self.Databinding.WriteDataInt(8, 7.0)

    lu.assertEquals(math.type(Natives.GetLastCall(self.env).arguments[2]), "integer")
end

function TestNativesDatabindingFields:test_WriteDataIntFromParent_converts_an_integral_float_to_an_integer()
    self.Databinding.WriteDataIntFromParent(8, "Index", 2.0)

    lu.assertEquals(math.type(Natives.GetLastCall(self.env).arguments[3]), "integer")
end

function TestNativesDatabindingFields:test_AddDataInt_raises_an_error_when_value_is_fractional()
    lu.assertErrorMsgContains("expected a whole number", self.Databinding.AddDataInt, 8, "ItemIndex", 1.5)
end

function TestNativesDatabindingFields:test_WriteDataInt_raises_an_error_when_value_is_infinite()
    lu.assertErrorMsgContains("expected a whole number", self.Databinding.WriteDataInt, 8, math.huge)
end

function TestNativesDatabindingFields:test_WriteDataHash_converts_an_integral_float_to_an_integer()
    self.Databinding.WriteDataHash(8, 12.0)

    lu.assertEquals(math.type(Natives.GetLastCall(self.env).arguments[2]), "integer")
end

function TestNativesDatabindingFields:test_WriteDataIntFromParent_passes_value_when_called()
    self.Databinding.WriteDataIntFromParent(8, "Index", 5)

    assertCall(self, "DatabindingWriteDataIntFromParent", { 8, "Index", 5 })
end

function TestNativesDatabindingFields:test_WriteDataFloat_passes_float_when_value_is_integer()
    self.Databinding.WriteDataFloat(8, 2)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xDF504BECEB15DA93)
    lu.assertEquals(math.type(call.arguments[2]), "float")
    lu.assertEquals(call.arguments[2], 2.0)
end

function TestNativesDatabindingFields:test_WriteDataFloatFromParent_passes_float_when_value_is_integer()
    self.Databinding.WriteDataFloatFromParent(8, "Progress", 1)

    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0x05AC9E1E02975AFB)
    lu.assertEquals(call.arguments[2], "Progress")
    lu.assertEquals(math.type(call.arguments[3]), "float")
    lu.assertEquals(call.arguments[3], 1.0)
end

function TestNativesDatabindingFields:test_WriteDataHash_hashes_value_when_value_is_string()
    self.Databinding.WriteDataHash(8, "COLOR_RED")

    assertCall(self, 0xACDEF586BD71B1FD, { 8, self.env.joaat("COLOR_RED") })
end

function TestNativesDatabindingFields:test_WriteDataHash_keeps_value_when_value_is_number()
    self.Databinding.WriteDataHash(8, -5)

    assertCall(self, 0xACDEF586BD71B1FD, { 8, -5 })
end

function TestNativesDatabindingFields:test_WriteDataHashFromParent_hashes_value_when_value_is_string()
    self.Databinding.WriteDataHashFromParent(8, "label", "COLOR_RED")

    assertCall(self, "DatabindingWriteDataHashStringFromParent", {
        8,
        "label",
        self.env.joaat("COLOR_RED"),
    })
end

function TestNativesDatabindingFields:test_WriteDataString_passes_text_when_called()
    self.Databinding.WriteDataString(8, "Hello")

    assertCall(self, 0xE1BD342F2872AEE9, { 8, "Hello" })
end

function TestNativesDatabindingFields:test_WriteDataStringFromParent_passes_text_when_called()
    self.Databinding.WriteDataStringFromParent(8, "caption", "Hello")

    assertCall(self, "DatabindingWriteStringFromParent", { 8, "caption", "Hello" })
end

function TestNativesDatabindingFields:test_WriteVarStringFromParent_passes_var_string_when_called()
    self.Databinding.WriteVarStringFromParent(8, "caption", 1234)

    assertCall(self, 0x4FF713B2F17A391E, { 8, "caption", 1234 })
end

function TestNativesDatabindingFields:test_WriteDataGangIdFromParent_passes_gang_id_when_called()
    self.Databinding.WriteDataGangIdFromParent(8, "gang", 77)

    assertCall(self, "DatabindingWriteDataGangId", { 8, "gang", 77 })
end

function TestNativesDatabindingFields:test_WriteDataPosseIdFromParent_passes_posse_id_when_called()
    self.Databinding.WriteDataPosseIdFromParent(8, "posse", 78)

    assertCall(self, "DatabindingWriteDataPosseId", { 8, "posse", 78 })
end

function TestNativesDatabindingFields:test_WriteDataGamerHandle_passes_buffer_when_called()
    local handle = self.env.NativeLib.DataView.ArrayBuffer(16)

    self.Databinding.WriteDataGamerHandle(8, handle)

    assertCall(self, 0x422179C7F6AD9304, { 8, handle:Buffer() })
end

function TestNativesDatabindingFields:test_ReadDataBool_returns_true_when_native_gives_one()
    self.env.results.DatabindingReadDataBool = 1

    local value = self.Databinding.ReadDataBool(8)

    lu.assertIs(value, true)
    assertCall(self, "DatabindingReadDataBool", { 8 })
end

function TestNativesDatabindingFields:test_ReadDataBool_returns_false_when_native_gives_zero()
    self.env.results.DatabindingReadDataBool = 0

    local value = self.Databinding.ReadDataBool(8)

    lu.assertIs(value, false)
end

function TestNativesDatabindingFields:test_ReadDataBoolFromParent_returns_true_when_native_gives_one()
    self.env.results[0xA8EDE09FE07BD77F] = 1

    local value = self.Databinding.ReadDataBoolFromParent(8, "Hovered")

    lu.assertIs(value, true)
    assertCall(self, 0xA8EDE09FE07BD77F, { 8, "Hovered", INTEGER })
end

function TestNativesDatabindingFields:test_ReadDataBoolFromParent_returns_false_when_native_gives_zero()
    self.env.results[0xA8EDE09FE07BD77F] = 0

    local value = self.Databinding.ReadDataBoolFromParent(8, "Hovered")

    lu.assertIs(value, false)
end

function TestNativesDatabindingFields:test_ReadDataInt_returns_value_when_called()
    self.env.results.DatabindingReadInt = 4

    local value = self.Databinding.ReadDataInt(8)

    lu.assertEquals(value, 4)
    assertCall(self, "DatabindingReadInt", { 8 })
end

function TestNativesDatabindingFields:test_ReadDataIntFromParent_returns_value_when_called()
    self.env.results.DatabindingReadDataIntFromParent = 6

    local value = self.Databinding.ReadDataIntFromParent(8, "iIndex")

    lu.assertEquals(value, 6)
    assertCall(self, "DatabindingReadDataIntFromParent", { 8, "iIndex" })
end

function TestNativesDatabindingFields:test_ReadDataFloat_returns_value_when_called()
    self.env.results.DatabindingReadFloat = 0.25

    local value = self.Databinding.ReadDataFloat(8)

    lu.assertEquals(value, 0.25)
    assertCall(self, "DatabindingReadFloat", { 8 })
end

function TestNativesDatabindingFields:test_ReadDataHash_returns_hash_when_called()
    self.env.results.DatabindingReadHash = -1216765807

    local value = self.Databinding.ReadDataHash(8)

    lu.assertEquals(value, -1216765807)
    assertCall(self, "DatabindingReadHash", { 8 })
end

function TestNativesDatabindingFields:test_ReadDataHashFromParent_returns_hash_when_called()
    self.env.results.DatabindingReadDataHashStringFromParent = 99

    local value = self.Databinding.ReadDataHashFromParent(8, "item")

    lu.assertEquals(value, 99)
    assertCall(self, "DatabindingReadDataHashStringFromParent", { 8, "item" })
end

function TestNativesDatabindingFields:test_ReadDataString_asks_for_string_result_when_called()
    self.env.results[0x3D290B5FFA7C5151] = "text"

    local value = self.Databinding.ReadDataString(8)

    lu.assertEquals(value, "text")
    assertCall(self, 0x3D290B5FFA7C5151, { 8, STRING })
end

function TestNativesDatabindingFields:test_ReadDataStringFromParent_asks_for_string_result_when_called()
    self.env.results[0x6323AD277C4A2AFB] = "Bob"

    local value = self.Databinding.ReadDataStringFromParent(8, "label")

    lu.assertEquals(value, "Bob")
    assertCall(self, 0x6323AD277C4A2AFB, { 8, "label", STRING })
end

function TestNativesDatabindingFields:test_ReadDataGangIdFromParent_asks_for_integer_result_when_called()
    self.env.results[0xE6AAB897120492D6] = 77

    local gangId = self.Databinding.ReadDataGangIdFromParent(8, "invite_gang_id")

    lu.assertEquals(gangId, 77)
    assertCall(self, 0xE6AAB897120492D6, { 8, "invite_gang_id", INTEGER })
end

function TestNativesDatabindingFields:test_ReadDataPosseIdFromParent_returns_out_value_when_called()
    self.env.results[0xE6AAB897120492D7] = function()
        return 0, 78
    end

    local posseId = self.Databinding.ReadDataPosseIdFromParent(8, "posse")

    lu.assertEquals(posseId, 78)
    local call = Natives.GetLastCall(self.env)
    lu.assertEquals(call.name, 0xE6AAB897120492D7)
    lu.assertEquals(call.arguments[3], { pointer = "int" })
    lu.assertEquals(call.arguments[4], { result = "anyway" })
end

function TestNativesDatabindingFields:test_ReadDataGamerHandleFromParent_passes_buffer_when_called()
    local handle = self.env.NativeLib.DataView.ArrayBuffer(16)

    self.Databinding.ReadDataGamerHandleFromParent(8, "handle", handle)

    assertCall(self, 0xB138CA787F3DD858, { 8, "handle", handle:Buffer() })
end

-- ===================================================================
-- UI Item Lists
-- ===================================================================

TestNativesDatabindingLists = {}

function TestNativesDatabindingLists:setUp()
    setUpLayer(self)
end

function TestNativesDatabindingLists:test_AddUiItemListFromPath_passes_path_and_name_when_called()
    self.env.results.DatabindingAddUiItemListFromPath = 30

    local list = self.Databinding.AddUiItemListFromPath("", "Items")

    lu.assertEquals(list, 30)
    assertCall(self, "DatabindingAddUiItemListFromPath", { "", "Items" })
end

function TestNativesDatabindingLists:test_AddUiItemList_passes_parent_and_name_when_called()
    self.env.results.DatabindingAddUiItemList = 31

    local list = self.Databinding.AddUiItemList(5, "Items")

    lu.assertEquals(list, 31)
    assertCall(self, "DatabindingAddUiItemList", { 5, "Items" })
end

function TestNativesDatabindingLists:test_InsertUiItemToListFromContextStringAlias_passes_template_name_when_called()
    self.Databinding.InsertUiItemToListFromContextStringAlias(30, -1, "pause_info_panel_list", 40)

    assertCall(self, "DatabindingInsertUiItemToListFromContextStringAlias", {
        30,
        -1,
        "pause_info_panel_list",
        40,
    })
end

function TestNativesDatabindingLists:test_InsertUiItemToListFromContextHashAlias_hashes_template_when_template_is_string()
    self.Databinding.InsertUiItemToListFromContextHashAlias(30, -1, "pause_info_panel_list", 40)

    assertCall(self, "DatabindingInsertUiItemToListFromContextHashAlias", {
        30,
        -1,
        self.env.joaat("pause_info_panel_list"),
        40,
    })
end

function TestNativesDatabindingLists:test_InsertUiItemToListFromContextHashAlias_keeps_template_when_template_is_number()
    self.Databinding.InsertUiItemToListFromContextHashAlias(30, 2, 123, 40)

    assertCall(self, "DatabindingInsertUiItemToListFromContextHashAlias", { 30, 2, 123, 40 })
end

function TestNativesDatabindingLists:test_InsertUiItemToListFromPathStringAlias_passes_row_path_when_called()
    self.Databinding.InsertUiItemToListFromPathStringAlias(30, 1, "image_page", "ScriptDatastoreRoot.Page_1")

    assertCall(self, "DatabindingInsertUiItemToListFromPathStringAlias", {
        30,
        1,
        "image_page",
        "ScriptDatastoreRoot.Page_1",
    })
end

function TestNativesDatabindingLists:test_RemoveUiItemFromListByIndex_passes_list_and_index_when_called()
    self.Databinding.RemoveUiItemFromListByIndex(30, 3)

    assertCall(self, 0x6318FB3BE37E11B3, { 30, 3 })
end

function TestNativesDatabindingLists:test_RemoveBindingArrayItemByDataContextId_passes_list_and_row_when_called()
    self.Databinding.RemoveBindingArrayItemByDataContextId(30, 40)

    assertCall(self, "DatabindingRemoveBindingArrayItemByDataContextId", { 30, 40 })
end

function TestNativesDatabindingLists:test_ClearBindingArray_passes_list_when_called()
    self.Databinding.ClearBindingArray(30)

    assertCall(self, "DatabindingClearBindingArray", { 30 })
end

function TestNativesDatabindingLists:test_GetItemContextByIndex_returns_row_when_called()
    self.env.results.DatabindingGetItemContextByIndex = 41

    local row = self.Databinding.GetItemContextByIndex(30, 1)

    lu.assertEquals(row, 41)
    assertCall(self, "DatabindingGetItemContextByIndex", { 30, 1 })
end

function TestNativesDatabindingLists:test_SetTemplatedUiItemListSize_passes_count_when_called()
    self.Databinding.SetTemplatedUiItemListSize(30, 12)

    assertCall(self, "DatabindingSetTemplatedUiItemListSize", { 30, 12 })
end

function TestNativesDatabindingLists:test_SetTemplatedUiItemHashAlias_hashes_template_when_template_is_string()
    self.Databinding.SetTemplatedUiItemHashAlias(30, 0, "INVENTORY_ITEM")

    assertCall(self, "DatabindingSetTemplatedUiItemHashAlias", {
        30,
        0,
        self.env.joaat("INVENTORY_ITEM"),
    })
end

function TestNativesDatabindingLists:test_SetTemplatedUiItemHashAlias_keeps_template_when_template_is_number()
    self.Databinding.SetTemplatedUiItemHashAlias(30, 0, 55)

    assertCall(self, "DatabindingSetTemplatedUiItemHashAlias", { 30, 0, 55 })
end

function TestNativesDatabindingLists:test_WriteTemplatedItemVariables_passes_every_value_when_called()
    self.Databinding.WriteTemplatedItemVariables(8, 40, "Horse", 123, 456, true)

    assertCall(self, 0xAB888B4B91046771, { 8, 40, "Horse", 123, 456, true })
    lu.assertEquals(Natives.GetLastCall(self.env).count, 6)
end

function TestNativesDatabindingLists:test_WriteTemplatedItemVariables_passes_the_satchel_cell_slots_when_kind_is_0()
    self.Databinding.WriteTemplatedItemVariables(0, 41, 123, 456, 789, 3, true, false, 2, 321)

    assertCall(self, 0xAB888B4B91046771, { 0, 41, 123, 456, 789, 3, true, false, 2, 321 })
end

function TestNativesDatabindingLists:test_WriteTemplatedItemVariables_does_not_use_the_two_parameter_global()
    self.env.results.DatabindingWriteDataScriptVariables = 1

    self.Databinding.WriteTemplatedItemVariables(8, 40, "Horse", 123, 456, true)

    lu.assertNotEquals(Natives.GetLastCall(self.env).name, "DatabindingWriteDataScriptVariables")
end

-- ===================================================================
-- Arrays
-- ===================================================================

TestNativesDatabindingArrays = {}

function TestNativesDatabindingArrays:setUp()
    setUpLayer(self)
end

function TestNativesDatabindingArrays:test_GetArrayCount_returns_count_when_called()
    self.env.results.DatabindingGetArrayCount = 9

    local count = self.Databinding.GetArrayCount(30)

    lu.assertEquals(count, 9)
    assertCall(self, "DatabindingGetArrayCount", { 30 })
end

function TestNativesDatabindingArrays:test_AddIntArray_asks_for_integer_result_when_called()
    self.env.results[0xD48993A61938C64D] = 50

    local array = self.Databinding.AddIntArray(5, "options")

    lu.assertEquals(array, 50)
    assertCall(self, 0xD48993A61938C64D, { 5, "options", INTEGER })
end

function TestNativesDatabindingArrays:test_AddHashArray_asks_for_integer_result_when_called()
    self.env.results[0x52F5F08278EA5D75] = 51

    local array = self.Databinding.AddHashArray(5, "options")

    lu.assertEquals(array, 51)
    assertCall(self, 0x52F5F08278EA5D75, { 5, "options", INTEGER })
end

function TestNativesDatabindingArrays:test_AddStringArray_asks_for_integer_result_when_called()
    self.env.results[0x1B23E0627BDBFE85] = 52

    local array = self.Databinding.AddStringArray(5, "options")

    lu.assertEquals(array, 52)
    assertCall(self, 0x1B23E0627BDBFE85, { 5, "options", INTEGER })
end

function TestNativesDatabindingArrays:test_AddIntArrayItem_passes_value_and_position_when_called()
    self.Databinding.AddIntArrayItem(50, 3, -1)

    assertCall(self, 0x1919D59E60FD516E, { 50, 3, -1 })
end

function TestNativesDatabindingArrays:test_AddHashArrayItem_hashes_value_when_value_is_string()
    self.Databinding.AddHashArrayItem(51, "RAISED", -1)

    assertCall(self, 0x7FC60C94C83C5CD7, { 51, self.env.joaat("RAISED"), -1 })
end

function TestNativesDatabindingArrays:test_AddHashArrayItem_keeps_value_when_value_is_number()
    self.Databinding.AddHashArrayItem(51, -1272839496, 0)

    assertCall(self, 0x7FC60C94C83C5CD7, { 51, -1272839496, 0 })
end

function TestNativesDatabindingArrays:test_AddIntArrayItem_converts_an_integral_float_to_an_integer()
    self.Databinding.AddIntArrayItem(50, 3.0, -1)

    lu.assertEquals(math.type(Natives.GetLastCall(self.env).arguments[2]), "integer")
end

function TestNativesDatabindingArrays:test_AddStringArrayItem_raises_an_error_when_value_is_not_a_string()
    local before = #self.env.calls

    for _, value in ipairs({ 123, true, {} }) do
        lu.assertErrorMsgContains("expected a string", self.Databinding.AddStringArrayItem, 52, value, -1)
    end

    lu.assertEquals(#self.env.calls, before)
end

function TestNativesDatabindingArrays:test_AddStringArrayItem_passes_text_and_position_when_called()
    self.Databinding.AddStringArrayItem(52, "Trader", -1)

    assertCall(self, 0xC900CEC8A172375B, { 52, "Trader", -1 })
end

function TestNativesDatabindingArrays:test_GetIntArrayItem_asks_for_integer_result_when_called()
    self.env.results[0x02B21B6BEEDD83CC] = 3

    local value = self.Databinding.GetIntArrayItem(50, 1)

    lu.assertEquals(value, 3)
    assertCall(self, 0x02B21B6BEEDD83CC, { 50, 1, INTEGER })
end

function TestNativesDatabindingArrays:test_GetHashArrayItem_asks_for_integer_result_when_called()
    self.env.results[0xF47E33F8D2523825] = -7

    local value = self.Databinding.GetHashArrayItem(51, 1)

    lu.assertEquals(value, -7)
    assertCall(self, 0xF47E33F8D2523825, { 51, 1, INTEGER })
end

function TestNativesDatabindingArrays:test_ClearArray_passes_array_when_called()
    self.Databinding.ClearArray(51)

    assertCall(self, 0x3BF0767CF33FCC88, { 51 })
end

-- ===================================================================
-- Virtual Collections
-- ===================================================================

TestNativesDatabindingVirtualCollections = {}

function TestNativesDatabindingVirtualCollections:setUp()
    setUpLayer(self)
end

function TestNativesDatabindingVirtualCollections:test_HasVirtualCollection_returns_true_when_native_gives_one()
    self.env.results.VirtualCollectionExists = 1

    local exists = self.Databinding.HasVirtualCollection(100)

    lu.assertIs(exists, true)
    assertCall(self, "VirtualCollectionExists", { 100 })
end

function TestNativesDatabindingVirtualCollections:test_HasVirtualCollection_returns_false_when_native_gives_zero()
    self.env.results.VirtualCollectionExists = 0

    local exists = self.Databinding.HasVirtualCollection(100)

    lu.assertIs(exists, false)
end

function TestNativesDatabindingVirtualCollections:test_SetVirtualCollectionSize_passes_size_when_called()
    self.Databinding.SetVirtualCollectionSize(100, 1000)

    assertCall(self, "VirtualCollectionSetSize", { 100, 1000 })
end

function TestNativesDatabindingVirtualCollections:test_SetVirtualCollectionInterestIndex_passes_index_when_called()
    self.Databinding.SetVirtualCollectionInterestIndex(100, 4)

    assertCall(self, "VirtualCollectionSetInterestIndex", { 100, 4 })
end

function TestNativesDatabindingVirtualCollections:test_AddVirtualCollectionItem_hashes_template_when_template_is_string()
    self.Databinding.AddVirtualCollectionItem(100, 2, "GSUI_ITEM_TRAIN_TICKET", 40)

    assertCall(self, "VirtualCollectionItemAdd", {
        100,
        2,
        self.env.joaat("GSUI_ITEM_TRAIN_TICKET"),
        40,
    })
end

function TestNativesDatabindingVirtualCollections:test_AddVirtualCollectionItem_keeps_template_when_template_is_number()
    self.Databinding.AddVirtualCollectionItem(100, 2, -9, 40)

    assertCall(self, "VirtualCollectionItemAdd", { 100, 2, -9, 40 })
end

function TestNativesDatabindingVirtualCollections:test_ResetVirtualCollection_passes_collection_when_called()
    self.Databinding.ResetVirtualCollection(100)

    assertCall(self, "VirtualCollectionReset", { 100 })
end

os.exit(lu.LuaUnit.run())
