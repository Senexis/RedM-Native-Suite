-- Integration tests for native-lib's Screens in a resource, run against the
-- mock: a holder's HUD context turned on and off once, and its worker started
-- once, with its failure printed

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Lib = require("support.lib")

-- The HUD context the holders ask for
local CONTEXT <const> = "HUD_CTX_INSPECT_ITEM"

TestLibraryScreens = {}

function TestLibraryScreens:setUp()
    self.mock = Lib.Start()
end

function TestLibraryScreens:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Calls body as native-emotes, with its Screens.
---@param body function Gets Screens.
---@return any ... What body returns.
function TestLibraryScreens:CallScreens(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        return body(lib.Screens)
    end)
end

--- Checks whether the context is on in the mock.
---@return boolean
function TestLibraryScreens:IsContextOn()
    return self.mock.hudContexts[self.mock.u32(self.mock.joaat(CONTEXT))] == true
end

function TestLibraryScreens:test_SetHudContext_turns_context_on_and_off()
    local holder = { context = false }

    self:CallScreens(function(Screens)
        Screens.SetHudContext(holder, CONTEXT, true)
    end)
    local onAfterEnable = self:IsContextOn()

    self:CallScreens(function(Screens)
        Screens.SetHudContext(holder, CONTEXT, false)
    end)

    lu.assertTrue(onAfterEnable)
    lu.assertFalse(self:IsContextOn())
    lu.assertFalse(holder.context)
end

function TestLibraryScreens:test_SetHudContext_does_nothing_without_a_name_or_a_change()
    local holder = { context = false }

    self:CallScreens(function(Screens)
        Screens.SetHudContext(holder, nil, true)
        Screens.SetHudContext(holder, CONTEXT, false)
    end)

    lu.assertFalse(holder.context)
    lu.assertFalse(self:IsContextOn())
end

function TestLibraryScreens:test_StartWork_runs_worker_once_while_it_runs()
    local holder = { busy = false }
    local runs = 0
    local work = function()
        runs = runs + 1
        coroutine.yield(0)
    end

    self:CallScreens(function(Screens)
        Screens.StartWork(holder, work, "It failed:")
        Screens.StartWork(holder, work, "It failed:")
    end)
    self.mock.ticks(3)

    lu.assertEquals(runs, 1)
    lu.assertFalse(holder.busy)
end

function TestLibraryScreens:test_StartWork_prints_failure_and_can_start_again()
    local holder = { busy = false }

    self:CallScreens(function(Screens)
        Screens.StartWork(
            holder,
            function()
                error("boom", 0)
            end,
            "The flow failed:",
            function(_, reason)
                return { { "Reason", tostring(reason) } }
            end
        )
    end)
    self.mock.ticks(2)

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "Error: The flow failed:"), 1)
    lu.assertFalse(holder.busy)
end

function TestLibraryScreens:test_TraceKeySet_prints_key_value_and_resource()
    self.mock.convars.native_emotes_trace = "1"

    self:CallScreens(function(Screens)
        Screens.TraceKeySet("A card key was set:", "title", "Rope", "native-emotes")
        Screens.TraceKeySet("A card key was set:", "tip", nil, "native-emotes")
    end)

    lu.assertEquals(Fixture.TakeLogLines(self.mock, "Value: Rope"), 1)
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "Value: default"), 1)
end

--- Calls body as native-emotes with a piece's keys (a title, a yes-or-no
--- visible) and the Screens helpers.
---@param body function Gets Screens, the keys and the list the write fills.
---@return any ... What body returns.
function TestLibraryScreens:CallWithKeys(body)
    return Lib.Call(self.mock, "native-emotes", function(lib)
        local keys = lib.OwnedKeys.New({
            title = { check = lib.OwnedKeys.CheckText, default = "" },
            visible = { check = lib.OwnedKeys.CheckBoolean, default = true },
        }, "the card")
        local written = {}
        return body(lib.Screens, keys, written, function(key)
            written[#written + 1] = key
        end)
    end)
end

function TestLibraryScreens:test_SetKey_keeps_writes_and_traces_a_key()
    self.mock.convars.native_emotes_trace = "1"

    local ok, written, value = self:CallWithKeys(function(Screens, keys, written, write)
        local keySet = Screens.SetKey(keys, "A card key was set:", "title", "Rope", "native-emotes", write)
        return keySet, written, keys:Get("title")
    end)

    lu.assertTrue(ok)
    lu.assertEquals(written, { "title" })
    lu.assertEquals(value, "Rope")
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "Value: Rope"), 1)
end

function TestLibraryScreens:test_SetKey_keeps_the_key_without_writing_while_the_piece_is_hidden()
    local ok, written, value = self:CallWithKeys(function(Screens, keys, written)
        local keySet = Screens.SetKey(keys, "A card key was set:", "title", "Rope", "native-emotes", false)
        return keySet, written, keys:Get("title")
    end)

    lu.assertTrue(ok)
    lu.assertEquals(written, {})
    lu.assertEquals(value, "Rope")
end

function TestLibraryScreens:test_SetKey_returns_the_problem_and_writes_nothing_for_a_refused_key()
    self.mock.convars.native_emotes_trace = "1"

    local ok, problem, written = self:CallWithKeys(function(Screens, keys, written, write)
        local keySet, why = Screens.SetKey(keys, "A card key was set:", "visible", "yes", "native-emotes", write)
        return keySet, why, written
    end)

    lu.assertFalse(ok)
    lu.assertStrContains(problem, "visible should be true or false or nil")
    lu.assertEquals(written, {})
    lu.assertEquals(Fixture.TakeLogLines(self.mock, "A card key was set:"), 0)
end

function TestLibraryScreens:test_ForgetKeys_writes_every_key_the_resource_set_while_the_piece_shows()
    local written = self:CallWithKeys(function(Screens, keys, written, write)
        keys:Set("title", "Rope", "native-emotes")
        keys:Set("visible", false, "native-other")
        Screens.ForgetKeys(keys, "native-emotes", write)
        return written
    end)

    lu.assertEquals(written, { "title" })
end

function TestLibraryScreens:test_ForgetKeys_gives_the_keys_back_without_writing_while_the_piece_is_hidden()
    local written, value = self:CallWithKeys(function(Screens, keys, written)
        keys:Set("title", "Rope", "native-emotes")
        Screens.ForgetKeys(keys, "native-emotes", false)
        return written, keys:Get("title")
    end)

    lu.assertEquals(written, {})
    lu.assertEquals(value, "")
end

os.exit(lu.LuaUnit.run())
