-- Integration tests for native-camera's display handle, run against the mock
-- with two consumer resources: the fields each key writes, refusals, the HUD
-- context, last-wins, owners stopping and the core restarting

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-camera"
local API <const> = "resources/native-camera/client/api.lua"

--- Starts native-lib, native-camera and the consumers "first" and "second".
---@return table Mock
local function startCamera()
    local Mock = Fixture.NewMock()
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock
end

--- Calls body as a consumer, with its NativeCamera.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeCamera.
---@return any ... What body returns.
local function callCamera(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeCamera", body)
end

--- Checks whether the camera's HUD context is enabled.
---@param Mock table The mock.
---@return boolean
local function isContextOn(Mock)
    return Mock.hudContexts[Mock.u32(Mock.joaat("HUD_CTX_PLAYER_CAMERA_MODE"))] == true
end

TestCameraStart = {}

function TestCameraStart:setUp()
    self.mock = startCamera()
end

function TestCameraStart:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCameraStart:test_runs_no_thread_when_started()
    local threads = self.mock.liveThreads("native-camera")

    lu.assertEquals(threads, 0)
end

function TestCameraStart:test_creates_container_when_started()
    local container = self.mock.get("playerCamera")

    lu.assertNotNil(container)
end

function TestCameraStart:test_blanks_roll_line_when_started()
    local roll = self.mock.get("playerCamera.cameraRollCapacityLabel")

    lu.assertEquals(roll, " ")
end

function TestCameraStart:test_blanks_photo_mode_lines_when_started()
    local lines = {}

    for index = 0, 3 do
        lines[#lines + 1] = self.mock.get("playerCamera.photoModeLabel" .. index)
    end

    lu.assertEquals(lines, { " ", " ", " ", " " })
end

function TestCameraStart:test_leaves_hud_context_off_when_started()
    local on = isContextOn(self.mock)

    lu.assertFalse(on)
end

TestCameraDisplay = {}

function TestCameraDisplay:setUp()
    self.mock = startCamera()
end

function TestCameraDisplay:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCameraDisplay:test_GetDisplay_returns_one_handle()
    local same = callCamera(self.mock, "first", function(api)
        return api.GetDisplay() == api.GetDisplay()
    end)

    lu.assertTrue(same)
end

function TestCameraDisplay:test_SetVisible_returns_true_when_value_is_boolean()
    local ok = callCamera(self.mock, "first", function(api)
        return api.GetDisplay():SetVisible(true)
    end)

    lu.assertTrue(ok)
end

function TestCameraDisplay:test_SetVisible_enables_hud_context_when_true()
    callCamera(self.mock, "first", function(api)
        api.GetDisplay():SetVisible(true)
    end)

    lu.assertTrue(isContextOn(self.mock))
end

function TestCameraDisplay:test_SetRoll_writes_roll_line()
    callCamera(self.mock, "first", function(api)
        api.GetDisplay():SetRoll("3 / 30")
    end)

    lu.assertEquals(self.mock.get("playerCamera.cameraRollCapacityLabel"), "3 / 30")
end

function TestCameraDisplay:test_Set_writes_first_two_lines_when_given_table()
    local labels = { label1 = "Filter: Noir", label2 = "Intensity: 60%" }

    callCamera(self.mock, "first", function(api)
        api.GetDisplay():Set(labels)
    end)

    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel0"), "Filter: Noir")
    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel1"), "Intensity: 60%")
end

function TestCameraDisplay:test_Update_writes_last_two_lines()
    local labels = { label3 = "Third", label4 = "Fourth" }

    callCamera(self.mock, "first", function(api)
        api.GetDisplay():Update(labels)
    end)

    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel2"), "Third")
    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel3"), "Fourth")
end

function TestCameraDisplay:test_getter_reads_key_set_by_another_resource()
    callCamera(self.mock, "first", function(api)
        api.GetDisplay():SetLabel1("Filter: Noir")
    end)

    local label = callCamera(self.mock, "second", function(api)
        return api.GetDisplay():GetLabel1()
    end)

    lu.assertEquals(label, "Filter: Noir")
end

function TestCameraDisplay:test_unset_blanks_line()
    callCamera(self.mock, "first", function(api)
        api.GetDisplay():SetLabel4("Fourth")
    end)

    callCamera(self.mock, "first", function(api)
        api.GetDisplay():Update({ label4 = api.unset })
    end)

    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel3"), " ")
end

function TestCameraDisplay:test_line_shows_game_text_when_value_is_game_text()
    self.mock.globals.AddTextEntry("CAM_PM_F_V0", "None")

    callCamera(self.mock, "first", function(api)
        api.GetDisplay():SetLabel3({ __nativeGameText = "CAM_PM_F_V0" })
    end)

    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel2"), "None")
end

function TestCameraDisplay:test_SetRoll_refuses_value_when_not_text()
    local ok = callCamera(self.mock, "first", function(api)
        return api.GetDisplay():SetRoll(true)
    end)

    lu.assertFalse(ok)
end

function TestCameraDisplay:test_SetRoll_warns_when_value_is_not_text()
    local from = #self.mock.log

    callCamera(self.mock, "first", function(api)
        api.GetDisplay():SetRoll(true)
    end)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "Warning")
end

function TestCameraDisplay:test_SetVisible_refuses_value_when_not_boolean()
    local ok = callCamera(self.mock, "first", function(api)
        return api.GetDisplay():SetVisible(1)
    end)

    lu.assertFalse(ok)
end

function TestCameraDisplay:test_Set_refuses_key_when_line_is_past_fourth()
    local ok = callCamera(self.mock, "first", function(api)
        return api.GetDisplay():Set("label5", "Fifth")
    end)

    lu.assertFalse(ok)
end

TestCameraOwners = {}

function TestCameraOwners:setUp()
    self.mock = startCamera()
    callCamera(self.mock, "first", function(api)
        api.GetDisplay():Set({ visible = true, roll = "3 / 30", label1 = "Filter: Noir" })
    end)
end

function TestCameraOwners:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

function TestCameraOwners:test_last_resource_to_set_key_wins()
    callCamera(self.mock, "second", function(api)
        api.GetDisplay():SetRoll("9 / 30")
    end)

    lu.assertEquals(self.mock.get("playerCamera.cameraRollCapacityLabel"), "9 / 30")
end

function TestCameraOwners:test_gives_keys_back_when_owner_stops()
    callCamera(self.mock, "second", function(api)
        api.GetDisplay():SetRoll("9 / 30")
    end)

    self.mock.stop("second")

    lu.assertEquals(self.mock.get("playerCamera.cameraRollCapacityLabel"), " ")
end

function TestCameraOwners:test_keeps_other_owners_keys_when_owner_stops()
    callCamera(self.mock, "second", function(api)
        api.GetDisplay():SetRoll("9 / 30")
    end)

    self.mock.stop("second")

    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel0"), "Filter: Noir")
end

function TestCameraOwners:test_disables_hud_context_when_core_stops()
    self.mock.stop("native-camera")

    lu.assertFalse(isContextOn(self.mock))
end

function TestCameraOwners:test_removes_container_when_core_stops()
    self.mock.stop("native-camera")

    lu.assertNil(self.mock.get("playerCamera"))
end

function TestCameraOwners:test_gives_keys_again_when_core_restarts()
    self.mock.stop("native-camera")

    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)

    lu.assertTrue(isContextOn(self.mock))
    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel0"), "Filter: Noir")
end

function TestCameraOwners:test_hides_display_when_last_owner_stops()
    self.mock.stop("first")

    lu.assertFalse(isContextOn(self.mock))
end

function TestCameraOwners:test_blanks_lines_when_last_owner_stops()
    self.mock.stop("first")

    lu.assertEquals(self.mock.get("playerCamera.photoModeLabel0"), " ")
end

os.exit(lu.LuaUnit.run())
