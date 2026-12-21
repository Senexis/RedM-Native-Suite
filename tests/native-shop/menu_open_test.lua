-- Integration tests for opening a native-shop menu, run against the mock: the
-- rows, header, details and prompts it shows, selecting a row, moving into a
-- submenu and back, options rows, and a menu with no rows

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Hashes = require("mocks.hashes")
local Shop = require("support.native_shop")

TestShopHashes = {}

function TestShopHashes.test_NEW_PAGE_hashes_as_the_game_does()
    lu.assertEquals(Hashes.U32(Hashes.Joaat("NEW_PAGE")), 0x8445624D)
end

function TestShopHashes.test_GENERIC_SHOP_UI_EXIT_hashes_as_the_game_does()
    lu.assertEquals(Hashes.U32(Hashes.Joaat("GENERIC_SHOP_UI_EXIT")), 0x4C999AAD)
end

TestMenuOpen = {}

function TestMenuOpen:setUp()
    self.mock = Shop.Start()
    self.log = {}
    self.store = Shop.CreateStore(self.mock, self.log)
    self.opened = Shop.Call(self.mock, function()
        return self.store:Open()
    end)
    self.openRightAfter = Shop.IsOpen(self.mock)
    Shop.Settle(self.mock)
end

function TestMenuOpen:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestMenuOpen:test_Open_returns_true()
    lu.assertTrue(self.opened)
end

function TestMenuOpen:test_IsOpen_is_true_right_after_Open()
    lu.assertTrue(self.openRightAfter)
end

function TestMenuOpen:test_description_scene_uses_its_scene_key()
    lu.assertEquals(self.mock.shopApp.scene, "ITEM_LIST_DESCRIPTION")
end

function TestMenuOpen:test_title_shows()
    lu.assertEquals(self.mock.player.title(), "General Store")
end

function TestMenuOpen:test_subtitle_shows()
    lu.assertEquals(self.mock.player.subtitle(), "Valentine")
end

function TestMenuOpen:test_rows_show_their_labels()
    lu.assertEquals(self.mock.player.rowLabel(0), "Canned Beans")
    lu.assertEquals(self.mock.player.rowLabel(2), "Leave")
end

function TestMenuOpen:test_collection_has_a_row_per_item()
    lu.assertEquals(self.mock.shopApp.size, 3)
end

function TestMenuOpen:test_focused_row_shows_its_description()
    lu.assertEquals(self.mock.text(self.mock.get("GenericShop.Scene.ItemDescription.Text")), "Restores a little health.")
    lu.assertTrue(self.mock.get("GenericShop.Scene.ItemDescription.Visible"))
end

function TestMenuOpen:test_cash_price_shows_in_cents()
    lu.assertEquals(self.mock.get("GenericShop.Scene.price_details.purchasePrice"), 75)
    lu.assertTrue(self.mock.get("GenericShop.Scene.price_details.visible"))
end

function TestMenuOpen:test_price_without_a_label_gets_the_games()
    lu.assertEquals(self.mock.get("GenericShop.Scene.price_details.purchaseLabel"), "Price")
end

function TestMenuOpen:test_footer_shows()
    lu.assertTrue(self.mock.get("GenericShop.Scene.FooterVisible"))
end

function TestMenuOpen:test_Select_prompt_shows()
    lu.assertEquals(self.mock.player.prompt("select").label, "Select")
end

function TestMenuOpen:test_back_prompt_reads_Exit_on_the_first_menu()
    lu.assertEquals(self.mock.player.prompt("back").label, "Exit")
end

function TestMenuOpen:test_Adjust_and_Modify_hide_without_their_rows()
    lu.assertNil(self.mock.player.prompt("adjust"))
    lu.assertNil(self.mock.player.prompt("modify"))
end

TestMenuSelect = {}

function TestMenuSelect:setUp()
    self.mock = Shop.Start()
    self.log = {}
    self.store = Shop.CreateStore(self.mock, self.log)
    Shop.Call(self.mock, function()
        self.store:Open()
    end)
    Shop.Settle(self.mock)
    self.mock.player.press("select")
    Shop.Settle(self.mock)
end

function TestMenuSelect:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestMenuSelect:test_onSelect_gets_the_item_data_and_index()
    lu.assertEquals(self.log.select, { item = "beans", data = 12, index = 1 })
end

function TestMenuSelect:test_Update_in_onSelect_changes_the_label_live()
    lu.assertEquals(self.mock.player.rowLabel(0), "Canned Beans (bought)")
end

function TestMenuSelect:test_Update_in_onSelect_shows_the_price_text_live()
    lu.assertEquals(self.mock.get("GenericShop.Scene.price_details.rightPriceRawText"), "Owned")
    lu.assertTrue(self.mock.get("GenericShop.Scene.price_details.rightPriceTextVisible"))
end

function TestMenuSelect:test_text_price_without_a_label_gets_the_games()
    lu.assertEquals(self.mock.get("GenericShop.Scene.price_details.purchaseLabel"), "Price")
end

TestMenuNavigation = {}

function TestMenuNavigation:setUp()
    self.mock = Shop.Start()
    self.log = {}
    self.store = Shop.CreateStore(self.mock, self.log)
    Shop.Call(self.mock, function()
        self.store:Open()
    end)
    Shop.Settle(self.mock)
    self.mock.player.down()
    Shop.Settle(self.mock)
end

function TestMenuNavigation:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Selects the focused Tools row and waits for its menu.
function TestMenuNavigation:EnterTools()
    self.mock.player.press("select")
    Shop.Settle(self.mock, 8)
end

function TestMenuNavigation:test_row_without_a_description_hides_it()
    lu.assertFalse(self.mock.get("GenericShop.Scene.ItemDescription.Visible"))
end

function TestMenuNavigation:test_row_that_opens_a_menu_shows_it()
    self:EnterTools()

    lu.assertEquals(self.mock.shopApp.scene, "MENU_LIST")
    lu.assertEquals(self.mock.player.title(), "Tools")
end

function TestMenuNavigation:test_back_prompt_reads_Back_in_a_submenu()
    self:EnterTools()

    lu.assertEquals(self.mock.player.prompt("back").label, "Back")
end

function TestMenuNavigation:test_Adjust_shows_for_an_options_row()
    self:EnterTools()

    lu.assertEquals(self.mock.player.prompt("adjust").label, "Adjust")
end

function TestMenuNavigation:test_options_row_shows_a_stepper_with_its_value()
    self:EnterTools()

    lu.assertTrue(self.mock.player.row(0).uiItemStepperVisible)
    lu.assertEquals(self.mock.text(self.mock.player.row(0).uiItemStepperText), "Medium")
end

function TestMenuNavigation:test_adjust_moves_the_option()
    self:EnterTools()

    self.mock.player.adjust(1)
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.text(self.mock.player.row(0).uiItemStepperText), "Large")
end

function TestMenuNavigation:test_onChange_gets_value_previous_and_option()
    self:EnterTools()

    self.mock.player.adjust(1)
    Shop.Settle(self.mock)

    lu.assertEquals(self.log.change, { value = 3, previous = 2, option = "Large" })
end

function TestMenuNavigation:test_options_wrap_past_the_last()
    self:EnterTools()
    self.mock.player.adjust(1)
    Shop.Settle(self.mock)

    self.mock.player.adjust(1)
    Shop.Settle(self.mock)

    lu.assertEquals(self.mock.text(self.mock.player.row(0).uiItemStepperText), "Small")
end

function TestMenuNavigation:test_back_returns_to_the_parent_focused_on_its_row()
    self:EnterTools()

    self.mock.player.back()
    Shop.Settle(self.mock, 8)

    lu.assertEquals(self.mock.player.title(), "General Store")
    lu.assertEquals(self.mock.shopApp.focus, 1)
end

function TestMenuNavigation:test_back_on_the_first_menu_closes()
    self:EnterTools()
    self.mock.player.back()
    Shop.Settle(self.mock, 8)

    self.mock.player.back()
    Shop.Settle(self.mock, 4)

    lu.assertFalse(Shop.IsOpen(self.mock))
end

TestEmptyMenu = {}

function TestEmptyMenu:setUp()
    self.mock = Shop.Start()
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "empty_target",
            title = "Empty",
            subtitle = "Nothing",
            items = function()
                return {}
            end,
        })
        api.CreateMenu({
            id = "empty_from",
            title = "From",
            subtitle = "Rows",
            items = { { id = "go", label = "Go", tooltip = "Go", opens = "empty_target" } },
        }):Open()
    end)
    Shop.Settle(self.mock)
    self.mock.player.press("select")
    Shop.Settle(self.mock, 8)
end

function TestEmptyMenu:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestEmptyMenu:test_row_opening_an_empty_menu_stays_on_its_menu()
    lu.assertEquals(self.mock.player.title(), "From")
end

function TestEmptyMenu:test_empty_menu_is_logged()
    lu.assertTrue(Shop.HasLog(self.mock, "has no rows to show"))
end

function TestEmptyMenu:test_Back_still_closes_from_the_first_menu()
    self.mock.player.back()
    Shop.Settle(self.mock, 4)

    lu.assertFalse(Shop.IsOpen(self.mock))
end

os.exit(lu.LuaUnit.run())
