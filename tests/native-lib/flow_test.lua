-- Integration tests for native-lib's Flow in a resource, run against the
-- mock: flow blocks, the state machines entered from them, their
-- transitions and their release

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

TestLibraryFlow = {}

function TestLibraryFlow:setUp()
    self.mock = Lib.Start()
    self.machine = self.mock.u32(self.mock.joaat("ABILITIES"))
end

function TestLibraryFlow:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Flow and the abilities flow block.
---@param body function Gets Flow and the block.
---@return any ... What body returns.
function TestLibraryFlow:CallFlow(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Flow, lib.Flow.Request("abilities_flow"))
    end)
end

--- Enters the abilities state machine as native-emotes.
function TestLibraryFlow:Enter()
    self:CallFlow(function(Flow, block)
        Flow.Enter(block, "abilities_entry", "ABILITIES")
    end)
end

function TestLibraryFlow:test_Request_returns_loaded_block()
    local loaded = self:CallFlow(function(Flow, block)
        return Flow.IsLoaded(block)
    end)

    lu.assertTrue(loaded)
end

function TestLibraryFlow:test_Enter_creates_machine()
    local entered, created = self:CallFlow(function(Flow, block)
        return Flow.Enter(block, "abilities_entry", "ABILITIES")
    end)

    lu.assertTrue(entered)
    lu.assertTrue(created)
end

function TestLibraryFlow:test_Enter_keeps_machine_when_it_exists()
    self:Enter()

    local entered, created = self:CallFlow(function(Flow, block)
        return Flow.Enter(block, "abilities_entry", "ABILITIES")
    end)

    lu.assertTrue(entered)
    lu.assertFalse(created)
end

function TestLibraryFlow:test_StateMachineExists_returns_true_when_entered()
    self:Enter()

    local exists = self:CallFlow(function(Flow)
        return Flow.StateMachineExists("ABILITIES")
    end)

    lu.assertTrue(exists)
end

function TestLibraryFlow:test_RequestTransition_returns_true_when_taken()
    self:Enter()

    local taken = self:CallFlow(function(Flow)
        return Flow.RequestTransition("ABILITIES", "TO_SKILLSLOT")
    end)

    lu.assertTrue(taken)
end

function TestLibraryFlow:test_RequestTransition_asks_machine_for_hash()
    self:Enter()

    self:CallFlow(function(Flow)
        Flow.RequestTransition("ABILITIES", "TO_SKILLSLOT")
    end)

    lu.assertEquals(self.mock.machines[self.machine].transitions[1], self.mock.u32(self.mock.joaat("TO_SKILLSLOT")))
end

function TestLibraryFlow:test_RequestTransition_returns_false_when_machine_is_busy()
    self:Enter()
    self.mock.machines[self.machine].busyFrames = 2

    local taken = self:CallFlow(function(Flow)
        return Flow.RequestTransition("ABILITIES", "TO_SKILLSLOT")
    end)

    lu.assertFalse(taken)
end

function TestLibraryFlow:test_RequestExit_returns_false_when_machine_is_busy()
    self:Enter()
    self.mock.machines[self.machine].busyFrames = 2

    local exited = self:CallFlow(function(Flow)
        return Flow.RequestExit("ABILITIES")
    end)

    lu.assertFalse(exited)
end

function TestLibraryFlow:test_Release_destroys_machine_and_clears_holder()
    self:Enter()

    local exists, holder = self:CallFlow(function(Flow, block)
        local released = { machine = true, block = block }
        Flow.Release(released, "ABILITIES")
        return Flow.StateMachineExists("ABILITIES"), released
    end)

    lu.assertFalse(exists)
    lu.assertNil(holder.block)
    lu.assertFalse(holder.machine)
end

function TestLibraryFlow:test_Release_releases_block()
    self:Enter()

    self:CallFlow(function(Flow, block)
        Flow.Release({ machine = true, block = block }, "ABILITIES")
    end)

    lu.assertTrue(self.mock.flows[self.mock.u32(self.mock.joaat("abilities_flow"))].released)
end

function TestLibraryFlow:test_IsExiting_returns_false_when_machine_does_not_exist()
    local exiting = self:CallFlow(function(Flow)
        return Flow.IsExiting("ABILITIES")
    end)

    lu.assertFalse(exiting)
end

function TestLibraryFlow:test_IsExiting_returns_true_while_machine_exits()
    self:Enter()
    self.mock.machines[self.machine].exitFrames = 3

    local exiting = self:CallFlow(function(Flow)
        return Flow.IsExiting("ABILITIES")
    end)

    lu.assertTrue(exiting)
end

function TestLibraryFlow:test_IsExiting_returns_false_when_exit_is_done()
    self:Enter()

    local exiting = self:CallFlow(function(Flow)
        return Flow.IsExiting("ABILITIES")
    end)

    lu.assertFalse(exiting)
end

--- Waits for the abilities machine's exit in a thread of native-emotes.
---@param timeoutMs integer
---@return table result exited, once the wait ends.
function TestLibraryFlow:WaitForExit(timeoutMs)
    local result = {}
    self.mock.spawn("native-emotes", function()
        result.exited = Lib.Get(self.mock, "native-emotes").Flow.WaitForExit("ABILITIES", timeoutMs)
    end)
    return result
end

function TestLibraryFlow:test_WaitForExit_returns_true_once_exit_finishes()
    self:Enter()
    self.mock.machines[self.machine].exitFrames = 3

    local result = self:WaitForExit(1000)
    self.mock.ticks(2)
    lu.assertNil(result.exited)

    self.mock.ticks(4)
    lu.assertTrue(result.exited)
end

function TestLibraryFlow:test_WaitForExit_returns_true_when_machine_does_not_exist()
    local result = self:WaitForExit(1000)
    self.mock.ticks(1)

    lu.assertTrue(result.exited)
end

function TestLibraryFlow:test_WaitForExit_returns_false_when_exit_takes_too_long()
    self:Enter()
    self.mock.machines[self.machine].exitFrames = 100000

    local result = self:WaitForExit(50)
    self.mock.ticks(200)

    lu.assertFalse(result.exited)
end

os.exit(lu.LuaUnit.run())
