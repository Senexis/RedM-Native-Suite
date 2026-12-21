-- Integration tests for native-honor's bar, run against the mock with two
-- consumer resources and a server side: the level's field, clearing, the HUD
-- context with timed and held shows, the owner rules, a stopped resource, the
-- server API and GetLevelFor

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-honor"
local API <const> = "resources/native-honor/client/api.lua"
local SERVER_API <const> = "resources/native-honor/server/api.lua"

--- Starts native-lib, native-honor in debug mode and the consumers
--- "honor-first" and "honor-second". The mock's order records the context and
--- field changes in turn: "context:on", "context:off" or "state:<value>".
---@return table Mock
local function startHonor()
    local Mock = Fixture.NewMock()
    Mock.convars.native_honor_debug = "1"

    Mock.order = {}
    local enable = Mock.globals.EnableHudContext
    Mock.globals.EnableHudContext = function(context)
        Mock.order[#Mock.order + 1] = "context:on"
        return enable(context)
    end
    local disable = Mock.globals.DisableHudContext
    Mock.globals.DisableHudContext = function(context)
        Mock.order[#Mock.order + 1] = "context:off"
        return disable(context)
    end
    local addInt = Mock.globals.DatabindingAddDataInt
    Mock.globals.DatabindingAddDataInt = function(parent, name, value)
        Mock.order[#Mock.order + 1] = "state:" .. tostring(value)
        return addInt(parent, name, value)
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("honor-first", { API })
    Mock.start("honor-second", { API })
    return Mock
end

--- Calls body as a consumer, with its NativeHonor.
---@param Mock table The mock.
---@param resource string "honor-first" or "honor-second".
---@param body function Gets NativeHonor.
---@return any ... What body returns.
local function callHonor(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeHonor", body)
end

--- Reads the honor icon's level field.
---@param Mock table The mock.
---@return integer?
local function readState(Mock)
    return Mock.get("RPGStatusIcons.HonorIcon.State")
end

--- Checks whether the honor HUD context is enabled.
---@param Mock table The mock.
---@return boolean
local function isShown(Mock)
    return Mock.hudContexts[Mock.u32(Mock.joaat("HUD_CTX_HONOR_SHOW"))] == true
end

--- Runs the frames of a time, and one more.
---@param Mock table The mock.
---@param durationMs integer
local function runFor(Mock, durationMs)
    Mock.ticks(math.ceil(durationMs / 16) + 1)
end

TestHonorLevel = {}

function TestHonorLevel:setUp()
    self.mock = startHonor()

    -- Every level change, as the event tells it
    self.changes = {}
    self.mock.run("honor-second", function()
        self.mock.globals.AddEventHandler("native-honor:levelChanged", function(level, previous, resource)
            self.changes[#self.changes + 1] = {
                level = level,
                previous = previous,
                resource = resource,
            }
        end)
    end)
end

function TestHonorLevel:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as "honor-first", with its NativeHonor.
---@param body function Gets NativeHonor.
---@return any ... What body returns.
function TestHonorLevel:CallFirst(body)
    return callHonor(self.mock, "honor-first", body)
end

--- Sets a level as "honor-first".
---@param level any
---@param options table?
---@return boolean ok What SetLevel returns.
function TestHonorLevel:SetLevel(level, options)
    return self:CallFirst(function(api)
        return api.SetLevel(level, options)
    end)
end

--- Sets a level as "honor-first" and checks it is refused, writing nothing.
---@param level any
function TestHonorLevel:AssertRefused(level)
    self:SetLevel(4, { show = false })

    local ok = self:SetLevel(level)

    lu.assertFalse(ok)
    lu.assertEquals(readState(self.mock), 4)
end

function TestHonorLevel:test_writes_middle_level_when_started()
    local state = readState(self.mock)

    lu.assertEquals(state, 9)
end

function TestHonorLevel:test_hides_bar_when_started()
    local shown = isShown(self.mock)

    lu.assertFalse(shown)
end

function TestHonorLevel:test_SetLevel_returns_true_and_writes_level()
    local ok = self:SetLevel(12)

    lu.assertTrue(ok)
    lu.assertEquals(readState(self.mock), 12)
end

function TestHonorLevel:test_SetLevel_enables_context_before_writing_field()
    self.mock.order = {}

    self:SetLevel(12)

    lu.assertTrue(isShown(self.mock))
    lu.assertEquals(self.mock.order, { "context:on", "state:12" })
end

function TestHonorLevel:test_SetLevel_fires_level_changed()
    self:SetLevel(12)

    lu.assertEquals(self.changes, { { level = 12, previous = nil, resource = "honor-first" } })
end

function TestHonorLevel:test_GetLevel_returns_same_level_to_every_resource()
    self:SetLevel(12)

    local level = callHonor(self.mock, "honor-second", function(api)
        return api.GetLevel()
    end)

    lu.assertEquals(level, 12)
end

function TestHonorLevel:test_SetLevel_keeps_bar_up_before_four_seconds()
    self:SetLevel(12)

    runFor(self.mock, 3900)

    lu.assertTrue(isShown(self.mock))
end

function TestHonorLevel:test_SetLevel_hides_bar_after_four_seconds()
    self:SetLevel(12)

    runFor(self.mock, 3900)
    runFor(self.mock, 200)

    lu.assertFalse(isShown(self.mock))
    lu.assertFalse(self:CallFirst(function(api)
        return api.IsShown()
    end))
end

function TestHonorLevel:test_SetLevel_writes_shows_and_fires_nothing_when_level_is_same()
    self:SetLevel(12)
    runFor(self.mock, 4100)
    local writes = self.mock.writes

    self:SetLevel(12)

    lu.assertEquals(self.mock.writes, writes)
    lu.assertFalse(isShown(self.mock))
    lu.assertEquals(#self.changes, 1)
end

function TestHonorLevel:test_SetLevel_writes_without_showing_when_show_is_false()
    self:SetLevel(3, { show = false })

    lu.assertEquals(readState(self.mock), 3)
    lu.assertFalse(isShown(self.mock))
end

function TestHonorLevel:test_SetLevel_shows_bar_for_show_ms()
    self:SetLevel(4, { showMs = 1000 })
    local shownAtFirst = isShown(self.mock)

    runFor(self.mock, 1100)

    lu.assertTrue(shownAtFirst)
    lu.assertFalse(isShown(self.mock))
end

function TestHonorLevel:test_Set_sets_level_when_given_key_and_value()
    self:CallFirst(function(api)
        api.Set("level", 5, { show = false })
    end)

    lu.assertEquals(readState(self.mock), 5)
end

function TestHonorLevel:test_Set_sets_level_when_given_table()
    self:CallFirst(function(api)
        api.Set({ level = 6 }, { show = false })
    end)

    lu.assertEquals(readState(self.mock), 6)
end

function TestHonorLevel:test_Update_sets_level()
    self:CallFirst(function(api)
        api.Update({ level = 7 }, { show = false })
    end)

    lu.assertEquals(readState(self.mock), 7)
end

function TestHonorLevel:test_Get_returns_level()
    self:SetLevel(7, { show = false })

    local level = self:CallFirst(function(api)
        return api.Get("level")
    end)

    lu.assertEquals(level, 7)
end

function TestHonorLevel:test_Set_refuses_unknown_key()
    local ok = self:CallFirst(function(api)
        return api.Set("colour", 3)
    end)

    lu.assertFalse(ok)
end

function TestHonorLevel:test_SetLevel_refuses_zero()
    self:AssertRefused(0)
end

function TestHonorLevel:test_SetLevel_refuses_level_above_sixteen()
    self:AssertRefused(17)
end

function TestHonorLevel:test_SetLevel_refuses_level_that_is_not_whole()
    self:AssertRefused(2.5)
end

function TestHonorLevel:test_SetLevel_refuses_level_as_string()
    self:AssertRefused("8")
end

function TestHonorLevel:test_SetLevel_warns_when_refused()
    local from = #self.mock.log

    self:SetLevel(0)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "from 1 to 16")
end

function TestHonorLevel:test_SetLevel_gives_middle_level_back_when_nil()
    self:SetLevel(4, { show = false })

    self:SetLevel(nil)

    lu.assertEquals(readState(self.mock), 9)
    lu.assertFalse(isShown(self.mock))
end

function TestHonorLevel:test_GetLevel_returns_nil_when_cleared()
    self:SetLevel(4, { show = false })
    self:SetLevel(nil)

    local level = self:CallFirst(function(api)
        return api.GetLevel()
    end)

    lu.assertNil(level)
end

TestHonorShows = {}

function TestHonorShows:setUp()
    self.mock = startHonor()
end

function TestHonorShows:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Shows the bar as a consumer.
---@param resource string "honor-first" or "honor-second".
---@param durationMs integer? Nil holds it up.
function TestHonorShows:Show(resource, durationMs)
    callHonor(self.mock, resource, function(api)
        api.Show(durationMs)
    end)
end

--- Hides the bar as a consumer.
---@param resource string "honor-first" or "honor-second".
---@return boolean had What Hide returns.
function TestHonorShows:Hide(resource)
    return callHonor(self.mock, resource, function(api)
        return api.Hide()
    end)
end

function TestHonorShows:test_Show_shows_bar_when_given_time()
    self:Show("honor-first", 1000)

    lu.assertTrue(isShown(self.mock))
end

function TestHonorShows:test_Show_keeps_bar_up_for_later_timed_show()
    self:Show("honor-first", 1000)
    self:Show("honor-second", 3000)

    runFor(self.mock, 1100)

    lu.assertTrue(isShown(self.mock))
end

function TestHonorShows:test_Show_hides_bar_when_last_timed_show_ends()
    self:Show("honor-first", 1000)
    self:Show("honor-second", 3000)

    runFor(self.mock, 1100)
    runFor(self.mock, 2000)

    lu.assertFalse(isShown(self.mock))
end

function TestHonorShows:test_Show_holds_bar_up_without_time()
    self:Show("honor-first")

    runFor(self.mock, 10000)

    lu.assertTrue(isShown(self.mock))
end

function TestHonorShows:test_Hide_returns_true_when_resource_had_show()
    self:Show("honor-first")

    local had = self:Hide("honor-first")

    lu.assertTrue(had)
end

function TestHonorShows:test_Hide_keeps_bar_up_for_another_resource_hold()
    self:Show("honor-first")
    self:Show("honor-second")

    self:Hide("honor-first")

    lu.assertTrue(isShown(self.mock))
end

function TestHonorShows:test_Hide_hides_bar_when_last_hold_goes()
    self:Show("honor-first")
    self:Show("honor-second")

    self:Hide("honor-first")
    self:Hide("honor-second")

    lu.assertFalse(isShown(self.mock))
end

function TestHonorShows:test_Hide_returns_false_when_resource_had_no_show()
    local had = self:Hide("honor-second")

    lu.assertFalse(had)
end

function TestHonorShows:test_Hide_drops_timed_show()
    self:Show("honor-first", 5000)

    self:Hide("honor-first")

    lu.assertFalse(isShown(self.mock))
end

function TestHonorShows:test_Hide_keeps_timed_show_dropped()
    self:Show("honor-first", 5000)
    self:Hide("honor-first")

    runFor(self.mock, 5100)

    lu.assertFalse(isShown(self.mock))
end

function TestHonorShows:test_keeps_hold_when_level_change_show_ends()
    self:Show("honor-first")
    callHonor(self.mock, "honor-second", function(api)
        api.SetLevel(16)
    end)

    runFor(self.mock, 4100)

    lu.assertTrue(isShown(self.mock))
end

function TestHonorShows:test_hides_bar_when_hold_goes_after_level_change_show()
    self:Show("honor-first")
    callHonor(self.mock, "honor-second", function(api)
        api.SetLevel(16)
    end)
    runFor(self.mock, 4100)

    self:Hide("honor-first")

    lu.assertFalse(isShown(self.mock))
end

TestHonorStop = {}

function TestHonorStop:setUp()
    self.mock = startHonor()
    callHonor(self.mock, "honor-second", function(api)
        api.SetLevel(16, { show = false })
    end)
    callHonor(self.mock, "honor-first", function(api)
        api.Show()
    end)
end

function TestHonorStop:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestHonorStop:test_drops_hold_when_resource_stops()
    self.mock.stop("honor-first")
    self.mock.ticks(1)

    lu.assertFalse(isShown(self.mock))
end

function TestHonorStop:test_keeps_another_resource_level_when_resource_stops()
    self.mock.stop("honor-first")
    self.mock.ticks(1)

    lu.assertEquals(readState(self.mock), 16)
end

function TestHonorStop:test_clears_level_resource_set_when_it_stops()
    self.mock.stop("honor-second")
    self.mock.ticks(1)

    lu.assertEquals(readState(self.mock), 9)
end

function TestHonorStop:test_writes_game_zero_back_when_core_stops()
    self.mock.stop("native-honor")

    lu.assertEquals(readState(self.mock), 0)
end

TestHonorLevelFor = {}

function TestHonorLevelFor:setUp()
    self.mock = startHonor()
    self.server = self.mock.startServer("honor-server", { SERVER_API })
    self.client = self.mock.start("honor-client", { API })
end

function TestHonorLevelFor:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Gets the level for a value on the client and on the server, and checks they
--- agree.
---@param value number
---@param min number
---@param max number
---@return integer level
function TestHonorLevelFor:GetLevelFor(value, min, max)
    local client = self.client.NativeHonor.GetLevelFor(value, min, max)
    local server = self.server.NativeHonor.GetLevelFor(value, min, max)
    lu.assertEquals(server, client)
    return client
end

function TestHonorLevelFor:test_GetLevelFor_returns_one_at_bottom_of_range()
    lu.assertEquals(self:GetLevelFor(-100, -100, 100), 1)
end

function TestHonorLevelFor:test_GetLevelFor_returns_one_below_range()
    lu.assertEquals(self:GetLevelFor(-500, -100, 100), 1)
end

function TestHonorLevelFor:test_GetLevelFor_returns_nine_at_middle_of_range()
    lu.assertEquals(self:GetLevelFor(0, -100, 100), 9)
end

function TestHonorLevelFor:test_GetLevelFor_returns_eight_just_under_middle()
    lu.assertEquals(self:GetLevelFor(-1, -100, 100), 8)
end

function TestHonorLevelFor:test_GetLevelFor_returns_sixteen_at_top_of_range()
    lu.assertEquals(self:GetLevelFor(100, -100, 100), 16)
end

function TestHonorLevelFor:test_GetLevelFor_returns_sixteen_above_range()
    lu.assertEquals(self:GetLevelFor(500, -100, 100), 16)
end

function TestHonorLevelFor:test_GetLevelFor_gives_one_level_per_point_when_range_is_sixteen()
    lu.assertEquals(self:GetLevelFor(5, 0, 16), 6)
end

function TestHonorLevelFor:test_GetLevelFor_returns_nine_when_range_is_empty()
    lu.assertEquals(self:GetLevelFor(1, 1, 1), 9)
end

TestHonorServer = {}

function TestHonorServer:setUp()
    self.mock = startHonor()
    self.server = self.mock.startServer("honor-server", { SERVER_API })
end

function TestHonorServer:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as the server resource "honor-server", with its NativeHonor.
---@param body function Gets NativeHonor.
function TestHonorServer:CallServer(body)
    self.mock.run("server:honor-server", body, self.server.NativeHonor)
end

function TestHonorServer:test_SetLevelFor_sets_and_shows_player_level()
    self:CallServer(function(api)
        api.SetLevelFor(self.mock.serverId, 2)
    end)

    lu.assertEquals(readState(self.mock), 2)
    lu.assertTrue(isShown(self.mock))
end

function TestHonorServer:test_SetLevelFor_show_ends()
    self:CallServer(function(api)
        api.SetLevelFor(self.mock.serverId, 2)
    end)

    runFor(self.mock, 4100)

    lu.assertFalse(isShown(self.mock))
end

function TestHonorServer:test_ShowFor_shows_bar_of_every_player()
    self:CallServer(function(api)
        api.ShowFor(-1)
    end)

    lu.assertTrue(isShown(self.mock))
end

function TestHonorServer:test_HideFor_hides_bar()
    self:CallServer(function(api)
        api.ShowFor(-1)
    end)

    self:CallServer(function(api)
        api.HideFor(self.mock.serverId)
    end)

    lu.assertFalse(isShown(self.mock))
end

function TestHonorServer:test_ShowFor_ends_after_time()
    self:CallServer(function(api)
        api.ShowFor(self.mock.serverId, 1000)
    end)

    runFor(self.mock, 1100)

    lu.assertFalse(isShown(self.mock))
end

function TestHonorServer:test_drops_show_and_level_when_server_resource_stops()
    self:CallServer(function(api)
        api.SetLevelFor(self.mock.serverId, 2, { show = false })
        api.ShowFor(self.mock.serverId)
    end)

    self.mock.trigger("onResourceStop", "honor-server")
    self.mock.ticks(1)

    lu.assertFalse(isShown(self.mock))
    lu.assertEquals(readState(self.mock), 9)
end

os.exit(lu.LuaUnit.run())
