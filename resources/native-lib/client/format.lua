-- Numbers, money, percentages, distances, speeds, weights, temperatures, times
-- of day and durations as text, in the player's language and units. A format
-- value ({ __nativeFormat = kind, value = ... }, from Format.Create) is read
-- each time it shows, so it follows a language or units change. Each units
-- setting is the player's pick (Format.SetSetting, shared by native-lib across
-- the suite), else the server's (NativeLib.SetUnit), else the game's setting

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Translations <const> = NativeLib.Translations

---@class NativeLibFormat
local Format = {}
NativeLib.Format = Format

--- Gets one of the library's own texts now.
---@param key string The text's key, such as "format.unit".
---@param values table? The values for its {name} placeholders.
---@return string text
local function translate(key, values)
    return Translations.Translate("native-lib", key, values, Text.ToString)
end

--- Creates a text value for one of the library's own texts.
---@param key string The text's key.
---@return table text
local function getText(key)
    return Text.GetText(key, nil, "native-lib")
end

-- Conversions from the game's meters, kilograms and degrees Celsius
local FEET_PER_METER <const> = 3.28084
local FEET_PER_MILE <const> = 5280
local KMH_PER_MS <const> = 3.6
local MPH_PER_MS <const> = 2.23694
local POUNDS_PER_KILOGRAM <const> = 2.20462

-- The parts of a duration, largest first, in seconds
local DURATION_PARTS <const> = {
    { name = "days", seconds = 86400 },
    { name = "hours", seconds = 3600 },
    { name = "minutes", seconds = 60 },
    { name = "seconds", seconds = 1 },
}

-- The game's settings natives, by what they decide
local SETTINGS <const> = {
    measurements = function()
        return Citizen.InvokeNative(0x4FB556ACEFA93098, Citizen.ResultAsInteger()) -- SHOULD_USE_METRIC_MEASUREMENTS
    end,
    temperature = function()
        return Citizen.InvokeNative(0xFF4AAF3275BAAB4F, Citizen.ResultAsInteger()) -- _SHOULD_USE_METRIC_TEMPERATURE
    end,
    weight = function()
        return Citizen.InvokeNative(0x8F24157FEDB85EA2, Citizen.ResultAsInteger()) -- _SHOULD_USE_METRIC_WEIGHT
    end,
    clock = function()
        return Citizen.InvokeNative(0x0177CF20345F44DD, Citizen.ResultAsInteger()) -- _SHOULD_USE_24_HOUR_CLOCK
    end,
}

-- Each setting the player picked, as native-lib last sent it; nil until first
-- read, then "none" when the player picked nothing
local picks = {}

--- Checks whether a name is one of the units settings.
---@param setting any The name to check.
---@return boolean
function Format.IsSetting(setting)
    return SETTINGS[setting] ~= nil
end

--- Gets what the player picked for a units setting, if anything, asking native-lib
--- once.
---@param setting string The setting's name.
---@return boolean? metric Nil when the player picked nothing.
local function getPick(setting)
    if picks[setting] == nil then
        local ok, pick = pcall(function()
            return exports["native-lib"]:GetUnitsPick(setting)
        end)

        if ok and type(pick) == "boolean" then
            picks[setting] = pick
        else
            picks[setting] = "none"
        end
    end

    if picks[setting] == "none" then return nil end
    return picks[setting]
end

-- A pick made in any resource reaches every copy of the library
AddEventHandler("native-lib:unitsChanged", function(setting, metric)
    if type(metric) == "boolean" then
        picks[setting] = metric
    else
        picks[setting] = "none"
    end
end)

--- Gets one units setting and where it comes from: the player's pick, else the
--- server's NativeLib.SetUnit, else the game's own setting.
---@param setting string "measurements" (distances and speeds), "temperature",
--- "weight", or "clock" (true for the 24-hour clock).
---@return boolean metric Whether it is metric, or the 24-hour clock.
---@return string source "player", "server" or "game".
function Format.GetSetting(setting)
    local pick = getPick(setting)
    if pick ~= nil then return pick, "player" end
    return Format.GetDefault(setting)
end

--- Gets what a units setting is when the player picks nothing:
--- NativeLib.GetUnit, else the game's own setting.
---@param setting string The setting's name.
---@return boolean metric Whether it is metric, or the 24-hour clock.
---@return string source "server" or "game".
function Format.GetDefault(setting)
    local metric = NativeLib.GetUnit(setting)
    if metric ~= nil then return metric, "server" end

    return Util.IsTrue(SETTINGS[setting]()), "game"
end

--- Checks whether a units setting is metric, or the 24-hour clock, as
--- Format.GetSetting.
---@param setting string The setting's name.
---@return boolean metric
function Format.IsMetric(setting)
    return (Format.GetSetting(setting))
end

--- Picks a units setting for the player over the server's and the game's, for every
--- suite resource, and remembers it for the next session.
---@param setting string The setting's name.
---@param metric boolean? True for metric or the 24-hour clock, false for imperial
--- or the 12-hour clock, nil to go back to the server's or the game's.
function Format.SetSetting(setting, metric)
    exports["native-lib"]:SetUnitsPick(setting, metric)
end

--- Formats a number into a game text entry as the game does (`~1~`, `~1$~` for
--- cents).
---@param key string The text entry's key.
---@param number integer The number to fill in.
---@return string? text Nil when the game gives nothing back.
function Format.GetGameNumber(key, number)
    local ok, text = pcall(Citizen.InvokeNative, 0xFA925AC00EB830B9, 2, key, number, Citizen.ResultAsString()) -- VAR_STRING
    if not ok or type(text) ~= "string" or text == "" or text == "NULL" then return nil end

    return text
end

--- Fills a game text's numbered placeholders (~1~, ~2~) with texts.
---@param text table The game text.
---@param ... string The texts, in placeholder order.
---@return string text
local function fillGameText(text, ...)
    local texts = { ... }
    return (Text.ToString(text):gsub("~(%d)~", function(index)
        return texts[tonumber(index)]
    end))
end

--- Formats a number with the language's decimal mark and thousands separator.
---@param value number The number.
---@param decimals integer? How many decimals to show; 0 by default.
---@return string text
function Format.Number(value, decimals)
    decimals = math.max(0, math.floor(tonumber(decimals) or 0))

    local text = ("%." .. decimals .. "f"):format(value)
    local sign, whole, fraction = text:match("^(%-?)(%d+)%.?(%d*)$")
    if not whole then return text end
    if sign == "-" and not whole:find("[1-9]") and not fraction:find("[1-9]") then
        sign = ""
    end

    -- Group the whole part in threes, from the right
    local separator = translate("format.thousands")
    local groups = {}
    while #whole > 3 do
        table.insert(groups, 1, whole:sub(-3))
        whole = whole:sub(1, -4)
    end

    table.insert(groups, 1, whole)
    text = sign .. table.concat(groups, separator)
    if fraction ~= "" then
        text = text .. translate("format.decimal") .. fraction
    end

    return text
end

--- Gets the language's decimal mark, such as "." or ",".
---@return string mark
function Format.GetDecimalMark()
    return translate("format.decimal")
end

--- Checks whether every part of a number after the first mark is a group of three
--- digits, as a thousands mark splits it: "1,500" or "12.000.000".
---@param text string The digits and marks.
---@param mark string The mark, "." or ",".
---@return boolean
local function isGrouped(text, mark)
    local parts = {}
    for part in (text .. mark):gmatch("(.-)%" .. mark) do
        parts[#parts + 1] = part
    end

    if #parts < 2 or #parts[1] < 1 or #parts[1] > 3 then return false end
    for index = 2, #parts do
        if #parts[index] ~= 3 then return false end
    end

    return true
end

--- Finds where the decimal mark of a typed number is, if it has one. A lone mark
--- kind splits thousands only when it is not the language's decimal mark and
--- every group after it has three digits.
---@param cleaned string The digits and marks, without a sign.
---@return integer|false|nil at The mark's position; nil when it has none, false
--- when the marks make no number.
local function findDecimalMark(cleaned)
    local lastDot = cleaned:match(".*()%.")
    local lastComma = cleaned:match(".*(),")
    if lastDot and lastComma then return math.max(lastDot, lastComma) end
    if not lastDot and not lastComma then return nil end

    local mark = lastDot and "." or ","
    local _, count = cleaned:gsub("%" .. mark, "")
    local grouped = isGrouped(cleaned, mark)
    if count > 1 and not grouped then return false end
    if count == 1 and not (grouped and mark ~= Format.GetDecimalMark()) then
        return lastDot or lastComma
    end

    return nil
end

--- Parses a number the player typed in any language, ignoring letters and spaces:
--- "1,500.25", "1.500,25" and "12 kg" all read.
---@param text string What the player typed.
---@return number? number Nil when the text holds no number.
function Format.ParseNumber(text)
    local cleaned = text:gsub("[^%d%.,%-]", "")
    if cleaned:find("%-", 2) then return nil end

    local negative = cleaned:find("^%-") ~= nil
    cleaned = cleaned:gsub("%-", "")
    if not cleaned:find("%d") then return nil end

    local decimalAt = findDecimalMark(cleaned)
    if decimalAt == false then return nil end

    local whole = cleaned
    local fraction = ""
    if decimalAt then
        whole = cleaned:sub(1, decimalAt - 1)
        fraction = cleaned:sub(decimalAt + 1)
    end

    whole = whole:gsub("[%.,]", "")
    if fraction:find("[%.,]") then return nil end

    local number = tonumber((whole == "" and "0" or whole) .. "." .. (fraction == "" and "0" or fraction))
    if not number then return nil end
    return negative and -number or number
end

--- Formats a number with a unit, as "{value} {unit}" reads in the language.
---@param value number The number.
---@param decimals integer The decimals to show.
---@param unit any The unit's text.
---@return string text
local function formatUnit(value, decimals, unit)
    return translate("format.unit", {
        value = Format.Number(value, decimals),
        unit = unit,
    })
end

--- Formats a distance in the units in use: meters or kilometers, or feet or miles.
---@param meters number The distance in meters.
---@return string text Such as "850 m", "12.4 km", "2,790 ft" or "1.2 mi".
function Format.Distance(meters)
    if not Format.IsMetric("measurements") then
        local feet = meters * FEET_PER_METER
        if math.abs(feet) < 1000 then return formatUnit(feet, 0, getText("format.feet")) end
        return formatUnit(feet / FEET_PER_MILE, 1, getText("format.miles"))
    end

    if math.abs(meters) < 1000 then return formatUnit(meters, 0, getText("format.meters")) end
    return formatUnit(meters / 1000, 1, getText("format.kilometers"))
end

--- Formats a speed in the units in use: kilometers or miles an hour.
---@param metersPerSecond number The speed in meters a second, as the game gives
--- it.
---@return string text Such as "24 kph" or "15 mph".
function Format.Speed(metersPerSecond)
    if not Format.IsMetric("measurements") then
        return formatUnit(metersPerSecond * MPH_PER_MS, 0, getText("format.mph"))
    end

    return formatUnit(metersPerSecond * KMH_PER_MS, 0, getText("format.kph"))
end

--- Formats an amount of cash as the game writes money: "$1.25", or "25¢" below a
--- dollar.
---@param dollars number The amount in dollars.
---@return string text
function Format.Money(dollars)
    local cents = Format.ToCents(dollars)
    return Format.GetGameNumber("CASH_STRING", cents) or "$" .. Format.Number(cents / 100, 2)
end

--- Converts an amount in dollars to whole cents, rounded, as the game's money
--- fields and texts take it.
---@param dollars number The amount in dollars.
---@return integer cents
function Format.ToCents(dollars)
    return math.floor(dollars * 100 + 0.5)
end

--- Splits an amount in dollars into the whole dollars and cents the game's money
--- fields show apart.
---@param dollars number The amount in dollars.
---@return integer dollars
---@return integer cents 0 to 99.
function Format.SplitMoney(dollars)
    local cents = Format.ToCents(dollars)
    return cents // 100, cents % 100
end

--- Splits an amount in dollars into the texts the game's money fields show apart:
--- the whole dollars, and the cents in two digits.
---@param dollars number The amount in dollars.
---@return string dollars Such as "12".
---@return string cents Such as "05".
function Format.SplitMoneyTexts(dollars)
    local whole, cents = Format.SplitMoney(dollars)
    return tostring(whole), ("%02d"):format(cents)
end

--- Formats a weight in the units in use: kilograms or pounds.
---@param kilograms number The weight in kilograms.
---@param decimals integer? How many decimals to show; 1 by default.
---@return string text Such as "2.5 kg" or "5.5 lb".
function Format.Weight(kilograms, decimals)
    decimals = decimals or 1
    if not Format.IsMetric("weight") then
        return formatUnit(kilograms * POUNDS_PER_KILOGRAM, decimals, getText("format.pounds"))
    end

    return formatUnit(kilograms, decimals, getText("format.kilograms"))
end

--- Formats a temperature in the units in use: Celsius or Fahrenheit.
---@param celsius number The temperature in degrees Celsius, as the game gives it.
---@return string text Such as "21 °C" or "70 °F".
function Format.Temperature(celsius)
    if not Format.IsMetric("temperature") then
        return translate("format.fahrenheit", { value = Format.Number(celsius * 9 / 5 + 32) })
    end

    return translate("format.celsius", { value = Format.Number(celsius) })
end

--- Formats a time of day on the clock in use: 24-hour, or 12-hour with AM and PM.
---@param hours integer The hour, 0 to 23.
---@param minutes integer? The minutes, 0 to 59; 0 by default.
---@return string text Such as "15:05" or "3:05 PM".
function Format.Time(hours, minutes)
    hours = math.floor(hours) % 24
    minutes = ("%02d"):format(math.floor(minutes or 0) % 60)
    if Format.IsMetric("clock") then
        return translate("format.clock.hours24", {
            hours = ("%02d"):format(hours),
            minutes = minutes,
        })
    end

    local key = hours < 12 and "format.clock.am" or "format.clock.pm"
    return translate(key, { hours = (hours + 11) % 12 + 1, minutes = minutes })
end

--- Formats a fraction as a percentage.
---@param fraction number The fraction: 0.8 is 80%.
---@param decimals integer? How many decimals to show; 0 by default.
---@return string text Such as "80%".
function Format.Percent(fraction, decimals)
    return fillGameText(Text.GetGameText("PERCENTAGE"), Format.Number(fraction * 100, decimals))
end

--- Splits a number of seconds into its largest part, and the part right under it
--- when that is not zero.
---@param seconds number The number of seconds.
---@param most integer How many parts to give at most: 1 or 2.
---@param smallest integer The index in DURATION_PARTS of the smallest part to use.
---@return table parts { name, count } entries, largest first; at least one.
local function splitDuration(seconds, most, smallest)
    local left = math.max(0, math.floor(seconds))
    for index = 1, smallest do
        local part = DURATION_PARTS[index]
        local count = left // part.seconds
        if count > 0 or index == smallest then
            local parts = { { name = part.name, count = count } }
            if most > 1 and index < smallest then
                local below = DURATION_PARTS[index + 1]
                local belowCount = left % part.seconds // below.seconds
                if belowCount > 0 then
                    parts[2] = { name = below.name, count = belowCount }
                end
            end

            return parts
        end
    end

    return {}
end

--- Formats a length of time with its two largest parts, such as "3 days 4 h" or "5
--- min 30 s".
---@param seconds number The length in seconds.
---@return string text
function Format.Duration(seconds)
    local parts = splitDuration(seconds, 2, #DURATION_PARTS)
    local texts = {}
    for index, part in ipairs(parts) do
        texts[index] = translate("format.duration." .. part.name, { count = part.count })
    end

    if #texts == 1 then return texts[1] end
    return translate("format.duration.pair", { first = texts[1], second = texts[2] })
end

--- Formats a length of time as a clock shows a timer: "4:05", "1:04:05", or
--- "4:05.25" with decimals, using the language's decimal mark. Hours show only when
--- there are any.
---@param seconds number The length in seconds.
---@param decimals integer? How many decimals of a second to show, 0 to 3; 0 by
--- default.
---@return string text
function Format.Timer(seconds, decimals)
    decimals = Util.Clamp(math.floor(tonumber(decimals) or 0), 0, 3)
    local scale = 10 ^ decimals
    local total = math.floor(math.max(0, seconds) * scale + 0.5)
    local whole = total // scale
    local hours = whole // 3600
    local minutes = whole % 3600 // 60
    local text = hours > 0 and ("%d:%02d:%02d"):format(hours, minutes, whole % 60) or ("%d:%02d"):format(minutes, whole % 60)
    if decimals > 0 then
        text = text .. translate("format.decimal") .. ("%0" .. decimals .. "d"):format(total % scale)
    end

    return text
end

--- Formats how long ago something happened, with its largest part, such as "5 min
--- ago", or "just now" under a minute.
---@param seconds number How many seconds ago it happened.
---@return string text
function Format.Ago(seconds)
    if seconds < 60 then return translate("format.ago.now") end

    local part = splitDuration(seconds, 1, #DURATION_PARTS - 1)[1]
    return translate("format.ago." .. part.name, { count = part.count })
end

-- Each format kind, with how it reads its value
local KINDS <const> = {
    number = function(value)
        return Format.Number(value.value, value.decimals)
    end,
    money = function(value)
        return Format.Money(value.value)
    end,
    weight = function(value)
        return Format.Weight(value.value, value.decimals)
    end,
    temperature = function(value)
        return Format.Temperature(value.value)
    end,
    time = function(value)
        return Format.Time(value.value, value.minutes)
    end,
    percent = function(value)
        return Format.Percent(value.value, value.decimals)
    end,
    distance = function(value)
        return Format.Distance(value.value)
    end,
    speed = function(value)
        return Format.Speed(value.value)
    end,
    duration = function(value)
        return Format.Duration(value.value)
    end,
    ago = function(value)
        return Format.Ago(value.value)
    end,
    timer = function(value)
        return Format.Timer(value.value, value.decimals)
    end,
}

--- Creates a format value: a number that is read as text each time it shows, in the
--- language and units in use then. It crosses resources as it is.
---@param kind string "number", "money", "weight", "temperature", "time",
--- "percent", "distance", "speed", "duration", "ago" or "timer".
---@param value number The number: dollars, kilograms, degrees Celsius, the hour, a
--- fraction, meters, meters a second or seconds.
---@param decimals integer? The decimals, for the kinds that take them.
---@param minutes integer? The minutes, for "time".
---@return table text
function Format.Create(kind, value, decimals, minutes)
    return { __nativeFormat = kind, value = value, decimals = decimals, minutes = minutes }
end

--- Checks whether a value is a format value, as Format.Create makes it.
---@param value any The value to check.
---@return boolean
function Format.IsFormat(value)
    return type(value) == "table" and KINDS[value.__nativeFormat] ~= nil and type(value.value) == "number"
end

--- Gets the text a format value reads as now.
---@param value table The format value.
---@return string text
function Format.ToString(value)
    return KINDS[value.__nativeFormat](value)
end

--- Gets the unit a number of a format kind is typed in: the small unit in use,
--- whole percents, dollars or seconds. A typed number is value * scale + offset.
---@param kind string? The format kind; nil or another kind types the value as it
--- is.
---@return number scale
---@return number offset
---@return fun(typed: number, decimals: integer): string write Writes a typed
--- number with its unit.
function Format.GetTypingUnit(kind)
    if kind == "percent" then
        return 100, 0, function(typed, decimals)
            return fillGameText(Text.GetGameText("PERCENTAGE"), Format.Number(typed, decimals))
        end
    end

    if kind == "distance" then
        local metric = Format.IsMetric("measurements")
        return metric and 1 or FEET_PER_METER, 0, function(typed, decimals)
            return formatUnit(typed, decimals, getText(metric and "format.meters" or "format.feet"))
        end
    end

    if kind == "speed" then
        local metric = Format.IsMetric("measurements")
        return metric and KMH_PER_MS or MPH_PER_MS, 0, function(typed, decimals)
            return formatUnit(typed, decimals, getText(metric and "format.kph" or "format.mph"))
        end
    end

    if kind == "weight" then
        if Format.IsMetric("weight") then
            return 1, 0, function(typed, decimals)
                return formatUnit(typed, decimals, getText("format.kilograms"))
            end
        end

        return POUNDS_PER_KILOGRAM, 0, function(typed, decimals)
            return formatUnit(typed, decimals, getText("format.pounds"))
        end
    end

    if kind == "temperature" then
        if Format.IsMetric("temperature") then
            return 1, 0, function(typed, decimals)
                return translate("format.celsius", { value = Format.Number(typed, decimals) })
            end
        end

        return 9 / 5, 32, function(typed, decimals)
            return translate("format.fahrenheit", { value = Format.Number(typed, decimals) })
        end
    end

    if kind == "money" then
        return 1, 0, function(typed)
            return Format.Money(typed)
        end
    end

    if kind == "duration" then
        return 1, 0, function(typed, decimals)
            return translate("format.duration.seconds", {
                count = Format.Number(typed, decimals),
            })
        end
    end

    return 1, 0, Format.Number
end
