-- Integration tests for native-playstyle, run against the mock with two consumer
-- resources: the icon's handle (every setter form, refusals, last-wins, owners
-- stopping, restarts) and the ticker helper

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Playstyle = require("support.playstyle")

local CORE <const> = "resources/native-playstyle"
local API <const> = "resources/native-playstyle/client/api.lua"

--- Calls body as a consumer, with its NativePlaystyle.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativePlaystyle.
---@return any ... What body returns.
local function callPlaystyle(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativePlaystyle", body)
end

--- Creates a test class with native-lib, native-playstyle and the consumers
--- "first" and "second" started on a fresh mock.
---@return table class
local function newClass()
    local class = {}

    function class:setUp()
        self:StartMock()
    end

    --- Starts the fakes, native-lib, native-playstyle and both consumers.
    function class:StartMock()
        self.mock = Fixture.NewMock()
        self.game = Playstyle.InstallGame(self.mock)
        Fixture.StartLibrary(self.mock)
        Fixture.StartResource(self.mock, CORE)
        self.mock.start("first", { API })
        self.mock.start("second", { API })
        self.mock.ticks(2)
    end

    function class:tearDown()
        local Mock = Fixture.ReleaseMock(self)
        Fixture.AssertNoErrors(Mock)
    end

    --- Calls body on a consumer's icon handle.
    ---@param body function Gets the icon handle.
    ---@param resource string? "first" when nil.
    ---@return any ... What body returns.
    function class:CallOnIcon(body, resource)
        return callPlaystyle(self.mock, resource or "first", function(api)
            return body(api.GetIcon(), api)
        end)
    end

    --- Reads one of the icon's fields.
    ---@param name string "isVisible" or "setState".
    ---@return any
    function class:GetIcon(name)
        return Playstyle.GetIconField(self.mock, name)
    end

    return class
end

TestPlaystyleStart = newClass()

function TestPlaystyleStart:test_requests_text_block_of_game_playstyle_texts()
    lu.assertTrue(self.game.textBlocks.MSMN)
end

function TestPlaystyleStart:test_hides_icon_when_started()
    lu.assertFalse(self:GetIcon("isVisible"))
end

function TestPlaystyleStart:test_runs_no_thread_when_started()
    lu.assertEquals(self.mock.liveThreads("native-playstyle"), 0)
end

function TestPlaystyleStart:test_has_no_playstyle_settings_or_loop()
    local env = self.mock.resources["native-playstyle"].env

    lu.assertNil(env.NativePlaystyle.Config.enableDelayMs)
    lu.assertNil(env.Playstyle)
end

function TestPlaystyleStart:test_never_sets_passive_flag()
    lu.assertEquals(self.game.passiveCalls, 0)
end

TestPlaystyleIcon = newClass()

function TestPlaystyleIcon:test_GetIcon_returns_same_handle_each_time()
    local same = callPlaystyle(self.mock, "first", function(api)
        return type(api.GetIcon()) == "table" and api.GetIcon() == api.GetIcon()
    end)

    lu.assertTrue(same)
end

function TestPlaystyleIcon:test_GetVisible_returns_false_by_default()
    local visible = self:CallOnIcon(function(icon)
        return icon:GetVisible()
    end)

    lu.assertFalse(visible)
end

function TestPlaystyleIcon:test_GetState_returns_defensive_by_default()
    local state = self:CallOnIcon(function(icon)
        return icon:GetState()
    end)

    lu.assertEquals(state, "defensive")
end

function TestPlaystyleIcon:test_SetVisible_returns_true_and_shows_icon()
    local ok = self:CallOnIcon(function(icon)
        return icon:SetVisible(true)
    end)

    lu.assertTrue(ok)
    lu.assertTrue(self:GetIcon("isVisible"))
end

function TestPlaystyleIcon:test_SetVisible_shows_defensive_style_by_default()
    self:CallOnIcon(function(icon)
        icon:SetVisible(true)
    end)

    lu.assertEquals(self:GetIcon("setState"), 2)
end

function TestPlaystyleIcon:test_Set_sets_state_when_given_key_and_value()
    self:CallOnIcon(function(icon)
        icon:SetVisible(true)
        icon:Set("state", "pending")
    end)

    lu.assertEquals(self:GetIcon("setState"), 1)
end

function TestPlaystyleIcon:test_SetState_sets_state()
    self:CallOnIcon(function(icon)
        icon:SetVisible(true)
        icon:SetState("revoked")
    end)

    lu.assertEquals(self:GetIcon("setState"), 3)
end

function TestPlaystyleIcon:test_Set_sets_keys_when_given_table()
    self:CallOnIcon(function(icon)
        icon:SetVisible(true)
        icon:Set({ state = "pending" })
    end)

    lu.assertEquals(self:GetIcon("setState"), 1)
end

function TestPlaystyleIcon:test_Update_sets_keys()
    self:CallOnIcon(function(icon)
        icon:Update({ state = "revoked", visible = true })
    end)

    lu.assertEquals(self:GetIcon("setState"), 3)
end

function TestPlaystyleIcon:test_Get_returns_key()
    self:CallOnIcon(function(icon)
        icon:SetState("revoked")
    end)

    local state = self:CallOnIcon(function(icon)
        return icon:Get("state")
    end)

    lu.assertEquals(state, "revoked")
end

function TestPlaystyleIcon:test_Update_gives_key_its_default_when_unset()
    self:CallOnIcon(function(icon)
        icon:Update({ state = "revoked", visible = true })
    end)

    self:CallOnIcon(function(icon, api)
        icon:Update({ state = api.unset })
    end)

    lu.assertEquals(self:GetIcon("setState"), 2)
end

function TestPlaystyleIcon:test_Set_gives_key_its_default_when_nil()
    self:CallOnIcon(function(icon)
        icon:Update({ state = "pending", visible = true })
    end)

    self:CallOnIcon(function(icon)
        icon:SetState(nil)
    end)

    lu.assertEquals(self:GetIcon("setState"), 2)
end

function TestPlaystyleIcon:test_SetState_refuses_unknown_state_and_changes_nothing()
    self:CallOnIcon(function(icon)
        icon:SetVisible(true)
    end)

    local ok = self:CallOnIcon(function(icon)
        return icon:SetState("blue")
    end)

    lu.assertFalse(ok)
    lu.assertEquals(self:GetIcon("setState"), 2)
end

function TestPlaystyleIcon:test_SetState_warns_when_state_is_unknown()
    local from = #self.mock.log

    self:CallOnIcon(function(icon)
        icon:SetState("blue")
    end)

    lu.assertTrue(#self.mock.log > from)
end

function TestPlaystyleIcon:test_SetVisible_refuses_value_that_is_not_boolean()
    local ok = self:CallOnIcon(function(icon)
        return icon:SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestPlaystyleIcon:test_Set_refuses_unknown_key()
    local ok = self:CallOnIcon(function(icon)
        return icon:Set("color", 1)
    end)

    lu.assertFalse(ok)
end

function TestPlaystyleIcon:test_Update_returns_false_when_any_key_is_refused()
    local ok = self:CallOnIcon(function(icon)
        return icon:Update({ state = "blue", visible = true })
    end)

    lu.assertFalse(ok)
end

TestPlaystyleOwners = newClass()

function TestPlaystyleOwners:setUp()
    self:StartMock()
    self:CallOnIcon(function(icon)
        icon:SetVisible(true)
    end)
    self:CallOnIcon(function(icon)
        icon:SetState("pending")
    end, "second")
end

function TestPlaystyleOwners:test_last_resource_to_set_key_wins()
    lu.assertEquals(self:GetIcon("setState"), 1)
end

function TestPlaystyleOwners:test_Get_returns_key_as_it_shows_whoever_set_it()
    local state = self:CallOnIcon(function(icon)
        return icon:GetState()
    end)

    lu.assertEquals(state, "pending")
end

function TestPlaystyleOwners:test_gives_keys_back_when_resource_stops()
    self.mock.stop("second")

    lu.assertEquals(self:GetIcon("setState"), 2)
    lu.assertTrue(self:GetIcon("isVisible"))
end

TestPlaystyleTicker = newClass()

function TestPlaystyleTicker:test_PostTicker_posts_game_text_of_each_step()
    local steps = {
        { "enabling", nil, "Defensive will enable in 30 seconds..." },
        { "defensive", nil, "Defensive enabled" },
        { "disabling", 30, "Defensive will disable in 30 seconds..." },
        { "offensive", nil, "Offensive enabled" },
        { "revoked", nil, "~COLOR_ENEMY~Defensive disabled~s~" },
        { "enabling", 10, "Defensive will enable in 10 seconds..." },
        { "disabling", 12.5, "Defensive will disable in 13 seconds..." },
    }
    local posted = {}
    local expected = {}

    for index, step in ipairs(steps) do
        local from = #self.game.tickers
        local ok = callPlaystyle(self.mock, "first", function(api)
            return api.PostTicker(step[1], step[2])
        end)
        posted[index] = tostring(ok) .. " " .. tostring(Playstyle.GetTickerSince(self.game, from))
        expected[index] = "true " .. step[3]
    end

    lu.assertEquals(posted, expected)
end

function TestPlaystyleTicker:test_PostTicker_refuses_unknown_step_and_posts_nothing()
    local ok = callPlaystyle(self.mock, "first", function(api)
        return api.PostTicker("sleepy")
    end)

    lu.assertFalse(ok)
    lu.assertEquals(#self.game.tickers, 0)
end

function TestPlaystyleTicker:test_AddEventHandler_returns_off_function_when_event_is_unknown()
    local off = callPlaystyle(self.mock, "first", function(api)
        return api.AddEventHandler("change", function() end)
    end)

    lu.assertEquals(type(off), "function")
end

TestPlaystyleRestart = newClass()

function TestPlaystyleRestart:setUp()
    self:StartMock()
    self.restarted = 0
    callPlaystyle(self.mock, "first", function(api)
        api.AddEventHandler("start", function()
            self.restarted = self.restarted + 1
        end)
        api.GetIcon():SetVisible(true)
    end)
    self.mock.stop("native-playstyle")
end

--- Starts native-playstyle again, then runs two frames.
function TestPlaystyleRestart:StartCore()
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)
end

function TestPlaystyleRestart:test_hides_icon_when_core_stops()
    lu.assertFalse(self:GetIcon("isVisible"))
end

function TestPlaystyleRestart:test_keeps_key_set_while_core_is_stopped()
    local ok = self:CallOnIcon(function(icon)
        return icon:SetState("revoked")
    end)

    lu.assertTrue(ok)
end

function TestPlaystyleRestart:test_gives_keys_back_when_core_starts_again()
    self:CallOnIcon(function(icon)
        icon:SetState("revoked")
    end)

    self:StartCore()

    lu.assertTrue(self:GetIcon("isVisible"))
    lu.assertEquals(self:GetIcon("setState"), 3)
end

function TestPlaystyleRestart:test_raises_start_event_when_core_starts_again()
    self:StartCore()

    lu.assertEquals(self.restarted, 1)
end

function TestPlaystyleRestart:test_hides_icon_when_last_setter_stops()
    self:StartCore()

    self.mock.stop("first")

    lu.assertFalse(self:GetIcon("isVisible"))
end

os.exit(lu.LuaUnit.run())
