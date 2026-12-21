-- Integration tests for example-shelf's /shelf command, run against the mock with
-- native-shelf: stocking the store, the goods' answers, each toggle, the modes,
-- the events it prints and taking it all back

local lu = require("luaunit")
local Fixture = require("support.fixture")

-- The prop the player looks at
local PROP <const> = 4242

TestShelfCommand = {}

function TestShelfCommand:setUp()
    self.mock = Fixture.NewMock()
    local Mock = self.mock

    -- The store's interior and the entity sets it has on
    self.sets = {}
    local sets = self.sets
    Mock.globals.GetInteriorAtCoords = function()
        return 45826
    end
    Mock.globals.IsInteriorEntitySetActive = function(_, name)
        return sets[name] ~= nil
    end
    Mock.globals.ActivateInteriorEntitySet = function(_, name)
        sets[name] = true
    end

    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, "resources/native-shelf")
    Fixture.StartResource(Mock, "resources/[examples]/example-shelf")
    Mock.ticks(2)
end

function TestShelfCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /shelf with arguments, then three frames.
---@param ... string Its arguments.
function TestShelfCommand:RunShelf(...)
    Fixture.RunCommand(self.mock, "shelf", { ... }, 3)
end

--- Asks for a good's prompts as the game does, and reads the answer.
---@param item string The good.
---@return table? answer Its fields from 0; nil when nothing answered.
function TestShelfCommand:Request(item)
    local Mock = self.mock
    local from = #(Mock.natives or {})
    Mock.RaiseGameEvent("EVENT_ITEM_PROMPT_INFO_REQUEST", { PROP, Mock.joaat(item) })
    Mock.ticks(1)

    for index = #(Mock.natives or {}), from + 1, -1 do
        local call = Mock.natives[index]
        if call.hash == 0xFD41D1D4350F6413 then -- _INVENTORY_HANDLE_ITEM_PROMPT_INFO_REQUEST
            local view = Mock.DataView.Wrap(call.args[1])
            local fields = {}
            for field = 0, 11 do
                fields[field] = view:GetInt32(field * 8)
            end

            return fields
        end
    end

    return nil
end

--- Raises one of the player's shelf interactions, then runs frames.
---@param item string The good.
---@param action integer 0 take, 2 steal, 3 examine.
---@param stage integer 0 start, 1 done, 2 put back.
function TestShelfCommand:Interact(item, action, stage)
    local Mock = self.mock
    Mock.RaiseGameEvent("EVENT_OBJECT_INTERACTION", {
        1,
        PROP,
        Mock.joaat(item),
        1,
        action,
        stage,
        0,
        0,
        0,
        0,
    })
    Mock.ticks(3)
end

--- Gets what was printed since a log line.
---@param from integer The line count before it.
---@return string
function TestShelfCommand:Printed(from)
    return Fixture.GetLogSince(self.mock, from)
end

function TestShelfCommand:test_stocks_store_shelves()
    self:RunShelf()

    lu.assertTrue(self.sets["_p_bread06x_group"])
end

function TestShelfCommand:test_leaves_active_sets_alone()
    self.sets["_s_canbeans01x_group"] = "on"
    self:RunShelf()

    lu.assertEquals(self.sets["_s_canbeans01x_group"], "on")
end

function TestShelfCommand:test_answers_bread_roll_price()
    self:RunShelf()

    lu.assertEquals(self:Request("consumable_bread_roll")[5], 25)
end

function TestShelfCommand:test_answers_hair_grease_price()
    self:RunShelf()

    lu.assertEquals(self:Request("consumable_hair_grease")[5], 200)
end

function TestShelfCommand:test_answers_nothing_before_stocking()
    lu.assertNil(self:Request("consumable_bread_roll"))
end

function TestShelfCommand:test_sets_buy_mode()
    self:RunShelf()

    local mode = Fixture.CallApi(self.mock, "example-shelf", "NativeShelf", function(api)
        return api.GetMode()
    end)
    lu.assertEquals(mode, "buy")
end

function TestShelfCommand:test_steal_sets_steal_mode()
    self:RunShelf()
    self:RunShelf("steal")

    local mode = Fixture.CallApi(self.mock, "example-shelf", "NativeShelf", function(api)
        return api.GetMode()
    end)
    lu.assertEquals(mode, "steal")
end

function TestShelfCommand:test_take_clears_mode()
    self:RunShelf()
    self:RunShelf("take")

    local mode = Fixture.CallApi(self.mock, "example-shelf", "NativeShelf", function(api)
        return api.GetMode()
    end)
    lu.assertNil(mode)
end

function TestShelfCommand:test_sale_halves_price()
    self:RunShelf()
    self:RunShelf("sale")

    lu.assertEquals(self:Request("consumable_hair_grease")[5], 100)
end

function TestShelfCommand:test_sale_shows_old_price_in_card()
    self:RunShelf()
    self:RunShelf("sale")
    self:Interact("consumable_hair_grease", 3, 0)

    lu.assertEquals(self.mock.get("ShelfItemInspection.price_details.purchaseModifiedPrice"), 200)
end

function TestShelfCommand:test_sale_again_gives_full_price_back()
    self:RunShelf()
    self:RunShelf("sale")
    self:RunShelf("sale")

    lu.assertEquals(self:Request("consumable_hair_grease")[5], 200)
end

function TestShelfCommand:test_lock_dims_buy()
    self:RunShelf()
    self:RunShelf("lock")

    lu.assertEquals(self:Request("consumable_bread_roll")[6] & 4, 4)
end

function TestShelfCommand:test_ammo_shows_line_on_corn_card()
    self:RunShelf()
    self:RunShelf("ammo")
    self:Interact("consumable_sweet_corn_can", 3, 0)

    lu.assertEquals(self.mock.get("ShelfItemInspection.ammoCurrent"), 12)
end

function TestShelfCommand:test_ammo_leaves_other_cards_alone()
    self:RunShelf()
    self:RunShelf("ammo")
    self:Interact("consumable_bread_roll", 3, 0)

    lu.assertFalse(self.mock.get("ShelfItemInspection.ammoVisible"))
end

function TestShelfCommand:test_off_answers_nothing()
    self:RunShelf()
    self:RunShelf("off")

    lu.assertNil(self:Request("consumable_bread_roll"))
end

function TestShelfCommand:test_prints_examine()
    self:RunShelf()
    local from = #self.mock.log
    self:Interact("consumable_bread_roll", 3, 0)

    lu.assertStrContains(self:Printed(from), "You examine consumable_bread_roll.")
end

function TestShelfCommand:test_prints_put_back()
    self:RunShelf()
    local from = #self.mock.log
    self:Interact("consumable_bread_roll", 3, 2)

    lu.assertStrContains(self:Printed(from), "You put consumable_bread_roll back.")
end

function TestShelfCommand:test_prints_buy_with_price()
    self:RunShelf()
    local from = #self.mock.log
    self:Interact("consumable_bread_roll", 0, 1)

    lu.assertStrContains(self:Printed(from), "You bought consumable_bread_roll for $0.25.")
end

function TestShelfCommand:test_prints_take()
    self:RunShelf()
    self:RunShelf("take")
    local from = #self.mock.log
    self:Interact("consumable_bread_roll", 0, 1)

    lu.assertStrContains(self:Printed(from), "You took consumable_bread_roll.")
end

function TestShelfCommand:test_prints_steal()
    self:RunShelf()
    self:RunShelf("steal")
    local from = #self.mock.log
    self:Interact("consumable_bread_roll", 2, 1)

    lu.assertStrContains(self:Printed(from), "You stole consumable_bread_roll.")
end

function TestShelfCommand:test_prints_usage_for_unknown_argument()
    local from = #self.mock.log
    self:RunShelf("haggle")

    lu.assertStrContains(self:Printed(from), "/shelf [steal | take | sale | lock | ammo | off]")
end

os.exit(lu.LuaUnit.run())
