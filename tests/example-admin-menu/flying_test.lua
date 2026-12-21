-- Tests for example-admin-menu's Noclip and Freecam, run against the mock with
-- native-shop: both turn off when a menu opens after they started, and the
-- player is given back when the resource stops while they are on

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Examples = require("support.examples")

local RESOURCE <const> = "example-admin-menu"

-- The running test's mock and the examples' world
local Mock, World

-- What the flying natives did to the player and the game's screens: frozen,
-- collision, the script camera, the pause menu and the UI apps running by hash
local game

TestAdminFlying = {}

function TestAdminFlying:setUp()
    World = Examples.Start({ RESOURCE })
    Mock = World.Mock
    self.mock = Mock

    game = {
        frozen = false,
        collision = true,
        scriptCams = false,
        cameras = {},
        paused = false,
        apps = {},
        prompts = {},
    }
    local globals = Mock.globals
    globals.FreezeEntityPosition = function(_, frozen)
        game.frozen = frozen == true
    end
    globals.SetEntityCollision = function(_, on)
        game.collision = on == true
    end
    globals.RenderScriptCams = function(on)
        game.scriptCams = on == true
    end
    globals.CreateCam = function()
        local camera = #game.cameras + 1
        game.cameras[camera] = true
        return camera
    end
    globals.DestroyCam = function(camera)
        game.cameras[camera] = false
    end
    globals.IsPauseMenuActive = function()
        return game.paused
    end
    globals.IsUiappRunningByHash = function(hash)
        return game.apps[Mock.u32(hash)] and 1 or 0
    end
    local shopRunning = globals.IsUiappRunning
    globals.IsUiappRunning = function(name)
        if game.apps[Mock.u32(Mock.joaat(name))] then return 1 end
        return shopRunning(name)
    end
    globals.UiPromptRegisterBegin = function()
        local prompt = #game.prompts + 1
        game.prompts[prompt] = true
        return prompt
    end
    globals.UiPromptDelete = function(prompt)
        game.prompts[prompt] = false
    end
    for _, name in ipairs({
        "SetCamCoord",
        "SetCamRot",
        "SetCamActive",
        "SetFocusPosAndVel",
        "ClearFocus",
        "SetEntityCoordsNoOffset",
        "DisableControlAction",
        "UiPromptSetControlAction",
        "UiPromptSetText",
        "UiPromptSetStandardMode",
        "UiPromptSetEnabled",
        "UiPromptSetVisible",
        "UiPromptRegisterEnd",
    }) do
        globals[name] = function() end
    end
    globals.GetGameplayCamCoord = function()
        return globals.vector3(0.0, 0.0, 0.0)
    end
    globals.GetGameplayCamRot = function()
        return globals.vector3(0.0, 0.0, 0.0)
    end
    globals.GetDisabledControlNormal = function()
        return 0.0
    end
    globals.IsDisabledControlPressed = function()
        return false
    end
    globals.IsDisabledControlJustPressed = function()
        return false
    end
    globals.GetPedCrouchMovement = function()
        return false
    end
    globals.GetFrameTime = function()
        return 0.016
    end
end

function TestAdminFlying:tearDown()
    if Mock.resources and Mock.resources[RESOURCE] then
        World.Close(RESOURCE)
    end

    Examples.AssertClean(Fixture.ReleaseMock(self))
    Mock = nil
    World = nil
    game = nil
end

--- Gets the admin menu's Admin table.
---@return table
local function getAdmin()
    return World.environments[RESOURCE].ExampleAdminMenu.Admin
end

--- Turns Noclip or Freecam on as its command does, and lets it run.
---@param mode string "noclip" or "freecam".
local function fly(mode)
    Mock.run(RESOURCE, function()
        getAdmin().ToggleFlying(mode)
    end)
    Mock.ticks(5)
end

--- Gets the player mode.
---@return string
local function getMode()
    return getAdmin().state.mode
end

--- Checks whether every prompt and camera made was removed again.
---@return boolean
local function isAllRemoved()
    for _, shown in pairs(game.prompts) do
        if shown then return false end
    end

    for _, live in pairs(game.cameras) do
        if live then return false end
    end

    return true
end

function TestAdminFlying.test_noclip_turns_off_when_a_shop_menu_opens()
    fly("noclip")
    lu.assertEquals(getMode(), "noclip")

    World.Open("admin_menu")
    Mock.ticks(3)

    lu.assertEquals(getMode(), "normal")
    lu.assertFalse(game.frozen)
    lu.assertTrue(game.collision)
    lu.assertTrue(World.player.visible)
    lu.assertTrue(isAllRemoved())
end

function TestAdminFlying.test_noclip_stays_on_when_started_from_the_open_menu()
    World.Open("admin_menu")

    fly("noclip")
    Mock.ticks(10)

    lu.assertEquals(getMode(), "noclip")
    lu.assertTrue(game.frozen)
    lu.assertFalse(game.collision)
end

function TestAdminFlying.test_noclip_stays_on_while_a_menu_open_at_its_start_is_still_open()
    game.apps[Mock.u32(Mock.joaat("satchel"))] = true

    fly("noclip")
    Mock.ticks(10)

    lu.assertEquals(getMode(), "noclip")
end

function TestAdminFlying.test_noclip_turns_off_when_a_menu_open_at_its_start_opens_again()
    local satchel = Mock.u32(Mock.joaat("satchel"))
    game.apps[satchel] = true
    fly("noclip")
    game.apps[satchel] = nil
    Mock.ticks(3)

    game.apps[satchel] = true
    Mock.ticks(3)

    lu.assertEquals(getMode(), "normal")
end

function TestAdminFlying.test_noclip_turns_off_when_the_pause_menu_opens()
    fly("noclip")

    game.paused = true
    Mock.ticks(3)

    lu.assertEquals(getMode(), "normal")
    lu.assertTrue(game.collision)
end

function TestAdminFlying.test_noclip_turns_off_when_a_suite_app_launches()
    fly("noclip")

    game.apps[Mock.u32(Mock.joaat("player_menu"))] = true
    Mock.ticks(3)

    lu.assertEquals(getMode(), "normal")
end

function TestAdminFlying.test_freecam_turns_off_when_a_shop_menu_opens()
    fly("freecam")
    lu.assertTrue(game.scriptCams)

    World.Open("admin_menu")
    Mock.ticks(3)

    lu.assertEquals(getMode(), "normal")
    lu.assertFalse(game.scriptCams)
    lu.assertFalse(game.frozen)
    lu.assertTrue(isAllRemoved())
end

function TestAdminFlying.test_freecam_stays_on_when_started_from_the_open_menu()
    World.Open("admin_menu")

    fly("freecam")
    Mock.ticks(10)

    lu.assertEquals(getMode(), "freecam")
    lu.assertTrue(game.scriptCams)
end

function TestAdminFlying.test_freecam_turns_off_when_the_pause_menu_opens()
    fly("freecam")

    game.paused = true
    Mock.ticks(3)

    lu.assertEquals(getMode(), "normal")
    lu.assertFalse(game.scriptCams)
end

function TestAdminFlying.test_stopping_the_resource_gives_back_the_player_from_noclip()
    fly("noclip")

    Mock.stop(RESOURCE)

    lu.assertFalse(game.frozen)
    lu.assertTrue(game.collision)
    lu.assertTrue(World.player.visible)
    lu.assertTrue(isAllRemoved())
end

function TestAdminFlying.test_stopping_the_resource_gives_back_the_view_from_freecam()
    fly("freecam")

    Mock.stop(RESOURCE)

    lu.assertFalse(game.frozen)
    lu.assertFalse(game.scriptCams)
    lu.assertTrue(isAllRemoved())
end

os.exit(lu.LuaUnit.run())
