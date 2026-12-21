-- Integration tests for native-wanted's display, run against the mock with two
-- consumer resources: the messages' and the warning's handles, every setter
-- form, refusals, the fields each key writes, the flash, the warning's texts,
-- last-wins, owners stopping, a core restart and the core stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-wanted"
local API <const> = "resources/native-wanted/client/api.lua"

-- The containers of messages 1 to 3, under wanted
local MESSAGES <const> = { "firstMessage", "secondMessage", "thirdMessage" }

--- Starts native-lib, native-wanted and the consumers "first" and "second",
--- with the game's texts the display reads by default.
---@return table Mock
local function startWanted()
    local Mock = Fixture.NewMock()
    Mock.globals.AddTextEntry("LAW_UI_WANTED_M", "WANTED")
    Mock.globals.AddTextEntry("LAW_UI_WANTED_F", "WANTED")
    Mock.globals.AddTextEntry("LAW_UI_HUNTED", "HUNTED")
    Mock.globals.AddTextEntry("LAW_UI_BOUNTY_HUNTERS", "Bounty Hunters")
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeWanted.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeWanted.
---@return any ... What body returns.
local function callWanted(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeWanted", body)
end

--- Calls body as a consumer, with one of its message handles.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param index integer 1 to 3.
---@param body function Gets the message and NativeWanted.
---@return any ... What body returns.
local function callMessage(Mock, resource, index, body)
    return callWanted(Mock, resource, function(api)
        return body(api.GetMessage(index), api)
    end)
end

--- Calls body as a consumer, with its warning handle.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets the warning.
---@return any ... What body returns.
local function callWarning(Mock, resource, body)
    return callWanted(Mock, resource, function(api)
        return body(api.GetWarning())
    end)
end

--- Reads one of a message's fields.
---@param Mock table The mock.
---@param index integer 1 to 3.
---@param name string The field.
---@return any
local function readField(Mock, index, name)
    return Mock.get(("wanted.%s.%s"):format(MESSAGES[index], name))
end

--- Reads a game text by its key.
---@param Mock table The mock.
---@param key string
---@return string
local function readText(Mock, key)
    return Mock.globals.GetStringFromHashKey(key)
end

TestWantedStart = {}

function TestWantedStart:setUp()
    self.mock = startWanted()
end

function TestWantedStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads a field of every message.
---@param name string The field.
---@return any[]
function TestWantedStart:ReadEach(name)
    local values = {}
    for index = 1, 3 do
        values[index] = readField(self.mock, index, name)
    end

    return values
end

function TestWantedStart:test_runs_no_thread_when_started()
    local threads = self.mock.liveThreads("native-wanted")

    lu.assertEquals(threads, 0)
end

function TestWantedStart:test_creates_container_when_started()
    local container = self.mock.get("wanted")

    lu.assertNotNil(container)
end

function TestWantedStart:test_hides_messages_when_started()
    local shown = self:ReadEach("showMessage")

    lu.assertEquals(shown, { false, false, false })
end

function TestWantedStart:test_titles_messages_with_game_text_when_started()
    local titles = self:ReadEach("upperText")

    lu.assertEquals(titles, { "WANTED", "WANTED", "WANTED" })
end

function TestWantedStart:test_colors_titles_white_when_started()
    local styles = self:ReadEach("upperTextStyle")

    lu.assertEquals(styles, { 0, 0, 0 })
end

function TestWantedStart:test_shows_first_lines_when_started()
    local lines = self:ReadEach("switchLowerTextToIndex")

    lu.assertEquals(lines, { 0, 0, 0 })
end

function TestWantedStart:test_blanks_lines_when_started()
    local lines = self:ReadEach("lowerRawText0")

    lu.assertEquals(lines, { "", "", "" })
end

function TestWantedStart:test_hides_warning_when_started()
    local shown = self.mock.get("wanted.showBountyHunterMessage")

    lu.assertFalse(shown)
end

TestWantedMessage = {}

function TestWantedMessage:setUp()
    self.mock = startWanted()
end

function TestWantedMessage:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestWantedMessage:test_GetMessage_returns_one_handle_per_message()
    local same, other = callWanted(self.mock, "first", function(api)
        return api.GetMessage(1) == api.GetMessage(1), api.GetMessage(1) == api.GetMessage(2)
    end)

    lu.assertTrue(same)
    lu.assertFalse(other)
end

function TestWantedMessage:test_GetMessage_returns_nil_after_third()
    local message = callWanted(self.mock, "first", function(api)
        return api.GetMessage(4)
    end)

    lu.assertNil(message)
end

function TestWantedMessage:test_SetVisible_returns_true_and_writes_show_message()
    local ok = callMessage(self.mock, "first", 1, function(message)
        return message:SetVisible(true)
    end)

    lu.assertTrue(ok)
    lu.assertTrue(readField(self.mock, 1, "showMessage"))
end

function TestWantedMessage:test_Set_writes_title_as_upper_text()
    callMessage(self.mock, "first", 1, function(message)
        message:Set("title", "WITNESS")
    end)

    lu.assertEquals(readField(self.mock, 1, "upperText"), "WITNESS")
end

function TestWantedMessage:test_Set_writes_dark_red_as_style_two()
    callMessage(self.mock, "first", 1, function(message)
        message:Set({ color = "darkRed" })
    end)

    lu.assertEquals(readField(self.mock, 1, "upperTextStyle"), 2)
end

function TestWantedMessage:test_Set_writes_lines_in_order()
    callMessage(self.mock, "first", 1, function(message)
        message:Set({ line1 = "Investigating", line2 = "Murder" })
    end)

    lu.assertEquals(readField(self.mock, 1, "lowerRawText0"), "Investigating")
    lu.assertEquals(readField(self.mock, 1, "lowerRawText1"), "Murder")
end

function TestWantedMessage:test_Update_writes_red_as_style_one()
    callMessage(self.mock, "first", 1, function(message)
        message:Update({ color = "red" })
    end)

    lu.assertEquals(readField(self.mock, 1, "upperTextStyle"), 1)
end

function TestWantedMessage:test_Update_writes_line_as_index_from_zero()
    callMessage(self.mock, "first", 1, function(message)
        message:Update({ line = 2 })
    end)

    lu.assertEquals(readField(self.mock, 1, "switchLowerTextToIndex"), 1)
end

function TestWantedMessage:test_Update_writes_fourth_line()
    callMessage(self.mock, "first", 1, function(message)
        message:Update({ line4 = "Fourth" })
    end)

    lu.assertEquals(readField(self.mock, 1, "lowerRawText3"), "Fourth")
end

function TestWantedMessage:test_Set_writes_pulse_and_cooldown_fields()
    local fields = {
        knownPulse = "showKnownPulse",
        unknownPulse = "showUnknownPulse",
        shortCooldown = "showShortWantedCooldown",
        longCooldown = "showLongWantedCooldown",
    }

    local written = {}
    for key, name in pairs(fields) do
        callMessage(self.mock, "first", 2, function(message)
            message:Set(key, true)
        end)
        written[key] = readField(self.mock, 2, name)
    end

    lu.assertEquals(written, {
        knownPulse = true,
        unknownPulse = true,
        shortCooldown = true,
        longCooldown = true,
    })
end

function TestWantedMessage:test_GetLine2_returns_key_another_resource_set()
    callMessage(self.mock, "first", 1, function(message)
        message:SetLine2("Murder")
    end)

    local line = callMessage(self.mock, "second", 1, function(message)
        return message:GetLine2()
    end)

    lu.assertEquals(line, "Murder")
end

function TestWantedMessage:test_GetColor_returns_white_when_unset()
    local color = callMessage(self.mock, "second", 3, function(message)
        return message:GetColor()
    end)

    lu.assertEquals(color, "white")
end

TestWantedValues = {}

function TestWantedValues:setUp()
    self.mock = startWanted()
    callMessage(self.mock, "first", 1, function(message)
        message:Update({ title = "WITNESS", line = 2 })
    end)
end

function TestWantedValues:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestWantedValues:test_SetColor_refuses_unknown_color()
    local ok = callMessage(self.mock, "first", 1, function(message)
        return message:SetColor("blue")
    end)

    lu.assertFalse(ok)
end

function TestWantedValues:test_SetColor_warns_when_refused()
    local from = #self.mock.log

    callMessage(self.mock, "first", 1, function(message)
        message:SetColor("blue")
    end)

    lu.assertTrue(#self.mock.log > from)
end

function TestWantedValues:test_SetLine_refuses_line_above_four()
    local ok = callMessage(self.mock, "first", 1, function(message)
        return message:SetLine(5)
    end)

    lu.assertFalse(ok)
end

function TestWantedValues:test_SetLine_refuses_line_that_is_not_whole()
    local ok = callMessage(self.mock, "first", 1, function(message)
        return message:SetLine(1.5)
    end)

    lu.assertFalse(ok)
end

function TestWantedValues:test_SetVisible_refuses_value_that_is_not_boolean()
    local ok = callMessage(self.mock, "first", 1, function(message)
        return message:SetVisible("yes")
    end)

    lu.assertFalse(ok)
end

function TestWantedValues:test_Set_refuses_unknown_key()
    local ok = callMessage(self.mock, "first", 1, function(message)
        return message:Set("bounty", 5)
    end)

    lu.assertFalse(ok)
end

function TestWantedValues:test_Update_returns_false_when_any_key_is_refused()
    local ok = callMessage(self.mock, "first", 1, function(message)
        return message:Update({ line = 0, color = "white" })
    end)

    lu.assertFalse(ok)
end

function TestWantedValues:test_Update_leaves_refused_key_unchanged()
    callMessage(self.mock, "first", 1, function(message)
        message:Update({ line = 0, color = "white" })
    end)

    lu.assertEquals(readField(self.mock, 1, "switchLowerTextToIndex"), 1)
end

function TestWantedValues:test_Update_gives_game_title_back_when_value_is_unset()
    callMessage(self.mock, "first", 1, function(message, api)
        message:Update({ title = api.unset })
    end)

    lu.assertEquals(readField(self.mock, 1, "upperText"), "WANTED")
end

function TestWantedValues:test_SetLine3_writes_game_text_as_string()
    callMessage(self.mock, "first", 1, function(message)
        message:SetLine3({ __nativeGameText = "LAW_UI_HUNTED" })
    end)

    lu.assertEquals(readField(self.mock, 1, "lowerRawText2"), "HUNTED")
end

TestWantedFlash = {}

function TestWantedFlash:setUp()
    self.mock = startWanted()
end

function TestWantedFlash:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Flashes message 3 as "first".
---@return boolean ok What Flash returns.
function TestWantedFlash:Flash()
    return callMessage(self.mock, "first", 3, function(message)
        return message:Flash()
    end)
end

function TestWantedFlash:test_Flash_returns_true()
    local ok = self:Flash()

    lu.assertTrue(ok)
end

function TestWantedFlash:test_Flash_writes_warning_animation_at_once()
    self:Flash()

    lu.assertTrue(readField(self.mock, 3, "showWarningAnimation"))
end

function TestWantedFlash:test_Flash_writes_warning_animation_of_each_message()
    for index = 1, 2 do
        callMessage(self.mock, "first", index, function(message)
            return message:Flash()
        end)
    end

    local shown = {
        readField(self.mock, 1, "showWarningAnimation"),
        readField(self.mock, 2, "showWarningAnimation"),
    }

    lu.assertEquals(shown, { true, true })
end

function TestWantedFlash:test_Flash_clears_warning_animation_a_frame_later()
    self:Flash()

    self.mock.ticks(2)

    lu.assertFalse(readField(self.mock, 3, "showWarningAnimation"))
end

TestWantedWarning = {}

function TestWantedWarning:setUp()
    self.mock = startWanted()
end

function TestWantedWarning:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestWantedWarning:test_SetVisible_writes_show_bounty_hunter_message()
    callWarning(self.mock, "first", function(warning)
        warning:SetVisible(true)
    end)

    lu.assertTrue(self.mock.get("wanted.showBountyHunterMessage"))
end

function TestWantedWarning:test_reads_game_texts_by_default()
    local text = callWarning(self.mock, "first", function(warning)
        return warning:GetText()
    end)

    lu.assertNotNil(text)
    lu.assertEquals(readText(self.mock, "LAW_UI_HUNTED"), "HUNTED")
end

function TestWantedWarning:test_Set_replaces_game_texts()
    callWarning(self.mock, "first", function(warning)
        warning:Set({ title = "WATCH OUT", text = "Hunters" })
    end)

    lu.assertEquals(readText(self.mock, "LAW_UI_HUNTED"), "WATCH OUT")
    lu.assertEquals(readText(self.mock, "LAW_UI_BOUNTY_HUNTERS"), "Hunters")
end

function TestWantedWarning:test_SetTitle_gives_game_text_back_when_nil()
    callWarning(self.mock, "first", function(warning)
        warning:SetTitle("WATCH OUT")
    end)

    callWarning(self.mock, "first", function(warning)
        warning:SetTitle(nil)
    end)

    lu.assertEquals(readText(self.mock, "LAW_UI_HUNTED"), "HUNTED")
end

function TestWantedWarning:test_Set_refuses_color()
    local ok = callWarning(self.mock, "first", function(warning)
        return warning:Set("color", "red")
    end)

    lu.assertFalse(ok)
end

TestWantedBounty = {}

function TestWantedBounty:setUp()
    self.mock = startWanted()
end

function TestWantedBounty:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as "first", with its bounty line handle.
---@param body function Gets the bounty line.
---@return any ... What body returns.
function TestWantedBounty:CallBounty(body)
    return callWanted(self.mock, "first", function(api)
        return body(api.GetBounty())
    end)
end

function TestWantedBounty:test_hides_bounty_line_when_started()
    local state = self.mock.get("BountyCash.State")

    lu.assertEquals(state, 0)
    lu.assertEquals(self.mock.get("BountyCash.Text"), "")
end

function TestWantedBounty:test_SetVisible_writes_state_one()
    self:CallBounty(function(bounty)
        bounty:SetVisible(true)
    end)

    lu.assertEquals(self.mock.get("BountyCash.State"), 1)
end

function TestWantedBounty:test_SetText_writes_text()
    self:CallBounty(function(bounty)
        bounty:SetText("$12.50")
    end)

    lu.assertEquals(self.mock.get("BountyCash.Text"), "$12.50")
end

function TestWantedBounty:test_SetVisible_refuses_number()
    local ok = self:CallBounty(function(bounty)
        return bounty:SetVisible(2)
    end)

    lu.assertFalse(ok)
end

function TestWantedBounty:test_hides_bounty_line_when_owner_stops()
    self:CallBounty(function(bounty)
        bounty:Update({ visible = true, text = "$5.00" })
    end)

    self.mock.stop("first")

    lu.assertEquals(self.mock.get("BountyCash.State"), 0)
    lu.assertEquals(self.mock.get("BountyCash.Text"), "")
end

TestWantedOwners = {}

function TestWantedOwners:setUp()
    self.mock = startWanted()
    callMessage(self.mock, "first", 1, function(message)
        message:Update({ visible = true, line1 = "Investigating", line2 = "Murder" })
    end)
    callWarning(self.mock, "first", function(warning)
        warning:Update({ visible = true, text = "Hunters" })
    end)
    callMessage(self.mock, "second", 1, function(message)
        message:SetLine2("Assault")
    end)
end

function TestWantedOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestWantedOwners:test_writes_value_of_last_resource_to_set_key()
    local line = readField(self.mock, 1, "lowerRawText1")

    lu.assertEquals(line, "Assault")
end

function TestWantedOwners:test_gives_keys_back_when_owner_stops()
    self.mock.stop("second")

    lu.assertEquals(readField(self.mock, 1, "lowerRawText1"), "")
end

function TestWantedOwners:test_keeps_other_owners_keys_when_owner_stops()
    self.mock.stop("second")

    lu.assertEquals(readField(self.mock, 1, "lowerRawText0"), "Investigating")
end

function TestWantedOwners:test_hides_messages_and_warning_when_core_stops()
    self.mock.stop("native-wanted")

    lu.assertFalse(readField(self.mock, 1, "showMessage"))
    lu.assertFalse(self.mock.get("wanted.showBountyHunterMessage"))
end

function TestWantedOwners:test_gives_game_texts_back_when_core_stops()
    self.mock.stop("native-wanted")

    lu.assertEquals(readText(self.mock, "LAW_UI_BOUNTY_HUNTERS"), "Bounty Hunters")
end

function TestWantedOwners:test_gives_keys_again_when_core_restarts()
    self.mock.stop("native-wanted")

    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)

    lu.assertTrue(readField(self.mock, 1, "showMessage"))
    lu.assertEquals(readField(self.mock, 1, "lowerRawText0"), "Investigating")
    lu.assertEquals(readText(self.mock, "LAW_UI_BOUNTY_HUNTERS"), "Hunters")
end

function TestWantedOwners:test_hides_message_and_warning_when_last_owner_stops()
    self.mock.stop("second")

    self.mock.stop("first")

    lu.assertFalse(readField(self.mock, 1, "showMessage"))
    lu.assertFalse(self.mock.get("wanted.showBountyHunterMessage"))
end

os.exit(lu.LuaUnit.run())
