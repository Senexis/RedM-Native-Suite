-- Unit tests for native-lib's Util (shared/util.lua): hashes, value helpers and
-- log lines

local lu = require("luaunit")
local Shared = require("support.shared")

TestUtilHashes = {}

function TestUtilHashes:setUp()
    self.Util = Shared.Load(Shared.NewEnvironment(), "util").Util
end

function TestUtilHashes:test_ToUnsigned_returns_unsigned_when_hash_is_negative()
    local signed = -1

    local unsigned = self.Util.ToUnsigned(signed)

    lu.assertEquals(unsigned, 0xFFFFFFFF)
end

function TestUtilHashes:test_ToUnsigned_returns_zero_when_hash_is_nil()
    local unsigned = self.Util.ToUnsigned(nil)

    lu.assertEquals(unsigned, 0)
end

function TestUtilHashes:test_ToSigned_returns_negative_when_high_bit_is_set()
    local unsigned = 0xB779A091

    local signed = self.Util.ToSigned(unsigned)

    lu.assertEquals(signed, -1216765807)
end

function TestUtilHashes:test_ToSigned_and_ToUnsigned_round_trip()
    local unsigned = 0x80000000

    local roundTrip = self.Util.ToUnsigned(self.Util.ToSigned(unsigned))

    lu.assertEquals(roundTrip, unsigned)
end

function TestUtilHashes:test_ToHash_hashes_name_when_value_is_string()
    local hash = self.Util.ToHash("shop_menu")

    lu.assertEquals(hash, self.Util.ToSigned(self.Util.GetHash("shop_menu")))
end

function TestUtilHashes:test_ToHash_keeps_number_when_value_is_hash()
    local hash = self.Util.ToHash(-1216765807)

    lu.assertEquals(hash, -1216765807)
end

function TestUtilHashes:test_ToHash_returns_zero_when_value_is_empty()
    local hashes = { self.Util.ToHash(nil), self.Util.ToHash(false), self.Util.ToHash("") }

    lu.assertEquals(hashes, { 0, 0, 0 })
end

function TestUtilHashes:test_ToHex_pads_to_eight_upper_case_digits()
    local hash = 0xABC

    local text = self.Util.ToHex(hash)

    lu.assertEquals(text, "00000ABC")
end

function TestUtilHashes:test_GetHash_returns_unsigned_joaat_ignoring_case()
    local lower = "adder"
    local upper = "ADDER"

    local lowerHash = self.Util.GetHash(lower)
    local upperHash = self.Util.GetHash(upper)

    lu.assertEquals(lowerHash, 0xB779A091)
    lu.assertEquals(upperHash, lowerHash)
end

TestUtilValues = {}

function TestUtilValues:setUp()
    self.Util = Shared.Load(Shared.NewEnvironment(), "util").Util
end

function TestUtilValues:test_Copy_returns_deep_copy_when_value_is_nested_table()
    local original = { list = { 1, 2 }, name = "shop" }

    local copied = self.Util.Copy(original)
    copied.list[1] = 99

    lu.assertEquals(original.list[1], 1)
    lu.assertNotIs(copied.list, original.list)
end

function TestUtilValues:test_Copy_returns_value_when_not_a_table()
    local copied = self.Util.Copy("text")

    lu.assertEquals(copied, "text")
end

function TestUtilValues:test_Assign_copies_fields_into_target_and_returns_it()
    local target = { kept = true, replaced = 1 }

    local result = self.Util.Assign(target, { replaced = 2, added = "yes" })

    lu.assertIs(result, target)
    lu.assertEquals(target, { kept = true, replaced = 2, added = "yes" })
end

function TestUtilValues:test_IsEqual_returns_true_when_tables_are_deeply_equal()
    local left = { items = { { id = 1 } }, open = true }
    local right = { items = { { id = 1 } }, open = true }

    local equal = self.Util.IsEqual(left, right)

    lu.assertTrue(equal)
end

function TestUtilValues:test_IsEqual_returns_false_when_right_has_extra_field()
    local left = { id = 1 }
    local right = { id = 1, extra = false }

    local equal = self.Util.IsEqual(left, right)

    lu.assertFalse(equal)
end

function TestUtilValues:test_GetValueKey_matches_when_tables_are_equal_with_integer_and_float()
    local left = { count = 2, tags = { "a", "b" } }
    local right = { tags = { "a", "b" }, count = 2.0 }

    local leftKey = self.Util.GetValueKey(left)
    local rightKey = self.Util.GetValueKey(right)

    lu.assertEquals(leftKey, rightKey)
end

function TestUtilValues:test_GetValueKey_differs_when_types_differ()
    local numberKey = self.Util.GetValueKey(1)
    local stringKey = self.Util.GetValueKey("1")

    lu.assertNotEquals(numberKey, stringKey)
end

function TestUtilValues:test_Clamp_returns_low_when_value_is_below_range()
    local value = self.Util.Clamp(-5, 0, 10)

    lu.assertEquals(value, 0)
end

function TestUtilValues:test_Clamp_returns_high_when_value_is_above_range()
    local value = self.Util.Clamp(15, 0, 10)

    lu.assertEquals(value, 10)
end

function TestUtilValues:test_Clamp_returns_value_when_inside_range()
    local value = self.Util.Clamp(7, 0, 10)

    lu.assertEquals(value, 7)
end

function TestUtilValues:test_Wrap_returns_count_when_value_is_zero()
    local value = self.Util.Wrap(0, 3)

    lu.assertEquals(value, 3)
end

function TestUtilValues:test_Wrap_returns_one_when_value_is_past_count()
    local value = self.Util.Wrap(4, 3)

    lu.assertEquals(value, 1)
end

function TestUtilValues:test_Ease_returns_target_when_factor_is_one()
    local value = self.Util.Ease(10, 20, 1)

    lu.assertEquals(value, 20)
end

function TestUtilValues:test_Contains_returns_false_when_list_is_not_a_table()
    local found = self.Util.Contains("abc", "a")

    lu.assertFalse(found)
end

function TestUtilValues:test_Contains_returns_true_when_list_holds_value()
    local found = self.Util.Contains({ "a", "b" }, "b")

    lu.assertTrue(found)
end

function TestUtilValues:test_Capitalize_upper_cases_first_letter()
    local text = self.Util.Capitalize("rightText")

    lu.assertEquals(text, "RightText")
end

function TestUtilValues:test_FindIndex_returns_place_of_first_entry_with_value()
    local tabs = { { id = "a" }, { id = "b" }, { id = "b" } }

    local index = self.Util.FindIndex(tabs, "id", "b")

    lu.assertEquals(index, 2)
end

function TestUtilValues:test_FindIndex_returns_nil_when_no_entry_has_value()
    local index = self.Util.FindIndex({ { id = "a" } }, "id", "z")

    lu.assertNil(index)
end

function TestUtilValues:test_FindIndex_returns_nil_when_list_is_empty()
    lu.assertNil(self.Util.FindIndex({}, "id", "a"))
end

function TestUtilValues:test_GetProgress_returns_progress_past_minimum_and_distance()
    local entry = { progress = 450, progressMin = 100, progressMax = 1100 }

    local value, max = self.Util.GetProgress(entry)

    lu.assertEquals({ value, max }, { 350, 1000 })
end

function TestUtilValues:test_GetProgress_clamps_progress_to_the_bar()
    local below = { progress = 10, progressMin = 100, progressMax = 200 }
    local above = { progress = 500, progressMin = 100, progressMax = 200 }

    local belowValue = self.Util.GetProgress(below)
    local aboveValue = self.Util.GetProgress(above)

    lu.assertEquals({ belowValue, aboveValue }, { 0, 100 })
end

function TestUtilValues:test_GetProgress_returns_zero_size_when_maximum_is_below_minimum()
    local entry = { progress = 5, progressMin = 10, progressMax = 4 }

    local value, max = self.Util.GetProgress(entry)

    lu.assertEquals({ value, max }, { 0, 0 })
end

function TestUtilValues:test_GetProgress_returns_integers_when_progress_is_fractional()
    local entry = { progress = 10.7, progressMin = 0, progressMax = 20.5 }

    local value, max = self.Util.GetProgress(entry)

    lu.assertEquals({ math.type(value), math.type(max) }, { "integer", "integer" })
end

TestUtilLogging = {}

function TestUtilLogging:setUp()
    self.env = Shared.NewEnvironment()
    self.Util = Shared.Load(self.env, "util").Util
end

function TestUtilLogging:test_FormatLines_puts_prefix_level_and_details_on_lines()
    local details = { { "Resource", "native-shop" }, "a plain line" }

    local text = self.Util.FormatLines("Warning", "Something is off:", details)

    lu.assertEquals(text, "[TestResource] Warning: Something is off:\n  Resource: native-shop\n  a plain line")
end

function TestUtilLogging:test_Warn_prints_identical_warning_once()
    self.Util.Warn("Twice.")
    self.Util.Warn("Twice.")

    lu.assertEquals(self.env.printed, { "[TestResource] Warning: Twice." })
end

function TestUtilLogging:test_DebugWarn_prints_nothing_when_debug_is_off()
    self.env.GetConvarInt = function()
        return 0
    end

    self.Util.DebugWarn(nil, "Hidden.")

    lu.assertEquals(self.env.printed, {})
end

function TestUtilLogging:test_DebugWarn_prints_once_per_key_when_owner_has_debug_on()
    self.Util.SetDebug("owner", true)

    self.Util.DebugWarn("owner", "First.", nil, "key")
    self.Util.DebugWarn("owner", "Second.", nil, "key")

    lu.assertEquals(self.env.printed, { "[TestResource] Debug: First." })
end

function TestUtilLogging:test_CallSafely_returns_true_and_prints_nothing_when_handler_works()
    local seen
    local ok = self.Util.CallSafely("A loop failed:", "Loop", "named", function(value)
        seen = value
    end, 7)

    lu.assertTrue(ok)
    lu.assertEquals({ seen, self.env.printed }, { 7, {} })
end

function TestUtilLogging:test_CallSafely_prints_error_with_detail_and_reason_when_handler_fails()
    local ok = self.Util.CallSafely("A loop failed:", "Loop", "named", function()
        error("broken", 0)
    end)

    lu.assertFalse(ok)
    lu.assertEquals(self.env.printed, {
        "[TestResource] Error: A loop failed:\n  Loop: named\n  broken",
    })
end

function TestUtilLogging:test_CallSafely_prints_only_reason_when_there_is_no_label()
    self.Util.CallSafely("It failed:", nil, nil, function()
        error("broken", 0)
    end)

    lu.assertEquals(self.env.printed, { "[TestResource] Error: It failed:\n  broken" })
end

function TestUtilLogging:test_CallOwned_calls_callback_with_arguments()
    local seen
    self.Util.CallOwned("owner", "A ledger", "onClose", function(first, second)
        seen = { first, second }
    end, 1, 2)

    lu.assertEquals({ seen, self.env.printed }, { { 1, 2 }, {} })
end

function TestUtilLogging:test_CallOwned_warns_with_resource_and_error_when_callback_fails()
    self.Util.CallOwned("owner", "A ledger", "onClose", function()
        error("broken", 0)
    end)

    lu.assertEquals(self.env.printed, {
        "[TestResource] Warning: A ledger's onClose failed:\n  Resource: owner\n  Error: broken",
    })
end

os.exit(lu.LuaUnit.run())
