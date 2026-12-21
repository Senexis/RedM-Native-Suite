-- Texts by convention, plural forms and formats. The menu and the first rows take
-- their texts from textKey, in locales/en.lua, and the format rows show numbers,
-- money, distances, speeds, weights, temperatures and times in the language picked
-- (Settings > General > Language) and the units picked (Settings > General >
-- Units)

-- When the resource started, for the Started row
local startedAt = GetGameTimer()

-- How many cans the plural row counts, and how long ago the demos started, in
-- seconds
local state = NativeShop.CreateStore({ cans = 0, started = 0 })

state:Poll("started", function()
    return (GetGameTimer() - startedAt) // 1000
end, 1000)

-- Rows that each show a format, with what it was given
local FORMATS <const> = {
    {
        id = "number",
        label = "Number",
        rightText = NativeShop.FormatNumber(1234567.5, 1),
        description = "NativeShop.FormatNumber(1234567.5, 1): the decimal mark and thousands separator follow the language",
        tooltip = "1234567.5 with 1 decimal",
    },
    {
        id = "money",
        label = "Money",
        rightText = NativeShop.FormatMoney(1250.5),
        description = "NativeShop.FormatMoney(1250.5): dollars, as the game writes money",
        tooltip = "1250.5 dollars",
    },
    {
        id = "percent",
        label = "Percentage",
        rightText = NativeShop.FormatPercent(0.85),
        description = "NativeShop.FormatPercent(0.85): a fraction as a percentage",
        tooltip = "0.85 as a percentage",
    },
    {
        id = "near",
        label = "Short Distance",
        rightText = NativeShop.FormatDistance(150),
        description = "NativeShop.FormatDistance(150): meters, or feet in imperial; the game's settings decide the units",
        tooltip = "150 meters",
    },
    {
        id = "far",
        label = "Long Distance",
        rightText = NativeShop.FormatDistance(12400),
        description = "NativeShop.FormatDistance(12400): kilometers, or miles in imperial",
        tooltip = "12,400 meters",
    },
    {
        id = "speed",
        label = "Speed",
        rightText = NativeShop.FormatSpeed(10),
        description = "NativeShop.FormatSpeed(10): kilometers or miles an hour, from meters a second",
        tooltip = "10 meters a second",
    },
    {
        id = "weight",
        label = "Weight",
        rightText = NativeShop.FormatWeight(2.5),
        description = "NativeShop.FormatWeight(2.5): kilograms, or pounds in imperial",
        tooltip = "2.5 kilograms",
    },
    {
        id = "temperature",
        label = "Temperature",
        rightText = NativeShop.FormatTemperature(21),
        description = "NativeShop.FormatTemperature(21): degrees Celsius, or Fahrenheit in imperial",
        tooltip = "21 degrees Celsius",
    },
    {
        id = "time",
        label = "Time of Day",
        rightText = NativeShop.FormatTime(15, 5),
        description = "NativeShop.FormatTime(15, 5): on the 24-hour clock, or the 12-hour clock with AM and PM",
        tooltip = "Five past three in the afternoon",
    },
    {
        id = "duration",
        label = "Duration",
        rightText = NativeShop.FormatDuration(97200),
        description = "NativeShop.FormatDuration(97200): the largest part of a length of time and the one under it",
        tooltip = "97,200 seconds",
    },
    {
        id = "started",
        label = "Started",
        rightText = function()
            return NativeShop.FormatAgo(state.started)
        end,
        description = "NativeShop.FormatAgo(seconds): when the demos started, polled every second while you look",
        tooltip = "Counts up while you look",
    },
}

local items = {
    { id = "beans", textKey = "texts.beans" },
    { id = "coffee", textKey = "texts.coffee", tooltip = "Own tooltip" },
    {
        id = "stock",
        textKey = "texts.stock",
        textValues = { count = 12 },
        rightText = NativeShop.FormatNumber(12),
    },
    {
        id = "cans",
        textKey = "texts.cans",
        rightText = function()
            return NativeShop.GetText("texts.cans.count", { count = state.cans })
        end,
        tooltip = function()
            return NativeShop.GetText("texts.cans.tooltip", { count = state.cans })
        end,
        prompts = {
            select = NativeShop.GetText("texts.cans.add"),
            option = NativeShop.GetText("texts.cans.clear"),
        },
        onSelect = function()
            state.cans = state.cans + 1
        end,
        onOption = function()
            state.cans = 0
        end,
    },
}

for _, row in ipairs(FORMATS) do
    items[#items + 1] = row
end

NativeShop.CreateMenu({
    id = "texts",
    textKey = "texts",
    scene = "description_no_price",
    parent = "rows",
    store = state,
    items = items,
})
