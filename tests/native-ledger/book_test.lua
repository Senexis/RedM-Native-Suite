-- Integration tests for native-ledger, run against the mock with two consumer
-- resources: the handles (pages and their parts, setter forms, refusals,
-- defaults, last-wins, owners stopping and a core restart), then the book: the
-- assets it lays, the flow block and state machine the camps use, the spread on
-- both sheets, the scene and camera, the prompts, pointing at prices, picking
-- one, turning pages, closing, a close while it opens and an open anim that
-- doesn't start; then the mouse, the cross-out textures and price visibility on
-- every side

local lu = require("luaunit")
local Fixture = require("support.fixture")

local CORE <const> = "resources/native-ledger"
local API <const> = "resources/native-ledger/client/api.lua"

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
    game.cursorFrames = 0
    globals.IsUsingKeyboardAndMouse = function()
        return game.mouse
    end
    globals.SetMouseCursorThisFrame = function()
        game.cursorFrames = game.cursorFrames + 1
    end
    globals.SetMouseCursorStyle = function(style)
        game.cursorStyle = style
    end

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

--- Starts native-lib, native-ledger and the consumers "first" and "second".
---@return table Mock
---@return table game
local function startLedger()
    local Mock = Fixture.NewMock()
    local game = installGame(Mock)
    Fixture.StartLibrary(Mock)
    Fixture.StartResource(Mock, CORE)
    Mock.start("first", { API })
    Mock.start("second", { API })
    Mock.ticks(2)
    return Mock, game
end

--- Calls body as a consumer, with its NativeLedger.
---@param Mock table The mock.
---@param resource string "first" or "second".
---@param body function Gets NativeLedger.
---@return any ... What body returns.
local function callLedger(Mock, resource, body)
    return Fixture.CallApi(Mock, resource, "NativeLedger", body)
end

--- Gets the unsigned hash of a name.
---@param Mock table The mock.
---@param name string
---@return integer
local function hash(Mock, name)
    return Mock.u32(Mock.joaat(name))
end

--- Reads a field of a page side on a sheet.
---@param Mock table The mock.
---@param sheet string "RtSpreadTop" or "RtSpreadBottom".
---@param side string "PageLeft" or "PageRight".
---@param path string The field's path under the side.
---@return any
local function field(Mock, sheet, side, path)
    return Mock.get(("Ledger.%s.%s.%s"):format(sheet, side, path))
end

--- Presses a control for one frame.
---@param Mock table The mock.
---@param name string The control's name.
local function press(Mock, name)
    Mock.justPressed[hash(Mock, name)] = true
    Mock.ticks(1)
    Mock.justPressed[hash(Mock, name)] = nil
    Mock.ticks(1)
end

--- Checks that a point is within a millimeter of another.
---@param point table
---@param x number
---@param y number
---@param z number
---@return boolean
local function near(point, x, y, z)
    return math.abs(point.x - x) < 0.001 and math.abs(point.y - y) < 0.001 and math.abs(point.z - z) < 0.001
end

--- Sets the sample pages as "first": contributions on page 1, upgrades on page
--- 2, a half on page 3, and four pages.
---@param Mock table The mock.
---@return boolean ok What the last setter returns.
local function setSamplePages(Mock)
    return callLedger(Mock, "first", function(api)
        local contributions = api.GetPage(1):GetContributions()
        contributions:Set({
            visible = true,
            title = "My Camp",
            totalVisible = true,
            total = "$12.00",
        })
        contributions:GetRow(1):Update({
            visible = true,
            name = "Dutch",
            description = "Cash",
            price = "$5.00",
        })
        local upgrades = api.GetPage(2):GetUpgrades()
        upgrades:Set({
            visible = true,
            title = "Provisions",
            sketch = "LEDGER_CAMP_PROVISIONS",
            restock = true,
        })
        upgrades:GetUpgrade(1):Set({ visible = true, title = "Basic", crossedOut = true })
        upgrades:GetUpgrade(2):Set({ visible = true, title = "Better", price = "$100" })
        upgrades:GetRestock(1):Set({ visible = true, price = "$10" })
        api.GetPage(3):GetHalf("top"):Set({ visible = true, title = "Boat", price = "$40" })
        return api.GetBook():SetPages(4)
    end)
end

TestLedgerHandles = {}

function TestLedgerHandles:setUp()
    self.mock = startLedger()
end

function TestLedgerHandles:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls body as "first", with its NativeLedger.
---@param body function Gets NativeLedger.
---@return any ... What body returns.
function TestLedgerHandles:Call(body)
    return callLedger(self.mock, "first", body)
end

function TestLedgerHandles:test_runs_no_thread_when_started()
    lu.assertEquals(self.mock.liveThreads("native-ledger"), 0)
end

function TestLedgerHandles:test_writes_nothing_while_book_is_closed()
    lu.assertNil(self.mock.get("Ledger"))
end

function TestLedgerHandles:test_GetRow_returns_handle_with_its_id()
    local id = self:Call(function(api)
        return api.GetPage(1):GetContributions():GetRow(2).id
    end)

    lu.assertEquals(id, "page1.contributions.row2")
end

function TestLedgerHandles:test_GetRestock_returns_handle_with_its_id()
    local id = self:Call(function(api)
        return api.GetPage(3):GetUpgrades():GetRestock(4).id
    end)

    lu.assertEquals(id, "page3.upgrades.restock4")
end

function TestLedgerHandles:test_handles_return_nil_when_number_is_past_ui()
    local row, half, page = self:Call(function(api)
        local first = api.GetPage(1)
        return first:GetContributions():GetRow(13), first:GetHalf("middle"), api.GetPage(0)
    end)

    lu.assertNil(row)
    lu.assertNil(half)
    lu.assertNil(page)
end

function TestLedgerHandles:test_GetPages_returns_2_by_default()
    local pages = self:Call(function(api)
        return api.GetBook():GetPages()
    end)

    lu.assertEquals(pages, 2)
end

function TestLedgerHandles:test_every_kind_of_handle_takes_its_keys()
    local ok = setSamplePages(self.mock)

    lu.assertTrue(ok)
end

function TestLedgerHandles:test_Set_refuses_unknown_key()
    local ok = self:Call(function(api)
        return api.GetPage(1):GetContributions():Set("color", 1)
    end)

    lu.assertFalse(ok)
end

function TestLedgerHandles:test_SetSketch_refuses_bad_texture()
    local ok = self:Call(function(api)
        return api.GetPage(2):GetUpgrades():SetSketch(5)
    end)

    lu.assertFalse(ok)
end

function TestLedgerHandles:test_SetPages_refuses_zero()
    local ok = self:Call(function(api)
        return api.GetBook():SetPages(0)
    end)

    lu.assertFalse(ok)
end

function TestLedgerHandles:test_last_resource_to_set_key_wins()
    self:Call(function(api)
        api.GetPage(1):GetContributions():SetTitle("Mine")
    end)
    callLedger(self.mock, "second", function(api)
        api.GetPage(1):GetContributions():SetTitle("Theirs")
    end)

    local title = self:Call(function(api)
        return api.GetPage(1):GetContributions():GetTitle()
    end)

    lu.assertEquals(title, "Theirs")
end

function TestLedgerHandles:test_keys_go_back_to_default_when_their_resource_stops()
    callLedger(self.mock, "second", function(api)
        api.GetPage(1):GetContributions():SetTitle("Theirs")
    end)

    self.mock.stop("second")

    local title = self:Call(function(api)
        return api.GetPage(1):GetContributions():GetTitle()
    end)
    lu.assertFalse(title)
end

function TestLedgerHandles:test_keys_are_given_again_after_core_restarts()
    self:Call(function(api)
        api.GetPage(3):GetHalf("top"):SetNotes("Out on the lake")
    end)

    self.mock.stop("native-ledger")
    Fixture.StartResource(self.mock, CORE)
    self.mock.ticks(2)

    local notes = self:Call(function(api)
        return api.GetPage(3):GetHalf("top"):GetNotes()
    end)
    lu.assertEquals(notes, "Out on the lake")
end

TestLedgerOpen = {}

function TestLedgerOpen:setUp()
    self.mock, self.game = startLedger()
    self.events = { close = {}, select = {}, focus = {}, turn = {} }
    self.infoBoxHolds = {}
    self.mock.run("second", function()
        self.mock.globals.AddEventHandler("native-lib:holdChanged", function(name, resource, held)
            if name == "InfoBox" and resource == "native-ledger" then
                self.infoBoxHolds[#self.infoBoxHolds + 1] = held
            end
        end)
    end)
    setSamplePages(self.mock)
    self.promptsBefore = #self.mock.prompts
end

function TestLedgerOpen:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the book as "first", recording its events, then runs three frames.
---@param options table? More options.
---@return boolean ok
---@return string? reason
function TestLedgerOpen:Open(options)
    local ok, reason = callLedger(self.mock, "first", function(api)
        local settings = {
            coords = self.mock.globals.vector3(10.0, 20.0, 31.066),
            heading = 90.0,
        }
        for _, name in ipairs({ "close", "select", "focus", "turn" }) do
            local list = self.events[name]
            settings["on" .. name:sub(1, 1):upper() .. name:sub(2)] = function(event)
                list[#list + 1] = event
            end
        end
        for key, value in pairs(options or {}) do
            settings[key] = value
        end

        return api.Open(settings)
    end)
    self.mock.ticks(3)
    return ok, reason
end

--- Opens the book and plays the open anim far enough for the camera.
function TestLedgerOpen:OpenAndRead()
    self:Open()
    self.game.scene.phase = 0.4
    self.mock.ticks(2)
end

--- Gets the prompt the book made for a control.
---@param control string
---@return table? prompt
---@return integer? id
function TestLedgerOpen:Prompt(control)
    for id = self.promptsBefore + 1, #self.mock.prompts do
        if self.mock.prompts[id].control == hash(self.mock, control) then
            return self.mock.prompts[id], id
        end
    end

    return nil
end

--- Presses a control for one frame.
---@param name string
function TestLedgerOpen:Press(name)
    press(self.mock, name)
end

--- Gets the id of the price last pointed at.
---@return string? id
function TestLedgerOpen:LastFocus()
    local event = self.events.focus[#self.events.focus]
    return event and event.handle and event.handle.id
end

--- Reads a field of the top sheet.
---@param side string "PageLeft" or "PageRight".
---@param path string
---@return any
function TestLedgerOpen:Top(side, path)
    return field(self.mock, "RtSpreadTop", side, path)
end

--- Turns to pages 3 and 4 and plays the turn far enough to read.
function TestLedgerOpen:TurnToSecondSpread()
    self:Press("INPUT_GAME_MENU_TAB_RIGHT")
    self.game.scene.phase = 0.2
    self.mock.ticks(3)
end

function TestLedgerOpen:test_Open_refuses_when_place_is_bad()
    local ok, reason = self:Open({ coords = "here" })

    lu.assertFalse(ok)
    lu.assertEquals(reason, "bad place")
end

function TestLedgerOpen:test_Open_returns_true()
    local ok = self:Open()

    lu.assertTrue(ok)
end

function TestLedgerOpen:test_Open_requests_camps_flow_block_and_enters_it_at_0()
    self:Open()

    local flow = self.mock.flows[hash(self.mock, "LEDGER/LEDGER_FLOW")]
    lu.assertTrue(flow and flow.requested)
    lu.assertEquals(flow.entered, 0)
end

function TestLedgerOpen:test_Open_creates_camps_state_machine()
    self:Open()

    lu.assertNotNil(self.mock.machines[-1802590239 & 0xFFFFFFFF])
end

--- Finds the book object laid.
---@return integer? entity
function TestLedgerOpen:FindBook()
    for id, object in pairs(self.game.objects) do
        if object.model == hash(self.mock, "s_campledger01x") then return id end
    end

    return nil
end

function TestLedgerOpen:test_Open_lays_book_with_render_target()
    self:Open()

    lu.assertNotNil(self:FindBook())
    lu.assertTrue(self.mock.renderTargets.ledger_ct)
end

function TestLedgerOpen:test_Open_plays_catalog_scene_with_book()
    self:Open()

    lu.assertEquals(self.game.scene.dict, "script@ambient@shop@CATALOG_PLAYER")
    lu.assertEquals(self.game.scene.entities.CATALOG, self:FindBook())
end

function TestLedgerOpen:test_Open_stands_player_under_book()
    self:Open()

    lu.assertAlmostEquals(self.game.scene.origin.z, 30.0, 0.001)
end

function TestLedgerOpen:test_Open_plays_enter_anim_with_player()
    self:Open()

    lu.assertEquals(self.game.scene.playlists[1], "PBL_ENTER")
    lu.assertEquals(self.game.tasks[1], "player@PBL_ENTER")
end

function TestLedgerOpen:test_Open_writes_spread_on_both_sheets()
    self:Open()

    lu.assertTrue(field(self.mock, "RtSpreadTop", "PageLeft", "ContPage.Visible"))
    lu.assertTrue(field(self.mock, "RtSpreadBottom", "PageLeft", "ContPage.Visible"))
end

function TestLedgerOpen:test_Open_writes_contributions_total_and_rows_set()
    self:Open()

    lu.assertEquals(self:Top("PageLeft", "ContPage.Total.Price"), "$12.00")
    lu.assertEquals(self:Top("PageLeft", "ContPage.Contribution0.Price"), "$5.00")
end

function TestLedgerOpen:test_Open_hides_rows_and_parts_not_set()
    self:Open()

    lu.assertFalse(self:Top("PageLeft", "ContPage.Contribution1.Visible"))
    lu.assertFalse(self:Top("PageLeft", "FullPage.Visible"))
end

function TestLedgerOpen:test_Open_writes_upgrades_with_sketch_and_prices()
    self:Open()

    lu.assertTrue(self:Top("PageRight", "FullPage.Visible"))
    lu.assertEquals(self:Top("PageRight", "FullPage.SketchTexture"), self.mock.joaat("LEDGER_CAMP_PROVISIONS"))
    lu.assertEquals(self:Top("PageRight", "FullPage.Upgrade1.Price.Price"), "$100")
end

function TestLedgerOpen:test_Open_strikes_through_bought_upgrade()
    self:Open()

    lu.assertTrue(self:Top("PageRight", "FullPage.Upgrade0.CrossedOut"))
    lu.assertNil(self:Top("PageRight", "FullPage.Upgrade0.CrossedOutTexture"))
end

function TestLedgerOpen:test_Open_waits_for_open_anim_before_camera()
    self:Open()

    lu.assertEquals(self.game.cameras.created, 0)
end

function TestLedgerOpen:test_Open_hides_radar()
    self:Open()

    lu.assertFalse(self.game.radar.shown)
end

function TestLedgerOpen:test_Open_puts_weapon_away_at_once_as_camps()
    self:Open()

    lu.assertEquals(#self.game.weaponsHidden, 1)
    lu.assertEquals(self.game.weaponsHidden[1].mode, 2)
    lu.assertTrue(self.game.weaponsHidden[1].immediately)
end

function TestLedgerOpen:test_Open_takes_InfoBox_hold()
    self:Open()

    lu.assertEquals(self.infoBoxHolds, { true })
end

function TestLedgerOpen:test_camera_starts_partway_into_open_anim()
    self:OpenAndRead()

    lu.assertEquals(self.game.cameras.created, 1)
    lu.assertTrue(self.game.cameras.rendering)
end

function TestLedgerOpen:test_camera_faces_book_from_camps_spot()
    self:OpenAndRead()

    local camera = self.game.cameras.params
    lu.assertAlmostEquals(camera.yaw, 90.0, 0.001)
    lu.assertTrue(near(camera, 10.283, 20.129, 31.468))
end

function TestLedgerOpen:test_camera_cuts_in_with_camps_hand_shake()
    self:OpenAndRead()

    lu.assertFalse(self.game.cameras.easedIn)
    lu.assertEquals(self.game.cameras.shake, { name = "HAND_SHAKE", amplitude = 0.19 })
end

function TestLedgerOpen:test_makes_four_prompts_in_camps_group()
    self:OpenAndRead()

    local _, cancel = self:Prompt("INPUT_GAME_MENU_CANCEL")
    lu.assertEquals(#self.mock.prompts - self.promptsBefore, 4)
    lu.assertEquals(self.game.promptGroups[cancel], 0x87A59AC9)
end

function TestLedgerOpen:test_shows_prompt_group_each_frame_with_camps_priority()
    self:OpenAndRead()
    local frames = self.game.groupFrames

    self.mock.ticks(2)

    local _, cancel = self:Prompt("INPUT_GAME_MENU_CANCEL")
    lu.assertTrue(self.game.groupFrames > frames)
    lu.assertEquals(self.game.promptPriorities[cancel], 3)
end

function TestLedgerOpen:test_sets_ledger_control_context_each_frame_in_slot_4()
    self:OpenAndRead()
    local contexts = #self.game.controlContexts

    self.mock.ticks(2)

    local last = self.game.controlContexts[#self.game.controlContexts]
    lu.assertTrue(#self.game.controlContexts >= contexts + 2)
    lu.assertEquals(last.slot, 4)
    lu.assertEquals(last.context, 0x58FC14F2)
    lu.assertEquals(hash(self.mock, "ledger"), 0x58FC14F2)
end

function TestLedgerOpen:test_keeps_prompt_controls_on_and_blocks_arrows()
    self:OpenAndRead()
    self.game.disabledControls = {}

    self.mock.ticks(2)

    for _, control in ipairs({
        "INPUT_GAME_MENU_TAB_LEFT",
        "INPUT_GAME_MENU_TAB_RIGHT",
        "INPUT_GAME_MENU_ACCEPT",
        "INPUT_GAME_MENU_CANCEL",
    }) do
        lu.assertNil(self.game.disabledControls[hash(self.mock, control)], control)
    end
    lu.assertTrue(self.game.disabledControls[hash(self.mock, "INPUT_GAME_MENU_DOWN")])
end

function TestLedgerOpen:test_shows_next_page_only_on_first_spread()
    self:OpenAndRead()

    lu.assertFalse(self:Prompt("INPUT_GAME_MENU_TAB_LEFT").visible)
    lu.assertTrue(self:Prompt("INPUT_GAME_MENU_TAB_RIGHT").visible)
end

function TestLedgerOpen:test_hides_purchase_with_no_price_pointed_at()
    self:OpenAndRead()

    lu.assertFalse(self:Prompt("INPUT_GAME_MENU_ACCEPT").visible)
    lu.assertNil(self.game.cameras.coord)
end

function TestLedgerOpen:test_IsOpen_returns_true_from_any_resource()
    self:OpenAndRead()

    local open = callLedger(self.mock, "second", function(api)
        return api.IsOpen()
    end)

    lu.assertTrue(open)
end

function TestLedgerOpen:test_Open_refuses_as_busy_while_book_is_open()
    self:OpenAndRead()

    local ok, reason = callLedger(self.mock, "second", function(api)
        return api.Open({ coords = self.mock.globals.vector3(0.0, 0.0, 0.0) })
    end)

    lu.assertFalse(ok)
    lu.assertEquals(reason, "busy")
end

function TestLedgerOpen:test_down_points_at_first_price_and_highlights_it()
    self:OpenAndRead()

    self:Press("INPUT_GAME_MENU_DOWN")

    lu.assertEquals(#self.events.focus, 1)
    lu.assertEquals(self:LastFocus(), "page2.upgrades.upgrade2")
    lu.assertTrue(self:Top("PageRight", "FullPage.Upgrade1.Price.Highlighted"))
end

function TestLedgerOpen:test_pointing_shows_purchase_prompt()
    self:OpenAndRead()

    self:Press("INPUT_GAME_MENU_DOWN")

    lu.assertTrue(self:Prompt("INPUT_GAME_MENU_ACCEPT").visible)
end

function TestLedgerOpen:test_pointing_moves_camera_to_camps_price_spot()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_DOWN")

    self.mock.clockMs = self.mock.clockMs + 2000
    self.mock.ticks(1)

    lu.assertTrue(near(self.game.cameras.coord, 10.300, 20.066, 31.522))
end

function TestLedgerOpen:test_down_again_points_at_restock_and_moves_highlight()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_DOWN")

    self:Press("INPUT_GAME_MENU_DOWN")

    lu.assertEquals(self:LastFocus(), "page2.upgrades.restock1")
    lu.assertFalse(self:Top("PageRight", "FullPage.Upgrade1.Price.Highlighted"))
    lu.assertTrue(field(self.mock, "RtSpreadBottom", "PageRight", "FullPage.Restock0.Highlighted"))
end

function TestLedgerOpen:test_pointer_stays_on_last_price()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_DOWN")
    self:Press("INPUT_GAME_MENU_DOWN")

    self:Press("INPUT_GAME_MENU_DOWN")

    lu.assertEquals(#self.events.focus, 2)
end

function TestLedgerOpen:test_accept_picks_price_with_handle_and_page()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_DOWN")
    self:Press("INPUT_GAME_MENU_DOWN")

    self:Press("INPUT_GAME_MENU_ACCEPT")

    lu.assertEquals(#self.events.select, 1)
    lu.assertEquals(self.events.select[1].handle.id, "page2.upgrades.restock1")
    lu.assertEquals(self.events.select[1].page, 2)
end

function TestLedgerOpen:test_GetFocus_returns_price_pointed_at()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_DOWN")
    self:Press("INPUT_GAME_MENU_DOWN")

    local id = callLedger(self.mock, "first", function(api)
        return api.GetFocus().id
    end)

    lu.assertEquals(id, "page2.upgrades.restock1")
end

function TestLedgerOpen:test_pointer_moves_to_nearest_price_when_its_price_goes()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_DOWN")
    self:Press("INPUT_GAME_MENU_DOWN")
    local focusCount = #self.events.focus

    callLedger(self.mock, "first", function(api)
        api.GetPage(2):GetUpgrades():GetRestock(1):SetVisible(false)
    end)
    self.mock.ticks(1)

    lu.assertEquals(#self.events.focus, focusCount + 1)
    lu.assertEquals(self:LastFocus(), "page2.upgrades.upgrade2")
    lu.assertTrue(self:Top("PageRight", "FullPage.Upgrade1.Price.Highlighted"))
end

function TestLedgerOpen:test_set_shows_at_once_on_open_spread()
    self:OpenAndRead()

    callLedger(self.mock, "first", function(api)
        api.GetPage(2):GetUpgrades():GetUpgrade(2):SetCrossedOut(true)
    end)

    lu.assertTrue(self:Top("PageRight", "FullPage.Upgrade1.CrossedOut"))
end

function TestLedgerOpen:test_set_writes_nothing_for_page_off_spread()
    self:OpenAndRead()
    local notes = self:Top("PageLeft", "HalfPageTop.Notes")

    callLedger(self.mock, "first", function(api)
        api.GetPage(3):GetHalf("top"):SetNotes("Out on the lake")
    end)

    lu.assertEquals(self:Top("PageLeft", "HalfPageTop.Notes"), notes)
end

function TestLedgerOpen:test_previous_page_does_nothing_on_first_spread()
    self:OpenAndRead()

    self:Press("INPUT_GAME_MENU_TAB_LEFT")

    lu.assertEquals(#self.events.turn, 0)
end

function TestLedgerOpen:test_next_page_turns_to_pages_3_and_4_with_turn_anim()
    self:OpenAndRead()

    self:Press("INPUT_GAME_MENU_TAB_RIGHT")

    lu.assertEquals(#self.events.turn, 1)
    lu.assertEquals(self.events.turn[1].page, 3)
    lu.assertEquals(self.game.scene.playlists[#self.game.scene.playlists], "PBL_FLIP_L1")
end

function TestLedgerOpen:test_turn_writes_new_spread_on_bottom_sheet_first()
    self:OpenAndRead()

    self:Press("INPUT_GAME_MENU_TAB_RIGHT")

    lu.assertTrue(field(self.mock, "RtSpreadBottom", "PageLeft", "HalfPageTop.Visible"))
    lu.assertFalse(self:Top("PageLeft", "HalfPageTop.Visible"))
end

function TestLedgerOpen:test_turn_writes_turning_sheet_partway()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_TAB_RIGHT")

    self.game.scene.phase = 0.1
    self.mock.ticks(2)

    lu.assertTrue(self:Top("PageLeft", "HalfPageTop.Visible"))
    lu.assertEquals(self:Top("PageLeft", "HalfPageTop.Price.Price"), "$40")
end

function TestLedgerOpen:test_prompts_hide_while_page_turns()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_TAB_RIGHT")
    local frames = self.game.groupFrames

    self.game.scene.phase = 0.1
    self.mock.ticks(2)

    lu.assertEquals(self.game.groupFrames, frames)
end

function TestLedgerOpen:test_pointing_waits_until_turn_is_far_enough()
    self:OpenAndRead()
    self:Press("INPUT_GAME_MENU_TAB_RIGHT")
    self.game.scene.phase = 0.1
    self.mock.ticks(2)
    local focusCount = #self.events.focus

    self:Press("INPUT_GAME_MENU_UP")

    lu.assertEquals(#self.events.focus, focusCount)
end

function TestLedgerOpen:test_next_page_does_nothing_on_last_spread()
    self:OpenAndRead()
    self:TurnToSecondSpread()

    self:Press("INPUT_GAME_MENU_TAB_RIGHT")

    lu.assertEquals(#self.events.turn, 1)
end

function TestLedgerOpen:test_shows_previous_page_only_on_last_spread()
    self:OpenAndRead()

    self:TurnToSecondSpread()

    lu.assertFalse(self:Prompt("INPUT_GAME_MENU_TAB_RIGHT").visible)
    lu.assertTrue(self:Prompt("INPUT_GAME_MENU_TAB_LEFT").visible)
end

function TestLedgerOpen:test_half_price_can_be_pointed_at()
    self:OpenAndRead()
    self:TurnToSecondSpread()

    self:Press("INPUT_GAME_MENU_UP")

    lu.assertEquals(self:LastFocus(), "page3.top")
end

function TestLedgerOpen:test_previous_page_turns_back_with_backward_anim()
    self:OpenAndRead()
    self:TurnToSecondSpread()

    self:Press("INPUT_GAME_MENU_TAB_LEFT")

    lu.assertEquals(self.events.turn[2].page, 1)
    lu.assertEquals(self.game.scene.playlists[#self.game.scene.playlists], "PBL_FLIP_R1")
end

function TestLedgerOpen:test_back_plays_close_anim_and_waits_for_it()
    self:OpenAndRead()

    self:Press("INPUT_GAME_MENU_CANCEL")

    lu.assertEquals(self.game.scene.playlists[#self.game.scene.playlists], "PBL_EXIT_INDEX")
    lu.assertEquals(#self.events.close, 0)
end

--- Closes the book with Back and finishes the close anim.
function TestLedgerOpen:CloseWithBack()
    self:Press("INPUT_GAME_MENU_CANCEL")
    self.game.scene.finished = true
    self.mock.ticks(2)
end

function TestLedgerOpen:test_back_closes_for_player_after_it_showed()
    self:OpenAndRead()

    self:CloseWithBack()

    lu.assertEquals(#self.events.close, 1)
    lu.assertEquals(self.events.close[1].reason, "player")
    lu.assertTrue(self.events.close[1].shown)
end

function TestLedgerOpen:test_close_removes_container_and_shows_radar()
    self:OpenAndRead()

    self:CloseWithBack()

    lu.assertNil(self.mock.get("Ledger"))
    lu.assertTrue(self.game.radar.shown)
end

function TestLedgerOpen:test_close_removes_book_and_its_render_target()
    self:OpenAndRead()
    local book = self:FindBook()

    self:CloseWithBack()

    lu.assertNil(self.game.objects[book])
    lu.assertNil(self.mock.renderTargets.ledger_ct)
end

function TestLedgerOpen:test_close_removes_state_machine_and_camera()
    self:OpenAndRead()

    self:CloseWithBack()

    lu.assertNil(self.mock.machines[-1802590239 & 0xFFFFFFFF])
    lu.assertFalse(self.game.cameras.rendering)
    lu.assertTrue(self.game.cameras.destroyed)
end

function TestLedgerOpen:test_close_gives_InfoBox_hold_back_and_releases_flow()
    self:OpenAndRead()

    self:CloseWithBack()

    lu.assertFalse(self.infoBoxHolds[#self.infoBoxHolds])
    lu.assertTrue(self.mock.flows[hash(self.mock, "LEDGER/LEDGER_FLOW")].released)
end

function TestLedgerOpen:test_Open_shows_page_asked_for()
    self:Open({ page = 3 })

    lu.assertTrue(self:Top("PageLeft", "HalfPageTop.Visible"))
end

function TestLedgerOpen:test_Close_while_opening_closes_at_once_for_script()
    self:Open({ page = 3 })

    local ok = callLedger(self.mock, "first", function(api)
        return api.Close()
    end)
    self.mock.ticks(1)

    lu.assertTrue(ok)
    lu.assertEquals(self.events.close[1].reason, "script")
    lu.assertFalse(self.events.close[1].shown)
end

function TestLedgerOpen:test_Close_while_opening_clears_task_and_container()
    self:Open({ page = 3 })

    callLedger(self.mock, "first", function(api)
        api.Close()
    end)
    self.mock.ticks(1)

    lu.assertEquals(self.game.tasks[#self.game.tasks], "cleared")
    lu.assertNil(self.mock.get("Ledger"))
end

function TestLedgerOpen:test_closes_with_error_when_open_anim_does_not_start()
    self:Open()
    local from = #self.mock.log

    self.mock.clockMs = self.mock.clockMs + 7000
    self.mock.ticks(1)

    lu.assertEquals(self.events.close[1].reason, "error")
    lu.assertStrContains(Fixture.GetLogSince(self.mock, from), "open anim didn't play in time")
end

function TestLedgerOpen:test_IsOpen_returns_false_after_open_anim_fails()
    self:Open()
    self.mock.clockMs = self.mock.clockMs + 7000
    self.mock.ticks(1)

    local open = callLedger(self.mock, "first", function(api)
        return api.IsOpen()
    end)

    lu.assertFalse(open)
end

-- The sheets and sides a spread's two pages are written on
local SIDES <const> = {
    { "RtSpreadTop", "PageLeft" },
    { "RtSpreadTop", "PageRight" },
    { "RtSpreadBottom", "PageLeft" },
    { "RtSpreadBottom", "PageRight" },
}

-- ===================================================================
-- The Mouse
-- ===================================================================

-- Where the right page's second upgrade price lies on each sheet
local UPGRADE_PRICE <const> = "PageRight.FullPage.Upgrade1.Price"

TestLedgerMouse = setmetatable({}, { __index = TestLedgerOpen })

function TestLedgerMouse:setUp()
    TestLedgerOpen.setUp(self)
    self.game.mouse = true
end

--- Marks a price as under the mouse on a sheet, as the UI does, and runs two
--- frames.
---@param sheet string "RtSpreadTop" or "RtSpreadBottom".
---@param path string The price's path under the sheet.
function TestLedgerMouse:Hover(sheet, path)
    self.mock.set(("Ledger.%s.%s.Hovered"):format(sheet, path), true)
    self.mock.ticks(2)
end

--- Clicks the mouse for one frame.
function TestLedgerMouse:Click()
    self.mock.justReleased[hash(self.mock, "INPUT_CURSOR_ACCEPT")] = true
    self.mock.ticks(1)
end

function TestLedgerMouse:test_Open_writes_book_entity_for_render_target()
    self:Open()

    lu.assertEquals(self.mock.get("Ledger.LedgerEntityIndex"), self:FindBook())
end

function TestLedgerMouse:test_Open_adds_Hovered_on_every_price_of_both_sheets()
    self:Open()

    for _, sheet in ipairs({ "RtSpreadTop", "RtSpreadBottom" }) do
        lu.assertFalse(field(self.mock, sheet, "PageRight", "FullPage.Upgrade1.Price.Hovered"))
        lu.assertFalse(field(self.mock, sheet, "PageRight", "FullPage.Restock0.Hovered"))
        lu.assertFalse(field(self.mock, sheet, "PageLeft", "HalfPageTop.Price.Hovered"))
    end
end

function TestLedgerMouse:test_hover_on_bottom_sheet_points_at_price()
    self:OpenAndRead()

    self:Hover("RtSpreadBottom", UPGRADE_PRICE)

    lu.assertEquals(self:LastFocus(), "page2.upgrades.upgrade2")
    lu.assertTrue(self.events.focus[1].mouse)
    lu.assertTrue(self:Top("PageRight", "FullPage.Upgrade1.Price.Highlighted"))
end

function TestLedgerMouse:test_hover_on_top_sheet_points_at_price()
    self:OpenAndRead()

    self:Hover("RtSpreadTop", "PageRight.FullPage.Restock0")

    lu.assertEquals(self:LastFocus(), "page2.upgrades.restock1")
end

function TestLedgerMouse:test_hover_points_once_while_mouse_stays()
    self:OpenAndRead()

    self:Hover("RtSpreadBottom", UPGRADE_PRICE)
    self.mock.ticks(3)

    lu.assertEquals(#self.events.focus, 1)
end

function TestLedgerMouse:test_hover_on_price_that_doesnt_show_is_ignored()
    self:OpenAndRead()

    self:Hover("RtSpreadBottom", "PageRight.FullPage.Upgrade0.Price")

    lu.assertEquals(#self.events.focus, 0)
end

function TestLedgerMouse:test_hover_is_ignored_on_a_controller()
    self:OpenAndRead()
    self.game.mouse = false

    self:Hover("RtSpreadBottom", UPGRADE_PRICE)

    lu.assertEquals(#self.events.focus, 0)
end

function TestLedgerMouse:test_click_picks_price_under_mouse()
    self:OpenAndRead()
    self:Hover("RtSpreadBottom", UPGRADE_PRICE)

    self:Click()

    lu.assertEquals(#self.events.select, 1)
    lu.assertEquals(self.events.select[1].handle.id, "page2.upgrades.upgrade2")
    lu.assertEquals(self.events.select[1].page, 2)
    lu.assertTrue(self.events.select[1].mouse)
end

function TestLedgerMouse:test_click_over_no_price_picks_nothing()
    self:OpenAndRead()

    self:Click()

    lu.assertEquals(#self.events.select, 0)
end

function TestLedgerMouse:test_shows_pointer_and_hand_over_price()
    self:OpenAndRead()
    local frames = self.game.cursorFrames

    self:Hover("RtSpreadBottom", UPGRADE_PRICE)

    lu.assertTrue(self.game.cursorFrames > frames)
    lu.assertEquals(self.game.cursorStyle, 11)
end

TestLedgerTextures = {}

--- Sets the textures and price visibility of every upgrade, restock price and half
--- on pages 1 and 2 as "first", then opens the book on them.
function TestLedgerTextures:setUp()
    self.mock = startLedger()
    callLedger(self.mock, "first", function(api)
        for page = 1, 2 do
            local upgrades = api.GetPage(page):GetUpgrades()
            upgrades:SetRestockDivider("LEDGER_DIVIDER")
            for number = 1, 4 do
                upgrades:GetUpgrade(number):Set({
                    crossOut = "LEDGER_CROSS_OUT",
                    priceCrossOut = "LEDGER_PRICE_CROSS_OUT",
                    priceVisible = false,
                })
                upgrades:GetRestock(number):SetCrossOut("LEDGER_RESTOCK_CROSS_OUT")
            end

            for _, half in ipairs({ "top", "bottom" }) do
                api.GetPage(page):GetHalf(half):Set({
                    priceCrossOut = "LEDGER_HALF_CROSS_OUT",
                    priceVisible = false,
                })
            end
        end

        return api.Open({ coords = self.mock.globals.vector3(10.0, 20.0, 31.066), heading = 90.0 })
    end)
    self.mock.ticks(3)
end

function TestLedgerTextures:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Reads a field on every side of both sheets.
---@param path string The field's path under a side.
---@return table values The four sides' values, in the order of SIDES.
function TestLedgerTextures:ReadSides(path)
    local values = {}
    for index, place in ipairs(SIDES) do
        values[index] = field(self.mock, place[1], place[2], path)
    end

    return values
end

--- Gets a value four times, as ReadSides returns a field written on every side.
---@param value any
---@return table values
local function onEverySide(value)
    return { value, value, value, value }
end

function TestLedgerTextures:test_restockDivider_writes_texture_on_every_side()
    lu.assertEquals(self:ReadSides("FullPage.Texture"), onEverySide(self.mock.joaat("LEDGER_DIVIDER")))
end

function TestLedgerTextures:test_crossOut_writes_every_upgrades_texture()
    local texture = onEverySide(self.mock.joaat("LEDGER_CROSS_OUT"))

    for number = 0, 3 do
        lu.assertEquals(self:ReadSides(("FullPage.Upgrade%d.CrossedOutTexture"):format(number)), texture)
    end
end

function TestLedgerTextures:test_priceCrossOut_writes_every_upgrade_prices_texture()
    local texture = onEverySide(self.mock.joaat("LEDGER_PRICE_CROSS_OUT"))

    for number = 0, 3 do
        lu.assertEquals(self:ReadSides(("FullPage.Upgrade%d.Price.CrossedOutTexture"):format(number)), texture)
    end
end

function TestLedgerTextures:test_priceVisible_hides_every_upgrade_price()
    for number = 0, 3 do
        lu.assertEquals(self:ReadSides(("FullPage.Upgrade%d.Price.Visible"):format(number)), onEverySide(false))
    end
end

function TestLedgerTextures:test_crossOut_writes_every_restock_prices_texture()
    local texture = onEverySide(self.mock.joaat("LEDGER_RESTOCK_CROSS_OUT"))

    for number = 0, 3 do
        lu.assertEquals(self:ReadSides(("FullPage.Restock%d.CrossedOutTexture"):format(number)), texture)
    end
end

function TestLedgerTextures:test_priceCrossOut_writes_both_halves_price_texture()
    local texture = onEverySide(self.mock.joaat("LEDGER_HALF_CROSS_OUT"))

    lu.assertEquals(self:ReadSides("HalfPageTop.Price.CrossedOutTexture"), texture)
    lu.assertEquals(self:ReadSides("HalfPageBottom.Price.CrossedOutTexture"), texture)
end

function TestLedgerTextures:test_priceVisible_hides_both_halves_price()
    lu.assertEquals(self:ReadSides("HalfPageTop.Price.Visible"), onEverySide(false))
    lu.assertEquals(self:ReadSides("HalfPageBottom.Price.Visible"), onEverySide(false))
end

TestLedgerCampMoney = {}

function TestLedgerCampMoney:setUp()
    self.mock = startLedger()
end

function TestLedgerCampMoney:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens the book as "first" and runs three frames.
function TestLedgerCampMoney:Open()
    callLedger(self.mock, "first", function(api)
        return api.Open({ coords = self.mock.globals.vector3(10.0, 20.0, 31.066), heading = 90.0 })
    end)
    self.mock.ticks(3)
end

--- Sets keys of the book's handle as "first".
---@param keys table
---@return boolean ok
function TestLedgerCampMoney:SetBook(keys)
    return callLedger(self.mock, "first", function(api)
        return api.GetBook():Set(keys)
    end)
end

function TestLedgerCampMoney:test_campMoney_writes_cents_when_book_opens()
    self:SetBook({ campMoney = 12.5 })

    self:Open()

    lu.assertEquals(self.mock.get("Ledger.CampMoneyDonated"), 1250)
end

function TestLedgerCampMoney:test_campLevel_writes_level_when_book_opens()
    self:SetBook({ campLevel = "Level 2" })

    self:Open()

    lu.assertEquals(self.mock.get("Ledger.CampMoneyLevel"), "Level 2")
end

function TestLedgerCampMoney:test_campMoney_writes_at_once_while_open()
    self:Open()

    self:SetBook({ campMoney = 3 })

    lu.assertEquals(self.mock.get("Ledger.CampMoneyDonated"), 300)
end

function TestLedgerCampMoney:test_campMoney_writes_nothing_while_closed()
    self:SetBook({ campMoney = 3 })

    lu.assertNil(self.mock.get("Ledger.CampMoneyDonated"))
end

function TestLedgerCampMoney:test_camp_money_and_level_are_empty_by_default()
    self:Open()

    lu.assertEquals(self.mock.get("Ledger.CampMoneyDonated"), 0)
    lu.assertEquals(self.mock.get("Ledger.CampMoneyLevel"), "")
end

function TestLedgerCampMoney:test_campMoney_refuses_negative_amount()
    local ok = self:SetBook({ campMoney = -1 })

    lu.assertFalse(ok)
end

function TestLedgerCampMoney:test_campMoney_goes_back_to_zero_when_owner_stops()
    callLedger(self.mock, "second", function(api)
        return api.GetBook():SetCampMoney(3)
    end)
    self:Open()

    self.mock.stop("second")
    self.mock.ticks(1)

    lu.assertEquals(self.mock.get("Ledger.CampMoneyDonated"), 0)
end

os.exit(lu.LuaUnit.run())
