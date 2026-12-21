-- Integration tests for native-rank's bar, run against the mock with its server
-- side and two consumer resources: the fields each key writes, defaults,
-- refusals, who owns the bar, the server's ranks per player and the core
-- stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-rank"
local API <const> = "resources/native-rank/client/api.lua"

--- Starts native-lib, native-rank's server and client sides in debug mode and
--- the consumers "rank-first" and "rank-second".
---@return table Mock
local function startRank()
    local Mock = Fixture.NewMock()
    Mock.convars.native_rank_debug = "1"
    -- The game's text for the header
    Mock.globals.AddTextEntry("PLAYER_RANK_HEADER_TEXT", "~1~ / ~2~ XP")
    -- Right after joining, the client's own name is a placeholder; the server has
    -- the real one
    Mock.globals.GetPlayerName = function()
        return "Player 1"
    end

    Fixture.StartLibrary(Mock)
    local server = Fixture.StartServerResource(Mock, CORE)
    server.GetPlayerName = function(player)
        if tonumber(player) == Mock.serverId then return "Sim Player" end
    end
    Fixture.StartResource(Mock, CORE)
    Mock.start("rank-first", { API })
    Mock.start("rank-second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeRank.
---@param Mock table The mock.
---@param resource string "rank-first" or "rank-second".
---@param body function Gets NativeRank.
---@return any ... What body returns.
local function callRank(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeRank", body)
end

--- Reads one of the bar's fields.
---@param Mock table The mock.
---@param name string The field, under mp_rank_bar.
---@return any
local function readField(Mock, name)
    return Mock.get("mp_rank_bar." .. name)
end

--- Reads the bar's fields that show its defaults.
---@param Mock table The mock.
---@return table
local function readBar(Mock)
    return {
        rank = readField(Mock, "rank_text"),
        header = readField(Mock, "rank_header_text"),
        alpha = readField(Mock, "rank_header_text_alpha"),
        minimum = readField(Mock, "xp_bar_minimum"),
        maximum = readField(Mock, "xp_bar_maximum"),
        value = readField(Mock, "xp_bar_value"),
    }
end

-- What the bar shows on its defaults: rank 1, the player's name and an empty
-- meter
local DEFAULTS <const> = {
    rank = "1",
    header = "Sim Player",
    alpha = 100,
    minimum = 0,
    maximum = 1,
    value = 0,
}

TestRankStart = {}

function TestRankStart:setUp()
    self.mock = startRank()
end

function TestRankStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestRankStart:test_shows_defaults_when_started()
    local bar = readBar(self.mock)

    lu.assertEquals(bar, DEFAULTS)
end

function TestRankStart:test_shows_server_name_over_client_placeholder()
    local header = readField(self.mock, "rank_header_text")

    lu.assertEquals(header, "Sim Player")
end

function TestRankStart:test_registers_server_exports()
    local exports = self.mock.serverExports["native-rank"]

    lu.assertNotNil(exports.SetFor)
    lu.assertNotNil(exports.ClearFor)
    lu.assertNotNil(exports.GetFor)
end

function TestRankStart:test_removes_bar_when_core_stops()
    self.mock.stop("native-rank")

    lu.assertNil(self.mock.get("mp_rank_bar"))
end

function TestRankStart:test_native_rank_state_runs()
    Fixture.RunCommand(self.mock, "native_rank", { "state" })

    Fixture.AssertNoWarnings(self.mock)
end

TestRankKeys = {}

function TestRankKeys:setUp()
    self.mock = startRank()
    self.ok, self.problem = callRank(self.mock, "rank-first", function(api)
        return api.Set({ rank = 12, value = 13250, min = 12000, max = 14000 })
    end)
end

function TestRankKeys:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Sets the header to the game's, as "rank-first".
function TestRankKeys:SetGameHeader()
    callRank(self.mock, "rank-first", function(api)
        api.SetText(false)
    end)
end

function TestRankKeys:test_Set_returns_true_when_given_table()
    local ok = self.ok

    lu.assertTrue(ok, self.problem)
end

function TestRankKeys:test_Set_shows_rank_on_shield()
    local rank = readField(self.mock, "rank_text")

    lu.assertEquals(rank, "12")
end

function TestRankKeys:test_Set_shows_player_name_in_header_without_text()
    local header = readField(self.mock, "rank_header_text")

    lu.assertEquals(header, "Sim Player")
end

function TestRankKeys:test_SetText_shows_game_header_when_false()
    self:SetGameHeader()

    lu.assertEquals(readField(self.mock, "rank_header_text"), "1,250 / 2,000 XP")
end

function TestRankKeys:test_Set_shows_header_at_game_alpha()
    local alpha = readField(self.mock, "rank_header_text_alpha")

    lu.assertEquals(alpha, 100)
end

function TestRankKeys:test_Set_writes_meter_minimum_maximum_and_value()
    local meter = {
        readField(self.mock, "xp_bar_minimum"),
        readField(self.mock, "xp_bar_maximum"),
        readField(self.mock, "xp_bar_value"),
    }

    lu.assertEquals(meter, { 12000, 14000, 13250 })
end

function TestRankKeys:test_Set_writes_nothing_when_keys_are_the_same()
    self:SetGameHeader()
    local writes = self.mock.writes

    callRank(self.mock, "rank-first", function(api)
        api.Set({ rank = 12, value = 13250, min = 12000, max = 14000, text = false })
    end)

    lu.assertEquals(self.mock.writes, writes)
end

function TestRankKeys:test_Update_writes_only_header_and_meter_value()
    self:SetGameHeader()
    local writes = self.mock.writes

    callRank(self.mock, "rank-first", function(api)
        api.Update({ value = 13500 })
    end)

    lu.assertEquals(self.mock.writes - writes, 2)
    lu.assertEquals(readField(self.mock, "xp_bar_value"), 13500)
end

function TestRankKeys:test_Set_sets_key_when_given_key_and_value()
    callRank(self.mock, "rank-first", function(api)
        api.Set("value", 13600)
    end)

    lu.assertEquals(readField(self.mock, "xp_bar_value"), 13600)
end

function TestRankKeys:test_SetValue_sets_value()
    callRank(self.mock, "rank-first", function(api)
        api.SetValue(13700)
    end)

    lu.assertEquals(readField(self.mock, "xp_bar_value"), 13700)
end

function TestRankKeys:test_GetValue_returns_value()
    local value = callRank(self.mock, "rank-first", function(api)
        return api.GetValue()
    end)

    lu.assertEquals(value, 13250)
end

function TestRankKeys:test_Get_returns_key_when_given_key()
    local min = callRank(self.mock, "rank-first", function(api)
        return api.Get("min")
    end)

    lu.assertEquals(min, 12000)
end

function TestRankKeys:test_GetDimmed_returns_default_when_unset()
    local dimmed = callRank(self.mock, "rank-first", function(api)
        return api.GetDimmed()
    end)

    lu.assertFalse(dimmed)
end

TestRankDefaults = {}

function TestRankDefaults:setUp()
    self.mock = startRank()
    callRank(self.mock, "rank-first", function(api)
        api.Set({ rank = 12, value = 13250, min = 12000, max = 14000 })
    end)
end

function TestRankDefaults:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Updates keys as "rank-first".
---@param patch table|fun(api: table): table The keys, or a function of NativeRank
--- giving them.
function TestRankDefaults:Update(patch)
    callRank(self.mock, "rank-first", function(api)
        api.Update(type(patch) == "function" and patch(api) or patch)
    end)
end

function TestRankDefaults:test_Set_gives_min_default_zero_when_nil()
    callRank(self.mock, "rank-first", function(api)
        api.Set("min", nil)
    end)

    lu.assertEquals(readField(self.mock, "xp_bar_minimum"), 0)
end

function TestRankDefaults:test_Update_shows_full_meter_when_value_is_past_max()
    self:Update({ value = 140, min = 0, max = 100 })

    lu.assertEquals(readField(self.mock, "xp_bar_value"), 100)
end

function TestRankDefaults:test_Update_keeps_header_alpha_when_meter_is_full()
    self:Update({ value = 1, min = 0, max = 1, text = "1,234,567 XP" })

    lu.assertEquals(readField(self.mock, "rank_header_text_alpha"), 100)
end

function TestRankDefaults:test_SetDimmed_fades_header()
    callRank(self.mock, "rank-first", function(api)
        api.SetDimmed(true)
    end)

    lu.assertEquals(readField(self.mock, "rank_header_text_alpha"), 40)
end

function TestRankDefaults:test_Update_gives_dimmed_default_when_unset()
    self:Update({ dimmed = true })

    self:Update(function(api)
        return { dimmed = api.unset }
    end)

    lu.assertEquals(readField(self.mock, "rank_header_text_alpha"), 100)
end

function TestRankDefaults:test_SetAlpha_sets_exact_header_alpha()
    callRank(self.mock, "rank-first", function(api)
        api.SetAlpha(80)
    end)

    lu.assertEquals(readField(self.mock, "rank_header_text_alpha"), 80)
end

function TestRankDefaults:test_SetAlpha_refuses_alpha_past_hundred()
    local ok = callRank(self.mock, "rank-first", function(api)
        return api.SetAlpha(101)
    end)

    lu.assertFalse(ok)
end

function TestRankDefaults:test_Set_gives_alpha_back_to_dimmed_when_nil()
    self:Update({ alpha = 80 })

    callRank(self.mock, "rank-first", function(api)
        api.Set("alpha", nil)
    end)

    lu.assertEquals(readField(self.mock, "rank_header_text_alpha"), 100)
end

function TestRankDefaults:test_Set_shows_rank_given_as_text()
    callRank(self.mock, "rank-first", function(api)
        api.Set({ rank = "IV", value = 10, min = 0, max = 20, text = "Prestige 2" })
    end)

    lu.assertEquals(readField(self.mock, "rank_text"), "IV")
end

function TestRankDefaults:test_Set_replaces_game_header_with_text()
    callRank(self.mock, "rank-first", function(api)
        api.Set({ rank = "IV", value = 10, min = 0, max = 20, text = "Prestige 2" })
    end)

    lu.assertEquals(readField(self.mock, "rank_header_text"), "Prestige 2")
end

function TestRankDefaults:test_Update_brings_game_header_back_when_text_is_false()
    callRank(self.mock, "rank-first", function(api)
        api.Set({ rank = "IV", value = 10, min = 0, max = 20, text = "Prestige 2" })
    end)

    self:Update({ text = false })

    lu.assertEquals(readField(self.mock, "rank_header_text"), "10 / 20 XP")
end

function TestRankDefaults:test_Update_shows_rank_given_as_game_text()
    self:Update(function(api)
        return { rank = api.GetGameText("PMPLAYER_RANK") }
    end)

    lu.assertEquals(readField(self.mock, "rank_text"), self.mock.globals.GetStringFromHashKey("PMPLAYER_RANK"))
end

TestRankRefusals = {}

function TestRankRefusals:setUp()
    self.mock = startRank()
    callRank(self.mock, "rank-first", function(api)
        api.Set({ rank = 12, value = 13250, min = 12000, max = 14000 })
    end)
    self.header = readField(self.mock, "rank_header_text")
end

function TestRankRefusals:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Sets keys as "rank-first" and checks they are refused with a problem, a
--- debug warning, and the bar left as it was.
---@param values any The keys.
function TestRankRefusals:AssertRefused(values)
    local from = #self.mock.log

    local ok, problem = callRank(self.mock, "rank-first", function(api)
        return api.Set(values)
    end)

    lu.assertFalse(ok)
    lu.assertIsString(problem)
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "doesn't change")
    lu.assertEquals(readField(self.mock, "rank_header_text"), self.header)
end

function TestRankRefusals:test_Set_refuses_keys_that_are_not_table()
    self:AssertRefused("12")
end

function TestRankRefusals:test_Set_refuses_value_as_string()
    self:AssertRefused({ value = "10" })
end

function TestRankRefusals:test_Set_refuses_old_key()
    self:AssertRefused({ xp = 10 })
end

function TestRankRefusals:test_Set_refuses_unknown_key()
    self:AssertRefused({ colour = 1 })
end

function TestRankRefusals:test_Set_refuses_max_below_min()
    self:AssertRefused({ min = 50, max = 20 })
end

function TestRankRefusals:test_Set_refuses_value_that_is_not_number()
    self:AssertRefused({ value = 0 / 0 })
end

function TestRankRefusals:test_Set_refuses_rank_that_is_not_text()
    self:AssertRefused({ rank = true })
end

TestRankOwners = {}

function TestRankOwners:setUp()
    self.mock = startRank()
    callRank(self.mock, "rank-first", function(api)
        api.Set({ rank = 12, value = 13250, min = 12000, max = 14000, text = "First" })
    end)
end

function TestRankOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Gets the bar's keys and owner, as "rank-first" sees them.
---@return table
function TestRankOwners:GetShown()
    return callRank(self.mock, "rank-first", function(api)
        return api.Get()
    end)
end

function TestRankOwners:test_Clear_returns_false_for_another_resource()
    local ok = callRank(self.mock, "rank-second", function(api)
        return api.Clear()
    end)

    lu.assertFalse(ok)
end

function TestRankOwners:test_keeps_rank_when_another_resource_clears()
    callRank(self.mock, "rank-second", function(api)
        api.Clear()
    end)

    lu.assertEquals(readField(self.mock, "rank_text"), "12")
end

function TestRankOwners:test_Get_names_last_resource_to_set_key_as_owner()
    callRank(self.mock, "rank-second", function(api)
        api.SetValue(5)
    end)

    local shown = self:GetShown()

    lu.assertEquals(shown.owner, "rank-second")
    lu.assertEquals(shown.value, 5)
end

function TestRankOwners:test_new_owner_starts_from_defaults()
    callRank(self.mock, "rank-second", function(api)
        api.SetValue(5)
    end)

    local shown = self:GetShown()

    lu.assertNil(shown.rank)
    lu.assertNil(shown.text)
    lu.assertEquals(readField(self.mock, "rank_text"), "1")
end

function TestRankOwners:test_Clear_puts_bar_back_on_defaults_when_owner_clears()
    local ok = callRank(self.mock, "rank-first", function(api)
        return api.Clear()
    end)

    lu.assertTrue(ok)
    lu.assertEquals(readBar(self.mock), DEFAULTS)
end

function TestRankOwners:test_Get_returns_no_keys_and_no_owner_after_clear()
    callRank(self.mock, "rank-first", function(api)
        api.Clear()
    end)

    local shown = self:GetShown()

    lu.assertEquals(shown, {})
end

function TestRankOwners:test_GetRank_returns_default_after_clear()
    callRank(self.mock, "rank-first", function(api)
        api.Clear()
    end)

    local rank = callRank(self.mock, "rank-first", function(api)
        return api.GetRank()
    end)

    lu.assertEquals(rank, 1)
end

function TestRankOwners:test_puts_bar_back_on_defaults_when_owner_stops()
    callRank(self.mock, "rank-second", function(api)
        api.Set({ rank = 2, value = 5, max = 10 })
    end)

    self.mock.stop("rank-second")

    lu.assertEquals(readBar(self.mock), DEFAULTS)
end

TestRankServer = {}

function TestRankServer:setUp()
    self.mock = startRank()
    self.ok, self.problem = self:CallServer("rank-first", "SetFor", self.mock.serverId, {
        rank = 4,
        value = 7000,
        min = 6000,
        max = 10000,
        text = false,
    })
end

function TestRankServer:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls one of native-rank's server exports as a resource.
---@param invoker string The calling resource.
---@param name string The export.
---@param ... any Its arguments.
---@return any ... What it returns.
function TestRankServer:CallServer(invoker, name, ...)
    return self.mock.callServerExport(invoker, "native-rank", name, ...)
end

function TestRankServer:test_SetFor_returns_true()
    local ok = self.ok

    lu.assertTrue(ok, self.problem)
end

function TestRankServer:test_SetFor_reaches_player_bar()
    local header = readField(self.mock, "rank_header_text")

    lu.assertEquals(header, "1,000 / 4,000 XP")
end

function TestRankServer:test_SetFor_makes_resource_that_set_it_owner()
    local shown = callRank(self.mock, "rank-second", function(api)
        return api.Get()
    end)

    lu.assertEquals(shown.owner, "rank-first")
end

function TestRankServer:test_SetFor_merges_into_resource_own_keys()
    local ok = self:CallServer("rank-first", "SetFor", self.mock.serverId, { value = 8000 })

    lu.assertTrue(ok)
    lu.assertEquals(readField(self.mock, "xp_bar_value"), 8000)
    lu.assertEquals(self:CallServer("rank-first", "GetFor", self.mock.serverId).value, 8000)
end

function TestRankServer:test_GetFor_returns_key_when_given_key()
    local min = self:CallServer("rank-first", "GetFor", self.mock.serverId, "min")

    lu.assertEquals(min, 6000)
end

function TestRankServer:test_GetFor_returns_default_when_key_is_unset()
    local dimmed = self:CallServer("rank-first", "GetFor", self.mock.serverId, "dimmed")

    lu.assertFalse(dimmed)
end

function TestRankServer:test_SetFor_refuses_unknown_player()
    local ok, problem = self:CallServer("rank-first", "SetFor", 99, { rank = 1 })

    lu.assertFalse(ok)
    lu.assertEquals(problem, "unknownPlayer")
end

function TestRankServer:test_SetFor_refuses_what_client_would()
    local ok = self:CallServer("rank-first", "SetFor", self.mock.serverId, { xp = 1 })

    lu.assertFalse(ok)
end

function TestRankServer:test_SetFor_replaces_client_keys_cleared_keys_too()
    local ok = self:CallServer("rank-first", "SetFor", self.mock.serverId, {
        text = { __nativeRankUnset = true },
        dimmed = true,
    })

    lu.assertTrue(ok)
    lu.assertEquals(readField(self.mock, "rank_header_text_alpha"), 40)
end

function TestRankServer:test_resource_client_changes_what_its_server_set()
    callRank(self.mock, "rank-first", function(api)
        api.Update({ value = 8500 })
    end)

    lu.assertEquals(readField(self.mock, "xp_bar_value"), 8500)
end

function TestRankServer:test_puts_bar_back_on_defaults_when_server_clears()
    self.mock.trigger("native-rank:clear", "rank-first")

    lu.assertEquals(readBar(self.mock), DEFAULTS)
end

function TestRankServer:test_sends_rank_again_when_client_is_ready()
    self.mock.trigger("native-rank:clear", "rank-first")

    self.mock.sendToServer("native-rank:ready")

    lu.assertEquals(readField(self.mock, "xp_bar_value"), 7000)
end

function TestRankServer:test_ClearFor_returns_false_for_another_resource()
    local ok = self:CallServer("other-resource", "ClearFor", self.mock.serverId)

    lu.assertFalse(ok)
end

function TestRankServer:test_ClearFor_puts_bar_back_on_defaults_when_owner_clears()
    local ok = self:CallServer("rank-first", "ClearFor", self.mock.serverId)

    lu.assertTrue(ok)
    lu.assertEquals(readBar(self.mock), DEFAULTS)
end

function TestRankServer:test_GetFor_returns_nil_after_ClearFor()
    self:CallServer("rank-first", "ClearFor", self.mock.serverId)

    local keys = self:CallServer("rank-first", "GetFor", self.mock.serverId)

    lu.assertNil(keys)
end

function TestRankServer:test_drops_resource_ranks_when_it_stops()
    -- The server's onResourceStop, which the client's Mock.stop doesn't fire
    self.mock.sendToServer("onResourceStop", "rank-first")

    lu.assertNil(self:CallServer("rank-first", "GetFor", self.mock.serverId))
    lu.assertEquals(readBar(self.mock), DEFAULTS)
end

os.exit(lu.LuaUnit.run())
