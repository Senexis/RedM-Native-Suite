-- Integration tests for example-ledger's camp and /ledger command, run against
-- the mock with native-ledger: the pages it writes, pointing at a price, buying
-- an upgrade, a refused restock, giving money and closing the book

local lu = require("luaunit")
local Fixture = require("support.fixture")

--- Mocks the natives the book calls that the mock leaves out: objects, the anim
--- scene, the camera, sounds, controls, prompt groups and the radar.
---@param Mock table The mock.
---@return table game What the natives record; set scene.phase and
--- scene.finished to play the scene.
local function installGame(Mock)
    local globals = Mock.globals
    local game = {
        objects = {},
        nextObject = 900,
        scene = nil,
        cameras = { created = 0, rendering = false },
        sounds = {},
        tasks = {},
        disabledControls = {},
        controlContexts = {},
        promptPriorities = {},
        promptGroups = {},
        weaponsHidden = {},
        radar = { shown = true },
        groupFrames = 0,
    }

    --- Does nothing, as a native whose effect no test reads.
    local function noop() end

    --- Returns true, as a native whose asset is always loaded.
    ---@return boolean
    local function yes()
        return true
    end

    globals.RequestModel = noop
    globals.HasModelLoaded = yes
    globals.SetModelAsNoLongerNeeded = noop
    globals.IsModelInCdimage = yes
    globals.CreateObjectNoOffset = function(model, x, y, z)
        game.nextObject = game.nextObject + 1
        game.objects[game.nextObject] = { model = model & 0xFFFFFFFF, x = x, y = y, z = z }
        return game.nextObject
    end
    globals.DoesEntityExist = function(entity)
        return game.objects[entity] ~= nil
    end
    globals.DeleteEntity = function(entity)
        game.objects[entity] = nil
    end
    globals.SetEntityCollision = noop
    globals.FreezeEntityPosition = noop
    globals.SetEntityCoords = noop
    globals.SetEntityRotation = function(entity, _, _, z)
        game.objects[entity].heading = z
    end
    globals.SetEntityHeading = noop
    globals.PlaceObjectOnGroundProperly = noop
    globals.GetEntityHeading = function()
        return 90.0
    end
    globals.GetEntityHeightAboveGround = function()
        return 1.0
    end

    globals.CreateAnimScene = function(dict)
        game.scene = { dict = dict, phase = 0.0, finished = false, playlists = {}, entities = {} }
        return 77
    end
    globals.IsAnimSceneMetadataLoaded = yes
    globals.LoadAnimScene = noop
    globals.IsAnimSceneLoaded = yes
    globals.IsAnimScenePlaybackListPhaseLoaded = yes
    globals.IsAnimScenePlaybackListPhaseActive = yes
    globals.RequestAnimScenePlayList = noop
    globals.SetAnimSceneOrigin = function(_, x, y, z, _, _, heading)
        game.scene.origin = { x = x, y = y, z = z, heading = heading }
    end
    globals.SetAnimSceneEntity = function(_, name, entity)
        game.scene.entities[name] = entity
    end
    globals.SetAnimScenePlayList = function(_, playlist)
        game.scene.playlists[#game.scene.playlists + 1] = playlist
        game.scene.phase = 0.0
    end
    globals.TaskEnterAnimScene = function(_, _, entity, playlist)
        game.tasks[#game.tasks + 1] = entity .. "@" .. playlist
    end
    globals.GetAnimScenePhase = function()
        return game.scene.phase
    end
    globals.IsAnimSceneFinished = function()
        return game.scene.finished
    end
    globals.DoesAnimSceneExist = function()
        return game.scene ~= nil
    end
    globals.DeleteAnimScene = function()
        game.scene.deleted = true
    end
    globals.ClearPedTasks = function()
        game.tasks[#game.tasks + 1] = "cleared"
    end
    globals.ClearPedSecondaryTask = noop

    local cameras = game.cameras
    globals.CreateCamera = function()
        cameras.created = cameras.created + 1
        return 55
    end
    globals.SetCamParams = function(_, x, y, z, pitch, _, yaw)
        cameras.params = { x = x, y = y, z = z, pitch = pitch, yaw = yaw }
    end
    globals.RenderScriptCams = function(on, ease)
        cameras.rendering = on
        if on then
            cameras.easedIn = ease
        end
    end
    globals.ShakeCam = function(_, shake, amplitude)
        cameras.shake = { name = shake, amplitude = amplitude }
    end
    globals.SetCamCoord = function(_, x, y, z)
        cameras.coord = { x = x, y = y, z = z }
    end
    globals.DestroyCam = function()
        cameras.destroyed = true
    end

    globals.PlaySoundFrontend = function(name, soundset)
        game.sounds[#game.sounds + 1] = name .. "@" .. soundset
    end
    globals.PrepareSoundset = yes
    globals.DisableControlAction = function(_, control)
        game.disabledControls[control & 0xFFFFFFFF] = true
    end
    globals.SetControlContext = function(slot, context)
        game.controlContexts[#game.controlContexts + 1] = {
            slot = slot,
            context = context & 0xFFFFFFFF,
        }
    end
    globals.UiPromptSetPriority = function(id, priority)
        game.promptPriorities[id] = priority
    end
    globals.UiPromptSetGroup = function(id, group)
        game.promptGroups[id] = group & 0xFFFFFFFF
    end
    globals.HidePedWeapons = function(ped, mode, immediately)
        game.weaponsHidden[#game.weaponsHidden + 1] = {
            ped = ped,
            mode = mode,
            immediately = immediately,
        }
    end
    globals.DisplayRadar = function(shown)
        game.radar.shown = shown
    end

    -- The mouse: game.mouse says whether the player uses one
    game.mouse = false
    globals.IsUsingKeyboardAndMouse = function()
        return game.mouse
    end
    globals.SetMouseCursorThisFrame = noop
    globals.SetMouseCursorStyle = noop

    local invokeNative = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash == 0xC65A45D4453C2627 then -- _UI_PROMPT_SET_ACTIVE_GROUP_THIS_FRAME
            game.groupFrames = game.groupFrames + 1
            return nil
        end

        return invokeNative(nativeHash, ...)
    end

    globals.RequestStreamedTextureDict = noop
    globals.HasStreamedTextureDictLoaded = function(dict)
        return dict ~= "LEDGER_CAMP_BOAT"
    end
    globals.DoesTextLabelExist = yes
    return game
end

--- Reads a field of a page side on the top sheet.
---@param Mock table The mock.
---@param side string "PageLeft" or "PageRight".
---@param path string The field's path under the side.
---@return any
local function top(Mock, side, path)
    return Mock.get(("Ledger.RtSpreadTop.%s.%s"):format(side, path))
end

--- Presses a control for one frame.
---@param Mock table The mock.
---@param name string The control's name.
local function press(Mock, name)
    local control = Mock.u32(Mock.joaat(name))
    Mock.justPressed[control] = true
    Mock.ticks(1)
    Mock.justPressed[control] = nil
    Mock.ticks(1)
end

TestLedgerCommand = {}

function TestLedgerCommand:setUp()
    self.mock = Fixture.NewMock()
    self.game = installGame(self.mock)
    Fixture.StartLibrary(self.mock)
    Fixture.StartResource(self.mock, "resources/native-ledger")
    Fixture.StartResource(self.mock, "resources/[examples]/example-ledger")
    self.mock.ticks(2)
end

function TestLedgerCommand:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
    Fixture.AssertNoWarnings(Mock)
end

--- Runs /ledger with arguments, then three frames.
---@param ... string Its arguments.
function TestLedgerCommand:RunLedger(...)
    Fixture.RunCommand(self.mock, "ledger", { ... })
end

--- Opens the camp's ledger and plays the open anim far enough to read.
function TestLedgerCommand:OpenCamp()
    self:RunLedger()
    self.game.scene.phase = 0.4
    self.mock.ticks(2)
end

--- Buys the next provisions: points at their price and accepts.
function TestLedgerCommand:BuyProvisions()
    press(self.mock, "INPUT_GAME_MENU_DOWN")
    press(self.mock, "INPUT_GAME_MENU_ACCEPT")
    self.mock.ticks(1)
end

function TestLedgerCommand:test_shows_camp_contributions_with_four_gifts()
    self:OpenCamp()

    lu.assertTrue(top(self.mock, "PageLeft", "ContPage.Visible"))
    lu.assertTrue(top(self.mock, "PageLeft", "ContPage.Contribution3.Visible"))
    lu.assertFalse(top(self.mock, "PageLeft", "ContPage.Contribution4.Visible"))
end

function TestLedgerCommand:test_total_is_camp_funds()
    self:OpenCamp()

    lu.assertStrContains(top(self.mock, "PageLeft", "ContPage.Total.Price"), "250")
end

function TestLedgerCommand:test_shows_first_provisions_bought_and_next_level()
    self:OpenCamp()

    lu.assertTrue(top(self.mock, "PageRight", "FullPage.Upgrade0.CrossedOut"))
    lu.assertTrue(top(self.mock, "PageRight", "FullPage.Upgrade1.Visible"))
    lu.assertFalse(top(self.mock, "PageRight", "FullPage.Upgrade2.Visible"))
end

function TestLedgerCommand:test_shows_restock_line_with_bought_level_price()
    self:OpenCamp()

    lu.assertTrue(top(self.mock, "PageRight", "FullPage.ShowRestock"))
    lu.assertTrue(top(self.mock, "PageRight", "FullPage.Restock0.Visible"))
end

function TestLedgerCommand:test_buying_moves_pointer_to_next_level_price()
    self:OpenCamp()

    self:BuyProvisions()

    local id = Fixture.CallApi(self.mock, "example-ledger", "NativeLedger", function(api)
        return api.GetFocus().id
    end)
    lu.assertEquals(id, "page2.upgrades.upgrade3")
end

function TestLedgerCommand:test_pointing_prints_price()
    self:OpenCamp()
    local before = #self.mock.log

    press(self.mock, "INPUT_GAME_MENU_DOWN")

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "Pointing at page2.upgrades.upgrade2.")
end

function TestLedgerCommand:test_mouse_over_price_prints_it_with_mouse()
    self:OpenCamp()
    self.game.mouse = true
    local before = #self.mock.log

    self.mock.set("Ledger.RtSpreadBottom.PageRight.FullPage.Upgrade1.Price.Hovered", true)
    self.mock.ticks(2)

    lu.assertStrContains(Fixture.GetLogSince(self.mock, before), "Pointing at page2.upgrades.upgrade2 with the mouse.")
end

function TestLedgerCommand:test_buying_strikes_level_through_and_shows_next()
    self:OpenCamp()

    self:BuyProvisions()

    lu.assertTrue(top(self.mock, "PageRight", "FullPage.Upgrade1.CrossedOut"))
    lu.assertTrue(top(self.mock, "PageRight", "FullPage.Upgrade2.Visible"))
    lu.assertTrue(top(self.mock, "PageRight", "FullPage.Restock1.Visible"))
end

function TestLedgerCommand:test_buying_takes_price_off_funds_with_purchase_sound()
    self:OpenCamp()

    self:BuyProvisions()

    lu.assertStrContains(top(self.mock, "PageLeft", "ContPage.Total.Price"), "150")
    lu.assertEquals(self.game.sounds[#self.game.sounds], "PURCHASE@Ledger_Sounds")
end

function TestLedgerCommand:test_refuses_restock_of_old_level()
    self:OpenCamp()
    self:BuyProvisions()

    press(self.mock, "INPUT_GAME_MENU_DOWN")
    press(self.mock, "INPUT_GAME_MENU_ACCEPT")

    lu.assertEquals(self.game.sounds[#self.game.sounds], "UNAFFORDABLE@Ledger_Sounds")
end

function TestLedgerCommand:test_donate_adds_to_funds_and_lists_gift()
    self:OpenCamp()

    self:RunLedger("donate", "40")

    lu.assertStrContains(top(self.mock, "PageLeft", "ContPage.Total.Price"), "290")
    lu.assertTrue(top(self.mock, "PageLeft", "ContPage.Contribution4.Visible"))
end

function TestLedgerCommand:test_close_closes_book()
    self:OpenCamp()

    self:RunLedger("close")
    self.game.scene.finished = true
    self.mock.ticks(3)

    lu.assertNil(self.mock.get("Ledger"))
end

--- Counts the objects laid that aren't the ledger itself.
---@return integer count
function TestLedgerCommand:CountCrates()
    local book = self.mock.u32(self.mock.joaat("s_campledger01x"))
    local count = 0
    for _, object in pairs(self.game.objects) do
        if object.model ~= book then
            count = count + 1
        end
    end

    return count
end

function TestLedgerCommand:test_lays_crate_under_book()
    self:OpenCamp()

    lu.assertEquals(self:CountCrates(), 1)
end

function TestLedgerCommand:test_removes_crate_when_example_stops()
    self:OpenCamp()

    self.mock.stop("example-ledger")
    self.mock.ticks(3)

    lu.assertEquals(self:CountCrates(), 0)
end

os.exit(lu.LuaUnit.run())
