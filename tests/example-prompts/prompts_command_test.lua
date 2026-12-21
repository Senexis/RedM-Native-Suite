-- Integration tests for example-prompts' /prompt1 to /prompt20 commands, run
-- against the mock of the prompt natives: what each step makes, the live
-- settings it changes and that the next step starts from nothing

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Joaat = require("support.joaat")

-- The frames a step runs after its command
local FRAMES <const> = 5

-- The prop and the volume the world stubs hand out
local PROP <const> = 700
local VOLUME <const> = 800

TestPromptsCommand = {}

function TestPromptsCommand:setUp()
    self.mock = Fixture.NewMock()
    require("mocks.prompts").Install(self.mock)
    self:InstallWorld()
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/[examples]/example-prompts")
end

function TestPromptsCommand:tearDown()
    Fixture.AssertNoErrors(self.mock)
    self.mock = nil
end

--- Installs the world the example reads: the player at the origin, a prop and
--- a volume to hand out, and the natives that record what the example calls.
function TestPromptsCommand:InstallWorld()
    local globals = self.mock.globals
    local vector3 = globals.vector3
    self.deleted = {}
    self.volumesDeleted = {}
    self.lockons = {}
    self.kvp = {}

    globals.GetEntityCoords = function()
        return vector3(0.0, 0.0, 0.0)
    end

    globals.GetOffsetFromEntityInWorldCoords = function()
        return vector3(0.0, 2.0, 0.0)
    end

    globals.RequestModel = function() end
    globals.HasModelLoaded = function()
        return true
    end

    globals.CreateObject = function()
        return PROP
    end

    globals.PlaceObjectOnGroundProperly = function() end
    globals.SetModelAsNoLongerNeeded = function() end
    globals.DeleteEntity = function(entity)
        self.deleted[#self.deleted + 1] = entity
    end

    globals.CreateVolumeSphere = function()
        return VOLUME
    end

    globals.DeleteVolume = function(volume)
        self.volumesDeleted[#self.volumesDeleted + 1] = volume
    end

    globals.RegisterInteractionLockonPrompt = function(entity)
        self.lockons[entity] = true
        return 1
    end

    globals.UnregisterInteractionLockonPrompt = function(entity)
        self.lockons[entity] = nil
    end

    globals.DisableControlAction = function() end
    globals.GetFrameTime = function()
        return 0.016
    end

    globals.UiPromptIsControlActionActive = function()
        return 0
    end

    globals.SetResourceKvp = function(key, value)
        self.kvp[key] = value
    end

    globals.GetResourceKvpString = function(key)
        return self.kvp[key]
    end
end

--- Runs /promptN with arguments, then runs frames.
---@param step integer The step's number.
---@param ... string The arguments.
function TestPromptsCommand:Run(step, ...)
    Fixture.RunCommand(self.mock, "prompt" .. step, { ... }, FRAMES)
end

--- Gets the prompts the game holds that have not been deleted.
---@return table[] records
function TestPromptsCommand:Live()
    local live = {}
    for _, record in pairs(self.mock.prompts) do
        if not record.deleted then
            live[#live + 1] = record
        end
    end

    return live
end

--- Gets the one live prompt.
---@return table record
function TestPromptsCommand:Only()
    local live = self:Live()
    lu.assertEquals(#live, 1)
    return live[1]
end

function TestPromptsCommand:test_registers_the_twenty_steps_and_the_prompts_command()
    for step = 1, 20 do
        lu.assertNotNil(self.mock.commands["prompt" .. step], "/prompt" .. step)
    end

    lu.assertNotNil(self.mock.commands.prompts)
end

function TestPromptsCommand:test_step_1_makes_a_press_prompt()
    self:Run(1)

    local record = self:Only()
    lu.assertEquals(record.mode, "press")
    lu.assertEquals(record.modeArguments, { false })
end

function TestPromptsCommand:test_step_1_release_completes_on_the_release()
    self:Run(1, "release")

    lu.assertEquals(self:Only().modeArguments, { true })
end

function TestPromptsCommand:test_step_2_cycles_the_hold_types()
    self:Run(2)
    local first = self:Only().modeArguments[1]
    self:Run(2)

    local record = self:Only()
    lu.assertEquals(record.mode, "hold")
    lu.assertNotEquals(record.modeArguments[1], first)
end

function TestPromptsCommand:test_step_2_takes_a_hold_type_by_name()
    self:Run(2, "long")

    lu.assertEquals(self:Only().modeArguments[1], Joaat.Hash("LONG_TIMED_EVENT"))
end

function TestPromptsCommand:test_step_3_makes_a_hold_that_fills_by_itself()
    self:Run(3)

    local record = self:Only()
    lu.assertEquals(record.modeName, "SetHoldAutoFillMode")
    lu.assertEquals(record.modeArguments, { 4000, 570 })
end

function TestPromptsCommand:test_step_3_decay_drains_the_ring()
    self:Run(3, "decay")

    lu.assertEquals(self:Only().modeName, "SetHoldAutoFillWithDecayMode")
end

function TestPromptsCommand:test_step_4_makes_a_hold_that_never_completes()
    self:Run(4)

    lu.assertEquals(self:Only().mode, "holdIndefinitely")
end

function TestPromptsCommand:test_step_5_makes_the_mash_variants()
    for _, name in ipairs({
        "plain",
        "autofill",
        "resistance",
        "fail",
        "fast",
        "manual",
        "manualfail",
        "indefinite",
    }) do
        self:Run(5, name)

        lu.assertEquals(self:Only().mode, "mash", name)
    end
end

function TestPromptsCommand:test_step_6_changes_the_prompt_live()
    self:Run(6)
    self:Run(6, "visible")
    lu.assertIsFalse(self:Only().visible)

    self:Run(6, "enabled")
    lu.assertIsFalse(self:Only().enabled)
end

function TestPromptsCommand:test_step_7_toggles_the_urgent_pulse()
    self:Run(7)
    lu.assertIsTrue(self:Only().urgent)

    self:Run(7)
    lu.assertIsFalse(self:Only().urgent)
end

function TestPromptsCommand:test_step_8_native_restarts_in_place()
    self:Run(8, "native")

    local handles = {}
    for _, record in ipairs(self:Live()) do
        handles[#handles + 1] = record
    end

    lu.assertEquals(#handles, 2)
end

function TestPromptsCommand:test_step_9_point_gives_the_prompt_a_place()
    self:Run(9, "point")

    lu.assertNotNil(self:Only().context)
end

function TestPromptsCommand:test_step_9_volume_makes_and_later_deletes_the_volume()
    self:Run(9, "volume")
    lu.assertNotNil(self:Only().context)

    self:Run(1)

    lu.assertEquals(self.volumesDeleted, { VOLUME })
end

function TestPromptsCommand:test_step_9_entity_puts_the_prompt_on_a_prop()
    self:Run(9, "entity")

    lu.assertNotNil(self:Only().context)
end

function TestPromptsCommand:test_step_10_registers_the_lockon_prompt_and_off_unregisters_it()
    self:Run(10)
    lu.assertIsTrue(self.lockons[PROP])

    self:Run(10, "off")

    lu.assertNil(self.lockons[PROP])
end

function TestPromptsCommand:test_step_11_fixed_shows_a_titled_group_every_frame()
    self:Run(11, "fixed")

    lu.assertTrue(#self.mock.promptGroups >= FRAMES)
    lu.assertEquals(#self:Live(), 3)
end

function TestPromptsCommand:test_step_12_makes_three_prompts_on_tabs()
    self:Run(12, "default")

    local tabs = {}
    for _, record in ipairs(self:Live()) do
        tabs[record.tab] = true
    end

    lu.assertEquals(tabs, { [0] = true, [1] = true, [2] = true })
end

function TestPromptsCommand:test_step_13_makes_two_priorities()
    self:Run(13)

    local priorities = {}
    for _, record in ipairs(self:Live()) do
        priorities[record.priority] = true
    end

    lu.assertEquals(priorities, { [1] = true, [3] = true })
end

function TestPromptsCommand:test_step_14_over_sets_the_attributes_for_a_shop()
    self:Run(14, "over")

    lu.assertEquals(self:Only().attributes, { [14] = true, [17] = true, [18] = true })
end

function TestPromptsCommand:test_step_16_lets_an_input_through()
    self:Run(16)

    lu.assertEquals(self:Only().allowedAction, Joaat.Hash("INPUT_MOVE_UD"))
end

function TestPromptsCommand:test_step_17_keeps_the_handles_of_ten_prompts()
    self:Run(17)

    lu.assertEquals(#self:Live(), 10)
    lu.assertNotNil(self.kvp["example-prompts:handles"])
end

function TestPromptsCommand:test_step_20_makes_many_prompts()
    self:Run(20, "handlers", "7")

    lu.assertEquals(#self:Live(), 7)
end

function TestPromptsCommand:test_a_step_removes_what_the_last_one_made()
    self:Run(20, "no", "7")
    self:Run(1)

    lu.assertEquals(#self:Live(), 1)
end

function TestPromptsCommand:test_prompts_clear_removes_everything()
    self:Run(17)

    Fixture.RunCommand(self.mock, "prompts", { "clear" }, 1)

    lu.assertEquals(#self:Live(), 0)
end

function TestPromptsCommand:test_stopping_the_example_removes_its_prompts()
    self:Run(20, "no", "4")

    self.mock.stop("example-prompts")

    lu.assertEquals(#self:Live(), 0)
end

os.exit(lu.LuaUnit.run())
