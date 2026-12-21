-- Unit tests for native-lib's ApiHelpers (shared/api_helpers.lua): the helpers
-- every suite API shares, the listener registry above all, with a stub suite
-- resource whose SetListening calls are recorded

local lu = require("luaunit")
local Shared = require("support.shared")

-- The suite resource the stub helpers talk to
local CORE <const> = "native-test"

--- Loads ApiHelpers with stubs: a suite resource that runs (or not), threads
--- that run at once and a recorded SetListening.
---@param test table The test case, which gets env, calls and running.
---@return table helpers Helpers made for a NativeTest API.
local function createHelpers(test)
    test.calls = {}
    test.running = true
    test.namespace = { unset = {} }
    local core = {
        SetListening = function(_, ...)
            test.calls[#test.calls + 1] = table.pack(...)
        end,
    }

    test.env = Shared.NewEnvironment({
        GetCurrentResourceName = function()
            return "test-consumer"
        end,
        GetResourceState = function()
            if test.running then return "started" end
            return "stopped"
        end,
        exports = { [CORE] = core },
        CreateThread = function(body)
            body()
        end,
    })

    local ApiHelpers = Shared.Load(test.env, "api_helpers").ApiHelpers
    return ApiHelpers.Create({ core = CORE, logName = "NativeTest", namespace = test.namespace })
end

TestApiHelpersRunInThread = {}

function TestApiHelpersRunInThread:setUp()
    self.helpers = createHelpers(self)
end

function TestApiHelpersRunInThread:test_RunInThread_prints_what_failed_when_given()
    local handler = function()
        error("broken", 0)
    end

    self.helpers.RunInThread(handler, {}, "A start handler")

    lu.assertEquals(self.env.printed, {
        "[NativeTest] Error: A start handler failed:\n  Resource: test-consumer\n  broken",
    })
end

function TestApiHelpersRunInThread:test_RunInThread_names_an_event_handler_by_default()
    local handler = function()
        error("broken", 0)
    end

    self.helpers.RunInThread(handler, {})

    lu.assertStrContains(self.env.printed[1], "Error: An event handler failed:")
end

TestApiHelpersSetEach = {}

function TestApiHelpersSetEach:setUp()
    self.helpers = createHelpers(self)
end

function TestApiHelpersSetEach:test_SetEach_clears_a_key_when_value_is_unset()
    local set = {}
    local handle = {
        Set = function(_, key, value)
            set[key] = { value }
            return true
        end,
    }

    local ok = self.helpers.SetEach(handle, { title = self.namespace.unset })

    lu.assertTrue(ok)
    lu.assertEquals(set.title, {})
end

function TestApiHelpersSetEach:test_SetEach_returns_false_when_a_key_is_refused()
    local handle = {
        Set = function(_, key)
            return key ~= "bad"
        end,
    }

    local ok = self.helpers.SetEach(handle, { good = 1, bad = 2 })

    lu.assertFalse(ok)
end

TestApiHelpersSetThroughCore = {}

function TestApiHelpersSetThroughCore:setUp()
    self.helpers = createHelpers(self)
    self.env.exports[CORE].SetCardKey = function(_, _, key)
        if key == "bad" then return false, "not a key" end
        return true
    end
end

function TestApiHelpersSetThroughCore:test_SetThroughCore_returns_true_when_the_core_takes_the_value()
    local ok = self.helpers.SetThroughCore("SetCardKey", {
        { "Key", "title" },
    }, "card", "title", "Rope")

    lu.assertTrue(ok)
    lu.assertEquals(self.env.printed, {})
end

function TestApiHelpersSetThroughCore:test_SetThroughCore_warns_with_the_problem_when_the_core_refuses()
    local ok = self.helpers.SetThroughCore("SetCardKey", { { "Key", "bad" } }, "card", "bad", 1)

    lu.assertFalse(ok)
    lu.assertEquals(self.env.printed, {
        "[NativeTest] Warning: A value was refused. Ignoring it.\n  Resource: test-consumer\n  Key: bad\n  Problem: not a key",
    })
end

function TestApiHelpersSetThroughCore:test_SetThroughCore_returns_false_when_the_core_is_stopped()
    self.running = false

    local ok = self.helpers.SetThroughCore("SetCardKey", {}, "card", "title", "Rope")

    lu.assertFalse(ok)
end

TestApiHelpersSetIfRunning = {}

function TestApiHelpersSetIfRunning:setUp()
    self.helpers = createHelpers(self)
    self.env.exports[CORE].SetCardKey = function(_, _, key)
        if key == "bad" then return false, "not a key" end
        return true
    end
end

function TestApiHelpersSetIfRunning:test_SetIfRunning_returns_true_when_the_core_takes_the_value()
    local ok = self.helpers.SetIfRunning("SetCardKey", {
        { "Key", "title" },
    }, "card", "title", "Rope")

    lu.assertTrue(ok)
    lu.assertEquals(self.env.printed, {})
end

function TestApiHelpersSetIfRunning:test_SetIfRunning_warns_and_returns_false_when_the_core_refuses()
    local ok = self.helpers.SetIfRunning("SetCardKey", { { "Key", "bad" } }, "card", "bad", 1)

    lu.assertFalse(ok)
    lu.assertEquals(self.env.printed, {
        "[NativeTest] Warning: A value was refused. Ignoring it.\n  Resource: test-consumer\n  Key: bad\n  Problem: not a key",
    })
end

function TestApiHelpersSetIfRunning:test_SetIfRunning_returns_true_without_a_call_when_the_core_is_stopped()
    self.running = false
    self.env.exports[CORE].SetCardKey = function()
        error("The stopped core was called")
    end

    local ok = self.helpers.SetIfRunning("SetCardKey", {}, "card", "title", "Rope")

    lu.assertTrue(ok)
    lu.assertEquals(self.env.printed, {})
end

TestApiHelpersRegister = {}

function TestApiHelpersRegister:setUp()
    self.helpers = createHelpers(self)
    self.registered = nil
    self.isRegistered = false
    local core = self.env.exports[CORE]
    core.IsRegistered = function()
        return self.isRegistered
    end
    core.Register = function(_, handler)
        self.registered = handler
    end
end

function TestApiHelpersRegister:test_Register_registers_the_handler_and_then_runs_restore()
    local handler = function() end
    local registeredWhenRestored = nil

    local registered = self.helpers.Register(handler, function()
        registeredWhenRestored = self.registered
    end)

    lu.assertTrue(registered)
    lu.assertIs(self.registered, handler)
    lu.assertIs(registeredWhenRestored, handler)
end

function TestApiHelpersRegister:test_Register_registers_a_handler_that_ignores_everything_without_one()
    local registered = self.helpers.Register()

    lu.assertTrue(registered)
    lu.assertIsFunction(self.registered)
    lu.assertNil(self.registered({ call = "event" }))
end

function TestApiHelpersRegister:test_Register_does_nothing_when_the_core_has_this_resource_registered()
    self.isRegistered = true
    local restored = false

    local registered = self.helpers.Register(function() end, function()
        restored = true
    end)

    lu.assertFalse(registered)
    lu.assertNil(self.registered)
    lu.assertFalse(restored)
end

function TestApiHelpersRegister:test_Register_does_nothing_when_the_core_is_stopped()
    self.running = false
    local restored = false

    local registered = self.helpers.Register(function() end, function()
        restored = true
    end)

    lu.assertFalse(registered)
    lu.assertNil(self.registered)
    lu.assertFalse(restored)
end

TestApiHelpersListeners = {}

function TestApiHelpersListeners:setUp()
    self.helpers = createHelpers(self)
    self.listeners = self.helpers.CreateListeners({
        events = { open = true, close = true, start = true },
        cancelable = { open = true },
        localEvents = { start = true },
        listening = "phase",
        unknownMessage = "The test has no event by this name. Not listening.",
        beforeMessage = 'Only "open" has a "before" phase. Not listening.',
    })
end

function TestApiHelpersListeners:test_Add_warns_and_returns_nothing_when_event_is_unknown()
    local off, added = self.listeners.Add("nope", function() end)

    lu.assertFalse(added)
    lu.assertIsFunction(off)
    lu.assertEquals(self.env.printed, {
        "[NativeTest] Warning: The test has no event by this name. Not listening.\n  Resource: test-consumer\n  Event: nope",
    })
end

function TestApiHelpersListeners:test_Add_warns_with_the_api_name_when_handler_is_missing()
    local _, added = self.listeners.Add("open", "not a function")

    lu.assertFalse(added)
    lu.assertStrContains(self.env.printed[1], "Warning: NativeTest.AddEventHandler needs a handler function. Not listening.")
end

function TestApiHelpersListeners:test_Add_refuses_a_phase_other_than_before_or_after()
    local _, added = self.listeners.Add("open", function() end, "during")

    lu.assertFalse(added)
    lu.assertStrContains(self.env.printed[1], 'Warning: The phase option is "before" or "after". Not listening.')
end

function TestApiHelpersListeners:test_Add_refuses_before_when_event_is_not_cancelable()
    local _, added = self.listeners.Add("close", function() end, "before")

    lu.assertFalse(added)
    lu.assertStrContains(self.env.printed[1], 'Warning: Only "open" has a "before" phase. Not listening.')
end

function TestApiHelpersListeners:test_Add_accepts_a_function_that_checks_the_name()
    local listeners = self.helpers.CreateListeners({
        events = function(name)
            return name == "dynamic"
        end,
        unknownMessage = "There is no such event. Not listening.",
    })

    local _, known = listeners.Add("dynamic", function() end)
    local _, unknown = listeners.Add("other", function() end)

    lu.assertTrue(known)
    lu.assertFalse(unknown)
end

function TestApiHelpersListeners:test_Add_tells_the_core_only_for_the_first_and_last_handler()
    local offFirst = self.listeners.Add("close", function() end, "after", true)
    local offSecond = self.listeners.Add("close", function() end, "after", true)

    offFirst()
    offSecond()

    lu.assertEquals(#self.calls, 2)
    lu.assertEquals({ table.unpack(self.calls[1], 1, 4) }, { "close", "after", true, true })
    lu.assertEquals({ table.unpack(self.calls[2], 1, 4) }, { "close", "after", true, false })
end

function TestApiHelpersListeners:test_Add_tells_the_core_by_name_when_listening_is_name()
    local listeners = self.helpers.CreateListeners({
        events = { close = true },
        listening = "name",
    })

    listeners.Add("close", function() end)

    lu.assertEquals({ table.unpack(self.calls[1], 1, self.calls[1].n) }, { "close", true })
end

function TestApiHelpersListeners:test_Add_tells_the_core_nothing_when_event_is_local()
    self.listeners.Add("start", function() end)

    lu.assertEquals(self.calls, {})
end

function TestApiHelpersListeners:test_Add_tells_the_core_nothing_when_it_is_stopped()
    self.running = false

    self.listeners.Add("close", function() end)

    lu.assertEquals(self.calls, {})
end

function TestApiHelpersListeners:test_off_stops_the_handler_from_running()
    local ran = 0
    local off = self.listeners.Add("close", function()
        ran = ran + 1
    end)

    off()
    self.listeners.RunAfter("close", {})

    lu.assertEquals(ran, 0)
end

function TestApiHelpersListeners:test_RunAfter_reaches_own_and_all_handlers_when_event_is_ours()
    local heard = {}
    self.listeners.Add("close", function()
        heard[#heard + 1] = "own"
    end)
    self.listeners.Add("close", function()
        heard[#heard + 1] = "all"
    end, "after", true)

    self.listeners.RunAfter("close", {}, false)

    table.sort(heard)
    lu.assertEquals(heard, { "all", "own" })
end

function TestApiHelpersListeners:test_RunAfter_reaches_only_all_handlers_when_event_is_another_resources()
    local heard = {}
    self.listeners.Add("close", function()
        heard[#heard + 1] = "own"
    end)
    self.listeners.Add("close", function()
        heard[#heard + 1] = "all"
    end, "after", true)

    self.listeners.RunAfter("close", {}, true)

    lu.assertEquals(heard, { "all" })
end

function TestApiHelpersListeners:test_RunAfter_makes_an_event_for_each_handler_when_given_a_function()
    local events = {}
    for _ = 1, 2 do
        self.listeners.Add("close", function(event)
            events[#events + 1] = event
        end)
    end

    self.listeners.RunAfter("close", function()
        return {}
    end)

    lu.assertEquals(#events, 2)
    lu.assertNotIs(events[1], events[2])
end

function TestApiHelpersListeners:test_RunAfter_prints_what_failed_when_a_handler_raises()
    self.listeners.Add("start", function()
        error("broken", 0)
    end)

    self.listeners.RunAfter("start", {}, false, "A start handler")

    lu.assertStrContains(self.env.printed[1], "Error: A start handler failed:")
end

function TestApiHelpersListeners:test_RunBefore_returns_false_when_a_handler_returns_false()
    self.listeners.Add("open", function()
        return false
    end, "before")

    local continue = self.listeners.RunBefore("open", {})

    lu.assertFalse(continue)
end

function TestApiHelpersListeners:test_RunBefore_passes_the_reason_on_when_a_handler_cancels()
    local reasons = {}
    self.listeners.Add("open", function(event)
        event:Cancel("busy")
    end, "before")

    local continue = self.listeners.RunBefore("open", {}, false, function(reason)
        reasons[#reasons + 1] = reason
    end)

    lu.assertFalse(continue)
    lu.assertEquals(reasons, { "busy" })
end

function TestApiHelpersListeners:test_RunBefore_continues_and_prints_when_a_handler_raises()
    self.listeners.Add("open", function()
        error("broken", 0)
    end, "before")

    local continue = self.listeners.RunBefore("open", {})

    lu.assertTrue(continue)
    lu.assertStrContains(self.env.printed[1], "Error: A before handler failed:")
end

function TestApiHelpersListeners:test_ResendListening_tells_the_core_every_kept_event_again()
    self.listeners.Add("close", function() end)
    self.listeners.Add("open", function() end, "before")
    self.listeners.Add("start", function() end)
    self.calls = {}

    self.listeners.ResendListening()

    local sent = {}
    for _, call in ipairs(self.calls) do
        sent[#sent + 1] = ("%s:%s:%s"):format(call[1], call[2], tostring(call[4]))
    end

    table.sort(sent)
    lu.assertEquals(sent, { "close:after:true", "open:before:true" })
end

function TestApiHelpersListeners:test_Dispatch_runs_the_after_handlers_with_an_event_each()
    local events = {}
    for _ = 1, 2 do
        self.listeners.Add("close", function(event)
            events[#events + 1] = event
        end)
    end

    self.listeners.Dispatch({ call = "event", name = "close", event = { id = 7 } }, function(event)
        return { id = event.id, complete = true }
    end)

    lu.assertEquals(events, { { id = 7, complete = true }, { id = 7, complete = true } })
    lu.assertNotIs(events[1], events[2])
end

function TestApiHelpersListeners:test_Dispatch_answers_whether_the_before_handlers_let_the_event_go_on()
    local seen = nil
    self.listeners.Add("open", function(event)
        seen = event
        return false
    end, "before")

    local continue = self.listeners.Dispatch({
        call = "before",
        name = "open",
        event = { id = 7 },
    }, function(event)
        return { id = event.id, complete = true }
    end)

    lu.assertFalse(continue)
    lu.assertEquals(seen.id, 7)
    lu.assertTrue(seen.complete)
end

function TestApiHelpersListeners:test_Dispatch_ignores_a_call_that_isnt_an_event()
    local made = false

    local answer = self.listeners.Dispatch({ call = "build", name = "open" }, function()
        made = true
        return {}
    end)

    lu.assertNil(answer)
    lu.assertFalse(made)
end

TestApiHelpersNamespaceIndex = {}

function TestApiHelpersNamespaceIndex:setUp()
    createHelpers(self)
    self.ApiHelpers = self.env.NativeLib.ApiHelpers
end

function TestApiHelpersNamespaceIndex:test_Set_key_calls_the_namespace_Set_with_the_lowered_key()
    local calls = {}
    local namespace = {
        Set = function(key, value)
            calls[#calls + 1] = { key, value }
            return true
        end,
    }
    setmetatable(namespace, { __index = self.ApiHelpers.CreateNamespaceIndex(namespace) })

    local ok = namespace.SetHorsePanel(false)

    lu.assertTrue(ok)
    lu.assertEquals(calls, { { "horsePanel", false } })
end

function TestApiHelpersNamespaceIndex:test_Get_key_calls_the_namespace_Get_with_the_lowered_key()
    local namespace = {
        Get = function(key)
            return key
        end,
    }
    setmetatable(namespace, { __index = self.ApiHelpers.CreateNamespaceIndex(namespace) })

    local value = namespace.GetTitle()

    lu.assertEquals(value, "title")
end

function TestApiHelpersNamespaceIndex:test_index_returns_nil_when_name_is_not_an_accessor()
    local namespace = {}
    setmetatable(namespace, { __index = self.ApiHelpers.CreateNamespaceIndex(namespace) })

    local missing = namespace.Open

    lu.assertNil(missing)
end

os.exit(lu.LuaUnit.run())
