-- Integration tests of what native-shop and the demos use per frame against
-- the mock: threads resumed and bytes allocated while the shop is closed and
-- idle, open and idle on a few menus, busy (scrolling, stepping, switching
-- tabs), and closed again. Each budget missed fails a test

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Demos = require("support.demos")

-- How many frames each measurement runs
local FRAMES <const> = 600

-- How long a frame of the mock takes, in ms
local FRAME_MS <const> = 16

-- The most the core may allocate per frame while a menu is open and idle, in
-- bytes
local OPEN_BYTES_BUDGET <const> = 16

-- The most the core may allocate per frame while busy, in bytes. They include
-- the mock's own UI, which answers every request with a new window of rows
local BUSY_SCROLL_BYTES <const> = 65000
local BUSY_STEP_BYTES <const> = 26000
local BUSY_TAB_BYTES <const> = 6000

-- The resources measured
local RESOURCES <const> = { "native-shop", "base-demos" }

-- The menus measured open and idle
local IDLE_MENUS <const> = { "demos", "rows", "bound", "lists" }

-- The running test's mock
local Mock

--- Gets the core's globals.
---@return table env
local function getCore()
    return Mock.resources["native-shop"].env
end

--- Runs FRAMES frames, each after an optional action, and gives back what each
--- resource used per frame.
---@param action fun(frame: integer)? What the player does before a frame.
---@return table<string, table> perFrame { resumes, bytes } by resource.
local function measure(action)
    Mock.startUsage(RESOURCES)
    for frame = 1, FRAMES do
        if action then
            action(frame)
        end

        Mock.ticks(1)
    end

    local usage = Mock.stopUsage()
    local perFrame = {}
    for _, resource in ipairs(RESOURCES) do
        perFrame[resource] = {
            resumes = usage[resource].resumes / FRAMES,
            bytes = usage[resource].bytes / FRAMES,
        }
    end

    return perFrame
end

--- Opens a demo menu and waits until it shows.
---@param id string The menu's id.
local function openMenu(id)
    Demos.Open(Mock, id)
end

--- Closes the shop and lets it settle.
local function closeMenu()
    Demos.Call(Mock, "Close")
    Mock.ticks(60)
end

--- Gets the most threads the core may resume a frame while closed: its watches,
--- once every NativeLib.GetWatchIntervalMs().
---@return number resumes
local function getClosedResumes()
    return FRAME_MS / getCore().NativeLib.GetWatchIntervalMs() + 0.01
end

--- Focuses the row that shows a label; fails when none does.
---@param label string
local function focusLabel(label)
    for index = 0, Mock.shopApp.size - 1 do
        if Mock.player.rowLabel(index) == label then
            Mock.player.focus(index)
            Mock.ticks(5)
            return
        end
    end

    lu.fail(("no row shows '%s'"):format(label))
end

--- Scrolls the 10,000-row lazy list a few rows a frame, as a mouse wheel does.
local function scroll()
    for _ = 1, 3 do
        Mock.player.down()
    end

    Mock.post(1, 0x15F05555, Mock.shopApp.focus - 4, 11)
end

--- Steps a range back and forth every ten frames.
---@param frame integer
local function step(frame)
    Mock.player.adjust(frame % 20 < 10 and 1 or -1)
end

--- Switches to the next tab every ten frames.
---@param frame integer
local function switchTab(frame)
    if frame % 10 == 0 then
        Mock.player.tab(1)
    end
end

TestFrameBudgets = {}

function TestFrameBudgets:setUp()
    Mock = Demos.Start()
    self.mock = Mock
end

function TestFrameBudgets:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
    Mock = nil
end

function TestFrameBudgets.test_core_runs_only_its_watches_when_closed()
    local used = measure()

    lu.assertTrue(used["native-shop"].resumes <= getClosedResumes(), ("%.2f threads a frame"):format(used["native-shop"].resumes))
end

function TestFrameBudgets.test_core_allocates_nothing_when_closed()
    local used = measure()

    lu.assertTrue(used["native-shop"].bytes <= 1, ("%.1f bytes a frame"):format(used["native-shop"].bytes))
end

function TestFrameBudgets.test_demos_run_nothing_when_closed()
    local used = measure()

    lu.assertTrue(used["base-demos"].resumes < 0.1, ("%.2f threads a frame"):format(used["base-demos"].resumes))
end

for _, id in ipairs(IDLE_MENUS) do
    TestFrameBudgets[("test_core_runs_one_loop_when_idle_on_%s"):format(id)] = function()
        openMenu(id)

        local used = measure()

        lu.assertTrue(used["native-shop"].resumes <= 1.01, ("%.2f threads a frame"):format(used["native-shop"].resumes))
    end

    TestFrameBudgets[("test_core_allocates_within_budget_when_idle_on_%s"):format(id)] = function()
        openMenu(id)

        local used = measure()

        lu.assertTrue(used["native-shop"].bytes <= OPEN_BYTES_BUDGET, ("%.1f bytes a frame"):format(used["native-shop"].bytes))
    end
end

function TestFrameBudgets.test_core_allocates_within_budget_when_scrolling()
    openMenu("long")

    local used = measure(scroll)

    lu.assertTrue(used["native-shop"].bytes <= BUSY_SCROLL_BYTES, ("%.1f bytes a frame"):format(used["native-shop"].bytes))
end

function TestFrameBudgets.test_core_allocates_within_budget_when_stepping()
    openMenu("values")
    focusLabel("Volume")

    local used = measure(step)

    lu.assertTrue(used["native-shop"].bytes <= BUSY_STEP_BYTES, ("%.1f bytes a frame"):format(used["native-shop"].bytes))
end

function TestFrameBudgets.test_core_allocates_within_budget_when_switching_tabs()
    openMenu("tabs")

    local used = measure(switchTab)

    lu.assertTrue(used["native-shop"].bytes <= BUSY_TAB_BYTES, ("%.1f bytes a frame"):format(used["native-shop"].bytes))
end

--- Opens and closes every menu measured, idle and busy, as a player would.
local function useEveryMenu()
    for _, id in ipairs(IDLE_MENUS) do
        openMenu(id)
        closeMenu()
    end

    openMenu("long")
    measure(scroll)
    closeMenu()
    openMenu("values")
    focusLabel("Volume")
    measure(step)
    closeMenu()
    openMenu("tabs")
    measure(switchTab)
    closeMenu()
end

function TestFrameBudgets.test_core_stops_every_loop_when_closed_again()
    useEveryMenu()

    local used = measure()

    lu.assertTrue(used["native-shop"].resumes <= getClosedResumes(), ("%.2f threads a frame"):format(used["native-shop"].resumes))
end

function TestFrameBudgets.test_demos_stop_every_loop_when_closed_again()
    useEveryMenu()

    local used = measure()

    lu.assertTrue(used["base-demos"].resumes < 0.1, ("%.2f threads a frame"):format(used["base-demos"].resumes))
end

os.exit(lu.LuaUnit.run())
