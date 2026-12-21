-- Each resource's own texts, from the files in its locales folder: one file per
-- language, named by the language's code (locales/fr.lua), that returns a table of
-- texts by key. Nested tables make dotted keys ({ menu = { title = "..." } } is
-- "menu.title"). A missing text falls back to English, then to its key. A client
-- reads texts in the language the player picked (kept by the native-lib
-- resource), else the game's; the server reads them in the resource's _language
-- convar's language (native_shop_language), else English

---@class NativeLibTranslations
---@field language string? The language texts are read in, once known.
---@field picked boolean Whether the player picked the language, once it is known.
---@field texts table<string, table<string, string>> Each resource's texts by key,
--- by resource.
---@field missing table<string, boolean> The keys already warned about, as
--- "resource|key".
local Translations = {
    language = nil,
    picked = false,
    texts = {},
    missing = {},
}
NativeLib.Translations = Translations

local Util <const> = NativeLib.Util

-- The language every resource writes its texts in first, and falls back to
local FALLBACK <const> = "en"

--- Gets the language texts are read in: on a client the player's pick, else the
--- game's; on the server the resource's _language convar, else English.
---@return string language A language code, such as "en" or "pt-BR".
---@return boolean picked Whether the player picked it.
function Translations.GetLanguage()
    if Translations.language then return Translations.language, Translations.picked end

    local language
    local picked = false
    if NativeLib.IS_SERVER then
        language = GetConvar(NativeLib.GetConvarName("language"), FALLBACK)
    else
        local ok, pick = pcall(function()
            return exports["native-lib"]:GetLanguagePick()
        end)
        picked = ok and type(pick) == "string"
        language = NativeLib.Enums.Languages:GetCode(GetCurrentLanguage()) or FALLBACK
        if picked then
            language = pick
        end
    end

    Translations.language = language
    Translations.picked = picked
    return language, picked
end

--- Picks the language every resource of the suite reads texts in on this client,
--- over the game's, and keeps it for the next session. Every resource reads its
--- texts again.
---@param language string? A language code from Languages' Code attribute; nil goes
--- back to the game's language.
---@return boolean changed False when the code is not a language the game has.
function Translations.SetLanguage(language)
    if language ~= nil and NativeLib.Enums.Languages:GetValueFromCode(language) == nil then
        return false
    end

    local ok = pcall(function()
        exports["native-lib"]:SetLanguagePick(language)
    end)
    if not ok then
        Util.Warn("The language can't be picked, as the native-lib resource isn't running.")
        return false
    end

    Translations.Forget()
    return true
end

--- Forgets the language and every text read, so the next text reads them again.
function Translations.Forget()
    Translations.language = nil
    Translations.texts = {}
end

--- Adds a file's texts to a flat table, with nested keys joined by dots.
---@param texts table The file's table, or a table nested in it.
---@param prefix string The key so far, with its closing dot; "" at the top.
---@param out table<string, string> The flat table to add to.
local function flatten(texts, prefix, out)
    for key, value in pairs(texts) do
        if type(value) == "table" then
            flatten(value, prefix .. key .. ".", out)
        else
            out[prefix .. key] = tostring(value)
        end
    end
end

--- Reads one language file of a resource. A file can only return data: it runs with
--- no globals.
---@param resource string The resource whose file to read.
---@param language string The language code.
---@return table<string, string>? texts Its texts by key; nil when there is no such
--- file.
local function readFile(resource, language)
    local path = ("locales/%s.lua"):format(language)
    local source = LoadResourceFile(resource, path)
    if not source then return nil end

    local chunk, problem = load(source, ("@%s/%s"):format(resource, path), "t", {})
    local ok = false
    local texts = problem
    if chunk then
        ok, texts = pcall(chunk)
    end

    if not ok or type(texts) ~= "table" then
        Util.Warn("A language file can't be read, so its texts are left out:", {
            { "Resource", resource },
            { "File", path },
            { "Problem", ok and "it doesn't return a table" or texts },
        })
        return nil
    end

    local flat = {}
    flatten(texts, "", flat)
    return flat
end

--- Gets every text of a resource in the language texts are read in, with English
--- for the keys that language lacks. Each resource's files are read once.
---@param resource string The resource whose texts to get.
---@return table<string, string> texts Its texts by key.
function Translations.GetTexts(resource)
    local cached = Translations.texts[resource]
    if cached then return cached end

    local texts = readFile(resource, FALLBACK) or {}
    local language = Translations.GetLanguage()
    if language ~= FALLBACK then
        for key, text in pairs(readFile(resource, language) or {}) do
            texts[key] = text
        end
    end

    Translations.texts[resource] = texts
    return texts
end

--- Fills a text's placeholders: {name} takes values.name. A placeholder without a
--- value stays.
---@param text string The text.
---@param values table? The values by placeholder name.
---@param read fun(value: any): string? Turns a value into its text; tostring by
--- default.
---@return string text
function Translations.Format(text, values, read)
    if not values then return text end

    read = read or tostring
    return (text:gsub("{([%w_]+)}", function(name)
        local value = values[name]
        if value == nil then return nil end
        return read(value)
    end))
end

-- The plural rules of each language with more than one form, as CLDR has them for
-- whole numbers: each returns the form a count takes. A language left out has one
-- form, "other", and a count with a fraction takes "other" in every language
local PLURAL_RULES <const> = {
    en = function(count)
        return count == 1 and "one" or "other"
    end,
    fr = function(count)
        return count < 2 and "one" or "other"
    end,
    ru = function(count)
        local last = count % 10
        local lastTwo = count % 100
        if last == 1 and lastTwo ~= 11 then return "one" end
        if last >= 2 and last <= 4 and (lastTwo < 12 or lastTwo > 14) then return "few" end
        return "many"
    end,
    pl = function(count)
        local last = count % 10
        local lastTwo = count % 100
        if count == 1 then return "one" end
        if last >= 2 and last <= 4 and (lastTwo < 12 or lastTwo > 14) then return "few" end
        return "many"
    end,
}

PLURAL_RULES.de = PLURAL_RULES.en
PLURAL_RULES.it = PLURAL_RULES.en
PLURAL_RULES.es = PLURAL_RULES.en
PLURAL_RULES["es-MX"] = PLURAL_RULES.en
PLURAL_RULES["pt-BR"] = PLURAL_RULES.fr

--- Gets the plural form a count takes in a language: "one", "few", "many" or
--- "other", as CLDR names them.
---@param count number The count.
---@param language string? A language code; the language texts are read in by
--- default.
---@return string form
function Translations.GetPluralForm(count, language)
    local rule = PLURAL_RULES[language or Translations.GetLanguage()]
    if not rule or type(count) ~= "number" or count % 1 ~= 0 then return "other" end
    return rule(math.abs(count))
end

--- Gets a text by key, picking the form of a plural group ({ one = ..., other =
--- ... }) that values.count takes. A group's zero form covers 0 in any language.
---@param texts table<string, string> The resource's texts by key.
---@param key string The text's key.
---@param values table? The values for the text's placeholders, with the count in
--- count.
---@return string? text Nil when the key has neither a text nor a plural group.
function Translations.Pick(texts, key, values)
    local text = texts[key]
    if text ~= nil then return text end

    local prefix = tostring(key) .. "."
    if texts[prefix .. "other"] == nil then return nil end

    local count = type(values) == "table" and tonumber(values.count) or nil
    if count == 0 and texts[prefix .. "zero"] then return texts[prefix .. "zero"] end
    if count == nil then return texts[prefix .. "other"] end

    return texts[prefix .. Translations.GetPluralForm(count)] or texts[prefix .. "other"]
end

--- Checks whether a resource has a text, or a plural group, under a key.
---@param resource string The resource whose texts to look in.
---@param key string The text's key.
---@return boolean
function Translations.Has(resource, key)
    return Translations.Pick(Translations.GetTexts(resource), key) ~= nil
end

--- Gets a resource's text by key, with its placeholders filled and its plural
--- form picked. A missing key reads as the key itself, warned about once.
---@param resource string The resource whose text it is.
---@param key string The text's key, such as "menu.title".
---@param values table? The values for the text's {name} placeholders.
---@param read fun(value: any): string? Turns a value into its text, as
--- Translations.Format.
---@return string text
function Translations.Translate(resource, key, values, read)
    local text = Translations.Pick(Translations.GetTexts(resource), key, values)
    if text == nil then
        local seen = resource .. "|" .. tostring(key)
        if not Translations.missing[seen] then
            Translations.missing[seen] = true
            Util.Warn("A text has no translation, so its key shows instead:", {
                { "Resource", resource },
                { "Key", key },
                { "Language", Translations.GetLanguage() },
            })
        end

        return tostring(key)
    end

    return Translations.Format(text, values, read)
end

if not NativeLib.IS_SERVER then
    AddEventHandler("native-lib:languageChanged", Translations.Forget)
end
