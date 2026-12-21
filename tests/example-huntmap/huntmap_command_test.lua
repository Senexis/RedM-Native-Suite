-- Integration tests for example-huntmap's /huntmap command, run against the
-- mock with native-huntmap: the areas each subcommand marks on the open map

local lu = require("luaunit")
local Fixture = require("support.fixture")

--- Reads one of a zone's fields.
---@param Mock table The mock.
---@param zone integer 1 to 28.
---@param name string The field.
---@return any
local function readZone(Mock, zone, name)
    return Mock.get(("DynamicAnimalMap.Zone%d.%s"):format(zone, name))
end

--- Counts the zones written marked.
---@param Mock table The mock.
---@return integer count
local function countMarked(Mock)
    local count = 0
    for zone = 1, 28 do
        if readZone(Mock, zone, "isVisible") then
            count = count + 1
        end
    end

    return count
end

TestHuntMapCommand = {}

function TestHuntMapCommand:setUp()
    -- The treasure hunt picks its areas at random
    math.randomseed(1)
    self.mock = Fixture.NewMock()

    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-huntmap")
    Fixture.StartResource(self.mock, "resources/[examples]/example-huntmap")
    self.mock.ticks(2)
end

function TestHuntMapCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /huntmap with arguments, then two frames.
---@param ... string Its arguments.
function TestHuntMapCommand:RunHuntMap(...)
    Fixture.RunCommand(self.mock, "huntmap", { ... }, 2)
end

function TestHuntMapCommand:test_registers_command_when_started()
    local command = self.mock.commands.huntmap

    lu.assertEquals(command.resource, "example-huntmap")
end

function TestHuntMapCommand:test_animal_marks_only_its_areas()
    self:RunHuntMap("animal", "1")

    lu.assertTrue(readZone(self.mock, 1, "isVisible"))
    lu.assertTrue(readZone(self.mock, 7, "isVisible"))
    lu.assertEquals(countMarked(self.mock), 2)
end

function TestHuntMapCommand:test_animal_adds_areas_when_map_is_open()
    self:RunHuntMap("animal", "1")
    self.mock.itemInteraction.running = true
    self.mock.ticks(1)

    self:RunHuntMap("animal", "14")

    lu.assertTrue(readZone(self.mock, 11, "isVisible"))
    lu.assertEquals(countMarked(self.mock), 4)
end

function TestHuntMapCommand:test_treasure_marks_three_areas_with_one_drawing()
    self:RunHuntMap("treasure")

    local drawings = {}
    for zone = 1, 28 do
        local drawing = readZone(self.mock, zone, "animalType")
        if readZone(self.mock, zone, "isVisible") and not drawings[drawing] then
            drawings[drawing] = true
            drawings[#drawings + 1] = drawing
        end
    end
    lu.assertEquals(countMarked(self.mock), 3)
    lu.assertEquals(#drawings, 1)
end

function TestHuntMapCommand:test_treasure_replaces_marked_animals()
    self:RunHuntMap("animal", "1")
    self:RunHuntMap("animal", "14")

    self:RunHuntMap("treasure")

    lu.assertEquals(countMarked(self.mock), 3)
end

function TestHuntMapCommand:test_swap_draws_other_zone_animal_and_marks_it()
    self:RunHuntMap("swap", "2", "5")

    lu.assertEquals(readZone(self.mock, 2, "animalType"), 0x7C46A19C)
    lu.assertTrue(readZone(self.mock, 2, "isVisible"))
end

function TestHuntMapCommand:test_all_marks_every_area()
    self:RunHuntMap("all")

    lu.assertEquals(countMarked(self.mock), 28)
end

function TestHuntMapCommand:test_clear_blanks_map_and_gives_drawings_back()
    self:RunHuntMap("swap", "2", "5")
    self:RunHuntMap("all")

    self:RunHuntMap("clear")

    lu.assertEquals(countMarked(self.mock), 0)
    lu.assertEquals(readZone(self.mock, 2, "animalType"), 0xBA8E79C4)
end

function TestHuntMapCommand:test_close_puts_map_away()
    self:RunHuntMap("animal", "1")
    self.mock.itemInteraction.running = true
    self.mock.ticks(1)

    self:RunHuntMap("close")
    self.mock.ticks(3)

    lu.assertNil(self.mock.get("DynamicAnimalMap"))
end

os.exit(lu.LuaUnit.run())
