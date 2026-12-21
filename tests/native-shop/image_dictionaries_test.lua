-- Integration tests for the texture dictionaries a native-shop menu loads:
-- only its images', not its options, tabs, filters or searches; a dictionary
-- that never loads, and one that does not exist

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

TestShopImageDictionaries = {}

function TestShopImageDictionaries:setUp()
    local Mock = Shop.Start()
    local env = Shop.StartConsumer(Mock, "load")
    self.mock = Mock
    self.env = env
end

function TestShopImageDictionaries:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Opens a menu whose rows have options, tabs, a filter and a search.
---@param test table The test, with mock and env.
local function openLists(test)
    test.mock.run("load", function()
        test.env.NativeShop
            .CreateMenu({
                id = "lists",
                title = "Lists",
                items = {
                    { id = "size", label = "Size", options = { "Small", "Medium", "Large" } },
                    { id = "tabbed", label = "Tabbed", tabs = { "first", "second" } },
                    { id = "filtered", label = "Filtered", filter = { "food", "drink" } },
                    { id = "searched", label = "Searched", search = { "pistol", "gun" } },
                },
            })
            :Open()
    end)
    test.mock.ticks(6)
end

--- Goes to a menu with one row whose icon is in a dictionary.
---@param test table The test, with mock and env.
---@param id string The menu's id and title.
---@param dictionary string
local function goToIconMenu(test, id, dictionary)
    test.mock.run("load", function()
        local api = test.env.NativeShop
        api.GoTo(api.CreateMenu({
            id = id,
            title = id,
            items = { { id = "icon", label = "Icon", icon = { dictionary, "texture" } } },
        }))
    end)
end

function TestShopImageDictionaries:test_Options_and_tabs_are_not_read_as_images()
    openLists(self)

    lu.assertNil(self.mock.requestedDicts.Small)
    lu.assertNil(self.mock.requestedDicts.first)
end

function TestShopImageDictionaries:test_Filter_and_search_lists_are_not_read_as_images()
    openLists(self)

    lu.assertNil(self.mock.requestedDicts.food)
    lu.assertNil(self.mock.requestedDicts.pistol)
    lu.assertFalse(Shop.HasLog(self.mock, "'food'"))
    lu.assertFalse(Shop.HasLog(self.mock, "'pistol'"))
end

function TestShopImageDictionaries:test_Dictionary_that_never_loads_warns_after_wait()
    self.mock.missingDicts.never_loads = true
    openLists(self)
    local startedAt = self.mock.time

    goToIconMenu(self, "Blank", "never_loads")
    self.mock.ticks(80)

    lu.assertTrue(self.mock.time - startedAt >= 1000)
    lu.assertTrue(Shop.HasLog(self.mock, "'never_loads' did not load within 1 s"))
end

function TestShopImageDictionaries:test_Image_shows_once_slow_dictionary_loads()
    self.mock.missingDicts.never_loads = true
    openLists(self)
    goToIconMenu(self, "Blank", "never_loads")
    self.mock.ticks(80)
    local shownBefore = self.mock.player.row(0).addIconVisible

    self.mock.missingDicts.never_loads = nil
    self.mock.ticks(10)

    lu.assertFalse(shownBefore)
    lu.assertTrue(self.mock.player.row(0).addIconVisible)
    lu.assertTrue(Shop.IsHash(self.mock, self.mock.player.row(0).addIconTextureDict, "never_loads"))
end

--- Goes to a menu whose icon's dictionary does not exist.
---@param test table The test, with mock and env.
local function goToUnknownDictionary(test)
    test.mock.unknownDicts.no_such_dict = true
    test.mock.missingDicts.no_such_dict = true
    openLists(test)
    goToIconMenu(test, "Unknown", "no_such_dict")
end

function TestShopImageDictionaries:test_Dictionary_that_does_not_exist_does_not_hold_menu()
    goToUnknownDictionary(self)

    self.mock.ticks(20)

    lu.assertEquals(self.mock.player.title(), "Unknown")
end

function TestShopImageDictionaries:test_Dictionary_that_does_not_exist_is_not_asked_for()
    goToUnknownDictionary(self)

    self.mock.ticks(80)

    lu.assertNil(self.mock.requestedDicts.no_such_dict)
    lu.assertFalse(Shop.HasLog(self.mock, "'no_such_dict' did not load"))
    lu.assertTrue(Shop.HasLog(self.mock, "'no_such_dict' does not exist"))
end

os.exit(lu.LuaUnit.run())
