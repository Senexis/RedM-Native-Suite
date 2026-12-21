-- Integration tests for example-locker's /locker command, run against the mock
-- with native-locker: its eight weapons, the moves it prints and its refusal
-- of storing the last long arm

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Locker = require("support.locker")

local EXAMPLE <const> = "example-locker"
local STORE <const> = "WEAPON_LOCKER_UI_EVENT_STORE_IN_LOCKER"

TestLockerCommand = {}

function TestLockerCommand:setUp()
    local Mock = Fixture.NewMock()
    self.mock = Mock
    self.game = Locker.InstallGame(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartServerResource(Mock, "resources/native-locker")
    Fixture.StartResource(Mock, "resources/native-locker")
    Fixture.StartResource(Mock, "resources/[examples]/example-locker")
    self.app = Mock.GetApp("weapon_locker")
end

function TestLockerCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /locker with arguments, then five frames.
---@param ... string Its arguments.
function TestLockerCommand:RunLocker(...)
    Fixture.RunCommand(self.mock, "locker", { ... }, 5)
end

--- Stores one of the example's weapons, found by the label it shows.
---@param id string The weapon's id.
function TestLockerCommand:Store(id)
    local label = Fixture.CallApi(self.mock, EXAMPLE, "NativeLocker", function(api)
        return api.GetWeapon(id):GetLabel()
    end)
    local index = Locker.FindRow(self.mock, label)
    lu.assertNotNil(index, id .. " shows")
    Locker.UsePrompt(self.mock, index, STORE)
end

function TestLockerCommand:test_opens_locker()
    self:RunLocker()

    lu.assertTrue(self.app.running)
end

function TestLockerCommand:test_shows_eight_weapons()
    self:RunLocker()

    lu.assertEquals(Locker.CountRows(self.mock), 8)
end

function TestLockerCommand:test_puts_player_weapons_away()
    self:RunLocker()

    lu.assertEquals(self.game.holstered, 1)
end

function TestLockerCommand:test_prints_move()
    self:RunLocker()
    local before = #self.mock.log

    self:Store("springfield")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "springfield")
end

function TestLockerCommand:test_refuses_storing_last_long_arm()
    self:RunLocker()
    self:Store("springfield")
    local before = #self.mock.log

    self:Store("carbine")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "refused storing your last long arm")
    lu.assertStrContains(tostring(self.mock.get("weapon_locker.footer_text")), "Keep one long arm")
end

--- Gets the footer's text.
---@return string
function TestLockerCommand:GetFooter()
    return tostring(self.mock.get("weapon_locker.footer_text") or "")
end

--- Fails unless every row of the shown tab has footer text when focused.
---@param where string The tab, for the message.
function TestLockerCommand:AssertFootersOnEveryRow(where)
    for index = 1, Locker.CountRows(self.mock) do
        Locker.Focus(self.mock, index)
        lu.assertNotEquals(self:GetFooter(), "", ("%s, row %d: empty footer"):format(where, index))
    end
end

--- Turns to a filter tab, as the UI does.
---@param index integer The tab's index, from 0.
function TestLockerCommand:TurnTab(index)
    self.mock.set(Locker.PAGE .. ".tabIndex", index)
    self.mock.PostUiEvent(Locker.CHANNEL, {
        event = "TAB_PAGE_INCREMENT",
        hash = "WEAPON_LOCKER_UI_EVENT_WEAPONS_FILTER",
    })
    self.mock.ticks(3)
end

function TestLockerCommand:test_all_tab_has_footer_on_every_row()
    self:RunLocker()

    self:AssertFootersOnEveryRow("All")
end

function TestLockerCommand:test_all_tab_footer_says_where_weapon_is()
    self:RunLocker()
    local index = Locker.FindRow(
        self.mock,
        Fixture.CallApi(self.mock, EXAMPLE, "NativeLocker", function(api)
            return api.GetWeapon("volcanic"):GetLabel()
        end)
    )

    Locker.Focus(self.mock, index)

    lu.assertEquals(self:GetFooter(), "Stowed on your horse")
end

function TestLockerCommand:test_locker_tab_keeps_game_count()
    self:RunLocker()

    self:TurnTab(1)
    Locker.Focus(self.mock, 1)

    lu.assertStrContains(self:GetFooter(), "stored in Weapon Locker")
end

function TestLockerCommand:test_every_tab_has_footer_on_every_row()
    self:RunLocker()

    for index, name in ipairs({ "Locker", "Horse", "Equipped" }) do
        self:TurnTab(index)
        self:AssertFootersOnEveryRow(name)
    end
end

function TestLockerCommand:test_equipped_option_has_footer_on_every_row()
    self:RunLocker("equipped")

    self:AssertFootersOnEveryRow("Equipped")
end

function TestLockerCommand:test_server_locker_has_footer_on_every_row()
    Fixture.StartServerResource(self.mock, "resources/[examples]/example-locker")

    self:RunLocker("server")
    self.mock.ticks(5)

    lu.assertTrue(self.app.running)
    self:AssertFootersOnEveryRow("Server")
end

function TestLockerCommand:test_nohorse_opens_without_stow()
    self:RunLocker("nohorse")

    lu.assertTrue(self.app.running)
    lu.assertFalse(Locker.ReadRow(self.mock, 1, "dynamic_list_item_prompt_dright_visible"))
end

function TestLockerCommand:test_says_locker_did_not_open_when_one_is_open()
    self:RunLocker()
    local before = #self.mock.log

    self:RunLocker("nohorse")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "The weapon locker didn't open")
end

os.exit(lu.LuaUnit.run())
