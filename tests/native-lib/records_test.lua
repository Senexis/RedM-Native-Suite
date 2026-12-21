-- Integration tests for native-lib's Records in a resource, run against the
-- mock: creating a record from defaults, checking a definition's keys and
-- setting one key after its rule

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

TestLibraryRecords = {}

function TestLibraryRecords:setUp()
    self.mock = Lib.Start()
end

function TestLibraryRecords:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Records.
---@param body function Gets Records.
---@return any ... What body returns.
function TestLibraryRecords:CallRecords(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Records)
    end)
end

--- Builds the rules a record's keys have.
---@return table rules
local function buildRules()
    return {
        count = {
            check = function(value)
                return type(value) == "number"
            end,
            want = "a number",
        },
        label = {
            check = function(value)
                return type(value) == "string"
            end,
            want = "a text",
            clearable = true,
        },
    }
end

function TestLibraryRecords:test_IsTextList_takes_false_and_lists_of_texts()
    local results = self:CallRecords(function(Records)
        return {
            Records.IsTextList(false),
            Records.IsTextList({ "a", "b" }),
            Records.IsTextList({}),
        }
    end)

    lu.assertEquals(results, { true, true, true })
end

function TestLibraryRecords:test_IsTextList_refuses_other_values_and_holes()
    local results = self:CallRecords(function(Records)
        return {
            Records.IsTextList(nil),
            Records.IsTextList("a"),
            Records.IsTextList({ name = "a" }),
            Records.IsTextList({ true }),
        }
    end)

    lu.assertEquals(results, { false, false, false, false })
end

function TestLibraryRecords:test_Create_copies_defaults_and_given_keys()
    local defaults = { count = 1, tags = { "a" } }

    local record = self:CallRecords(function(Records)
        return Records.Create(defaults, { count = 5, ignored = true })
    end)

    lu.assertEquals(record, { count = 5, tags = { "a" } })
    lu.assertNotIs(record.tags, defaults.tags)
end

function TestLibraryRecords:test_Check_names_unknown_key()
    local problem = self:CallRecords(function(Records)
        return Records.Check({ nope = 1 }, buildRules(), {})
    end)

    lu.assertEquals(problem, '"nope" isn\'t a key here')
end

function TestLibraryRecords:test_Check_names_wrong_value()
    local problem = self:CallRecords(function(Records)
        return Records.Check({ count = "two" }, buildRules(), {})
    end)

    lu.assertEquals(problem, "count should be a number")
end

function TestLibraryRecords:test_Check_skips_keys_checked_elsewhere()
    local problem = self:CallRecords(function(Records)
        return Records.Check({ id = "x", count = 2 }, buildRules(), { id = true })
    end)

    lu.assertNil(problem)
end

function TestLibraryRecords:test_Set_stores_copy_of_checked_value()
    local target = {}

    local ok = self:CallRecords(function(Records)
        return Records.Set(target, buildRules(), "count", 3)
    end)

    lu.assertTrue(ok)
    lu.assertEquals(target.count, 3)
end

function TestLibraryRecords:test_Set_refuses_wrong_value_and_unknown_key()
    local target = { count = 1 }

    local results = self:CallRecords(function(Records)
        local rules = buildRules()
        local wrongOk, wrongProblem = Records.Set(target, rules, "count", "two")
        local unknownOk, unknownProblem = Records.Set(target, rules, "nope", 1)
        return { wrongOk, wrongProblem, unknownOk, unknownProblem }
    end)

    lu.assertEquals(results, {
        false,
        "count should be a number",
        false,
        '"nope" isn\'t a key here',
    })
    lu.assertEquals(target, { count = 1 })
end

function TestLibraryRecords:test_Set_clears_only_clearable_key_with_nil()
    local target = { count = 1, label = "x" }

    local results = self:CallRecords(function(Records)
        local rules = buildRules()
        local clearedOk = Records.Set(target, rules, "label", nil)
        local countOk, countProblem = Records.Set(target, rules, "count", nil)
        return { clearedOk, countOk, countProblem }
    end)

    lu.assertEquals(results, { true, false, "count should be a number" })
    lu.assertEquals(target, { count = 1 })
end

function TestLibraryRecords:test_Put_replaces_in_place_or_appends()
    local first = { id = 1 }
    local second = { id = 2 }
    local third = { id = 3 }
    local list = { first, second }

    self:CallRecords(function(Records)
        Records.Put(list, third, first)
        Records.Put(list, { id = 4 })
        Records.Put(list, { id = 5 }, { id = "not in the list" })
    end)

    lu.assertEquals(list, { third, second, { id = 4 }, { id = 5 } })
end

function TestLibraryRecords:test_Remove_takes_record_out_and_ignores_others()
    local first = { id = 1 }
    local second = { id = 2 }
    local list = { first, second }

    self:CallRecords(function(Records)
        Records.Remove(list, first)
        Records.Remove(list, { id = 2 })
    end)

    lu.assertEquals(list, { second })
end

os.exit(lu.LuaUnit.run())
