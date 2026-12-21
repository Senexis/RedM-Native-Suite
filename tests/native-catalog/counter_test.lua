-- Integration tests for native-catalog's counter book, run against the mock
-- with native-shop and a consumer: what it needs to open, the book, scenes,
-- camera, light and sound it sets up, turning by its scene's playlists, Zoom,
-- closing, and a shopkeeper's scenario

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CatalogBook = require("support.catalog")
local Catalog = require("mocks.catalog")

-- The counter camera's field of view at rest, and how close a zoom must come
local REST_FOV <const> = 44.0
local FOV_MARGIN <const> = 0.5

--- Starts the mock with the Wheeler catalog on a test.
---@param test table The test class.
local function startWheeler(test)
    test.mock, test.game = CatalogBook.Start()
    test.log = {}
    test.catalog = CatalogBook.CreateWheeler(test.mock, test.log)
end

--- Presses a control as the player.
---@param test table The test class.
---@param control string The control.
---@param frames integer? The frames to hold it.
local function press(test, control, frames)
    CatalogBook.Press(test.mock, test.game, control, frames)
end

--- Gets the page a layer of the book shows.
---@param test table The test class.
---@param layer integer 0 top left, 1 top right, 2 bottom left, 3 bottom right.
---@return integer?
local function shown(test, layer)
    return CatalogBook.GetShownPages(test.mock, test.game)[layer]
end

-- ===================================================================
-- What It Needs
-- ===================================================================

TestCounterNeeds = {}

function TestCounterNeeds:setUp()
    startWheeler(self)
end

function TestCounterNeeds:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCounterNeeds:test_no_place_and_no_shopkeeper_is_no_book()
    local ok, failure = CatalogBook.Invoke(self.mock, self.catalog, "Open", { mode = "counter" })

    lu.assertFalse(ok)
    lu.assertEquals(failure, "no book")
end

function TestCounterNeeds:test_shopkeeper_in_no_scenario_is_no_book()
    local ok, failure = CatalogBook.Invoke(self.mock, self.catalog, "Open", {
        mode = "counter",
        shopkeeper = Catalog.KEEPER,
    })

    lu.assertFalse(ok)
    lu.assertEquals(failure, "no book")
end

function TestCounterNeeds:test_unknown_mode_is_bad_mode()
    local ok, failure = CatalogBook.Invoke(self.mock, self.catalog, "Open", { mode = "shelf" })

    lu.assertFalse(ok)
    lu.assertEquals(failure, "bad mode")
end

-- ===================================================================
-- Opening at a Place
-- ===================================================================

TestCounterOpen = {}

function TestCounterOpen:setUp()
    startWheeler(self)
    self.ok = CatalogBook.Invoke(self.mock, self.catalog, "Open", {
        mode = "counter",
        at = CatalogBook.PLACE,
    })
    self.game.grouped.count = 0
    self.mock.ticks(4)
end

function TestCounterOpen:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCounterOpen:test_Open_returns_ok()
    lu.assertTrue(self.ok)
end

function TestCounterOpen:test_book_is_not_read_while_player_walks_up()
    lu.assertNotEquals(self.log[1], "open")
    lu.assertFalse(self.game.counter.rendering)
    lu.assertNil(self.game.counter.timecycle)
end

function TestCounterOpen:test_store_book_is_laid_at_place_and_shown()
    CatalogBook.Settle(self.mock)

    local counter = self.game.counter
    local object = counter.objects[counter.nextObject]
    lu.assertEquals(self.mock.u32(object.model), self.mock.u32(self.mock.joaat("MP001_S_MP_CATALOGUE01X_STORE")))
    lu.assertEquals(object.x, 10.0)
    lu.assertTrue(counter.visible[counter.nextObject])
end

function TestCounterOpen:test_pages_and_stamps_render_on_store_book()
    CatalogBook.Settle(self.mock)

    local counter = self.game.counter
    lu.assertEquals(self.mock.get("Catalog.CatalogEntityIndex"), counter.nextObject)
    lu.assertEquals(self.mock.u32(counter.linked), self.mock.u32(self.mock.joaat("MP001_S_MP_CATALOGUE01X_STORE")))
end

function TestCounterOpen:test_flow_enters_counter_entry()
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.game.counter.entries[1], self.mock.u32(self.mock.joaat("DEFAULT_MP_CATALOG")))
end

function TestCounterOpen:test_player_scene_holds_book_and_player()
    CatalogBook.Settle(self.mock)

    local scene = CatalogBook.GetPlayerScene(self.game)
    lu.assertEquals(scene.dict, "script@ambient@shop@CATALOG_PLAYER")
    lu.assertEquals(scene.entities.CATALOG, self.game.counter.nextObject)
    lu.assertEquals(scene.entities.player, 1)
    lu.assertEquals(scene.entered, "player:PBL_ENTER")
    lu.assertTrue(scene.bools.CAM_BOOL)
end

function TestCounterOpen:test_lightrig_scene_follows_player_scene()
    CatalogBook.Settle(self.mock)

    local counter = self.game.counter
    lu.assertEquals(counter.scenes[counter.nextScene].dict, "lightrig@catalogue_generic")
end

function TestCounterOpen:test_scene_walks_player_in_on_floor_under_book()
    CatalogBook.Settle(self.mock)

    local origin = self.game.origins[self.game.counter.nextScene - 1]
    lu.assertEquals(#self.game.counter.teleports, 0)
    lu.assertEquals(origin.x, 10.0)
    lu.assertEquals(origin.z, -1.0)
end

function TestCounterOpen:test_counter_prompts_are_in_no_group()
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.game.grouped.count, 0)
end

function TestCounterOpen:test_sound_light_and_camera_set_up()
    CatalogBook.Settle(self.mock)

    local counter = self.game.counter
    lu.assertEquals(counter.audio, "catalogue@shop_scenes")
    lu.assertEquals(counter.timecycle, "INT_Catalogue_Exposure")
    lu.assertTrue(counter.rendering)
    lu.assertEquals(counter.fov, REST_FOV)
end

function TestCounterOpen:test_Open_runs_onOpen_on_mirrored_index()
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[1], "open")
    CatalogBook.AssertMirrored(self.mock, self.game)
end

function TestCounterOpen:test_Zoom_prompt_shows_held_indefinitely()
    CatalogBook.Settle(self.mock)

    local zoom = CatalogBook.FindZoomPrompt(self.mock)
    lu.assertTrue(zoom.visible)
    lu.assertEquals(zoom.mode, "indefinite")
end

function TestCounterOpen:test_holding_Zoom_narrows_view()
    CatalogBook.Settle(self.mock)

    self.game.counter.zoom = 1.0
    self.mock.ticks(20)

    lu.assertTrue(self.game.counter.fov < 23.0, tostring(self.game.counter.fov))
end

function TestCounterOpen:test_letting_go_of_Zoom_widens_view_again()
    CatalogBook.Settle(self.mock)
    self.game.counter.zoom = 1.0
    self.mock.ticks(20)

    self.game.counter.zoom = 0.0
    self.mock.ticks(30)

    lu.assertAlmostEquals(self.game.counter.fov, REST_FOV, FOV_MARGIN)
end

-- ===================================================================
-- Turning
-- ===================================================================

TestCounterTurn = {}

function TestCounterTurn:setUp()
    startWheeler(self)
    CatalogBook.Open(self.mock, self.catalog, { mode = "counter", at = CatalogBook.PLACE })
    self.scene = CatalogBook.GetPlayerScene(self.game)
end

function TestCounterTurn:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Turns a number of times one way, letting each turn settle.
---@param control string The control.
---@param times integer The turns.
function TestCounterTurn:Turn(control, times)
    for _ = 1, times do
        press(self, control)
        CatalogBook.Settle(self.mock)
    end
end

function TestCounterTurn:test_index_to_section_plays_its_playlist_turning_top_sheet()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    self.mock.ticks(1)

    lu.assertEquals(self.scene.playlist, "PBL_INDEX_2_SECTION")
    lu.assertEquals(shown(self, 0), 2)
    lu.assertEquals(shown(self, 2), 0)
end

function TestCounterTurn:test_Zoom_prompt_hides_during_turn()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    self.mock.ticks(1)

    lu.assertFalse(CatalogBook.FindZoomPrompt(self.mock).visible)
end

function TestCounterTurn:test_turn_settles_mirrored_with_onTurn_and_Zoom_back()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 1)

    lu.assertEquals(shown(self, 0), 2)
    CatalogBook.AssertMirrored(self.mock, self.game)
    lu.assertEquals(self.log[#self.log], "turn:2")
    lu.assertTrue(CatalogBook.FindZoomPrompt(self.mock).visible)
end

function TestCounterTurn:test_forward_turn_plays_flip_and_shifts_bottom_sheet_at_once()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 1)

    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    local playlist = self.scene.playlist
    self.mock.ticks(1)

    lu.assertEquals(playlist, "PBL_FLIP_L1")
    lu.assertEquals(shown(self, 2), 4)
end

function TestCounterTurn:test_backward_turn_plays_flip_and_shifts_top_sheet_at_once()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 2)

    press(self, "INPUT_GAME_MENU_TAB_LEFT")
    local playlist = self.scene.playlist
    self.mock.ticks(1)

    lu.assertEquals(playlist, "PBL_FLIP_R1")
    lu.assertEquals(shown(self, 0), 2)
end

function TestCounterTurn:test_backward_turn_settles_mirrored()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 2)

    self:Turn("INPUT_GAME_MENU_TAB_LEFT", 1)

    CatalogBook.AssertMirrored(self.mock, self.game)
end

function TestCounterTurn:test_holding_Zoom_on_item_page_narrows_view()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 1)

    self.game.counter.zoom = 1.0
    self.mock.ticks(20)

    lu.assertTrue(self.game.counter.fov < 23.0, tostring(self.game.counter.fov))
end

function TestCounterTurn:test_late_scene_keeps_pages_until_it_leaves_its_rest()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 1)
    self.game.counter.lateFrames = 10

    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    self.mock.ticks(5)
    local waiting = shown(self, 0)
    CatalogBook.Settle(self.mock)

    lu.assertEquals(waiting, 2)
    lu.assertEquals(shown(self, 0), 4)
end

function TestCounterTurn:test_same_playlist_twice_starts_again()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 2)
    self.game.counter.lateFrames = 10

    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    self.mock.ticks(5)
    local waiting = shown(self, 0)
    CatalogBook.Settle(self.mock)

    lu.assertEquals(waiting, 4)
    lu.assertEquals(shown(self, 0), 6)
end

function TestCounterTurn:test_turning_back_to_index_plays_section_to_index()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 3)

    self:Turn("INPUT_GAME_MENU_TAB_LEFT", 3)

    lu.assertEquals(self.scene.playlist, "PBL_SECTION_2_INDEX")
    lu.assertEquals(shown(self, 0), 0)
end

function TestCounterTurn:test_book_turns_from_index_again()
    self:Turn("INPUT_GAME_MENU_TAB_RIGHT", 3)
    self:Turn("INPUT_GAME_MENU_TAB_LEFT", 3)

    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    local playlist = self.scene.playlist
    CatalogBook.Settle(self.mock)

    lu.assertEquals(playlist, "PBL_INDEX_2_SECTION")
    lu.assertEquals(shown(self, 0), 2)
end

-- ===================================================================
-- Closing
-- ===================================================================

TestCounterClose = {}

function TestCounterClose:setUp()
    startWheeler(self)
    CatalogBook.Open(self.mock, self.catalog, { mode = "counter", at = CatalogBook.PLACE })
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)
    self.scene = CatalogBook.GetPlayerScene(self.game)
    self.lightrig = self.game.counter.scenes[self.game.counter.nextScene]
    self.book = self.game.counter.nextObject
    CatalogBook.Invoke(self.mock, self.catalog, "Close")
    self.mock.ticks(14)
end

function TestCounterClose:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCounterClose:test_closes_from_section_with_its_playlist()
    lu.assertEquals(self.scene.playlist, "PBL_EXIT_SECTION")
end

function TestCounterClose:test_CAM_BOOL_goes_off_late_in_close()
    lu.assertFalse(self.scene.bools.CAM_BOOL)
end

function TestCounterClose:test_Close_runs_onClose_as_script()
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[#self.log], "close:script")
end

function TestCounterClose:test_book_and_scenes_are_removed()
    CatalogBook.Settle(self.mock)

    lu.assertTrue(self.game.counter.objects[self.book].deleted)
    lu.assertTrue(self.scene.deleted)
    lu.assertTrue(self.lightrig.deleted)
end

function TestCounterClose:test_camera_light_and_sound_are_put_back()
    CatalogBook.Settle(self.mock)

    local counter = self.game.counter
    lu.assertTrue(counter.cams[#counter.cams].destroyed)
    lu.assertFalse(counter.rendering)
    lu.assertNil(counter.timecycle)
    lu.assertFalse(counter.audio)
end

function TestCounterClose:test_player_stays_where_exit_anim_leaves_them()
    CatalogBook.Settle(self.mock)

    lu.assertEquals(#self.game.counter.teleports, 0)
end

function TestCounterClose:test_Zoom_prompt_is_removed()
    CatalogBook.Settle(self.mock)

    lu.assertNil(CatalogBook.FindZoomPrompt(self.mock))
end

-- ===================================================================
-- A Shopkeeper's Scenario
-- ===================================================================

TestCounterShopkeeper = {}

function TestCounterShopkeeper:setUp()
    startWheeler(self)
    self.game.counter.keeperPoint = 42
    self.ok = CatalogBook.Open(self.mock, self.catalog, {
        mode = "counter",
        shopkeeper = Catalog.KEEPER,
        section = "misc",
    })
    self.scene = CatalogBook.GetPlayerScene(self.game)
end

function TestCounterShopkeeper:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Holds Back to close the book and lets it settle.
function TestCounterShopkeeper:HoldBack()
    press(self, "INPUT_GAME_MENU_CANCEL", 100)
    CatalogBook.Settle(self.mock)
end

function TestCounterShopkeeper:test_Open_returns_ok_and_runs_onOpen()
    lu.assertTrue(self.ok)
    lu.assertEquals(self.log[1], "open")
end

function TestCounterShopkeeper:test_opens_at_section_with_shopkeeper_in_scene()
    lu.assertEquals(self.scene.entered, "player:PBL_ENTER_SECTION")
    lu.assertEquals(self.scene.entities.SHOPKEEPER, Catalog.KEEPER)
end

function TestCounterShopkeeper:test_scenario_book_hides_under_detailed_one()
    lu.assertFalse(self.game.counter.visible[Catalog.PROP])
end

function TestCounterShopkeeper:test_scenario_book_stays_hidden_when_scenario_shows_it()
    self.game.counter.visible[Catalog.PROP] = true

    self.mock.ticks(1)

    lu.assertFalse(self.game.counter.visible[Catalog.PROP])
end

function TestCounterShopkeeper:test_held_Back_closes_and_shows_scenario_book_again()
    self:HoldBack()

    lu.assertEquals(self.log[#self.log], "close:player")
    lu.assertTrue(self.game.counter.visible[Catalog.PROP])
end

function TestCounterShopkeeper:test_handheld_book_opens_after_counter_one()
    self:HoldBack()
    self.game.counter.keeperPoint = nil
    self.game.book.setStates = {}

    CatalogBook.Open(self.mock, self.catalog)

    local first = self.game.book.setStates[1] or 0
    lu.assertEquals(self.mock.u32(first), self.mock.u32(self.mock.joaat("MP_CATALOGUE_UNHOLSTER_S1")))
end

os.exit(lu.LuaUnit.run())
