-- Integration tests for a native-shop row's views, run against the mock: the
-- vehicle scene's stats and description views, the toggle prompt that
-- switches them, and a menu's details as the rows' fallback

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestVehicleViews = {}

function TestVehicleViews:setUp()
    self.mock = Shop.Start()
    self.log = {}
    self.menu = Shop.Call(self.mock, function(api)
        local menu = api.CreateMenu({
            id = "veh",
            title = "Wagons",
            scene = "vehicle",
            details = { price = { cash = 100 } },
            prompts = { toggle = "Show description" },
            onToggle = api.CreateViewToggle("vehicle"),
            onChange = function(event)
                self.log.view = { group = event.group, view = event.view }
            end,
            items = {
                {
                    id = "w",
                    label = "Wagon",
                    vehicleStats = { maxSpeed = "Fast" },
                    vehicleDescription = "A wagon",
                },
            },
        })
        menu:Open()
        return menu
    end)
    Shop.Settle(self.mock)
end

function TestVehicleViews:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Presses the toggle prompt as the player.
function TestVehicleViews:Toggle()
    self.mock.player.press("toggle")
    Shop.Settle(self.mock, 4)
end

function TestVehicleViews:test_stats_view_shows_first()
    lu.assertFalse(self.mock.get("GenericShop.Scene.AltVehicleStats"))
    lu.assertTrue(self.mock.get("GenericShop.Scene.StatsVisible"))
end

function TestVehicleViews:test_menu_details_are_the_rows_fallback()
    lu.assertEquals(self.mock.get("GenericShop.Scene.price_details.purchasePrice"), 10000)
end

function TestVehicleViews:test_toggle_prompt_shows_its_label()
    lu.assertEquals(self.mock.player.prompt("toggle").label, "Show description")
end

function TestVehicleViews:test_toggle_switches_to_the_description()
    self:Toggle()

    lu.assertTrue(self.mock.get("GenericShop.Scene.AltVehicleStats"))
end

function TestVehicleViews:test_toggle_runs_onChange_with_group_and_view()
    self:Toggle()

    lu.assertEquals(self.log.view, { group = "vehicle", view = "description" })
end

function TestVehicleViews:test_GetView_reads_the_toggled_view()
    self:Toggle()

    local view = Shop.Call(self.mock, function()
        return self.menu:GetItem("w"):GetView("vehicle")
    end)

    lu.assertEquals(view, "description")
end

os.exit(lu.LuaUnit.run())
