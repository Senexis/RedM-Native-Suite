-- The core's settings menu ("native-shop:settings"): a ready-made menu any
-- resource can link to (opens = "native-shop:settings", or
-- NativeShop.OpenSettings), where the player picks their own language, units and
-- hold-to-close. Each pick is kept on the player's machine and applies at once,
-- but a shop or menu that sets something itself still wins. Config.settingsMenu
-- hides rows, and NativeShop.AddSettings adds a row for a resource's own menu

local Util <const> = NativeLib.Util
local Translations <const> = NativeLib.Translations
local Languages <const> = NativeLib.Enums.Languages
local Format <const> = NativeLib.Format
local Config <const> = NativeShop.Config
local PlayerSettings <const> = NativeShop.PlayerSettings
local Nav <const> = NativeShop.Nav

local MENU <const> = "settings"
local LANGUAGE_MENU <const> = "settings_language"
local UNITS_MENU <const> = "settings_units"
local LANGUAGE_KEY <const> = Util.RESOURCE .. ":" .. LANGUAGE_MENU
local GENERAL_MENU <const> = "settings_general"

-- The units settings the Units menu lists, each with the text keys of its true and
-- false units
local UNITS <const> = {
    {
        setting = "measurements",
        metric = "settings.units.metric",
        imperial = "settings.units.imperial",
    },
    { setting = "weight", metric = "settings.units.metric", imperial = "settings.units.imperial" },
    {
        setting = "temperature",
        metric = "settings.units.metric",
        imperial = "settings.units.imperial",
    },
    { setting = "clock", metric = "settings.units.hours24", imperial = "settings.units.hours12" },
}

-- The languages the game's font has letters for only when the game itself is in
-- one of them
local CJK <const> = {
    [Languages.JAPANESE] = true,
    [Languages.KOREAN] = true,
    [Languages.CHINESE_SIMPLIFIED] = true,
    [Languages.CHINESE_TRADITIONAL] = true,
}

--- Gets a language's name as the settings menus list it: its own name, but the
--- Japanese, Korean and Chinese ones in Latin letters (the core's text) while the
--- game is in another language, as the game's font then draws their letters as
--- boxes.
---@param value integer? The language's value.
---@return string|table? name
local function getLanguageName(value)
    if value == nil then return nil end
    if CJK[value] and not CJK[GetCurrentLanguage()] then
        return NativeShop.GetText("settings.language.names." .. Languages:GetCode(value))
    end

    return Languages:GetNativeName(value)
end

--- Gets the text that says what the language is now and where it comes from.
---@return table text
local function getLanguageText()
    local language, picked = Translations.GetLanguage()
    local name = getLanguageName(Languages:GetValueFromCode(language)) or language
    return NativeShop.GetText(picked and "settings.source.player" or "settings.language.game", {
        value = name,
    })
end

--- Gets the text that says what a units setting is when the player picks nothing,
--- and why.
---@param units table An entry of UNITS.
---@return table text
local function getDefaultUnitsText(units)
    local metric, source = Format.GetDefault(units.setting)
    local value = NativeShop.GetText(metric and units.metric or units.imperial)
    return NativeShop.GetText("settings.source." .. source, { value = value })
end

--- Gets the text the Units row shows for the player's picks.
---@return table text
local function getUnitsSummary()
    local count = 0
    for _, units in ipairs(UNITS) do
        local _, source = Format.GetSetting(units.setting)
        if source == "player" then
            count = count + 1
        end
    end

    if count == 0 then return NativeShop.GetText("settings.units.default") end
    return NativeShop.GetText("settings.units.picked", { count = count, total = #UNITS })
end

--- Creates the Hold to Close row: on or off, the server's Config.holdToClose by
--- default.
---@return table row
local function createHoldToCloseRow()
    local default = Config.holdToClose == true

    return {
        id = "holdToClose",
        label = NativeShop.GetText("settings.holdToClose.label"),
        description = NativeShop.GetText("settings.holdToClose.description"),
        toggle = true,
        value = PlayerSettings.GetHoldToClose(),
        default = default,
        onChange = function(event)
            local pick = event.value == true
            if pick == default then
                pick = nil
            end

            PlayerSettings.Set("holdToClose", pick)
        end,
    }
end

--- Gets the rows of the core's own settings that the server's Config.settingsMenu
--- shows.
---@return table[] rows
local function getGeneralRows()
    local rows = {}

    if PlayerSettings.IsShown("language") then
        rows[#rows + 1] = {
            id = "language",
            label = NativeShop.GetText("settings.language.label"),
            description = NativeShop.GetText("settings.language.description"),
            tooltip = getLanguageText(),
            opens = LANGUAGE_MENU,
        }
    end

    if PlayerSettings.IsShown("units") then
        rows[#rows + 1] = {
            id = "units",
            label = NativeShop.GetText("settings.units.label"),
            description = NativeShop.GetText("settings.units.description"),
            tooltip = getUnitsSummary(),
            opens = UNITS_MENU,
        }
    end

    if PlayerSettings.IsShown("holdToClose") then
        rows[#rows + 1] = createHoldToCloseRow()
    end

    return rows
end

--- Goes back and uses a language, or the game's for nil, once the menu before
--- shows, so the language menu never shows in the new language.
---@param code string? The language's code.
local function useLanguage(code)
    NativeShop.GoBack()
    NativeShop.WaitFor(function()
        local session = Nav.session
        return not session or (not session.requested and Nav.GetCurrentKey() ~= LANGUAGE_KEY)
    end, 5000)
    NativeShop.SetLanguage(code)
end

--- Creates the option of a units row for units the player picks.
---@param textKey string The units' text key.
---@return table option
local function createPickedUnitsOption(textKey)
    return {
        label = NativeShop.GetText(textKey),
        tooltip = NativeShop.GetText("settings.source.player", {
            value = NativeShop.GetText(textKey),
        }),
    }
end

--- Creates the Units menu's row of a units setting: Default, then its true and
--- false units, on the player's pick.
---@param units table An entry of UNITS.
---@return table row
local function createUnitsRow(units)
    local metric, source = Format.GetSetting(units.setting)
    local text = "settings.units." .. units.setting
    local value = 1
    if source == "player" then
        value = metric and 2 or 3
    end

    return {
        id = units.setting,
        label = NativeShop.GetText(text .. ".label"),
        description = NativeShop.GetText(text .. ".description"),
        options = {
            {
                label = NativeShop.GetText("settings.units.default"),
                tooltip = getDefaultUnitsText(units),
            },
            createPickedUnitsOption(units.metric),
            createPickedUnitsOption(units.imperial),
        },
        value = value,
        default = 1,
        onChange = function(event)
            local picks = { nil, true, false }
            NativeShop.SetUnits(units.setting, picks[event.value])
        end,
    }
end

-- The settings menu: the core's own settings, then a row for each resource that
-- added its own (NativeShop.AddSettings). Once any resource added its own, the
-- core's own move into General at the top
NativeShop.CreateMenu({
    id = MENU,
    title = NativeShop.GetGameText("PM_SCR_SET"),
    subtitle = NativeShop.GetText("settings.subtitle"),
    scene = "description_no_price",
    items = function()
        local rows = getGeneralRows()
        local groups = PlayerSettings.GetGroups()
        if #groups > 0 then
            rows = {
                {
                    id = "general",
                    label = NativeShop.GetText("settings.general.label"),
                    description = NativeShop.GetText("settings.general.description"),
                    opens = GENERAL_MENU,
                },
            }
        end

        for _, group in ipairs(groups) do
            rows[#rows + 1] = {
                id = "resource:" .. group.owner,
                label = group.row.label,
                description = group.row.description or NativeShop.GetText("settings.resource.description"),
                tooltip = group.row.tooltip,
                opens = group.key,
            }
        end

        return rows
    end,
})

-- The core's own settings, once resources add theirs to the settings menu
NativeShop.CreateMenu({
    id = GENERAL_MENU,
    title = NativeShop.GetGameText("PM_SCR_SET"),
    subtitle = NativeShop.GetText("settings.general.label"),
    scene = "description_no_price",
    parent = MENU,
    items = getGeneralRows,
})

-- Picks the language of every resource's own texts, then goes back to the
-- settings; the game's own texts stay in the game's language
NativeShop.CreateMenu({
    id = LANGUAGE_MENU,
    title = NativeShop.GetGameText("PM_SCR_SET"),
    subtitle = NativeShop.GetText("settings.language.label"),
    scene = "description_no_price",
    parent = MENU,
    items = function()
        local current, picked = Translations.GetLanguage()
        local gameLanguage = Languages:GetCode(GetCurrentLanguage()) or "en"
        local rows = {
            {
                id = "game",
                label = NativeShop.GetText("settings.language.gameLabel"),
                description = NativeShop.GetText("settings.language.gameDescription"),
                tooltip = NativeShop.GetText("settings.language.game", {
                    value = getLanguageName(Languages:GetValueFromCode(gameLanguage)) or gameLanguage,
                }),
                equipped = not picked,
                onSelect = function()
                    useLanguage(nil)
                end,
            },
        }

        local values = Languages:GetValues()
        table.sort(values)
        for _, value in ipairs(values) do
            local code = Languages:GetCode(value)
            rows[#rows + 1] = {
                id = code,
                label = getLanguageName(value),
                description = NativeShop.GetText("settings.language.pickDescription"),
                equipped = picked and code == current,
                onSelect = function()
                    useLanguage(code)
                end,
            }
        end

        return rows
    end,
})

-- Picks the units of every resource's formats; Default goes back to the server's
-- units or the game's settings
NativeShop.CreateMenu({
    id = UNITS_MENU,
    title = NativeShop.GetGameText("PM_SCR_SET"),
    subtitle = NativeShop.GetText("settings.units.label"),
    scene = "description_no_price",
    parent = MENU,
    items = function()
        local rows = {}
        for index, units in ipairs(UNITS) do
            rows[index] = createUnitsRow(units)
        end

        return rows
    end,
})
