-- Integration tests for native-lib's Consumers in a resource, run against the
-- mock: one dispatcher per consumer, the events after and before that each
-- hears, and consumers that stopped or fail

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- The error a failing dispatcher logs
local DISPATCHER_ERROR <const> = "dispatcher failed"

TestLibraryConsumers = {}

function TestLibraryConsumers:setUp()
    self.mock = Lib.Start()
    self.heard = {}
end

function TestLibraryConsumers:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Consumers.
---@param body function Gets Consumers.
---@return any ... What body returns.
function TestLibraryConsumers:CallConsumers(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Consumers)
    end)
end

--- Registers shop-a, shop-b and shop-c, whose dispatchers note what they hear;
--- shop-c cancels before events.
function TestLibraryConsumers:RegisterShops()
    self:CallConsumers(function(Consumers)
        for _, resource in ipairs({ "shop-a", "shop-b", "shop-c" }) do
            Consumers.Register(resource, function(message)
                self.heard[#self.heard + 1] = ("%s %s %s%s"):format(resource, message.call, message.name, message.all and " all" or "")
                if message.call == "before" and resource == "shop-c" then return false end
                return true
            end)
        end
    end)
end

--- Gets what the dispatchers heard, sorted and joined.
---@return string
function TestLibraryConsumers:GetHeard()
    table.sort(self.heard)
    return table.concat(self.heard, ", ")
end

--- Has shop-a listen to use before and shop-c listen to all of them.
function TestLibraryConsumers:ListenToUse()
    self:CallConsumers(function(Consumers)
        Consumers.SetListening("shop-a", "use", "before", false, true)
        Consumers.SetListening("shop-c", "use", "before", true, true)
    end)
end

--- Fails as a dead function reference does.
local function fail()
    error("Execution of function reference in script host failed")
end

function TestLibraryConsumers:test_GetCaller_returns_this_resource_when_call_is_local()
    local caller = self:CallConsumers(function(Consumers)
        return Consumers.GetCaller()
    end)

    lu.assertEquals(caller, "native-emotes")
end

function TestLibraryConsumers:test_Has_returns_true_when_registered()
    self:RegisterShops()

    local has = self:CallConsumers(function(Consumers)
        return Consumers.Has("shop-a")
    end)

    lu.assertTrue(has)
end

function TestLibraryConsumers:test_Emit_reaches_listener_to_all_but_not_owner()
    self:RegisterShops()

    self:CallConsumers(function(Consumers)
        Consumers.SetListening("shop-b", "close", "after", true, true)
        Consumers.Emit("shop-a", "close", {})
    end)

    lu.assertEquals(self:GetHeard(), "shop-b event close all")
end

function TestLibraryConsumers:test_Emit_reaches_owner_when_owner_always_gets_event()
    self:RegisterShops()

    self:CallConsumers(function(Consumers)
        Consumers.Emit("shop-a", "enter", {}, true)
    end)

    lu.assertEquals(self:GetHeard(), "shop-a event enter")
end

function TestLibraryConsumers:test_Emit_reaches_each_listener_when_event_is_suite_resource_own()
    self:RegisterShops()

    self:CallConsumers(function(Consumers)
        Consumers.SetListening("shop-a", "open", "after", false, true)
        Consumers.SetListening("shop-b", "open", "after", true, true)
        Consumers.Emit(nil, "open", {})
    end)

    lu.assertEquals(self:GetHeard(), "shop-a event open, shop-b event open all")
end

function TestLibraryConsumers:test_Check_returns_false_when_listener_to_all_cancels()
    self:RegisterShops()
    self:ListenToUse()

    local allowed = self:CallConsumers(function(Consumers)
        return Consumers.Check("shop-a", "use", {})
    end)

    lu.assertFalse(allowed)
end

function TestLibraryConsumers:test_Check_asks_owner_first()
    self:RegisterShops()
    self:ListenToUse()

    self:CallConsumers(function(Consumers)
        Consumers.Check("shop-a", "use", {})
    end)

    lu.assertEquals(self.heard[1], "shop-a before use")
end

function TestLibraryConsumers:test_Check_returns_true_when_canceller_is_forgotten()
    self:RegisterShops()
    self:ListenToUse()

    local allowed = self:CallConsumers(function(Consumers)
        Consumers.Forget("shop-c")
        return Consumers.Check("shop-a", "use", {})
    end)

    lu.assertTrue(allowed)
end

function TestLibraryConsumers:test_Forget_stops_consumer_listening()
    self:RegisterShops()
    self:ListenToUse()

    local listening = self:CallConsumers(function(Consumers)
        Consumers.Forget("shop-c")
        return Consumers.GetListening("before", "all", "use")
    end)

    lu.assertEquals(listening, {})
end

function TestLibraryConsumers:test_Call_returns_nil_when_consumer_stopped()
    Lib.StartConsumer(self.mock, "shop-gone")
    self.mock.stop("shop-gone")

    local result = self:CallConsumers(function(Consumers)
        Consumers.Register("shop-gone", fail)
        Consumers.SetListening("shop-gone", "close", "after", true, true)
        Consumers.Emit(nil, "close", {})
        return Consumers.Call("shop-gone", { call = "use" })
    end)

    lu.assertNil(result)
end

function TestLibraryConsumers:test_Call_logs_nothing_when_stopped_consumer_fails()
    Lib.StartConsumer(self.mock, "shop-gone")
    self.mock.stop("shop-gone")

    self:CallConsumers(function(Consumers)
        Consumers.Register("shop-gone", fail)
        Consumers.SetListening("shop-gone", "close", "after", true, true)
        Consumers.Emit(nil, "close", {})
        Consumers.Call("shop-gone", { call = "use" })
    end)

    lu.assertEquals(Lib.CountLog(self.mock, DISPATCHER_ERROR), 0)
end

function TestLibraryConsumers:test_Call_logs_error_when_running_consumer_fails()
    self:CallConsumers(function(Consumers)
        Consumers.Register("shop-a", fail)
        Consumers.Call("shop-a", { call = "use" })
    end)

    lu.assertEquals(Fixture.TakeLogLines(self.mock, DISPATCHER_ERROR), 1)
end

os.exit(lu.LuaUnit.run())
