-- Integration tests for native-lib's Server calls, run against the mock with a
-- resource's client and server side: callbacks and their answers, missing
-- callbacks, rate limits, aces and queues

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- The server side's callbacks; order lists the queued calls' steps
local SERVER_SOURCE <const> = [[
local Server = NativeLib.Server
order = {}
Server.RegisterCallback("add", function(_, a, b)
    return true, a + b
end)
Server.RegisterCallback("refuse", function()
    return false, "Not now"
end)
Server.RegisterCallback("limited", function() end, { rateLimit = { count = 1, perMs = 10000 } })
Server.RegisterCallback("admin", function() end, { ace = "emotes.admin" })
Server.RegisterCallback("slow", function(_, label)
    order[#order + 1] = "start " .. label
    Wait(100)
    order[#order + 1] = "end " .. label
end, { queue = true })
]]

TestLibraryServer = {}

function TestLibraryServer:setUp()
    self.mock = Lib.Start()
    self.server = Lib.StartServerConsumer(self.mock, "native-emotes", SERVER_SOURCE)
end

function TestLibraryServer:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Sends a request from native-emotes in a thread.
---@param ... any The request's arguments.
---@return table results What Request returns, packed, once it answers.
function TestLibraryServer:Request(...)
    local arguments = table.pack(...)
    local results = {}
    self.mock.spawn("native-emotes", function()
        local answer = table.pack(Lib.Get(self.mock, "native-emotes").Server.Request(table.unpack(arguments, 1, arguments.n)))
        table.move(answer, 1, answer.n, 1, results)
        results.n = answer.n
    end)
    return results
end

--- Sends a request and runs frames until it answers.
---@param ... any The request's arguments.
---@return table results What Request returns, packed.
function TestLibraryServer:RequestNow(...)
    local results = self:Request(...)
    self.mock.ticks(3)
    return results
end

--- Reads a text value as native-emotes.
---@param value any
---@return string
function TestLibraryServer:ToString(value)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return lib.Text.ToString(value)
    end)
end

function TestLibraryServer:test_Request_returns_callback_values()
    local results = self:RequestNow("add", 2, 3)

    lu.assertEquals({ results[1], results[2] }, { true, 5 })
end

function TestLibraryServer:test_Request_returns_refusal_with_reason()
    local results = self:RequestNow("refuse")

    lu.assertEquals({ results[1], results[2] }, { false, "Not now" })
end

function TestLibraryServer:test_Request_returns_false_when_callback_is_missing()
    local results = self:RequestNow("nothing")

    lu.assertFalse(results[1])
end

function TestLibraryServer:test_Request_gives_failed_text_when_callback_is_missing()
    local results = self:RequestNow("nothing")

    lu.assertEquals(self:ToString(results[2]), "Something went wrong.")
end

function TestLibraryServer:test_Request_answers_first_call_within_rate_limit()
    local results = self:RequestNow("limited")

    lu.assertTrue(results[1])
end

function TestLibraryServer:test_Request_refuses_call_past_rate_limit()
    self:RequestNow("limited")

    local results = self:RequestNow("limited")

    lu.assertFalse(results[1])
end

function TestLibraryServer:test_Request_gives_wait_text_when_past_rate_limit()
    self:RequestNow("limited")

    local results = self:RequestNow("limited")

    lu.assertStrContains(self:ToString(results[2]), "Wait")
end

function TestLibraryServer:test_Request_refuses_call_without_ace()
    local results = self:RequestNow("admin")

    lu.assertFalse(results[1])
end

function TestLibraryServer:test_Request_answers_each_queued_call()
    local first = self:Request("slow", "a")
    local second = self:Request("slow", "b")

    self.mock.ticks(30)

    lu.assertNotNil(first[1])
    lu.assertNotNil(second[1])
end

function TestLibraryServer:test_Request_runs_queued_calls_one_at_a_time()
    self:Request("slow", "a")
    self:Request("slow", "b")

    self.mock.ticks(30)

    lu.assertEquals(table.concat(self.server.order, ","), "start a,end a,start b,end b")
end

os.exit(lu.LuaUnit.run())
