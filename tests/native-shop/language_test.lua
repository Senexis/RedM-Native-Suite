-- Integration tests for a consumer's translations in native-shop: texts by
-- key with placeholders, the open menu redrawn in another language, the
-- language event and saved language, unknown codes and broken files

local lu = require("luaunit")
local Fixture = require("support.fixture")
local Shop = require("support.native_shop")

local TOOLTIP <const> = "GenericShop.Scene.ItemTooltip"

-- The consumer's language files: English, French that lacks a text, and a
-- German file that does not parse
local LOCALES <const> = {
    ["locales/en.lua"] = 'return { menu = { title = "Store" }, row = "Beans", left = "{count} left", only = "English only" }',
    ["locales/fr.lua"] = 'return { menu = { title = "Magasin" }, row = "Haricots", left = "{count} restants" }',
    ["locales/de.lua"] = "return {",
}

TestShopLanguage = {}

function TestShopLanguage:setUp()
    local Mock = Shop.Start()
    Mock.files.lang = LOCALES
    local env = Shop.StartConsumer(Mock, "lang")
    env.languages = {}
    Mock.run("lang", function()
        local api = env.NativeShop
        api.AddEventHandler("language", function(event)
            env.languages[#env.languages + 1] = event.language
        end)
        api.CreateMenu({
            id = "store",
            title = api.GetText("menu.title"),
            subtitle = "Rows",
            items = function()
                return {
                    {
                        id = "beans",
                        label = api.GetText("row"),
                        tooltip = api.Translate("left", { count = 3 }),
                    },
                }
            end,
        }):Open()
    end)
    Mock.ticks(6)
    self.mock = Mock
    self.env = env
end

function TestShopLanguage:tearDown()
    local Mock = Fixture.ReleaseMock(self)
    Fixture.AssertNoErrors(Mock)
end

--- Calls a function of the consumer's NativeShop as the consumer.
---@param test table The test, with mock and env.
---@param name string The function, such as "Translate".
---@param ... any Its arguments.
---@return any ... What it returns.
local function callApi(test, name, ...)
    return test.mock.run("lang", test.env.NativeShop[name], ...)
end

--- Sets the language as the consumer and lets the menu redraw.
---@param test table The test, with mock and env.
---@param code string? The language code.
---@return boolean accepted
local function setLanguage(test, code)
    local accepted = callApi(test, "SetLanguage", code)
    test.mock.ticks(6)
    return accepted
end

function TestShopLanguage:test_GetLanguage_returns_game_language()
    lu.assertEquals(callApi(self, "GetLanguage"), "en")
end

function TestShopLanguage:test_Translate_fills_placeholder()
    lu.assertEquals(callApi(self, "Translate", "left", { count = 3 }), "3 left")
end

function TestShopLanguage:test_Translate_keeps_placeholder_without_value()
    lu.assertEquals(callApi(self, "Translate", "left"), "{count} left")
end

function TestShopLanguage:test_Open_shows_texts_in_English()
    lu.assertEquals(self.mock.player.title(), "Store")
    lu.assertEquals(self.mock.player.rowLabel(0), "Beans")
    lu.assertEquals(self.mock.get(TOOLTIP), "3 left")
end

function TestShopLanguage:test_Translate_reads_missing_key_as_itself_and_warns()
    lu.assertEquals(callApi(self, "Translate", "nope"), "nope")
    lu.assertTrue(Shop.HasLog(self.mock, "A text has no translation"))
end

function TestShopLanguage:test_SetLanguage_accepts_French()
    lu.assertTrue(setLanguage(self, "fr"))
    lu.assertEquals(callApi(self, "GetLanguage"), "fr")
end

function TestShopLanguage:test_SetLanguage_redraws_open_menu_and_builder()
    setLanguage(self, "fr")

    lu.assertEquals(self.mock.player.title(), "Magasin")
    lu.assertEquals(self.mock.player.rowLabel(0), "Haricots")
    lu.assertEquals(self.mock.get(TOOLTIP), "3 restants")
end

function TestShopLanguage:test_Translate_falls_back_to_English_for_missing_text()
    setLanguage(self, "fr")

    lu.assertEquals(callApi(self, "Translate", "only"), "English only")
end

function TestShopLanguage:test_SetLanguage_fires_event_and_saves_language()
    setLanguage(self, "fr")

    lu.assertEquals(self.env.languages[#self.env.languages], "fr")
    lu.assertEquals(self.mock.kvp["native-lib"].language, "fr")
end

function TestShopLanguage:test_SetLanguage_refuses_unknown_code()
    setLanguage(self, "fr")

    lu.assertFalse(setLanguage(self, "xx"))
    lu.assertEquals(callApi(self, "GetLanguage"), "fr")
end

function TestShopLanguage:test_Broken_language_file_falls_back_to_English_and_warns()
    lu.assertTrue(setLanguage(self, "de"))

    lu.assertEquals(self.mock.player.title(), "Store")
    lu.assertTrue(Shop.HasLog(self.mock, "A language file can't be read"))
    Fixture.TakeLogLines(self.mock, "A language file can't be read")
end

function TestShopLanguage:test_SetLanguage_nil_goes_back_to_game_language()
    setLanguage(self, "fr")

    lu.assertTrue(setLanguage(self, nil))
    lu.assertEquals(callApi(self, "GetLanguage"), "en")
    lu.assertNil((self.mock.kvp["native-lib"] or {}).language)
end

function TestShopLanguage:test_Close_after_language_change_closes_shop()
    setLanguage(self, "fr")

    Shop.Close(self.mock)

    lu.assertFalse(Shop.IsOpen(self.mock))
    lu.assertFalse(self.mock.shopApp.running)
end

os.exit(lu.LuaUnit.run())
