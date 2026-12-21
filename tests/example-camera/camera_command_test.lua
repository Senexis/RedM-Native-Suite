-- Integration tests for example-camera's /camera command, run against the mock
-- with native-camera: the roll, the photos it takes and the filter lines

local lu = require("luaunit")
local Fixture = require("support.fixture")

--- Checks whether the camera's HUD context is enabled.
---@param Mock table The mock.
---@return boolean
local function isContextOn(Mock)
    return Mock.hudContexts[Mock.u32(Mock.joaat("HUD_CTX_PLAYER_CAMERA_MODE"))] == true
end

TestCameraCommand = {}

function TestCameraCommand:setUp()
    self.mock = Fixture.NewMock()
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-camera")
    Fixture.StartResource(self.mock, "resources/[examples]/example-camera")
    self.mock.ticks(2)
end

function TestCameraCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /camera with arguments.
---@param ... string Its arguments.
function TestCameraCommand:RunCamera(...)
    Fixture.RunCommand(self.mock, "camera", { ... })
end

--- Reads one of the display's fields.
---@param name string The field, under playerCamera.
---@return any
function TestCameraCommand:ReadField(name)
    return self.mock.get("playerCamera." .. name)
end

function TestCameraCommand:test_registers_command_when_started()
    local command = self.mock.commands.camera

    lu.assertEquals(command.resource, "example-camera")
end

function TestCameraCommand:test_shows_display_when_camera_is_raised()
    self:RunCamera()

    lu.assertTrue(isContextOn(self.mock))
end

function TestCameraCommand:test_shows_empty_roll_when_camera_is_raised()
    self:RunCamera()

    lu.assertEquals(self:ReadField("cameraRollCapacityLabel"), "0 / 30")
end

function TestCameraCommand:test_blanks_filter_line_when_no_filter_is_set()
    self:RunCamera()

    lu.assertEquals(self:ReadField("photoModeLabel0"), " ")
end

function TestCameraCommand:test_snap_adds_photo_to_roll()
    self:RunCamera()

    self:RunCamera("snap")
    self:RunCamera("snap")

    lu.assertEquals(self:ReadField("cameraRollCapacityLabel"), "2 / 30")
end

function TestCameraCommand:test_filter_shows_filter_and_intensity()
    self:RunCamera()

    self:RunCamera("filter", "noir", "60")

    lu.assertEquals(self:ReadField("photoModeLabel0"), "Filter: Noir")
    lu.assertEquals(self:ReadField("photoModeLabel1"), "Intensity: 60%")
end

function TestCameraCommand:test_filter_shows_config_intensity_when_none_is_given()
    self:RunCamera()
    self:RunCamera("filter", "noir", "60")

    self:RunCamera("filter", "western")

    lu.assertEquals(self:ReadField("photoModeLabel1"), "Intensity: 100%")
end

function TestCameraCommand:test_filter_blanks_both_lines_when_filter_is_none()
    self:RunCamera()
    self:RunCamera("filter", "noir", "60")

    self:RunCamera("filter", "none")

    lu.assertEquals(self:ReadField("photoModeLabel0"), " ")
    lu.assertEquals(self:ReadField("photoModeLabel1"), " ")
end

function TestCameraCommand:test_snap_stops_when_roll_is_full()
    self:RunCamera()

    for _ = 1, 32 do
        self:RunCamera("snap")
    end

    lu.assertEquals(self:ReadField("cameraRollCapacityLabel"), "30 / 30")
end

function TestCameraCommand:test_clear_empties_roll()
    self:RunCamera()
    self:RunCamera("snap")

    self:RunCamera("clear")

    lu.assertEquals(self:ReadField("cameraRollCapacityLabel"), "0 / 30")
end

function TestCameraCommand:test_hides_display_when_camera_is_lowered()
    self:RunCamera()

    self:RunCamera()

    lu.assertFalse(isContextOn(self.mock))
end

os.exit(lu.LuaUnit.run())
