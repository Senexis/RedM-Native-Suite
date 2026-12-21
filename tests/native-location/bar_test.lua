-- Integration tests for native-location's bar, run against the mock with two
-- consumer resources: the handle's setters and refusals, the feed message it
-- posts, showing and hiding, the last resource to set a key winning and owners
-- stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-location"
local API <const> = "resources/native-location/client/api.lua"

-- The state the feed gives a message it no longer shows
local MESSAGE_ENDED <const> = 6

--- Makes the game's feed for a mock: each location message it posts, with its
--- duration, picture, line and flags, and the messages taken off.
---@param Mock table The mock.
---@return table feed { posts, cleared, states }.
local function installFeed(Mock)
    local feed = { posts = {}, cleared = {}, states = {} }
    local globals = Mock.globals
    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash ~= 0xD05590C1AB38F068 then -- _UI_FEED_POST_LOCATION_SHARD
            return invoke(nativeHash, ...)
        end

        local data, display, first, second = ...
        local dataView = Mock.DataView.Wrap(data)
        local displayView = Mock.DataView.Wrap(display)
        local id = #feed.posts + 1
        feed.posts[id] = {
            id = id,
            durationMs = dataView:GetInt64(0),
            location = Mock.varText[displayView:GetInt64(8)],
            text = Mock.varText[displayView:GetInt64(16)],
            flags = { first, second },
        }
        feed.states[id] = 0
        return id
    end

    globals.UiFeedGetMessageState = function(id)
        return feed.states[id] or MESSAGE_ENDED
    end

    globals.UiFeedClearHelpTextFeed = function(id)
        feed.cleared[#feed.cleared + 1] = id
        feed.states[id] = MESSAGE_ENDED
    end

    return feed
end

--- Starts native-lib, native-location and the consumers "first" and "second",
--- on a fake feed.
---@return table Mock
---@return table feed
local function startLocation()
    local Mock = Fixture.NewMock()
    local feed = installFeed(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock, feed
end

--- Calls body as a consumer, with its bar handle and NativeLocation.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets the bar and NativeLocation.
---@return any ... What body returns.
local function callBar(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeLocation", function(api)
        return body(api.GetBar(), api)
    end)
end

TestLocationStart = {}

function TestLocationStart:setUp()
    self.mock, self.feed = startLocation()
end

function TestLocationStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLocationStart:test_runs_no_thread_when_started()
    local threads = self.mock.liveThreads("native-location")

    lu.assertEquals(threads, 0)
end

function TestLocationStart:test_posts_nothing_when_started()
    local posts = #self.feed.posts

    lu.assertEquals(posts, 0)
end

function TestLocationStart:test_config_has_no_bar_logic_settings()
    -- config.lua's settings, in the core's environment as config.lua sets them
    local durationMs = self.mock.resources["native-location"].env.NativeLocation.Config.durationMs

    lu.assertNil(durationMs)
end

TestLocationBar = {}

function TestLocationBar:setUp()
    self.mock, self.feed = startLocation()
end

function TestLocationBar:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLocationBar:test_GetBar_returns_same_handle_each_time()
    local same = callBar(self.mock, "first", function(bar, api)
        return bar == api.GetBar()
    end)

    lu.assertTrue(same)
end

function TestLocationBar:test_GetDurationMs_returns_game_4000_by_default()
    local durationMs = callBar(self.mock, "first", function(bar)
        return bar:GetDurationMs()
    end)

    lu.assertEquals(durationMs, 4000)
end

function TestLocationBar:test_GetLocation_returns_empty_by_default()
    local location = callBar(self.mock, "first", function(bar)
        return bar:GetLocation()
    end)

    lu.assertEquals(location, "")
end

function TestLocationBar:test_SetLocation_returns_true_when_value_is_string()
    local ok = callBar(self.mock, "first", function(bar)
        return bar:SetLocation("TOWN_VALENTINE")
    end)

    lu.assertTrue(ok)
end

function TestLocationBar:test_Set_sets_key_every_resource_reads()
    callBar(self.mock, "first", function(bar)
        bar:Set("text", "Hello")
    end)

    local text = callBar(self.mock, "second", function(bar)
        return bar:Get("text")
    end)

    lu.assertEquals(text, "Hello")
end

function TestLocationBar:test_Set_sets_several_keys_when_given_table()
    callBar(self.mock, "first", function(bar)
        bar:Set({ durationMs = 2500 })
    end)

    local durationMs = callBar(self.mock, "second", function(bar)
        return bar:GetDurationMs()
    end)

    lu.assertEquals(durationMs, 2500)
end

function TestLocationBar:test_SetDurationMs_refuses_value_below_1()
    local ok = callBar(self.mock, "first", function(bar)
        return bar:SetDurationMs(-5)
    end)

    lu.assertFalse(ok)
end

function TestLocationBar:test_SetDurationMs_warns_when_value_is_refused()
    local from = #self.mock.log

    callBar(self.mock, "first", function(bar)
        bar:SetDurationMs(-5)
    end)

    lu.assertTrue(#self.mock.log > from)
end

function TestLocationBar:test_SetDurationMs_refuses_value_that_is_not_whole()
    local ok = callBar(self.mock, "first", function(bar)
        return bar:SetDurationMs(2.5)
    end)

    lu.assertFalse(ok)
end

function TestLocationBar:test_SetLocation_refuses_value_that_is_not_string()
    local ok = callBar(self.mock, "first", function(bar)
        return bar:SetLocation(12)
    end)

    lu.assertFalse(ok)
end

function TestLocationBar:test_Set_refuses_unknown_key()
    local ok = callBar(self.mock, "first", function(bar)
        return bar:Set("color", "red")
    end)

    lu.assertFalse(ok)
end

function TestLocationBar:test_Update_returns_false_when_any_key_is_refused()
    local ok = callBar(self.mock, "first", function(bar)
        return bar:Update({ durationMs = 0, location = "TOWN_VALENTINE" })
    end)

    lu.assertFalse(ok)
end

function TestLocationBar:test_Update_keeps_value_when_value_is_refused()
    callBar(self.mock, "first", function(bar)
        bar:SetDurationMs(2500)
    end)

    local durationMs = callBar(self.mock, "first", function(bar)
        bar:Update({ durationMs = 0 })
        return bar:GetDurationMs()
    end)

    lu.assertEquals(durationMs, 2500)
end

function TestLocationBar:test_Update_gives_key_its_default_when_value_is_unset()
    callBar(self.mock, "first", function(bar)
        bar:SetText("Hello")
    end)

    local text = callBar(self.mock, "first", function(bar, api)
        bar:Update({ text = api.unset })
        return bar:GetText()
    end)

    lu.assertEquals(text, "")
end

TestLocationShow = {}

function TestLocationShow:setUp()
    self.mock, self.feed = startLocation()
    callBar(self.mock, "first", function(bar)
        bar:Update({ location = "TOWN_VALENTINE", text = "Hello", durationMs = 2500 })
    end)
end

function TestLocationShow:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Shows the bar as a consumer.
---@param resource string "first" or "second".
---@return boolean ok
function TestLocationShow:Show(resource)
    return callBar(self.mock, resource, function(bar)
        return bar:Show()
    end)
end

function TestLocationShow:test_Show_returns_true()
    local ok = self:Show("first")

    lu.assertTrue(ok)
end

function TestLocationShow:test_Show_posts_location_message_with_keys()
    self:Show("first")

    local post = self.feed.posts[#self.feed.posts]
    lu.assertNotNil(post)
    lu.assertEquals(post.location, "TOWN_VALENTINE")
    lu.assertEquals(post.text, "Hello")
    lu.assertEquals(post.durationMs, 2500)
end

function TestLocationShow:test_Show_posts_message_with_game_flags()
    self:Show("first")

    lu.assertEquals(self.feed.posts[#self.feed.posts].flags, { false, true })
end

function TestLocationShow:test_IsShowing_returns_true_while_message_shows()
    self:Show("first")

    local showing = callBar(self.mock, "second", function(bar)
        return bar:IsShowing()
    end)

    lu.assertTrue(showing)
end

function TestLocationShow:test_Show_takes_shown_bar_off_first()
    self:Show("first")
    local shown = self.feed.posts[#self.feed.posts].id

    self:Show("second")

    lu.assertEquals(self.feed.cleared, { shown })
end

function TestLocationShow:test_Hide_takes_bar_off()
    self:Show("first")

    callBar(self.mock, "second", function(bar)
        bar:Hide()
    end)

    lu.assertEquals(#self.feed.cleared, 1)
end

function TestLocationShow:test_IsShowing_returns_false_when_hidden()
    self:Show("first")

    local showing = callBar(self.mock, "second", function(bar)
        bar:Hide()
        return bar:IsShowing()
    end)

    lu.assertFalse(showing)
end

function TestLocationShow:test_Show_posts_game_text_as_string()
    callBar(self.mock, "first", function(bar)
        bar:SetText({ __nativeGameText = "WATER_TYPE_LAKE" })
    end)

    self:Show("first")

    lu.assertIsString(self.feed.posts[#self.feed.posts].text)
end

TestLocationOwners = {}

function TestLocationOwners:setUp()
    self.mock, self.feed = startLocation()
    callBar(self.mock, "first", function(bar)
        bar:Update({ location = "TOWN_VALENTINE", durationMs = 2500 })
    end)
    callBar(self.mock, "second", function(bar)
        bar:SetLocation("TOWN_RHODES")
        bar:Show()
    end)
end

function TestLocationOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestLocationOwners:test_Show_uses_value_of_last_resource_to_set_key()
    local location = self.feed.posts[#self.feed.posts].location

    lu.assertEquals(location, "TOWN_RHODES")
end

function TestLocationOwners:test_gives_keys_back_to_defaults_when_owner_stops()
    self.mock.stop("second")

    local location = callBar(self.mock, "first", function(bar)
        return bar:GetLocation()
    end)

    lu.assertEquals(location, "")
end

function TestLocationOwners:test_takes_bar_off_when_resource_that_showed_it_stops()
    local cleared = #self.feed.cleared

    self.mock.stop("second")

    lu.assertEquals(#self.feed.cleared, cleared + 1)
end

function TestLocationOwners:test_keeps_keys_of_others_when_owner_stops()
    self.mock.stop("second")

    local durationMs = callBar(self.mock, "first", function(bar)
        return bar:GetDurationMs()
    end)

    lu.assertEquals(durationMs, 2500)
end

os.exit(lu.LuaUnit.run())
