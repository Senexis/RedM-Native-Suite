-- Unit tests for tools/style.lua, the house style checker: each test case
-- writes a fixture file, runs the checker on it and reads its findings

local lu = require("luaunit")
local Process = require("support.process")

-- A fixture in tests/, where luaunit's test case and fixture names are allowed
local TEST_FIXTURE <const> = "tests/tools/style_fixture.tmp.lua"

--- Writes a fixture file.
---@param path string Where to write it.
---@param lines string[] Its lines.
local function writeFixture(path, lines)
    local file = assert(io.open(path, "wb"))
    file:write(table.concat(lines, "\n"), "\n")
    file:close()
end

--- Runs the style checker with some rules on one file.
---@param rules string The rules, joined with commas.
---@param path string The file to check.
---@return boolean passed Whether the checker found nothing.
---@return string[] findings The findings' rule ids, in order.
local function checkStyle(rules, path)
    local passed, lines = Process.RunLua("tools/style.lua", "--rules", rules, path)
    local findings = {}
    for _, line in ipairs(lines) do
        findings[#findings + 1] = line:match(":%d+: %[([%w-]+)%]")
    end

    return passed, findings
end

TestStyle = {}

function TestStyle:setUp()
    self.path = os.tmpname()
    self.testPath = TEST_FIXTURE
end

function TestStyle:tearDown()
    os.remove(self.path)
    os.remove(self.testPath)
end

function TestStyle:test_passes_when_file_follows_rules()
    writeFixture(self.path, {
        "--- Gets the answer.",
        "---@return integer answer",
        "local function getAnswer()",
        "    return 42",
        "end",
    })

    local passed, findings = checkStyle("docblock,doc-verb,comment-period", self.path)

    lu.assertTrue(passed)
    lu.assertEquals(findings, {})
end

function TestStyle:test_reports_docblock_when_function_has_none()
    writeFixture(self.path, {
        "local function getAnswer()",
        "    return 42",
        "end",
    })

    local passed, findings = checkStyle("docblock", self.path)

    lu.assertFalse(passed)
    lu.assertEquals(findings, { "docblock" })
end

function TestStyle:test_reports_doc_verb_when_summary_starts_with_imperative()
    writeFixture(self.path, {
        "--- Get the answer.",
        "local function getAnswer()",
        "    return 42",
        "end",
    })

    local _, findings = checkStyle("doc-verb", self.path)

    lu.assertEquals(findings, { "doc-verb" })
end

function TestStyle:test_reports_docblock_sentences_when_summary_has_three()
    writeFixture(self.path, {
        "--- Gets one. Gets two. Gets three.",
        "local function getAnswer()",
        "    return 42",
        "end",
    })

    local _, findings = checkStyle("docblock-sentences", self.path)

    lu.assertEquals(findings, { "docblock-sentences" })
end

function TestStyle:test_reports_comment_period_when_inline_comment_ends_with_period()
    writeFixture(self.path, {
        "-- The answer.",
        "local answer = 42",
        "return answer",
    })

    local _, findings = checkStyle("comment-period", self.path)

    lu.assertEquals(findings, { "comment-period" })
end

function TestStyle:test_reports_comment_width_when_comment_is_longer_than_80()
    writeFixture(self.path, {
        "-- " .. ("x"):rep(81),
        "return nil",
    })

    local _, findings = checkStyle("comment-width", self.path)

    lu.assertEquals(findings, { "comment-width" })
end

function TestStyle:test_reports_short_name_when_local_is_one_letter()
    writeFixture(self.path, {
        "local q = 1",
        "return q",
    })

    local _, findings = checkStyle("short-name", self.path)

    lu.assertEquals(findings, { "short-name" })
end

function TestStyle:test_summary_orders_equal_counts_by_rule_name()
    writeFixture(self.path, {
        "-- The answer.",
        "local q = 1",
        "return q",
    })

    local _, lines = Process.RunLua("tools/style.lua", "--summary", "--rules", "short-name,comment-period", self.path)
    local rules = {}
    for _, line in ipairs(lines) do
        local rule = line:match("^%s*%d+%s+([%w-]+)$")
        if rule then
            rules[#rules + 1] = rule
        end
    end

    lu.assertEquals(rules, { "comment-period", "short-name" })
end

function TestStyle:test_reports_pascal_case_when_table_function_is_snake_case_outside_tests()
    writeFixture(self.path, {
        "local Module = {}",
        "--- Gets the answer.",
        "function Module:test_answer()",
        "    return 42",
        "end",
        "return Module",
    })

    local _, findings = checkStyle("pascal-case,docblock", self.path)

    lu.assertEquals(findings, { "pascal-case" })
end

function TestStyle:test_allows_luaunit_names_without_docblocks_in_tests()
    writeFixture(self.testPath, {
        "TestAnswer = {}",
        "function TestAnswer:setUp()",
        "    self.answer = 42",
        "end",
        "function TestAnswer:test_answer_is_42()",
        "    return self.answer == 42",
        "end",
    })

    local passed, findings = checkStyle("pascal-case,docblock", self.testPath)

    lu.assertTrue(passed)
    lu.assertEquals(findings, {})
end

function TestStyle:test_reports_docblock_for_other_functions_in_tests()
    writeFixture(self.testPath, {
        "TestAnswer = {}",
        "function TestAnswer:helper()",
        "    return 42",
        "end",
    })

    local _, findings = checkStyle("pascal-case,docblock", self.testPath)

    lu.assertEquals(findings, { "pascal-case", "docblock" })
end

os.exit(lu.LuaUnit.run())
