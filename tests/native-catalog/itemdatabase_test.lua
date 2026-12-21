-- Integration tests for native-catalog's items read from the game's item
-- database, run against the mock with native-shop and a consumer: pictures,
-- brands, names and descriptions as the game's catalog reads them, Read's lines,
-- the page each picture size picks, and the APIs that read an item

local lu = require("luaunit")
local Fixture = require("support.fixture")
local CatalogBook = require("support.catalog")

local GRID <const> = "DynamicCatalogItems.Page_2.Item"
local ROWS <const> = "Translate.Catalogue."

--- Adds the game's items the catalog reads to the item database.
---@param Mock table The mock.
local function addItems(Mock)
    Mock.catalogue.CAT_TIN = {
        label = "Tin",
        description = "Inventory text.",
        dict = "inventory_items",
        texture = "tin",
        textures = {
            { "cat_tin", "ITEM_TEXTURES", "GRID_OF_4_LAYOUT_0" },
            { "cat_tin", "ITEM_TEXTURES", "FULLPAGE_LAYOUT_1" },
        },
        labels = {
            { "Bailey's", "LABEL_TYPE_BRAND" },
            { "Catalog text.", "LABEL_TYPE_CATALOGUEDESC" },
        },
        localisations = { LABEL_TYPE_CATALOGUEDESC = { "Line one.", "Line two." } },
        costs = { COST_SHOP_DEFAULT = { { "CURRENCY_CASH", 125 } } },
    }
    Mock.catalogue.CAT_RIFLE = {
        label = "Rifle",
        dict = "inventory_items",
        texture = "rifle",
        textures = { { "cat_rifle", "ITEM_TEXTURES", "FULLPAGE_LAYOUT_3" } },
    }
    Mock.catalogue.CAT_PLAIN = {
        label = "Plain",
        description = "Only an icon.",
        dict = "inventory_items",
        texture = "plain",
    }
    Mock.catalogue.CAT_MISSING = {
        label = "Missing",
        dict = "inventory_items",
        texture = "missing",
        textures = { { "cat_missing", "ITEM_TEXTURES", "GRID_OF_4_LAYOUT_0" } },
    }
    Mock.missingDicts.cat_missing = true
    Mock.catalogue.CAT_ALT = {
        label = "Long Name",
        labels = { { "Short", "LABEL_TYPE_ALT_NAME" } },
        tags = { Mock.joaat("CI_TAG_ROLE_ALT_NAME") },
        localisations = { LABEL_TYPE_CATALOGUEDESC = { "Only read lines." } },
    }
end

TestCatalogItemDatabase = {}

function TestCatalogItemDatabase:setUp()
    self.mock, self.game = CatalogBook.Start()
    addItems(self.mock)
    self.catalog = CatalogBook.Create(self.mock, {
        id = "game_items",
        sections = {
            {
                id = "grid",
                label = "Grid",
                layout = "grid4",
                items = {
                    { id = "tin", itemDatabase = "CAT_TIN" },
                    { id = "plain", itemDatabase = "CAT_PLAIN" },
                    { id = "alt", itemDatabase = "CAT_ALT" },
                    {
                        id = "own",
                        itemDatabase = "CAT_TIN",
                        description = "Own text.",
                        brand = "Own brand",
                        image = { "own_dict", "own_tex" },
                    },
                    { id = "missing", itemDatabase = "CAT_MISSING" },
                },
            },
            {
                id = "single",
                label = "Single",
                layout = "single1",
                items = { { id = "tin_single", itemDatabase = "CAT_TIN" } },
            },
            {
                id = "auto",
                label = "Auto",
                layout = { "single2", "grid3" },
                items = {
                    { id = "rifle", itemDatabase = "CAT_RIFLE" },
                    { id = "rifle_grid", itemDatabase = "CAT_RIFLE" },
                    { id = "tin_grid3", itemDatabase = "CAT_TIN", label = "Grid Tin" },
                },
            },
        },
    })
    CatalogBook.Open(self.mock, self.catalog)
    self:Turn()
end

function TestCatalogItemDatabase:tearDown()
    Fixture.AssertNoErrors(Fixture.ReleaseMock(self))
end

--- Presses a control as the player.
---@param control string The control.
function TestCatalogItemDatabase:Press(control)
    CatalogBook.Press(self.mock, self.game, control)
end

--- Turns to the next spread and lets it settle.
function TestCatalogItemDatabase:Turn()
    self:Press("INPUT_GAME_MENU_TAB_RIGHT")
    CatalogBook.Settle(self.mock)
end

--- Gets the text a row of the Read overlay shows.
---@param row integer The row's index.
---@return string?
function TestCatalogItemDatabase:ReadRow(row)
    return self.mock.text(self.mock.get(("%stextField%d.text"):format(ROWS, row)))
end

--- Finds the first item slot on a range of pages whose field has a value.
---@param pages integer[] The first and last page.
---@param slots integer The slots a page has.
---@param field string The field to match.
---@param value any The value.
---@return string? path The slot's path, ending in a dot.
function TestCatalogItemDatabase:FindSlot(pages, slots, field, value)
    for page = pages[1], pages[2] do
        for slot = 0, slots - 1 do
            local path = ("DynamicCatalogItems.Page_%d.Item%d."):format(page, slot)
            if self.mock.get(path .. field) == value then return path end
        end
    end

    return nil
end

--- Calls body as the consumer with its NativeShop.
---@param body function Gets NativeShop.
---@return any ... What body returns.
function TestCatalogItemDatabase:CallShop(body)
    return CatalogBook.Call(self.mock, function(_, shop)
        return body(shop)
    end)
end

function TestCatalogItemDatabase:test_grid_item_shows_catalog_picture_for_its_layout()
    lu.assertEquals(self.mock.get(GRID .. "0.TextureDictionary"), "cat_tin")
    lu.assertEquals(self.mock.get(GRID .. "0.TextureName"), "GRID_OF_4_LAYOUT_0")
end

function TestCatalogItemDatabase:test_grid_item_shows_brand_name_and_catalog_description()
    lu.assertEquals(self.mock.get(GRID .. "0.Header"), "Bailey's")
    lu.assertEquals(self.mock.get(GRID .. "0.SubHeader"), "Tin")
    lu.assertEquals(self.mock.get(GRID .. "0.Description"), "Catalog text.")
end

function TestCatalogItemDatabase:test_item_without_catalog_entries_shows_inventory_icon_and_text()
    lu.assertEquals(self.mock.get(GRID .. "1.TextureDictionary"), "inventory_items")
    lu.assertEquals(self.mock.get(GRID .. "1.Description"), "Only an icon.")
    lu.assertEquals(self.mock.get(GRID .. "1.Header"), "")
end

function TestCatalogItemDatabase:test_tagged_item_shows_alternative_name_and_read_lines()
    lu.assertEquals(self.mock.get(GRID .. "2.SubHeader"), "Short")
    lu.assertEquals(self.mock.get(GRID .. "2.Description"), "Only read lines.")
end

function TestCatalogItemDatabase:test_item_own_keys_win_over_game()
    lu.assertEquals(self.mock.get(GRID .. "3.TextureDictionary"), "own_dict")
    lu.assertEquals(self.mock.get(GRID .. "3.Header"), "Own brand")
    lu.assertEquals(self.mock.get(GRID .. "3.Description"), "Own text.")
end

function TestCatalogItemDatabase:test_panel_shows_inventory_description()
    lu.assertEquals(self.mock.get("DynamicCatalogItems.CatalogItemInspection.itemDescription"), "Inventory text.")
end

function TestCatalogItemDatabase:test_catalog_dictionary_that_does_not_load_falls_back_to_icon()
    self.mock.ticks(80)

    local slot = self:FindSlot({ 3, 6 }, 1, "SubHeader", "Missing")

    lu.assertNotNil(slot)
    lu.assertEquals(self.mock.get(slot .. "TextureName"), "missing")
end

function TestCatalogItemDatabase:test_catalog_dictionary_that_loads_later_shows_catalog_picture()
    self.mock.ticks(80)

    self.mock.missingDicts.cat_missing = nil
    self.mock.ticks(80)

    local slot = self:FindSlot({ 3, 6 }, 1, "SubHeader", "Missing")
    lu.assertEquals(self.mock.get(slot .. "TextureName"), "GRID_OF_4_LAYOUT_0")
end

function TestCatalogItemDatabase:test_Close_releases_requested_dictionaries()
    CatalogBook.Close(self.mock, self.catalog)

    lu.assertTrue(self.mock.releasedDicts.inventory_items)
    lu.assertTrue(self.mock.releasedDicts.cat_missing)
end

function TestCatalogItemDatabase:test_Read_shows_brand_price_and_catalog_lines()
    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(self.mock.get(ROWS .. "textField0.text"), "Bailey's")
    lu.assertEquals(self.mock.get(ROWS .. "textField2.text"), "$1.25")
    lu.assertEquals(self:ReadRow(3), "Line one.")
    lu.assertEquals(self:ReadRow(4), "Line two.")
    lu.assertNil(self:ReadRow(5))
end

function TestCatalogItemDatabase:test_Read_shows_item_own_description_over_game_lines()
    self:Press("INPUT_GAME_MENU_RIGHT")
    self:Press("INPUT_GAME_MENU_DOWN")

    self:Press("INPUT_GAME_MENU_OPTION")

    lu.assertEquals(self:ReadRow(3), "Own text.")
end

function TestCatalogItemDatabase:test_single_page_shows_picture_of_its_layout()
    self:Turn()

    local slot = self:FindSlot({ 3, 5 }, 1, "ItemName", "Tin")

    lu.assertNotNil(slot)
    lu.assertEquals(self.mock.get(slot .. "TextureDictionary"), "cat_tin")
    lu.assertEquals(self.mock.get(slot .. "TextureName"), "FULLPAGE_LAYOUT_1")
end

function TestCatalogItemDatabase:test_single_page_follows_item_picture_size()
    self.game.inserted = {}

    self:Turn()

    lu.assertTrue(self.game.inserted.template_type_3)
    lu.assertNil(self.game.inserted.template_type_2)
end

function TestCatalogItemDatabase:test_grid3_slot_shows_quarter_page_picture()
    self:Turn()

    self:Turn()

    local slot = self:FindSlot({ 3, 8 }, 3, "SubHeader", "Grid Tin")
    lu.assertNotNil(slot)
    lu.assertEquals(self.mock.get(slot .. "TextureName"), "GRID_OF_4_LAYOUT_0")
end

function TestCatalogItemDatabase:test_warns_only_for_item_without_picture_for_its_slot()
    self:Turn()

    self:Turn()

    local warned = false
    for _, line in ipairs(self.mock.log) do
        warned = warned or (line:find("rifle_grid", 1, true) ~= nil and line:find("Picture: GRID_OF_4_LAYOUT_0", 1, true) ~= nil)
        lu.assertFalse(line:find("tin_grid3", 1, true) ~= nil and line:find("picture", 1, true) ~= nil, line)
    end
    lu.assertTrue(warned)
end

function TestCatalogItemDatabase:test_GetItemDatabase_reads_brand_lines_and_icon()
    local info = self:CallShop(function(shop)
        return shop.GetItemDatabase("CAT_TIN")
    end)

    lu.assertEquals(info.brand, "Bailey's")
    lu.assertEquals(#info.readLines, 2)
    lu.assertEquals(info.image[2], "tin")
end

function TestCatalogItemDatabase:test_shop_menu_opens_after_GetItemDatabase_reads_icon()
    CatalogBook.Close(self.mock, self.catalog)

    self:CallShop(function(shop)
        shop.GetItemDatabase("CAT_TIN")
        shop.CreateMenu({ id = "tins", title = "Tins", items = { { id = "tin", label = "Tin" } } })
        return shop.Open("tins")
    end)
    self.mock.ticks(40)

    lu.assertEquals(self.mock.player.title(), "Tins")
end

function TestCatalogItemDatabase:test_GetItemDatabase_gives_nil_for_unknown_item()
    local info = self:CallShop(function(shop)
        return shop.GetItemDatabase("NOT_AN_ITEM")
    end)

    lu.assertNil(info)
end

function TestCatalogItemDatabase:test_GetItemPictures_gives_picture_by_layout()
    local pictures = CatalogBook.Call(self.mock, function(api)
        return api.GetItemPictures("CAT_TIN")
    end)

    lu.assertEquals(pictures.single1[2], "FULLPAGE_LAYOUT_1")
end

function TestCatalogItemDatabase:test_GetItemPictures_gives_nil_for_unknown_item()
    local pictures = CatalogBook.Call(self.mock, function(api)
        return api.GetItemPictures("NOT_AN_ITEM")
    end)

    lu.assertNil(pictures)
end

os.exit(lu.LuaUnit.run())
