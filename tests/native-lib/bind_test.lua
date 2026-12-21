-- Integration tests for native-lib's Bind and Prompts in a resource, run
-- against the mock: databinding fields, label keys, prompts and their sounds

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

TestLibraryBind = {}

function TestLibraryBind:setUp()
    self.mock = Lib.Start()
end

function TestLibraryBind:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

function TestLibraryBind:test_Set_writes_int_field()
    Lib.Call(self.mock, "native-emotes", function(lib)
        lib.Bind.Set("LibTest.count", "int", 5)
    end)

    lu.assertEquals(self.mock.get("LibTest.count"), 5)
end

--- Calls body as native-emotes, with its Bind.
---@param body function Gets Bind.
---@return any ... What body returns.
function TestLibraryBind:CallBind(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Bind, lib)
    end)
end

function TestLibraryBind:test_SetArray_label_fills_hash_array_with_label_hashes()
    self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "label", { "One", "Two" })
    end)

    local array = self.mock.get("LibTest.Row.items")
    lu.assertEquals(array.arrayKind, "hash")
    lu.assertEquals(array.values, {
        self.mock.joaat("NATIVE_EMOTES_00001"),
        self.mock.joaat("NATIVE_EMOTES_00002"),
    })
end

function TestLibraryBind:test_SetArray_label_keeps_game_text_key()
    self:CallBind(function(Bind, lib)
        Bind.SetArray("LibTest.Row.items", "label", { lib.Text.GetGameText("IB_SELECT") })
    end)

    lu.assertEquals(self.mock.get("LibTest.Row.items").values, { self.mock.joaat("IB_SELECT") })
end

function TestLibraryBind:test_SetArray_hash_hashes_names_and_keeps_numbers()
    self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "hash", { "RAISED", 12345 })
    end)

    lu.assertEquals(self.mock.get("LibTest.Row.items").values, { self.mock.joaat("RAISED"), 12345 })
end

function TestLibraryBind:test_SetArray_int_fills_int_array_with_whole_numbers()
    self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "int", { 1, 2.4, 7 })
    end)

    local array = self.mock.get("LibTest.Row.items")
    lu.assertEquals(array.arrayKind, "int")
    lu.assertEquals(array.values, { 1, 2, 7 })
end

function TestLibraryBind:test_SetArray_raw_fills_string_array()
    self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "raw", { "a", "b" })
    end)

    local array = self.mock.get("LibTest.Row.items")
    lu.assertEquals(array.arrayKind, "string")
    lu.assertEquals(array.values, { "a", "b" })
end

function TestLibraryBind:test_SetArray_replaces_values_when_they_change()
    self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "raw", { "a", "b" })
        Bind.SetArray("LibTest.Row.items", "raw", { "c" })
    end)

    lu.assertEquals(self.mock.get("LibTest.Row.items").values, { "c" })
end

function TestLibraryBind:test_SetArray_does_nothing_when_values_are_unchanged()
    local clears = 0
    local clear = self.mock.globals.Citizen.InvokeNative
    self.mock.globals.Citizen.InvokeNative = function(hash, ...)
        if hash == 0x3BF0767CF33FCC88 then
            clears = clears + 1
        end

        return clear(hash, ...)
    end

    self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "label", { "One", "Two" })
        Bind.SetArray("LibTest.Row.items", "label", { "One", "Two" })
    end)

    lu.assertEquals(clears, 1)
end

function TestLibraryBind:test_SetArray_adds_array_again_when_its_container_was_removed()
    self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "raw", { "a" })
        Bind.Remove("LibTest.Row")
        Bind.SetArray("LibTest.Row.items", "raw", { "a" })
    end)

    lu.assertEquals(self.mock.get("LibTest.Row.items").values, { "a" })
end

function TestLibraryBind:test_SetArray_forgets_array_when_ForgetAll_is_called()
    local arrays = self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "raw", { "a" })
        Bind.ForgetAll()
        return next(Bind.arrays)
    end)

    lu.assertNil(arrays)
end

function TestLibraryBind:test_SetArray_raises_error_for_unknown_kind()
    local ok = pcall(function()
        self:CallBind(function(Bind)
            Bind.SetArray("LibTest.Row.items", "float", {})
        end)
    end)

    lu.assertFalse(ok)
end

function TestLibraryBind:test_GetArrayCount_returns_number_of_values()
    local count = self:CallBind(function(Bind)
        Bind.SetArray("LibTest.Row.items", "raw", { "a", "b", "c" })
        return Bind.GetArrayCount("LibTest.Row.items")
    end)

    lu.assertEquals(count, 3)
end

function TestLibraryBind:test_GetArrayCount_returns_number_of_rows_of_list()
    local count = self:CallBind(function(Bind)
        Bind.MarkList("LibTest.List")
        Bind.Set("LibTest.Row.a", "int", 1)
        Bind.Insert("LibTest.List", "LibTest.Row", "row_template")
        return Bind.GetArrayCount("LibTest.List")
    end)

    lu.assertEquals(count, 1)
end

function TestLibraryBind:test_GetArrayCount_returns_0_when_path_is_unknown()
    local count = self:CallBind(function(Bind)
        return Bind.GetArrayCount("LibTest.Nothing")
    end)

    lu.assertEquals(count, 0)
end

function TestLibraryBind:test_Insert_with_name_uses_string_alias()
    self:CallBind(function(Bind)
        Bind.MarkList("LibTest.List")
        Bind.Set("LibTest.Row.a", "int", 1)
        Bind.Insert("LibTest.List", "LibTest.Row", "row_template")
    end)

    lu.assertEquals(self.mock.get("LibTest.List").items[1].template, "row_template")
end

function TestLibraryBind:test_Insert_with_number_uses_hash_alias()
    self:CallBind(function(Bind)
        Bind.MarkList("LibTest.List")
        Bind.Set("LibTest.Row.a", "int", 1)
        Bind.Insert("LibTest.List", "LibTest.Row", 12345)
    end)

    lu.assertEquals(self.mock.get("LibTest.List").items[1].template, 12345)
end

function TestLibraryBind:test_Unlist_removes_row_from_list_and_keeps_container()
    local unlisted = self:CallBind(function(Bind)
        Bind.MarkList("LibTest.List")
        Bind.Set("LibTest.Row.a", "int", 1)
        Bind.Insert("LibTest.List", "LibTest.Row", "row_template")
        return Bind.Unlist("LibTest.List", "LibTest.Row")
    end)

    lu.assertTrue(unlisted)
    lu.assertEquals(#self.mock.get("LibTest.List").items, 0)
    lu.assertEquals(self.mock.get("LibTest.Row.a"), 1)
end

function TestLibraryBind:test_Unlist_returns_false_when_list_is_unknown()
    local unlisted = self:CallBind(function(Bind)
        return Bind.Unlist("LibTest.List", "LibTest.Row")
    end)

    lu.assertFalse(unlisted)
end

function TestLibraryBind:test_WriteFloat_writes_float_field()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.bar.progress", "float", 0.5)
        Bind.WriteFloat("LibTest.bar.progress", 2)
    end)

    lu.assertEquals(self.mock.get("LibTest.bar.progress"), 2.0)
    lu.assertEquals(math.type(self.mock.get("LibTest.bar.progress")), "float")
end

function TestLibraryBind:test_WriteHash_hashes_string()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.bar.color", "hash", "COLOR_RED")
        Bind.WriteHash("LibTest.bar.color", "COLOR_WHITE")
    end)

    lu.assertEquals(self.mock.get("LibTest.bar.color"), self.mock.joaat("COLOR_WHITE"))
end

function TestLibraryBind:test_WriteHash_writes_0_for_nil()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.bar.color", "hash", "COLOR_RED")
        Bind.WriteHash("LibTest.bar.color", nil)
    end)

    lu.assertEquals(self.mock.get("LibTest.bar.color"), 0)
end

function TestLibraryBind:test_WriteRaw_writes_string_field()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.bar.name", "raw", "old")
        Bind.WriteRaw("LibTest.bar.name", "new")
    end)

    lu.assertEquals(self.mock.get("LibTest.bar.name"), "new")
end

function TestLibraryBind:test_WriteVarString_writes_label_var_string_to_string_field()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.bar.name", "raw", "")
        Bind.WriteVarString("LibTest.bar.name", "POST_OFFICE_HEADER")
    end)

    lu.assertEquals(self.mock.varText[self.mock.get("LibTest.bar.name")], "POST_OFFICE_HEADER")
end

function TestLibraryBind:test_WriteVarString_does_nothing_when_unchanged()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.bar.name", "raw", "")
        Bind.WriteVarString("LibTest.bar.name", "POST_OFFICE_HEADER")
    end)
    local writes = self.mock.writes

    self:CallBind(function(Bind)
        Bind.WriteVarString("LibTest.bar.name", "POST_OFFICE_HEADER")
    end)

    lu.assertEquals(self.mock.writes, writes)
end

function TestLibraryBind:test_Write_remembers_value_so_Set_does_nothing_when_unchanged()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.bar.name", "raw", "old")
        Bind.WriteRaw("LibTest.bar.name", "new")
    end)
    local writes = self.mock.writes

    self:CallBind(function(Bind)
        Bind.Set("LibTest.bar.name", "raw", "new")
    end)

    lu.assertEquals(self.mock.writes, writes)
end

function TestLibraryBind:test_ReadBool_reads_field_the_UI_wrote()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.row.Hovered", "bool", false)
    end)
    self.mock.set("LibTest.row.Hovered", true)

    local value = self:CallBind(function(Bind)
        return Bind.ReadBool("LibTest.row.Hovered")
    end)

    lu.assertTrue(value)
end

function TestLibraryBind:test_ReadHash_reads_field_the_UI_wrote()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.row.color", "hash", "COLOR_RED")
    end)
    self.mock.set("LibTest.row.color", self.mock.joaat("COLOR_BLUE"))

    local value = self:CallBind(function(Bind)
        return Bind.ReadHash("LibTest.row.color")
    end)

    lu.assertEquals(value, self.mock.joaat("COLOR_BLUE"))
end

function TestLibraryBind:test_ReadRaw_reads_field_the_UI_wrote()
    self:CallBind(function(Bind)
        Bind.Set("LibTest.row.name", "raw", "old")
    end)
    self.mock.set("LibTest.row.name", "typed")

    local value = self:CallBind(function(Bind)
        return Bind.ReadRaw("LibTest.row.name")
    end)

    lu.assertEquals(value, "typed")
end

function TestLibraryBind:test_GetLabel_prefixes_key_with_resource()
    local label = Lib.Call(self.mock, "native-emotes", function(lib)
        lib.Bind.Set("LibTest.name", "label", "Hello")
        return lib.Bind.GetLabel("Hello")
    end)

    lu.assertEquals(label, "NATIVE_EMOTES_00001")
end

function TestLibraryBind:test_GetLabel_keeps_key_of_game_text()
    local label = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Bind.GetLabel(lib.Text.GetGameText("IB_SELECT"))
    end)

    lu.assertEquals(label, "IB_SELECT")
end

function TestLibraryBind:test_Prompts_Create_returns_prompt()
    local prompt = Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Prompts.Create("INPUT_FRONTEND_ACCEPT", "Use", { holdMode = 500 })
    end)

    lu.assertNotNil(prompt)
end

function TestLibraryBind:test_Prompts_PlaySound_plays_from_shop_soundset()
    Lib.Call(self.mock, "native-emotes", function(lib)
        lib.Prompts.PlaySound("NAV_ERROR")
    end)

    lu.assertEquals(self.mock.sounds[#self.mock.sounds], "NAV_ERROR@HUD_SHOP_SOUNDSET")
end

os.exit(lu.LuaUnit.run())
