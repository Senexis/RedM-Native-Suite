-- Integration tests for the demos' Examples menu, run against the mock with
-- native-shop and every store example: it lists every example, opens each one
-- and grays out one that isn't started

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

-- The running test's mock and the examples' world
local Mock, World

TestExamplesMenu = {}

function TestExamplesMenu:setUp()
    local names = { "base-demos" }
    for _, name in ipairs(Examples.NAMES) do
        names[#names + 1] = name
    end

    World = Examples.Start(names)
    Mock = World.Mock
    self.mock = Mock
end

function TestExamplesMenu:tearDown()
    Mock.run("base-demos", function()
        World.demos.NativeShop.Close()
    end)
    Mock.ticks(5)
    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
end

--- Opens the demos' Examples menu and lets it settle.
local function openExamples()
    Mock.run("base-demos", function()
        World.demos.NativeShop.Open("examples")
    end)
    Mock.ticks(10)
end

function TestExamplesMenu.test_lists_every_example()
    openExamples()

    lu.assertEquals(Mock.player.title(), "EXAMPLES")
    lu.assertEquals(Mock.shopApp.size, #Examples.NAMES)
end

function TestExamplesMenu.test_select_opens_each_example_and_back_returns()
    openExamples()

    for index, name in ipairs(Examples.NAMES) do
        World.Focus(index - 1)
        World.Press("select")
        Mock.ticks(6)
        lu.assertNotEquals(Mock.player.title(), "EXAMPLES", name .. " did not open")
        Mock.player.back()
        Mock.ticks(8)

        lu.assertEquals(Mock.player.title(), "EXAMPLES", "Back from " .. name)
    end
end

function TestExamplesMenu.test_grays_out_example_when_not_started()
    World.started["example-tailor"] = false

    openExamples()
    World.Focus(3)

    local selectPrompt = Mock.player.prompt("select")
    lu.assertEvalToTrue(selectPrompt == nil or not selectPrompt.enabled, "a stopped example can still be opened")
end

os.exit(lu.LuaUnit.run())
