-- Integration tests for example-inspect's /inspect command, run against the
-- mock with native-inspect: the card it fills for the held weapon, following
-- the weapon's wear, the cleaning it shows, the demo and closing

local lu = require("luaunit")
local Fixture = require("support.fixture")

-- The state machine the card's flow block runs
local MACHINE <const> = -813354801

--- Reads one of the card's fields.
---@param Mock table The mock.
---@param name string The field, under ItemInspection.
---@return any
local function readField(Mock, name)
    return Mock.get("ItemInspection." .. name)
end

--- Checks whether the card's flow block is entered with its state machine.
---@param Mock table The mock.
---@return boolean
local function isUp(Mock)
    local flow = Mock.flows[Mock.u32(Mock.joaat("PM_FLOW_WEAPON_INSPECT"))]
    return flow ~= nil and flow.requested == true and flow.entered ~= nil and Mock.machines[Mock.u32(MACHINE)] ~= nil
end

TestInspectCommand = {}

function TestInspectCommand:setUp()
    self.mock = Fixture.NewMock()
    local Mock = self.mock

    -- The held weapon: its hash, entity and wear
    local revolver = Mock.joaat("WEAPON_REVOLVER_CATTLEMAN")
    self.revolver = revolver
    self.held = { weapon = revolver, entity = 77, degradation = 0.4, permanent = 0.2 }
    local held = self.held
    Mock.globals.GetCurrentPedWeapon = function()
        return held.weapon ~= nil, held.weapon or Mock.joaat("WEAPON_UNARMED")
    end
    Mock.globals.GetCurrentPedWeaponEntityIndex = function()
        return held.weapon and held.entity or 0
    end
    Mock.globals.GetWeaponDegradation = function()
        return held.degradation
    end
    Mock.globals.GetWeaponPermanentDegradation = function()
        return held.permanent
    end

    -- The item database's revolver, with its power, range, accuracy, fire rate
    -- and reload stats
    Mock.catalogue.WEAPON_REVOLVER_CATTLEMAN = {
        label = "Cattleman Revolver",
        weapon = {
            [0xF01DB3AC] = 80,
            [0x624213C0] = 40,
            [0x3AA14E2E] = 60,
            [0x91548886] = 50,
            [0x7988865E] = 70,
        },
    }

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-inspect")
    Fixture.StartResource(Mock, "resources/[examples]/example-inspect")
    Mock.ticks(2)
end

function TestInspectCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /inspect with arguments, then three frames.
---@param ... string Its arguments.
function TestInspectCommand:RunInspect(...)
    Fixture.RunCommand(self.mock, "inspect", { ... }, 3)
end

--- Runs the frames of a time.
---@param durationMs integer
function TestInspectCommand:RunFor(durationMs)
    self.mock.ticks(math.ceil(durationMs / 16))
end

--- Reads the card's title as text.
---@return string?
function TestInspectCommand:ReadTitle()
    return self.mock.text(readField(self.mock, "itemLabel"))
end

--- Runs /inspect clean on a dirty revolver with no permanent wear.
function TestInspectCommand:StartCleaning()
    self.held.degradation = 0.6
    self.held.permanent = 0
    self:RunInspect("clean")
end

--- Moves the game clock on and runs the frames of 100 ms.
---@param durationMs integer The time the clock moves on.
function TestInspectCommand:AdvanceClock(durationMs)
    self.mock.clockMs = self.mock.clockMs + durationMs
    self:RunFor(100)
end

function TestInspectCommand:test_shows_card_for_held_weapon()
    self:RunInspect()

    lu.assertTrue(isUp(self.mock))
end

function TestInspectCommand:test_names_weapon_worn_when_it_cannot_be_cleaned_fully()
    self:RunInspect()

    lu.assertEquals(self:ReadTitle(), "Worn Cattleman Revolver")
end

function TestInspectCommand:test_shows_game_tip_for_dirty_weapon()
    self:RunInspect()

    lu.assertEquals(readField(self.mock, "tipText"), "Weapon needs cleaning")
end

function TestInspectCommand:test_takes_permanent_wear_off_perfect_condition()
    self:RunInspect()

    lu.assertEquals(readField(self.mock, "stats.damagePerfectCondition"), 76.0)
end

function TestInspectCommand:test_takes_dirt_off_value_now()
    self:RunInspect()

    lu.assertEquals(readField(self.mock, "stats.damage"), 72.0)
end

function TestInspectCommand:test_runs_track_to_config_top()
    self:RunInspect()

    lu.assertEquals(readField(self.mock, "stats.damageMax"), 100.0)
end

function TestInspectCommand:test_fills_every_stat()
    self:RunInspect()

    lu.assertEquals(readField(self.mock, "stats.reloadTime"), 63.0)
end

function TestInspectCommand:test_shows_condition_out_of_how_clean_it_can_get()
    self:RunInspect()

    lu.assertEquals(readField(self.mock, "stats.condition"), 60.0)
    lu.assertEquals(readField(self.mock, "stats.conditionMax"), 80.0)
end

function TestInspectCommand:test_follows_tip_and_condition_when_wear_changes()
    self:RunInspect()

    self.held.degradation = 0.2
    self:RunFor(300)

    lu.assertEquals(readField(self.mock, "tipText"), "Weapon cannot be cleaned further")
    lu.assertEquals(readField(self.mock, "stats.condition"), 80.0)
end

function TestInspectCommand:test_closes_card_when_weapon_is_put_away()
    self:RunInspect()

    self.held.weapon = nil
    self:RunFor(300)

    lu.assertFalse(isUp(self.mock))
end

function TestInspectCommand:test_clean_shows_card_starting_dirty()
    self:StartCleaning()

    lu.assertTrue(isUp(self.mock))
    lu.assertEquals(readField(self.mock, "stats.condition"), 40.0)
end

function TestInspectCommand:test_clean_takes_dirt_off_step_by_step()
    self:StartCleaning()

    self:AdvanceClock(1500)

    local condition = readField(self.mock, "stats.condition")
    lu.assertTrue(condition > 40.0 and condition < 100.0)
end

function TestInspectCommand:test_clean_ends_clean_with_stats_at_perfect_condition()
    self:StartCleaning()
    self:AdvanceClock(1500)

    self:AdvanceClock(1600)

    lu.assertEquals(readField(self.mock, "stats.condition"), 100.0)
    lu.assertEquals(readField(self.mock, "stats.damage"), 80.0)
end

function TestInspectCommand:test_clean_ends_with_clean_tip()
    self:StartCleaning()
    self:AdvanceClock(1500)

    self:AdvanceClock(1600)

    lu.assertEquals(readField(self.mock, "tipText"), "Weapon is clean")
end

function TestInspectCommand:test_clean_leaves_weapon_itself_dirty()
    self:StartCleaning()
    self:AdvanceClock(1500)

    self:AdvanceClock(1600)

    lu.assertEquals(self.held.degradation, 0.6)
end

function TestInspectCommand:test_names_weapon_without_permanent_wear_not_worn()
    self:StartCleaning()

    lu.assertEquals(self:ReadTitle(), "Cattleman Revolver")
end

function TestInspectCommand:test_demo_shows_made_up_weapon()
    self:RunInspect("demo")

    lu.assertEquals(self:ReadTitle(), "Custom Rifle")
end

function TestInspectCommand:test_demo_sets_every_bar_by_hand()
    self:RunInspect("demo")

    lu.assertEquals(readField(self.mock, "stats.accuracyMax"), 95.0)
    lu.assertEquals(readField(self.mock, "stats.fireRatePerfectCondition"), 40.0)
end

function TestInspectCommand:test_close_takes_card_down()
    self:RunInspect("demo")

    self:RunInspect("close")

    lu.assertFalse(isUp(self.mock))
end

function TestInspectCommand:test_shows_nothing_without_gun()
    self.held.weapon = nil

    self:RunInspect()

    lu.assertFalse(isUp(self.mock))
end

os.exit(lu.LuaUnit.run())
