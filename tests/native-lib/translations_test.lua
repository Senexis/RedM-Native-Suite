-- Unit tests for native-lib's Translations (shared/translations.lua) on the
-- server side: language files, English fallback, placeholders and plurals

local lu = require("luaunit")
local Shared = require("support.shared")

-- The language files of the fake resource, by path
local LOCALES <const> = {
    ["locales/en.lua"] = [[return {
        menu = { title = "Shop", greeting = "Hello, {name}!" },
        items = { zero = "No items", one = "{count} item", other = "{count} items" },
        only_english = "English only",
    }]],
    ["locales/fr.lua"] = [[return { menu = { title = "Boutique" } }]],
    ["locales/de.lua"] = [[return 42]],
}

--- Creates the environment of a server whose resource reads texts in a
--- language, with the fake resource's language files.
---@param language string The language the _language convar holds.
---@return table env
local function newServer(language)
    return Shared.NewEnvironment({
        GetConvar = function(_, fallback)
            return language or fallback
        end,
        LoadResourceFile = function(_, path)
            return LOCALES[path]
        end,
    })
end

TestTranslations = {}

function TestTranslations:setUp()
    self.env = newServer("en")
    self.Translations = Shared.Load(self.env, "util", "translations").Translations
end

function TestTranslations:test_GetLanguage_reads_language_convar_on_server()
    local language, picked = self.Translations.GetLanguage()

    lu.assertEquals(language, "en")
    lu.assertFalse(picked)
end

function TestTranslations:test_GetTexts_flattens_nested_keys_with_dots()
    local texts = self.Translations.GetTexts("test-resource")

    lu.assertEquals(texts["menu.title"], "Shop")
end

function TestTranslations:test_Translate_fills_placeholders()
    local text = self.Translations.Translate("test-resource", "menu.greeting", { name = "Arthur" })

    lu.assertEquals(text, "Hello, Arthur!")
end

function TestTranslations:test_Translate_returns_key_and_warns_once_when_text_is_missing()
    local first = self.Translations.Translate("test-resource", "menu.missing")
    self.Translations.Translate("test-resource", "menu.missing")

    lu.assertEquals(first, "menu.missing")
    lu.assertEquals(#self.env.printed, 1)
    lu.assertStrContains(self.env.printed[1], "A text has no translation")
end

function TestTranslations:test_Translate_picks_zero_form_when_count_is_zero()
    local text = self.Translations.Translate("test-resource", "items", { count = 0 })

    lu.assertEquals(text, "No items")
end

function TestTranslations:test_Translate_picks_one_form_when_count_is_one()
    local text = self.Translations.Translate("test-resource", "items", { count = 1 })

    lu.assertEquals(text, "1 item")
end

function TestTranslations:test_Translate_picks_other_form_when_count_is_missing()
    local text = self.Translations.Translate("test-resource", "items")

    lu.assertEquals(text, "{count} items")
end

function TestTranslations:test_Format_leaves_placeholder_without_value()
    local text = self.Translations.Format("{known} and {unknown}", { known = 1 })

    lu.assertEquals(text, "1 and {unknown}")
end

function TestTranslations:test_Format_reads_values_with_given_reader()
    local text = self.Translations.Format("{value}", { value = 5 }, function(value)
        return ("<%d>"):format(value)
    end)

    lu.assertEquals(text, "<5>")
end

TestTranslationsLanguages = {}

function TestTranslationsLanguages:test_GetTexts_overlays_language_on_english()
    self.env = newServer("fr")
    local Translations = Shared.Load(self.env, "util", "translations").Translations

    local texts = Translations.GetTexts("test-resource")

    lu.assertEquals(texts["menu.title"], "Boutique")
    lu.assertEquals(texts["only_english"], "English only")
end

function TestTranslationsLanguages:test_GetTexts_warns_and_keeps_english_when_file_returns_no_table()
    self.env = newServer("de")
    local Translations = Shared.Load(self.env, "util", "translations").Translations

    local texts = Translations.GetTexts("test-resource")

    lu.assertEquals(texts["menu.title"], "Shop")
    lu.assertStrContains(self.env.printed[1], "A language file can't be read")
end

TestPluralForms = {}

function TestPluralForms:setUp()
    self.Translations = Shared.Load(newServer("en"), "util", "translations").Translations
end

function TestPluralForms:test_GetPluralForm_returns_other_when_count_has_fraction()
    local form = self.Translations.GetPluralForm(1.5, "en")

    lu.assertEquals(form, "other")
end

function TestPluralForms:test_GetPluralForm_returns_one_for_zero_in_french()
    local form = self.Translations.GetPluralForm(0, "fr")

    lu.assertEquals(form, "one")
end

function TestPluralForms:test_GetPluralForm_returns_few_for_twenty_two_in_russian()
    local form = self.Translations.GetPluralForm(22, "ru")

    lu.assertEquals(form, "few")
end

function TestPluralForms:test_GetPluralForm_returns_many_for_twelve_in_polish()
    local form = self.Translations.GetPluralForm(12, "pl")

    lu.assertEquals(form, "many")
end

function TestPluralForms:test_GetPluralForm_returns_other_when_language_has_one_form()
    local form = self.Translations.GetPluralForm(1, "ja")

    lu.assertEquals(form, "other")
end

os.exit(lu.LuaUnit.run())
