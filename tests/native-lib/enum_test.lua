-- Unit tests for native-lib's Enum (shared/enum.lua): hash and value enums,
-- names both ways, attributes and flag names

local lu = require("luaunit")
local Shared = require("support.shared")

TestEnum = {}

function TestEnum:setUp()
    self.Enum = Shared.Load(Shared.NewEnvironment(), "util", "enum").Enum
end

function TestEnum:test_New_gives_each_listed_name_its_unsigned_hash()
    local enum = self.Enum.New({ "ADDER" })

    local value = enum.ADDER

    lu.assertEquals(value, 0xB779A091)
end

function TestEnum:test_New_lists_hash_enums_in_all()
    local enum = self.Enum.New({ "ADDER" })

    local listed = self.Enum.all[#self.Enum.all]

    lu.assertIs(listed, enum)
end

function TestEnum:test_New_keeps_values_and_leaves_value_enums_out_of_all()
    local enum = self.Enum.New({ LEFT = 1, RIGHT = 2 })

    local value = enum.RIGHT

    lu.assertEquals(value, 2)
    lu.assertEquals(#self.Enum.all, 0)
end

function TestEnum:test_GetName_finds_name_when_value_is_signed()
    local enum = self.Enum.New({ "ADDER" })

    local name = enum:GetName(-1216765807)

    lu.assertEquals(name, "ADDER")
end

function TestEnum:test_GetName_returns_nil_when_value_is_nil()
    local enum = self.Enum.New({ LEFT = 1 })

    local name = enum:GetName(nil)

    lu.assertNil(name)
end

function TestEnum:test_HasName_returns_false_for_method_names()
    local enum = self.Enum.New({ LEFT = 1 })

    local hasMethod = enum:HasName("GetName")

    lu.assertFalse(hasMethod)
end

function TestEnum:test_ToString_formats_hex_when_value_has_no_name()
    local enum = self.Enum.New({ LEFT = 1 })

    local text = enum:ToString(0xAB)

    lu.assertEquals(text, "0x000000AB")
end

function TestEnum:test_GetValues_lists_every_value()
    local enum = self.Enum.New({ LEFT = 1, RIGHT = 2 })

    local values = enum:GetValues()
    table.sort(values)

    lu.assertEquals(values, { 1, 2 })
end

function TestEnum:test_AddAttribute_reads_attribute_both_ways()
    local enum = self.Enum.New({ LEFT = 1, RIGHT = 2 })

    enum:AddAttribute("Label", { LEFT = "Left side", [2] = "Right side" })

    lu.assertEquals(enum:GetLabel(1), "Left side")
    lu.assertEquals(enum:GetLabel(enum.RIGHT), "Right side")
    lu.assertEquals(enum:GetValueFromLabel("Right side"), 2)
end

function TestEnum:test_GetFlagNames_joins_named_bits_and_keeps_unnamed_rest()
    local enum = self.Enum.New({ FIRST = 1, THIRD = 4 })

    local names = enum:GetFlagNames(1 | 4 | 8)

    lu.assertEquals(names, "FIRST|THIRD|8")
end

function TestEnum:test_GetFlagNames_returns_none_when_no_bit_is_set()
    local enum = self.Enum.New({ FIRST = 1 })

    local names = enum:GetFlagNames(0)

    lu.assertEquals(names, "none")
end

os.exit(lu.LuaUnit.run())
