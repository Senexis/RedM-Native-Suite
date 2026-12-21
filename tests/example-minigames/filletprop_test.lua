-- Integration tests for example-minigames' /filletprop, run against the mock
-- with native-minigames: the prop it hangs, the icons it cycles, leaving,
-- running it again and the example stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")

local EXAMPLE <const> = "resources/[examples]/example-minigames"

-- The prop screen's container, its flow block and its state machine
local ROOT <const> = "FiveFingerFillet"
local FLOW <const> = "minigames/fivefingerfillet_rt_flow"
local MACHINE <const> = -1151031648

-- How long one step of the cycle shows, in ms
local STEP_MS <const> = 1500

TestFilletPropCommand = {}

function TestFilletPropCommand:setUp()
    local Mock = Fixture.NewMock()
    self.mock = Mock

    -- The props the example creates: handle -> { model, exists, frozen }
    self.props = {}
    self.modelLoads = true
    local globals = Mock.globals
    globals.RequestModel = function() end
    globals.HasModelLoaded = function()
        return self.modelLoads
    end
    globals.SetModelAsNoLongerNeeded = function() end
    globals.GetGameplayCamCoord = function()
        return globals.vector3(10.0, 20.0, 30.0)
    end
    globals.GetGameplayCamRot = function()
        return globals.vector3(-5.0, 0.0, 90.0)
    end
    globals.CreateObject = function(model, x, y, z)
        self.props[#self.props + 1] = { model = model, exists = true, position = { x, y, z } }
        return #self.props
    end
    globals.SetEntityRotation = function(entity, pitch, roll, yaw, order, local_)
        self.props[entity].rotation = { pitch, roll, yaw, order, local_ }
    end
    globals.SetEntityCollision = function(entity, solid, traversable)
        self.props[entity].collision = { solid, traversable }
    end
    globals.FreezeEntityPosition = function(entity, frozen)
        self.props[entity].frozen = frozen
    end
    globals.DoesEntityExist = function(entity)
        return self.props[entity] ~= nil and self.props[entity].exists
    end
    globals.DeleteEntity = function(entity)
        self.props[entity].exists = false
    end
    globals.GetEntityModel = function(entity)
        return self.props[entity].model
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-minigames")
    Fixture.StartResource(Mock, EXAMPLE)
    self:Advance(2)
end

function TestFilletPropCommand:tearDown()
    local expectsWarning = self.expectsWarning
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    if not expectsWarning then
        Fixture.AssertNoWarnings(Mock)
    end
end

--- Runs frames, moving the system clock with them.
---@param count integer
function TestFilletPropCommand:Advance(count)
    for _ = 1, count do
        self.mock.ticks(1)
        self.mock.clockMs = self.mock.time
    end
end

--- Runs a command with arguments, then three frames.
---@param ... string The arguments.
function TestFilletPropCommand:Run(...)
    Fixture.RunCommand(self.mock, "filletprop", { ... }, 0)
    self:Advance(3)
end

--- Runs frames for a time.
---@param durationMs integer
function TestFilletPropCommand:Wait(durationMs)
    self:Advance(math.ceil(durationMs / 16) + 1)
end

--- Reads a field of an icon.
---@param index integer The icon, from 1.
---@param name string The field.
---@return any
function TestFilletPropCommand:GetIconField(index, name)
    return self.mock.get(("%s.Icon%d.%s"):format(ROOT, index, name))
end

--- Gets the state machine of the prop screen.
---@return table?
function TestFilletPropCommand:GetMachine()
    return self.mock.machines[MACHINE & 0xFFFFFFFF]
end

function TestFilletPropCommand:test_stands_one_fillet_prop()
    self:Run()

    lu.assertEquals(#self.props, 1)
    lu.assertEquals(self.props[1].model & 0xFFFFFFFF, self.mock.joaat("p_fivefingerfillet_rt") & 0xFFFFFFFF)
end

function TestFilletPropCommand:test_stands_prop_in_portrait_facing_camera_and_freezes_it()
    self:Run()

    -- The camera looks along heading 90, so the third angle is 90 + 90
    lu.assertEquals(self.props[1].rotation, { 0.0, -90.0, 180.0, 2, true })
    lu.assertTrue(self.props[1].frozen)
end

function TestFilletPropCommand:test_hangs_prop_ahead_of_camera_and_right_without_collision()
    self:Run()

    -- Heading 90 looks along -x, so 0.8 m ahead is -x and 0.25 m right is +y
    local position = self.props[1].position
    lu.assertAlmostEquals(position[1], 9.2, 1e-6)
    lu.assertAlmostEquals(position[2], 20.25, 1e-6)
    lu.assertAlmostEquals(position[3], 29.95, 1e-6)
    lu.assertEquals(self.props[1].collision, { false, false })
end

function TestFilletPropCommand:test_opens_prop_screen_on_prop()
    self:Run()

    lu.assertNotNil(self:GetMachine())
    lu.assertTrue(self.mock.flows[self.mock.joaat(FLOW) & 0xFFFFFFFF].requested)
end

function TestFilletPropCommand:test_shows_every_icon_with_its_input()
    self:Run()

    local names = {
        "INPUT_MINIGAME_FFF_A",
        "INPUT_MINIGAME_FFF_X",
        "INPUT_MINIGAME_FFF_Y",
        "INPUT_MINIGAME_FFF_B",
        "INPUT_MINIGAME_FFF_A",
        "INPUT_MINIGAME_FFF_X",
    }
    for index, name in ipairs(names) do
        lu.assertEquals(self:GetIconField(index, "IconName"), name)
        lu.assertTrue(self:GetIconField(index, "IconVisible"))
        lu.assertFalse(self:GetIconField(index, "IconPulsing"))
    end
end

function TestFilletPropCommand:test_pulses_first_icon_after_the_first_step()
    self:Run()
    self:Wait(STEP_MS)

    lu.assertTrue(self:GetIconField(1, "IconPulsing"))
    lu.assertFalse(self:GetIconField(2, "IconPulsing"))
end

function TestFilletPropCommand:test_pulses_next_icon_after_another_step()
    self:Run()
    self:Wait(STEP_MS * 2)

    lu.assertFalse(self:GetIconField(1, "IconPulsing"))
    lu.assertTrue(self:GetIconField(2, "IconPulsing"))
end

function TestFilletPropCommand:test_swaps_first_icon_to_mouse_after_the_pulses()
    self:Run()
    self:Wait(STEP_MS * 7)

    lu.assertEquals(self:GetIconField(1, "IconName"), "INPUT_MINIGAME_FFF_ZOOM")
end

function TestFilletPropCommand:test_swaps_first_icon_back_and_hides_icons_in_turn()
    self:Run()
    self:Wait(STEP_MS * 8)

    lu.assertEquals(self:GetIconField(1, "IconName"), "INPUT_MINIGAME_FFF_A")
    lu.assertFalse(self:GetIconField(1, "IconVisible"))
    lu.assertTrue(self:GetIconField(2, "IconVisible"))
end

function TestFilletPropCommand:test_shows_icons_again_after_a_full_cycle()
    self:Run()
    self:Wait(STEP_MS * 14)

    lu.assertTrue(self:GetIconField(1, "IconVisible"))
    lu.assertFalse(self:GetIconField(1, "IconPulsing"))
end

function TestFilletPropCommand:test_leave_closes_prop_screen()
    self:Run()
    self:Run("leave")

    lu.assertNil(self:GetMachine())
    lu.assertNil(self.mock.get(ROOT))
end

function TestFilletPropCommand:test_leave_deletes_prop()
    self:Run()
    self:Run("leave")

    lu.assertFalse(self.props[1].exists)
end

function TestFilletPropCommand:test_leave_stops_the_cycle()
    self:Run()
    self:Run("leave")
    self:Wait(STEP_MS * 3)

    lu.assertNil(self:GetMachine())
    lu.assertEquals(#self.props, 1)
end

function TestFilletPropCommand:test_leave_does_nothing_when_nothing_shows()
    self:Run("leave")

    lu.assertEquals(#self.props, 0)
end

function TestFilletPropCommand:test_running_again_replaces_prop()
    self:Run()
    self:Run()

    lu.assertFalse(self.props[1].exists)
    lu.assertTrue(self.props[2].exists)
    lu.assertNotNil(self:GetMachine())
end

function TestFilletPropCommand:test_deletes_prop_when_example_stops()
    self:Run()
    self.mock.stop("example-minigames")

    lu.assertFalse(self.props[1].exists)
    lu.assertNil(self:GetMachine())
end

function TestFilletPropCommand:test_stands_no_prop_when_model_does_not_load()
    self.modelLoads = false
    local from = #self.mock.log

    self:Run()
    self:Wait(5000)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "p_fivefingerfillet_rt did not load")
    lu.assertEquals(#self.props, 0)
    lu.assertNil(self:GetMachine())
end

function TestFilletPropCommand:test_deletes_prop_when_screen_is_refused()
    self.expectsWarning = true
    self.mock.stop("native-minigames")
    local from = #self.mock.log

    self:Run()

    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "isn't running")
    lu.assertFalse(self.props[1].exists)
end

os.exit(lu.LuaUnit.run())
