-- Unit tests for tests/support/dividers.lua, which finds divider lines that show
-- with nothing between them in a modeled menu layout

local lu = require("luaunit")
local Dividers = require("support.dividers")

--- Reads fields from a table of values.
---@param values table
---@return fun(path: string): any
local function reader(values)
    return function(path)
        return values[path]
    end
end

TestDividersFindStacked = {}

function TestDividersFindStacked.test_content_between_dividers_finds_nothing()
    local layout = {
        { name = "top", divider = true },
        { name = "text" },
        { name = "bottom", divider = true },
    }

    lu.assertEquals(Dividers.FindStacked(layout), {})
end

function TestDividersFindStacked.test_adjacent_dividers_are_found()
    local layout = {
        { name = "text" },
        { name = "top", divider = true },
        { name = "bottom", divider = true },
    }

    lu.assertEquals(Dividers.FindStacked(layout), { "top + bottom" })
end

function TestDividersFindStacked.test_hidden_content_between_dividers_counts_as_nothing()
    local layout = {
        { name = "top", divider = true },
        { name = "price", shown = Dividers.When("price.visible") },
        { name = "bottom", divider = true },
    }

    lu.assertEquals(
        Dividers.FindStacked(
            layout,
            reader({
                ["price.visible"] = false,
            })
        ),
        {
            "top + bottom",
        }
    )
end

function TestDividersFindStacked.test_hidden_divider_is_skipped()
    local layout = {
        { name = "top", divider = true },
        { name = "middle", divider = true, shown = false },
        { name = "text" },
    }

    lu.assertEquals(Dividers.FindStacked(layout), {})
end

function TestDividersFindStacked.test_three_stacked_dividers_give_two_pairs()
    local layout = {
        { name = "a", divider = true },
        { name = "b", divider = true },
        { name = "c", divider = true },
    }

    lu.assertEquals(Dividers.FindStacked(layout), { "a + b", "b + c" })
end

TestDividersConditions = {}

function TestDividersConditions.test_When_shows_on_wanted_value()
    local shown = Dividers.When("flag")

    lu.assertEquals({ shown(reader({ flag = true })), shown(reader({})) }, { true, false })
end

function TestDividersConditions.test_Unless_hides_on_value()
    local shown = Dividers.Unless("flag")

    lu.assertEquals({ shown(reader({ flag = true })), shown(reader({})) }, { false, true })
end

os.exit(lu.LuaUnit.run())
