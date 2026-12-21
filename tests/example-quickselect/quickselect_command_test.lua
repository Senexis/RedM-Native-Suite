-- Integration tests for example-quickselect's /quickselect_example command, run
-- against the mock with native-quickselect: blocking, the tackle, keeping the
-- rod, clearing and resetting the items, naming the horse and the help

local lu = require("luaunit")
local Fixture = require("support.fixture")
local QuickSelect = require("support.quickselect")

TestQuickSelectCommand = {}

function TestQuickSelectCommand:setUp()
    self.mock = Fixture.NewMock()

    -- The help notices the example posts, by their text
    self.notices = {}
    local invoke = self.mock.globals.Citizen.InvokeNative
    self.mock.globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == 0x049D5C615BD38BAD then -- _UI_FEED_POST_HELP_TEXT
            local _, display = ...
            self.notices[#self.notices + 1] = self.mock.varText[self.mock.DataView.Wrap(display):GetInt64(8)]
        end

        return invoke(nativeHash, ...)
    end

    self.game = QuickSelect.Start(self.mock)
    self.mock.ticks(2)
    self.bread = self.mock.u32(self.mock.joaat("CONSUMABLE_BREAD_ROLL"))
end

function TestQuickSelectCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Runs /quickselect_example with arguments, then one frame.
---@param ... string Its arguments.
function TestQuickSelectCommand:RunExample(...)
    Fixture.RunCommand(self.mock, "quickselect_example", { ... }, 1)
end

--- Calls body as the example, with its NativeQuickSelect.
---@param body function Gets NativeQuickSelect.
---@return any ... What body returns.
function TestQuickSelectCommand:CallApi(body)
    return Fixture.CallApi(self.mock, "example-quickselect", "NativeQuickSelect", body)
end

--- Checks whether the wheel is blocked.
---@return boolean
function TestQuickSelectCommand:IsBlocked()
    return self:CallApi(function(api)
        return api.IsBlocked()
    end)
end

--- Reads the fishing wheel's tackle icon, as an unsigned hash.
---@return integer
function TestQuickSelectCommand:GetTackleIcon()
    return self.mock.u32(self.mock.get("Fishing.LureTexture"))
end

--- Selects putting the rod away on an open fishing wheel.
function TestQuickSelectCommand:PutAwayRod()
    QuickSelect.OpenWheel(self.mock, self.game)
    self.game.currentWeapon = nil
    QuickSelect.Post(self.mock, "ITEM_SELECTED", "PUT_AWAY_FISHING_ROD")
    self.mock.ticks(3)
end

function TestQuickSelectCommand:test_block_blocks_wheel()
    self:RunExample("block")

    lu.assertTrue(self:IsBlocked())
end

function TestQuickSelectCommand:test_block_again_unblocks_wheel()
    self:RunExample("block")

    self:RunExample("block")

    lu.assertFalse(self:IsBlocked())
end

function TestQuickSelectCommand:test_tackle_switches_to_lure()
    self:RunExample("tackle")

    lu.assertEquals(self:GetTackleIcon(), self.mock.u32(self.mock.joaat("FISHING_TYPE_LURE")))
end

function TestQuickSelectCommand:test_tackle_says_lure_is_marked()
    self:RunExample("tackle")

    lu.assertEquals(self.notices[#self.notices], "The fishing wheel marks the river lure as on the line.")
end

function TestQuickSelectCommand:test_clear_takes_tackle_out()
    local worm = self.mock.u32(self.mock.joaat("UPGRADE_FSH_BAIT_WORM"))

    self:RunExample("clear")

    lu.assertEquals(self.game.inventory[worm], 0)
end

function TestQuickSelectCommand:test_tackle_again_switches_back_to_bait()
    self:RunExample("tackle")

    self:RunExample("tackle")

    lu.assertEquals(self:GetTackleIcon(), self.mock.u32(self.mock.joaat("FISHING_TYPE_BOBBER")))
end

function TestQuickSelectCommand:test_keeprod_cancels_putting_rod_away()
    self:RunExample("keeprod")

    self:PutAwayRod()

    lu.assertNil(self.game.currentWeapon)
end

function TestQuickSelectCommand:test_keeprod_again_lets_rod_be_put_away()
    self:RunExample("keeprod")
    self:RunExample("keeprod")

    self:PutAwayRod()

    lu.assertEquals(self.game.currentWeapon, self.mock.u32(self.mock.joaat("WEAPON_UNARMED")))
end

function TestQuickSelectCommand:test_clear_takes_items_out()
    self:RunExample("clear")

    lu.assertEquals(self.game.inventory[self.bread], 0)
end

function TestQuickSelectCommand:test_reset_puts_items_back()
    self:RunExample("clear")

    self:RunExample("reset")

    lu.assertEquals(self.game.inventory[self.bread], 3)
end

function TestQuickSelectCommand:test_horse_names_closest_horse_as_owned()
    self.game.horse = 60
    self.mock.globals.GetMount = function()
        return 0
    end

    self:RunExample("horse")
    QuickSelect.OpenWheel(self.mock, self.game)
    QuickSelect.Post(self.mock, "ITEM_FOCUSED", "SATCHEL_HORSE_ITEM_WHEEL")
    self.mock.ticks(2)

    lu.assertEquals(self.mock.get("quick_select.target_horse_info.horseName"), "Buttercup")
    lu.assertEquals(self.mock.u32(self.mock.get("quick_select.target_horse_info.bondingRankTexture")), self.mock.u32(self.mock.joaat("BLIP_HORSE_OWNED_BONDING_2")))
end

function TestQuickSelectCommand:test_shows_help_when_command_is_unknown()
    self:RunExample("nothing")

    lu.assertStrContains(self.notices[#self.notices], "Try: horse, tackle")
end

function TestQuickSelectCommand:test_horse_says_so_when_no_horse_is_near()
    self.mock.globals.GetMount = function()
        return 0
    end

    self:RunExample("horse")

    lu.assertEquals(self.notices[#self.notices], "Get on a horse or stand next to one first.")
end

os.exit(lu.LuaUnit.run())
