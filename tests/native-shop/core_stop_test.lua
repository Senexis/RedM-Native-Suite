-- Integration tests for native-shop's core stopping while a shop shows: the
-- app, the orbit camera, the close event, the databinding roots and the
-- texture dictionaries go as a close would take them

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestShopCoreStop = {}

function TestShopCoreStop:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "stopper")
    Mock.run("stopper", function()
        env.NativeShop.AddEventHandler("close", function(event)
            env.closeReason = event.reason
        end)
        env.menu = env.NativeShop.CreateMenu({
            id = "orbit",
            title = "Orbit",
            items = { { label = "Row" } },
        })
        env.menu:Open({ orbitCamera = true, allowWalking = true })
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
end

function TestShopCoreStop:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Stops the core and runs two frames.
---@param Mock table The mock.
local function stopCore(Mock)
    Mock.stop("native-shop")
    Mock.ticks(2)
end

function TestShopCoreStop:test_Open_runs_app_and_orbit_camera()
    lu.assertEquals(self.mock.globals.IsUiappRunning("shop_menu"), 1)
    lu.assertTrue(self.mock.camera)
end

function TestShopCoreStop:test_Stop_closes_app()
    stopCore(self.mock)

    lu.assertEquals(self.mock.globals.IsUiappRunning("shop_menu"), 0)
end

function TestShopCoreStop:test_Stop_destroys_orbit_camera()
    stopCore(self.mock)

    lu.assertFalse(self.mock.camera)
end

function TestShopCoreStop:test_Stop_sends_close_with_reason_stop()
    stopCore(self.mock)

    lu.assertEquals(self.env.closeReason, "stop")
end

function TestShopCoreStop:test_Stop_removes_databinding_roots()
    stopCore(self.mock)

    lu.assertNil(self.mock.get("GenericShop"))
    lu.assertNil(self.mock.get("InfoBox"))
end

function TestShopCoreStop:test_Stop_releases_menu_textures()
    stopCore(self.mock)

    lu.assertTrue(self.mock.releasedDicts.menu_textures)
end

function TestShopCoreStop:test_Stop_releases_dictionaries_of_menu_images()
    -- A dictionary still loading stays requested until the stop releases it
    self.mock.missingDicts.stop_icons = true
    self.mock.run("stopper", function()
        self.env.NativeShop.GoTo(self.env.NativeShop.CreateMenu({
            id = "icons",
            title = "Icons",
            items = { { id = "icon", label = "Icon", icon = { "stop_icons", "texture" } } },
        }))
    end)
    self.mock.ticks(6)

    stopCore(self.mock)

    lu.assertTrue(self.mock.releasedDicts.stop_icons)
end

os.exit(lu.LuaUnit.run())
