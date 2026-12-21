-- Integration tests for native-shop's images and their texture dictionaries,
-- run against the mock: an image drawn once its dictionary loads, and a menu
-- that waits for its images' dictionaries before it shows

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

--- Makes the mock's dictionaries load only when a table names them.
---@param Mock table The mock.
---@param loaded table<string, boolean> The loaded dictionaries, by name.
local function useLoadedDicts(Mock, loaded)
    Mock.globals.HasStreamedTxdLoaded = function(dict)
        return loaded[dict] == true
    end
end

TestImageWaitsForDictionary = {}

function TestImageWaitsForDictionary:setUp()
    self.mock = Shop.Start()
    self.loaded = { generic_textures = true, menu_textures = true }
    useLoadedDicts(self.mock, self.loaded)
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "stamps",
            title = "Stamps",
            scene = "grid",
            items = {
                {
                    id = "tile",
                    label = "Tile",
                    style = "tile",
                    rightImage = { "elements_stamps_text_en", "stamp_owned" },
                },
            },
        }):Open()
    end)
    -- The shop waits up to a second for the dictionary, then opens without it
    Shop.Settle(self.mock, 80)
end

function TestImageWaitsForDictionary:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

function TestImageWaitsForDictionary:test_image_is_not_drawn_while_its_dictionary_loads()
    lu.assertFalse(self.mock.player.row(0).rightImageVisible)
end

function TestImageWaitsForDictionary:test_image_is_drawn_once_its_dictionary_loads()
    self.loaded.elements_stamps_text_en = true
    Shop.Settle(self.mock, 2)

    lu.assertTrue(self.mock.player.row(0).rightImageVisible)
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(0).rightImageTexture, "stamp_owned"))
end

TestMenuWaitsForDictionaries = {}

function TestMenuWaitsForDictionaries:setUp()
    self.mock = Shop.Start()
    self.loaded = {
        generic_textures = true,
        menu_textures = true,
        elements_stamps_text_en = true,
    }
    useLoadedDicts(self.mock, self.loaded)
    self.built = 0
    Shop.Call(self.mock, function(api)
        api.CreateMenu({
            id = "preload",
            title = "Preload",
            items = {
                {
                    id = "tiles",
                    label = "Tiles",
                    menu = {
                        id = "preload_tiles",
                        title = "Tiles",
                        scene = "grid",
                        items = function()
                            self.built = self.built + 1
                            return {
                                {
                                    id = "tile",
                                    label = "Tile",
                                    style = "tile",
                                    image = { "preload_dict", "picture" },
                                },
                            }
                        end,
                    },
                },
            },
        }):Open()
    end)
    Shop.Settle(self.mock, 10)
    self.mock.player.press("select")
    Shop.Settle(self.mock, 10)
end

function TestMenuWaitsForDictionaries:tearDown()
    Fixture.AssertNoErrors(self.mock)
    Fixture.ReleaseMock(self)
end

--- Loads the next menu's dictionary and lets the menu show.
function TestMenuWaitsForDictionaries:LoadDictionary()
    self.loaded.preload_dict = true
    Shop.Settle(self.mock, 4)
end

function TestMenuWaitsForDictionaries:test_stays_while_the_next_menus_dictionary_loads()
    lu.assertEquals(self.mock.player.title(), "Preload")
end

function TestMenuWaitsForDictionaries:test_builder_runs_before_the_transition()
    lu.assertEquals(self.built, 1)
end

function TestMenuWaitsForDictionaries:test_menu_shows_once_its_dictionary_loads()
    self:LoadDictionary()

    lu.assertEquals(self.mock.player.title(), "Tiles")
end

function TestMenuWaitsForDictionaries:test_tile_image_is_drawn_at_once()
    self:LoadDictionary()

    local row = self.mock.player.row(0)
    lu.assertNotEquals(row.textureVisible, false)
    lu.assertTrue(Shop.IsHash(self.mock, row.textureDictionary, "preload_dict"))
end

function TestMenuWaitsForDictionaries:test_builder_runs_once()
    self:LoadDictionary()

    lu.assertEquals(self.built, 1)
end

os.exit(lu.LuaUnit.run())
