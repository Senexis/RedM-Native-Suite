-- Integration tests for native-catalog's handheld book, run against the mock
-- with native-shop and a consumer: opening on the index, turning forward and
-- back, focus and Select, section jumps, sub-sections, closing, the game's
-- catalog item, and the owner stopping

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CatalogBook = require("support.catalog")

local INDEX <const> = "DynamicCatalogItems.Page_1.Page.ContentPageItemsData."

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

--- Gets the unsigned hash of the last interaction state the book set.
---@param test table The test class.
---@return integer
local function lastState(test)
    local states = test.game.book.setStates
    return test.mock.u32(states[#states] or 0)
end

--- Gets the unsigned hash of a name.
---@param test table The test class.
---@param name string
---@return integer
local function hash(test, name)
    return test.mock.u32(test.mock.joaat(name))
end

-- ===================================================================
-- Defining
-- ===================================================================

TestCatalogDefine = {}

function TestCatalogDefine:setUp()
    startWheeler(self)
end

function TestCatalogDefine:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogDefine:test_Create_returns_handle_keyed_by_owner()
    local key = self.catalog.key

    lu.assertEquals(key, "reader:wheeler")
end

function TestCatalogDefine:test_Get_reads_title_back()
    local title = CatalogBook.Invoke(self.mock, self.catalog, "Get", "title")

    lu.assertEquals(title, "Wheeler, Rawson & Co.")
end

function TestCatalogDefine:test_stopping_owner_removes_its_catalog()
    self.mock.start("other", { "resources/native-catalog/client/api.lua" })

    self.mock.stop(CatalogBook.READER)

    local found = Fixture.CallApi(self.mock, "other", "NativeCatalog", function(api)
        return api.Get("reader:wheeler")
    end)
    lu.assertNil(found)
end

function TestCatalogDefine:test_Remove_removes_catalog_with_its_handlers()
    CatalogBook.Invoke(self.mock, self.catalog, "Remove")

    local found = CatalogBook.Call(self.mock, function(api)
        return api.Get("reader:wheeler")
    end)
    lu.assertNil(found)
end

-- ===================================================================
-- Opening
-- ===================================================================

TestCatalogOpen = {}

function TestCatalogOpen:setUp()
    startWheeler(self)
end

function TestCatalogOpen:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogOpen:test_Open_returns_ok()
    local ok = CatalogBook.Open(self.mock, self.catalog)

    lu.assertTrue(ok)
end

function TestCatalogOpen:test_shop_menu_does_not_open_over_book()
    CatalogBook.Invoke(self.mock, self.catalog, "Open")

    local opened = CatalogBook.Call(self.mock, function(_, shop)
        return shop.Open("nothing")
    end)

    lu.assertFalse(opened)
end

function TestCatalogOpen:test_Open_starts_interaction_with_unholster_s1()
    CatalogBook.Open(self.mock, self.catalog)

    lu.assertTrue(self.game.book.running)
    lu.assertEquals(self.mock.u32(self.game.book.setStates[1]), hash(self, "MP_CATALOGUE_UNHOLSTER_S1"))
end

function TestCatalogOpen:test_Open_shows_cover_and_index_on_both_sheets()
    CatalogBook.Open(self.mock, self.catalog)

    lu.assertEquals(CatalogBook.GetShownPages(self.mock, self.game), { [0] = 0, 1, 0, 1 })
end

function TestCatalogOpen:test_Open_runs_onOpen()
    CatalogBook.Open(self.mock, self.catalog)

    lu.assertEquals(self.log[1], "open")
end

function TestCatalogOpen:test_index_maps_mouse_at_half_scale()
    CatalogBook.Open(self.mock, self.catalog)

    lu.assertEquals(self.mock.get("Catalog.CatalogPageLayoutScaleY"), 0.5)
end

function TestCatalogOpen:test_pages_render_on_interaction_entity()
    CatalogBook.Open(self.mock, self.catalog)

    lu.assertEquals(self.mock.get("Catalog.CatalogEntityIndex"), 555)
end

function TestCatalogOpen:test_index_lists_sections_with_first_focused()
    CatalogBook.Open(self.mock, self.catalog)

    lu.assertEquals(self.mock.get(INDEX .. "Item0.Text"), "Provisions")
    lu.assertTrue(self.mock.get(INDEX .. "Item0.Selected"))
    lu.assertEquals(self.mock.get(INDEX .. "Item2.Text"), "Sundries")
end

-- ===================================================================
-- Turning Forward
-- ===================================================================

TestCatalogTurnForward = {}

function TestCatalogTurnForward:setUp()
    startWheeler(self)
    CatalogBook.Open(self.mock, self.catalog)
end

function TestCatalogTurnForward:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogTurnForward:test_top_sheet_keeps_index_while_turning()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    self.mock.ticks(2)

    lu.assertEquals(shown(self, 0), 0)
    lu.assertEquals(shown(self, 2), 2)
end

function TestCatalogTurnForward:test_both_sheets_show_target_spread_after_turn()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(CatalogBook.GetShownPages(self.mock, self.game), { [0] = 2, 3, 2, 3 })
    CatalogBook.AssertMirrored(self.mock, self.game)
end

function TestCatalogTurnForward:test_turn_from_index_plays_section_next()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(lastState(self), hash(self, "MP_CATALOGUE_SECT_NEXT_S1_TO_S2"))
end

function TestCatalogTurnForward:test_grid_pages_show_items_with_first_focused()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_2.Item0.SubHeader"), "Can 1")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_2.Item0.ItemPrice"), "$1.50")
    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_2.Item0.IsSelected"))
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_3.Item1.SubHeader"), "Can 6")
end

function TestCatalogTurnForward:test_item_pages_map_mouse_like_index()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.mock.get("Catalog.CatalogPageLayoutOffsetY"), 0.5)
end

function TestCatalogTurnForward:test_turn_runs_onTurn()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[#self.log], "turn:2")
end

function TestCatalogTurnForward:test_turn_releases_index_entry()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)

    lu.assertNil(self.mock.get("DynamicCatalogItems.Page_1"))
end

-- ===================================================================
-- Focus and Select
-- ===================================================================

TestCatalogFocus = {}

function TestCatalogFocus:setUp()
    startWheeler(self)
    CatalogBook.Open(self.mock, self.catalog)
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)
end

function TestCatalogFocus:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogFocus:test_Right_moves_focus_to_next_item()
    press(self, "INPUT_GAME_MENU_RIGHT")

    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_2.Item1.IsSelected"))
    lu.assertFalse(self.mock.get("DynamicCatalogItems.Page_2.Item0.IsSelected"))
end

function TestCatalogFocus:test_Right_crosses_to_right_page()
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_RIGHT")

    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_3.Item0.IsSelected"))
end

function TestCatalogFocus:test_Accept_runs_onSelect_on_focused_item()
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_RIGHT")

    press(self, "INPUT_GAME_MENU_ACCEPT")
    self.mock.ticks(2)

    lu.assertEquals(self.log[#self.log], "select:can5:nil")
end

-- ===================================================================
-- Section Jumps and Turning Back
-- ===================================================================

TestCatalogJump = {}

function TestCatalogJump:setUp()
    startWheeler(self)
    CatalogBook.Open(self.mock, self.catalog)
    press(self, "INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_RIGHT")
    press(self, "INPUT_GAME_MENU_TAB_RIGHT", 40)
    CatalogBook.Settle(self.mock)
end

function TestCatalogJump:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogJump:test_held_turn_jumps_to_next_section()
    lu.assertEquals(shown(self, 0), 4)
end

function TestCatalogJump:test_title_page_shows_section_picture()
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_4.Item0.TextureName"), "header_rifles")
end

function TestCatalogJump:test_single_page_shows_name_price_and_stat()
    local item = "DynamicCatalogItems.Page_5.Item0."

    lu.assertEquals(self.mock.get(item .. "ItemName"), "Rifle")
    lu.assertEquals(self.mock.get(item .. "ItemPriceDollar"), "156")
    lu.assertEquals(self.mock.get(item .. "ItemPriceCents"), "00")
    lu.assertEquals(self.mock.get(item .. "stat0.invertedCurrentStat"), 30)
end

function TestCatalogJump:test_backward_turn_waits_for_prev_page()
    press(self, "INPUT_GAME_MENU_TAB_LEFT")
    self.mock.ticks(3)

    lu.assertEquals(shown(self, 0), 4)
end

function TestCatalogJump:test_backward_turn_mirrors_previous_spread()
    press(self, "INPUT_GAME_MENU_TAB_LEFT")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(shown(self, 0), 2)
    lu.assertEquals(shown(self, 2), 2)
    CatalogBook.AssertMirrored(self.mock, self.game)
end

function TestCatalogJump:test_backward_turn_plays_page_prev()
    press(self, "INPUT_GAME_MENU_TAB_LEFT")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(lastState(self), hash(self, "MP_CATALOGUE_PAGE_PREV_S2"))
end

function TestCatalogJump:test_Back_goes_to_index_with_section_focused()
    press(self, "INPUT_GAME_MENU_TAB_LEFT")
    CatalogBook.Settle(self.mock)

    press(self, "INPUT_GAME_MENU_CANCEL")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(shown(self, 1), 1)
    lu.assertTrue(self.mock.get(INDEX .. "Item0.Selected"))
end

-- ===================================================================
-- Selecting a Section and Closing
-- ===================================================================

TestCatalogIndexSelect = {}

function TestCatalogIndexSelect:setUp()
    startWheeler(self)
    CatalogBook.Open(self.mock, self.catalog)
    press(self, "INPUT_GAME_MENU_DOWN")
    press(self, "INPUT_GAME_MENU_DOWN")
    press(self, "INPUT_GAME_MENU_ACCEPT")
    CatalogBook.Settle(self.mock)
end

function TestCatalogIndexSelect:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

function TestCatalogIndexSelect:test_Accept_on_index_row_turns_to_its_section()
    lu.assertEquals(shown(self, 0), 6)
end

function TestCatalogIndexSelect:test_old_price_shows_game_text()
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_6.Item0.ItemOldPrice"), "WAS 50¢")
end

function TestCatalogIndexSelect:test_price_below_dollar_shows_in_cents()
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_6.Item0.ItemPrice"), "25¢")
end

function TestCatalogIndexSelect:test_held_Back_closes_with_holster_s2()
    press(self, "INPUT_GAME_MENU_CANCEL", 100)
    CatalogBook.Settle(self.mock)

    lu.assertFalse(self.game.book.running)
    lu.assertEquals(lastState(self), hash(self, "MP_CATALOGUE_HOLSTER_S2"))
end

function TestCatalogIndexSelect:test_held_Back_removes_page_tree()
    press(self, "INPUT_GAME_MENU_CANCEL", 100)
    CatalogBook.Settle(self.mock)

    lu.assertNil(self.mock.get("DynamicCatalogItems"))
end

function TestCatalogIndexSelect:test_held_Back_runs_onClose_as_player()
    press(self, "INPUT_GAME_MENU_CANCEL", 100)
    CatalogBook.Settle(self.mock)

    lu.assertEquals(self.log[#self.log], "close:player")
    lu.assertFalse(CatalogBook.IsOpen(self.mock, self.catalog))
end

-- ===================================================================
-- The Game's Catalog Item
-- ===================================================================

TestCatalogHandheldItem = {}

function TestCatalogHandheldItem:setUp()
    startWheeler(self)
    CatalogBook.Invoke(self.mock, self.catalog, "Set", "handheld", true)
    self.mock.ticks(10)
end

function TestCatalogHandheldItem:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Starts the item interaction as the game does when the player takes the
--- catalog out of the satchel, and lets it settle.
function TestCatalogHandheldItem:UseItem()
    self.game.book.running = true
    self.game.PlayState(self.mock.joaat("MP_CATALOGUE_UNHOLSTER_S1"))
    CatalogBook.Settle(self.mock)
end

function TestCatalogHandheldItem:test_nothing_opens_before_item_is_used()
    lu.assertFalse(CatalogBook.IsOpen(self.mock, self.catalog))
end

function TestCatalogHandheldItem:test_using_item_opens_on_index()
    self:UseItem()

    lu.assertTrue(CatalogBook.IsOpen(self.mock, self.catalog))
    lu.assertEquals(shown(self, 1), 1)
end

function TestCatalogHandheldItem:test_using_item_starts_no_interaction_of_its_own()
    self:UseItem()

    lu.assertEquals(#self.game.book.setStates, 1)
end

function TestCatalogHandheldItem:test_Back_closes_it_for_good()
    self:UseItem()

    press(self, "INPUT_GAME_MENU_CANCEL")
    CatalogBook.Settle(self.mock)
    local closed = not CatalogBook.IsOpen(self.mock, self.catalog)
    self.mock.ticks(20)

    lu.assertTrue(closed)
    lu.assertFalse(CatalogBook.IsOpen(self.mock, self.catalog))
end

function TestCatalogHandheldItem:test_stopped_owner_handheld_catalog_no_longer_opens_on_item()
    self.mock.stop(CatalogBook.READER)

    self:UseItem()

    lu.assertEquals(#self.log, 0)
end

function TestCatalogHandheldItem:test_removed_handheld_catalog_no_longer_opens_on_item()
    CatalogBook.Invoke(self.mock, self.catalog, "Remove")

    self:UseItem()

    lu.assertEquals(#self.log, 0)
end

-- ===================================================================
-- Sub-sections
-- ===================================================================

TestCatalogSubSections = {}

function TestCatalogSubSections:setUp()
    self.mock, self.game = CatalogBook.Start()
    self.catalog = CatalogBook.Create(self.mock, {
        id = "nested",
        title = "T",
        sections = {
            {
                id = "clothing",
                label = "Clothing",
                sections = {
                    { id = "hats", label = "Hats", items = { { id = "hat", label = "Hat" } } },
                    {
                        id = "shirts",
                        label = "Shirts",
                        items = { { id = "shirt", label = "Shirt" } },
                    },
                },
            },
            { id = "food2", label = "Food", items = { { id = "bread", label = "Bread" } } },
        },
    })
    CatalogBook.Open(self.mock, self.catalog)
end

function TestCatalogSubSections:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Selects the first section, Clothing, which turns to its sub-index.
function TestCatalogSubSections:SelectClothing()
    press(self, "INPUT_GAME_MENU_ACCEPT")
    CatalogBook.Settle(self.mock)
end

--- Selects Shirts on Clothing's sub-index.
function TestCatalogSubSections:SelectShirts()
    self:SelectClothing()
    press(self, "INPUT_GAME_MENU_DOWN")
    press(self, "INPUT_GAME_MENU_ACCEPT")
    CatalogBook.Settle(self.mock)
end

--- Holds Next for a section jump and lets it settle.
function TestCatalogSubSections:Jump()
    press(self, "INPUT_GAME_MENU_TAB_RIGHT", 40)
    CatalogBook.Settle(self.mock)
end

function TestCatalogSubSections:test_main_index_lists_top_sections_only()
    lu.assertEquals(self.mock.get(INDEX .. "Item0.Text"), "Clothing")
    lu.assertEquals(self.mock.get(INDEX .. "Item1.Text"), "Food")
    lu.assertNil(self.mock.get(INDEX .. "Item2.Text"))
end

function TestCatalogSubSections:test_section_with_sub_sections_turns_to_sub_index()
    self:SelectClothing()

    lu.assertEquals(shown(self, 1), 3)
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_3.Page.PageHeader"), "T - Clothing")
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_3.Page.ContentPageItemsData.Item1.Text"), "Shirts")
end

function TestCatalogSubSections:test_sub_index_maps_mouse_like_index()
    self:SelectClothing()

    lu.assertEquals(self.mock.get("Catalog.CatalogPageLayoutScaleY"), 0.5)
end

function TestCatalogSubSections:test_sub_index_focuses_first_sub_section()
    self:SelectClothing()

    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_3.Page.ContentPageItemsData.Item0.Selected"))
end

function TestCatalogSubSections:test_sub_section_turns_to_its_page_with_its_header()
    self:SelectShirts()

    lu.assertEquals(shown(self, 1), 5)
    lu.assertEquals(self.mock.get("DynamicCatalogItems.Page_5.Page.PageHeader"), "T - Shirts")
end

function TestCatalogSubSections:test_Back_from_sub_section_goes_to_sub_index()
    self:SelectShirts()

    press(self, "INPUT_GAME_MENU_CANCEL")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(shown(self, 1), 3)
    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_3.Page.ContentPageItemsData.Item1.Selected"))
end

function TestCatalogSubSections:test_Back_from_sub_index_goes_to_main_index()
    self:SelectShirts()
    press(self, "INPUT_GAME_MENU_CANCEL")
    CatalogBook.Settle(self.mock)

    press(self, "INPUT_GAME_MENU_CANCEL")
    CatalogBook.Settle(self.mock)

    lu.assertEquals(shown(self, 1), 1)
    lu.assertTrue(self.mock.get(INDEX .. "Item0.Selected"))
end

function TestCatalogSubSections:test_held_turn_jumps_to_section()
    self:Jump()

    lu.assertEquals(shown(self, 0), 2)
end

function TestCatalogSubSections:test_held_turn_jumps_to_first_sub_section()
    self:Jump()

    self:Jump()

    lu.assertEquals(shown(self, 0), 4)
end

function TestCatalogSubSections:test_held_turn_skips_sub_section_sharing_spread()
    self:Jump()
    self:Jump()

    self:Jump()

    lu.assertEquals(shown(self, 0), 6)
end

function TestCatalogSubSections:test_Remove_after_close_removes_catalog()
    CatalogBook.Close(self.mock, self.catalog)

    CatalogBook.Invoke(self.mock, self.catalog, "Remove")

    local found = CatalogBook.Call(self.mock, function(api)
        return api.Get("reader:nested")
    end)
    lu.assertNil(found)
end

os.exit(lu.LuaUnit.run())
