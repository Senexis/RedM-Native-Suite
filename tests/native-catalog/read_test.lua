-- Integration tests for native-catalog's Read, run against the mock with
-- native-shop, native-translate and a consumer: the translation overlay's rows
-- for an item, input while it is open, closing it, and items that hide Read or
-- give their own lines

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CatalogBook = require("support.catalog")

local ROWS <const> = "Translate.Catalogue."

TestCatalogRead = {}

function TestCatalogRead:setUp()
    self.mock, self.game = CatalogBook.Start()
    self.catalog = CatalogBook.Create(self.mock, {
        id = "readable",
        sections = {
            {
                id = "goods",
                label = "Goods",
                items = {
                    {
                        id = "a",
                        label = "Beans",
                        brand = "Bailey's",
                        price = { cash = 2 },
                        description = "Hearty.~n~Lasts a week.",
                    },
                    { id = "b", label = "Quiet", read = false },
                    { id = "c", label = "Own", read = { "One", "Two" } },
                },
            },
        },
    })
    CatalogBook.Open(self.mock, self.catalog)
    self:Press("INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)
end

function TestCatalogRead:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Presses a control as the player.
---@param control string The control.
function TestCatalogRead:Press(control)
    CatalogBook.Press(self.mock, self.game, control)
end

--- Gets the text a row of the overlay shows.
---@param row integer The row's index.
---@return string?
function TestCatalogRead:ReadRow(row)
    return self.mock.text(self.mock.get(("%stextField%d.text"):format(ROWS, row)))
end

function TestCatalogRead:test_Read_launches_overlay_at_catalog_entry()
    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(self.game.overlay.launches, 1)
    lu.assertEquals(self.game.overlay.entry, self.mock.joaat("CATALOGUE"))
end

function TestCatalogRead:test_Read_shows_brand_name_and_price_rows()
    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(self.mock.get(ROWS .. "textField0.text"), "Bailey's")
    lu.assertEquals(self:ReadRow(1), "Beans")
    lu.assertTrue(self.mock.get(ROWS .. "divider1.isVisible"))
    lu.assertEquals(self.mock.get(ROWS .. "textField2.text"), "$2.00")
end

function TestCatalogRead:test_Read_shows_one_row_per_description_line()
    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(self:ReadRow(3), "Hearty.")
    lu.assertEquals(self:ReadRow(4), "Lasts a week.")
    lu.assertNil(self:ReadRow(5))
end

function TestCatalogRead:test_book_takes_no_input_while_overlay_open()
    self:Press("INPUT_GAME_MENU_OPTION")

    self:Press("INPUT_GAME_MENU_RIGHT")

    lu.assertTrue(self.mock.get("DynamicCatalogItems.Page_2.Item0.IsSelected"))
end

function TestCatalogRead:test_Back_closes_overlay_with_Back_sound()
    self:Press("INPUT_GAME_MENU_OPTION")
    self.game.sounds = {}

    self:Press("INPUT_GAME_MENU_CANCEL")
    local running = self.game.overlay.running
    self.mock.ticks(2)

    lu.assertFalse(running)
    lu.assertEquals(table.concat(self.game.sounds, ","), "BACK@HUD_SHOP_SOUNDSET")
    lu.assertNil(self.mock.get("Translate"))
end

function TestCatalogRead:test_read_false_hides_Read()
    self:Press("INPUT_GAME_MENU_RIGHT")

    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(self.game.overlay.launches, 0)
end

function TestCatalogRead:test_read_lines_replace_description_and_no_price_no_row()
    self:Press("INPUT_GAME_MENU_DOWN")

    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(self:ReadRow(1), "Own")
    lu.assertNil(self.mock.get(ROWS .. "textField2"))
    lu.assertEquals(self:ReadRow(3), "One")
end

function TestCatalogRead:test_closing_book_closes_overlay()
    self:Press("INPUT_GAME_MENU_OPTION")

    CatalogBook.Close(self.mock, self.catalog)

    lu.assertFalse(self.game.overlay.running)
end

os.exit(lu.LuaUnit.run())
