-- Value rows: a row with one value, shown on the right and changed by the player
--   options  a list of texts, stepped with left and right; value is the chosen one
--   range    a number from min to max in steps, stepped with left and right
--   toggle   on or off, flipped with Select or left and right
--   input    a text or number the player types on the keyboard after Select
-- Only one kind shows on a row, in that order. A quantity is not a value row: it
-- multiplies the price and shows in the label, and only shares the stepping
--
-- An input is checked before it is kept: the built-in checks of validate
-- ("integer", "number", "coords") and input's min, max and required here, or a
-- validate function in the row's resource, asked through the dispatcher
--
-- With debounce, onChange and "change" run once the player has stopped changing a
-- row's value for that long, or as soon as they leave the row
--
-- A change shows at once, before onChange has answered. When onChange returns
-- false or raises an error, the value goes back to what it was before the change,
-- unless the player has changed it again meanwhile (Bridge.FinishRun)
--
-- A row with remember keeps its value after the shop closes: in the core for the
-- game session, or in the core's KVP with "kvp". The value the row is defined
-- with is only its first one; once remembered, every new definition of the row
-- starts on the remembered value
--
-- A row with a default starts on it when it sets no value, knows whether it has
-- changed (event.changed), and its Option reads Restore Default while it has

local Util <const> = NativeLib.Util
local Format <const> = NativeLib.Format

---@class Values
---@field pending table<string, table> Each debounced change not run yet, by menu
--- key and item id: { menu, item, event, change, dueAt }.
---@field validations table<integer, table> Each validate function asked that has
--- not answered yet, by token: { owner, answer }.
---@field serial integer The last validation token handed out.
---@field remembered table<string, table> Each remembered value, by menu key and
--- item id: { value }.
local Values = {
    pending = {},
    validations = {},
    serial = 0,
    remembered = {},
}
NativeShop.Values = Values

Values.KINDS = { "options", "range", "toggle", "input" }

-- The validate checks the core has, by name
Values.CHECKS = { "integer", "number", "coords" }

-- The core's KVP key of a remembered value, by menu key and item id
local REMEMBER_KVP <const> = "value:%s:%s"

-- The most decimals a number shows when nothing says how many
local MAX_DECIMALS <const> = 6

-- The format kinds a range can show its value as (format.lua), each with whether
-- it takes decimals
local RANGE_FORMATS <const> = {
    number = true,
    percent = true,
    weight = true,
    money = false,
    distance = false,
    speed = false,
    temperature = false,
    duration = false,
}

Values.RANGE_FORMATS = RANGE_FORMATS

-- ===================================================================
-- Reading
-- ===================================================================

--- Gets the kind of value a row has: the first of options, range, toggle and input
--- it sets.
---@param item table? The row's item.
---@return string? kind "options", "range", "toggle" or "input"; nil for a row
--- without a value.
function Values.GetKind(item)
    local values = item and item.values
    if not values then return nil end
    if type(values.options) == "table" and #values.options > 0 then return "options" end
    if type(values.range) == "table" then return "range" end
    if values.toggle ~= nil and values.toggle ~= false then return "toggle" end
    if type(values.input) == "table" then return "input" end
end

-- The decimals counted for each number, as rows count the same few steps and
-- bounds again on every change; emptied once it holds DECIMALS_CACHE_SIZE numbers
local DECIMALS_CACHE_SIZE <const> = 1000
local decimalsCache = {}
local decimalsCached = 0

--- Counts the decimals a number is written with, up to MAX_DECIMALS.
---@param number number The number.
---@return integer decimals
local function countDecimals(number)
    local decimals = decimalsCache[number]
    if decimals then return decimals end

    local fraction = ("%." .. MAX_DECIMALS .. "f"):format(number):match("%.(%d-)0*$")
    decimals = fraction and #fraction or 0
    if decimalsCached >= DECIMALS_CACHE_SIZE then
        decimalsCache = {}
        decimalsCached = 0
    end

    decimalsCache[number] = decimals
    decimalsCached = decimalsCached + 1
    return decimals
end

--- Rounds a number to a number of decimals.
---@param number number The number.
---@param decimals integer The decimals to keep.
---@return number rounded
local function round(number, decimals)
    local scale = 10 ^ decimals
    local rounded = math.floor(number * scale + 0.5) / scale
    if decimals == 0 then return math.floor(rounded) end
    return rounded
end

-- The last range worked out for each item, kept until its range table, value or
-- wrap changes, as a change reads it several times over. Callers only read it
local rangeCache = setmetatable({}, { __mode = "k" })

--- Gets a range row's range, with its value snapped to a step and kept within it.
---@param item table? The row's item.
---@return table? range { value, min, max, step, decimals, wrap }; nil without a
--- range. Read only.
function Values.GetRange(item)
    local range = item and item.values.range
    if type(range) ~= "table" then return nil end

    local cached = rangeCache[item]
    if cached and cached.source == range and cached.from == item.values.value and cached.wrap == (item.values.wrap == true) then
        return cached
    end

    local min = tonumber(range.min) or 0
    local max = math.max(min, tonumber(range.max) or 100)
    local step = tonumber(range.step) or 1
    if step <= 0 then
        step = 1
    end

    local decimals = math.floor(tonumber(range.decimals) or math.max(countDecimals(step), countDecimals(min)))
    local value = tonumber(item.values.value) or min
    cached = {
        value = Values.Step(value, 0, min, max, step, false, decimals),
        min = min,
        max = max,
        step = step,
        decimals = decimals,
        wrap = item.values.wrap == true,
        source = range,
        from = item.values.value,
    }
    rangeCache[item] = cached
    return cached
end

--- Moves a value by a number of steps within min..max, wrapping past the ends when
--- asked. Every value a row steps (options, range, quantity, slider) moves this
--- way.
---@param value number The value now.
---@param delta integer How many steps to move, negative to move down; 0 snaps the
--- value to a step.
---@param min number The lowest value.
---@param max number The highest value.
---@param step number? The size of a step; 1 by default.
---@param wrap boolean? Whether to wrap past the ends instead of stopping at them.
---@param decimals integer? The decimals to round to; those of step by default.
---@return number value
function Values.Step(value, delta, min, max, step, wrap, decimals)
    step = step or 1
    decimals = decimals or countDecimals(step)

    -- Count the steps from min, and move by delta of them
    local last = math.floor((max - min) / step + 1e-9)
    local position = math.floor((value - min) / step + 0.5) + delta
    if wrap then
        position = position % (last + 1)
    else
        position = Util.Clamp(position, 0, last)
    end

    return round(min + position * step, decimals)
end

--- Checks whether a toggle row is on.
---@param item table The row's item.
---@return boolean on
local function isOn(item)
    return item.values.value == true
end

--- Gets the texts a toggle row shows for on and off: its own, else the game's On
--- and Off.
---@param item table The row's item.
---@return any on
---@return any off
local function getToggleTexts(item)
    local toggle = type(item.values.toggle) == "table" and item.values.toggle or {}
    return toggle.on or Util.GetGameText("MO_ON"), toggle.off or Util.GetGameText("MO_OFF")
end

--- Gets the text a range row shows for a value: its format, else the number in the
--- language.
---@param range table The row's range, as the item sets it.
---@param value number The value.
---@param decimals integer The decimals to show.
---@return string text
local function formatRange(range, value, decimals)
    local format = range.format
    if type(format) == "string" and RANGE_FORMATS[format] ~= nil then
        return Format.ToString(Format.Create(format, value, decimals))
    end

    local number = Format.Number(value, decimals)
    if format == nil then return number end

    return (Util.GetTextString(format):gsub("{value}", function()
        return number
    end))
end

--- Parses coordinates the player typed: three or four numbers (x, y, z and a
--- heading), split by commas or spaces, optionally inside vector3( ) or vector4( ).
---@param text string The text.
---@return number[]? numbers Nil when the text is not coordinates.
local function parseCoords(text)
    local inner = text:match("^vector[34]?%s*%((.*)%)$") or text
    local numbers = {}
    for part in inner:gmatch("[^,%s]+") do
        local number = tonumber(part)
        if not number then return nil end

        numbers[#numbers + 1] = number
    end

    if #numbers ~= 3 and #numbers ~= 4 then return nil end
    return numbers
end

--- Gets the value an input row hands its handlers: a number as is, and coordinates
--- as a vector3, or a vector4 with a heading.
---@param item table The row's item.
---@return any value
local function getInputValue(item)
    local value = item.values.value
    if item.values.validate ~= "coords" or type(value) ~= "string" then return value end

    local numbers = parseCoords(value)
    if not numbers then return value end
    if numbers[4] then return vector4(numbers[1], numbers[2], numbers[3], numbers[4]) end
    return vector3(numbers[1], numbers[2], numbers[3])
end

--- Gets the value a row hands its handlers as event.value: the chosen option's
--- position, the range's number, the toggle's true or false, or the input's text,
--- number or coordinates.
---@param item table? The row's item.
---@return any value Nil for a row without a value, or an input with nothing typed.
function Values.Get(item)
    local kind = Values.GetKind(item)
    if kind == "options" then
        return Util.Clamp(math.floor(tonumber(item.values.value) or 1), 1, #item.values.options)
    end
    if kind == "range" then return Values.GetRange(item).value end
    if kind == "toggle" then return isOn(item) end
    if kind == "input" then return getInputValue(item) end
end

--- Gets the text a row shows for a value of its own: the option's label, the
--- range's formatted number, On or Off, or what was typed (the input's placeholder
--- while nothing is).
---@param item table The row's item.
---@param value any The value, as the row keeps it in its value key.
---@return any text Nil for a row without a value.
local function getTextOf(item, value)
    local kind = Values.GetKind(item)
    if kind == "options" then
        local options = item.values.options
        return NativeShop.State.GetOptionLabel(options[Util.Clamp(math.floor(tonumber(value) or 1), 1, #options)])
    end

    if kind == "range" then
        return formatRange(item.values.range, tonumber(value) or 0, Values.GetRange(item).decimals)
    end

    if kind == "toggle" then
        local on, off = getToggleTexts(item)
        return value == true and on or off
    end

    if kind == "input" then
        if value == nil or value == "" then return item.values.input.placeholder end
        if type(value) == "number" then return Format.Number(value, countDecimals(value)) end
        return value
    end
end

--- Gets the text a row shows for its value: the chosen option's label, the range's
--- formatted number, On or Off, or what was typed (the input's placeholder while
--- nothing is).
---@param item table The row's item.
---@return any text Nil for a row without a value.
function Values.GetText(item)
    local kind = Values.GetKind(item)
    if kind == "range" then return getTextOf(item, Values.GetRange(item).value) end
    if kind then return getTextOf(item, item.values.value) end
end

--- Gets the label Select shows by default on a toggle or input row: Enable or
--- Disable for the toggle, and the game's Edit for the input.
---@param item table? The row's item.
---@return any? label Nil for other rows.
function Values.GetSelectLabel(item)
    local kind = Values.GetKind(item)
    if kind == "toggle" then
        return Util.GetText(isOn(item) and "values.disable" or "values.enable")
    end
    if kind == "input" then return Util.GetGameText("UI_SCF_SETTINGS_EDIT") end
end

--- Checks whether Select changes a row's value by itself: it flips a toggle and
--- edits an input.
---@param item table? The row's item.
---@return boolean
function Values.IsSelectable(item)
    local kind = Values.GetKind(item)
    return kind == "toggle" or kind == "input"
end

--- Fills in the row values a value row is written with (State.GetRowValues): a
--- range or toggle shows its text in the stepper's place, and an input its value as
--- the right text.
---@param item table The row's item.
---@param getChangedValues fun(): table Gets the row's values to change, copied
--- once.
function Values.FillRow(item, getChangedValues)
    local kind = Values.GetKind(item)
    if kind == "range" or kind == "toggle" then
        local changed = getChangedValues()
        changed.options = { Values.GetText(item) or "" }
        changed.value = 1
    elseif kind == "input" then
        getChangedValues().rightText = Values.GetText(item)
    end
end

-- ===================================================================
-- Remembering & Defaults
-- ===================================================================

--- Gets the key a row's debounced change and remembered value are kept under.
---@param menu table The menu.
---@param item table The row's item.
---@return string key
local function getRowKey(menu, item)
    return menu.key .. "\0" .. tostring(item.id)
end

--- Gets how a value row remembers its value: its remember key, else its menu's.
---@param menu table The menu.
---@param item table The row's item.
---@return string? mode "session" or "kvp"; nil when the row does not remember.
local function getRememberMode(menu, item)
    if not Values.GetKind(item) then return nil end

    local remember = item.values.remember
    if remember == nil then
        remember = menu.values.remember
    end

    if remember == true or remember == "session" then return "session" end
    if remember == "kvp" then return "kvp" end
end

--- Checks whether a value fits a row's kind: a number for options and range, true
--- or false for a toggle, and a text, a number or nothing for an input.
---@param kind string The row's kind.
---@param value any The value.
---@return boolean
local function fitsKind(kind, value)
    if kind == "options" or kind == "range" then return type(value) == "number" end
    if kind == "toggle" then return type(value) == "boolean" end
    return value == nil or type(value) == "string" or type(value) == "number"
end

--- Writes a value as a KVP string: its type's letter, then the value.
---@param value any A number, true or false, a text or nil.
---@return string text
local function toKvp(value)
    if type(value) == "boolean" then return value and "b:1" or "b:0" end
    if type(value) == "number" then return "n:" .. tostring(value) end
    if type(value) == "string" then return "s:" .. value end
    return "e:"
end

--- Reads a value written by toKvp.
---@param text string? The KVP string.
---@return table? saved { value }; nil when nothing was saved.
local function fromKvp(text)
    if type(text) ~= "string" then return nil end

    local kind = text:sub(1, 2)
    local rest = text:sub(3)
    if kind == "b:" then return { value = rest == "1" } end
    if kind == "n:" then return tonumber(rest) and { value = tonumber(rest) } or nil end
    if kind == "s:" then return { value = rest } end
    if kind == "e:" then return { value = nil } end
end

--- Gets a row's remembered value, from the session, else from the core's KVP.
---@param menu table The menu.
---@param item table The row's item.
---@param mode string "session" or "kvp".
---@return table? saved { value }; nil when nothing is remembered.
local function getRemembered(menu, item, mode)
    local key = getRowKey(menu, item)
    local saved = Values.remembered[key]
    if saved == nil and mode == "kvp" then
        saved = fromKvp(GetResourceKvpString(REMEMBER_KVP:format(menu.key, tostring(item.id))))
        Values.remembered[key] = saved
    end

    return saved
end

--- Sets a new row's first value as it is defined: the remembered one when the row
--- remembers one that fits it, else its default when it sets no value.
---@param menu table The menu.
---@param item table The row's item.
function Values.Restore(menu, item)
    local kind = Values.GetKind(item)
    if not kind then return end

    local values = item.values
    if values.value == nil and values.default ~= nil then
        values.value = values.default
    end

    local mode = getRememberMode(menu, item)
    local saved = mode and getRemembered(menu, item, mode)
    if saved and fitsKind(kind, saved.value) then
        values.value = saved.value
    end
end

--- Remembers a row's value as it is now, when the row remembers.
---@param menu table The menu.
---@param item table The row's item.
function Values.Remember(menu, item)
    local mode = getRememberMode(menu, item)
    if not mode then return end

    local value = item.values.value
    Values.remembered[getRowKey(menu, item)] = { value = value }
    if mode == "kvp" then
        SetResourceKvp(REMEMBER_KVP:format(menu.key, tostring(item.id)), toKvp(value))
    end
end

--- Gets a value as a row compares it: the option's position, the range's snapped
--- number, true or false, or the input's text with nothing typed as nil.
---@param item table The row's item.
---@param kind string The row's kind.
---@param value any The value, as the row keeps it.
---@return any compared
local function getComparable(item, kind, value)
    if kind == "options" then
        return Util.Clamp(math.floor(tonumber(value) or 1), 1, #item.values.options)
    end

    if kind == "range" then
        local range = Values.GetRange(item)
        return Values.Step(tonumber(value) or range.min, 0, range.min, range.max, range.step, false, range.decimals)
    end

    if kind == "toggle" then return value == true end
    if value == "" then return nil end
    return value
end

--- Checks whether a value row with a default has a value other than its default.
---@param item table? The row's item.
---@return boolean changed False for a row without a value or a default.
function Values.IsChanged(item)
    local kind = Values.GetKind(item)
    if not kind or item.values.default == nil then return false end
    return getComparable(item, kind, item.values.value) ~= getComparable(item, kind, item.values.default)
end

--- Gets whether a row's value differs from its default, as events carry it.
---@param item table? The row's item.
---@return boolean? changed Nil for a row without a value or a default.
function Values.GetChanged(item)
    if not Values.GetKind(item) or item.values.default == nil then return nil end
    return Values.IsChanged(item)
end

-- ===================================================================
-- Changing
-- ===================================================================

--- Runs a row's change now: onChange, then "change".
---@param menu table The menu.
---@param item table? The row's item.
---@param event table The change event.
---@param change table? { value, previous } as a value row keeps them, to roll the
--- value back.
local function runChange(menu, item, event, change)
    local slot = item and item.values.onChange
    if slot == nil then
        slot = menu.values.onChange
    end

    if type(slot) == "string" then
        NativeShop.Bridge.RunHandler(menu.owner, slot, event, nil, change)
    end

    NativeShop.Bridge.Emit(menu.owner, "change", event)
end

--- Runs a row's change, or holds it until the player has stopped changing the row
--- for its debounce. A change held already keeps its previous, so the one that runs
--- spans them all.
---@param menu table The menu.
---@param item table? The row's item.
---@param event table The change event, with value and previous.
---@param change table? For a change of a value row's value: { previous }, the
--- value before as the row keeps it, so a refused change can be rolled back. Nil
--- for other changes.
function Values.Change(menu, item, event, change)
    if change and item then
        change.value = item.values.value
        event.changed = Values.GetChanged(item)
        Values.Remember(menu, item)
    else
        change = nil
    end

    local debounce = item and tonumber(item.values.debounce)
    if not debounce or debounce <= 0 then
        runChange(menu, item, event, change)
        return
    end

    local key = getRowKey(menu, item)
    local held = Values.pending[key]
    if held then
        event.previous = held.event.previous
        if change and held.change then
            change.previous = held.change.previous
        end
    end

    Values.pending[key] = {
        menu = menu,
        item = item,
        event = event,
        change = change,
        dueAt = GetGameTimer() + debounce,
    }
end

--- Puts a row's value back after its onChange refused or failed, and emits "change"
--- with rolledBack, so bound stores follow. Nothing happens when the player has
--- changed the row again since.
---@param menu table The menu.
---@param item table The row's item.
---@param change table { value, previous } as the row keeps them.
---@param event table The change event onChange got.
---@return boolean rolledBack
function Values.RollBack(menu, item, change, event)
    if item.values.value ~= change.value then return false end

    item.values.value = change.previous
    Values.Remember(menu, item)
    NativeShop.Render.Mark(menu, item, { row = true, details = true, prompts = true })

    local rolled = Util.Copy(event)
    rolled.value = Values.Get(item)
    rolled.previous = event.value
    rolled.text = Util.GetTextString(Values.GetText(item))
    rolled.changed = Values.GetChanged(item)
    rolled.rolledBack = true
    NativeShop.Bridge.Emit(menu.owner, "change", rolled)
    return true
end

--- Lets a row's held change start from where a refused change started, so it rolls
--- back past that one too if it is refused.
---@param menu table The menu.
---@param item table The row's item.
---@param change table The refused change: { value, previous } as the row keeps
--- them.
function Values.Rebase(menu, item, change)
    local held = Values.pending[getRowKey(menu, item)]
    if held and held.change and held.change.previous == change.value then
        held.change.previous = change.previous
    end
end

--- Makes a rolled back change again, as Retry is pressed: shows the value it
--- retries, then runs onChange and "change" with the event they got before. Nothing
--- happens when the row no longer has the value it was rolled back to.
---@param menu table The menu.
---@param item table The row's item.
---@param change table { value, previous } as the row keeps them.
---@param event table The change event onChange got.
function Values.Redo(menu, item, change, event)
    if item.values.value ~= change.previous then return end

    item.values.value = change.value
    Values.Remember(menu, item)
    NativeShop.Render.Mark(menu, item, { row = true, details = true, prompts = true })
    runChange(menu, item, Util.Copy(event), { value = change.value, previous = change.previous })
end

--- Runs a row's held change now, as the player leaves the row or the menu.
---@param menu table The menu.
---@param item table? The row's item; nil runs every held change of the menu.
function Values.Flush(menu, item)
    for key, held in pairs(Values.pending) do
        if held.menu.key == menu.key and (item == nil or held.item.id == item.id) then
            Values.pending[key] = nil
            runChange(held.menu, held.item, held.event, held.change)
        end
    end
end

--- Runs every held change, as the shop closes.
function Values.FlushAll()
    local pending = Values.pending
    Values.pending = {}
    for _, held in pairs(pending) do
        runChange(held.menu, held.item, held.event, held.change)
    end
end

--- Runs the held changes that are due. Called every frame by render.lua.
function Values.RunFrame()
    if next(Values.pending) == nil then return end

    local now = GetGameTimer()
    for key, held in pairs(Values.pending) do
        if now >= held.dueAt then
            Values.pending[key] = nil
            runChange(held.menu, held.item, held.event, held.change)
        end
    end
end

--- Moves a range or toggle row's value for left and right, and runs its change.
---@param menu table The menu.
---@param item table The row's item.
---@param delta integer The steps to move; a toggle flips on any.
---@param createEvent fun(): table Creates the row's event.
---@param noWrap boolean? Stops a range at its ends although it wraps, for a typed
--- value.
---@return boolean moved Whether the value changed.
function Values.Adjust(menu, item, delta, createEvent, noWrap)
    local kind = Values.GetKind(item)
    local previous, value
    if kind == "range" then
        local range = Values.GetRange(item)
        previous = range.value
        value = Values.Step(range.value, delta, range.min, range.max, range.step, range.wrap and not noWrap, range.decimals)
    elseif kind == "toggle" then
        if delta == 0 then return false end

        previous = isOn(item)
        value = not previous
    else
        return false
    end

    if value == previous then return false end

    -- Let the "before" handlers keep the value, then change it
    local event = createEvent()
    event.value = value
    event.previous = previous
    event.text = Util.GetTextString(getTextOf(item, value))
    if not NativeShop.Bridge.Check(menu.owner, "change", Util.Copy(event)) then return false end

    item.values.value = value
    NativeShop.List.UpdateRow(item)
    NativeShop.Render.WriteDetails()
    NativeShop.Render.WritePrompts()
    Values.Change(menu, item, event, { previous = previous })
    return true
end

--- Puts a value row back on its default, as Restore Default is pressed or
--- Item:Reset is called: runs the "before" handlers, then onChange and "change"
--- with reset = true, as any change.
---@param menu table The menu.
---@param item table The row's item.
---@param createEvent fun(): table Creates the row's event.
---@return boolean reset Whether the value changed.
function Values.Reset(menu, item, createEvent)
    if not Values.IsChanged(item) then return false end

    -- Work out the value and text the row will have, by putting the default on it
    -- for a moment
    local old = item.values.value
    local event = createEvent()
    event.previous = event.value
    item.values.value = item.values.default
    event.value = Values.Get(item)
    event.text = Util.GetTextString(Values.GetText(item))
    if Values.GetKind(item) == "options" then
        event.option = event.text
    end

    event.reset = true
    item.values.value = old

    -- Let the "before" handlers keep the value, then change it
    if not NativeShop.Bridge.Check(menu.owner, "change", Util.Copy(event)) then return false end

    item.values.value = item.values.default
    NativeShop.Render.Mark(menu, item, { row = true, details = true, prompts = true })
    Values.Change(menu, item, event, { previous = old })
    return true
end

-- ===================================================================
-- Typing
-- ===================================================================

--- Gets the text of an option as the player would type it: lowercase, without color
--- codes.
---@param option any The option.
---@return string text
local function getTypedOption(option)
    local label = Util.GetTextString(NativeShop.State.GetOptionLabel(option)) or ""
    return (label:gsub("~[^~]*~", "")):lower():match("^%s*(.-)%s*$")
end

--- Finds the option the player means by what they typed: the one whose label it is,
--- else the one at that position, else the first whose label starts with it, else
--- the first that has it.
---@param item table The row's item.
---@param text string What the player typed, trimmed.
---@return integer? index The option's position; nil when none matches.
function Values.MatchOption(item, text)
    local options = item.values.options
    local typed = text:lower()
    local labels = {}
    for index, option in ipairs(options) do
        labels[index] = getTypedOption(option)
        if labels[index] == typed then return index end
    end

    local position = tonumber(text)
    if position and position == math.floor(position) and position >= 1 and position <= #options then
        return position
    end

    for index, label in ipairs(labels) do
        if label:sub(1, #typed) == typed then return index end
    end

    for index, label in ipairs(labels) do
        if label:find(typed, 1, true) then return index end
    end
end

--- Gets how a range row's numbers are typed: in the small unit of its format kind
--- (see Format.GetTypingUnit), with the row's decimals (two fewer for whole
--- percents).
---@param item table The row's item.
---@return table unit { scale, offset, numeric, write, text }: numeric when only
--- digits are typed, write(value) writes a value of the row as it is typed with its
--- unit, and text(value) without it.
local function getTypingUnit(item)
    local range = Values.GetRange(item)
    local format = item.values.range.format
    local kind = type(format) == "string" and RANGE_FORMATS[format] ~= nil and format or nil
    local scale, offset, write = Format.GetTypingUnit(kind)

    local decimals = range.decimals
    if kind == "percent" then
        decimals = math.max(0, decimals - 2)
    end

    --- Gets a value of the row as it is typed, rounded.
    ---@param value number The value.
    ---@return number typed
    ---@return integer decimals The decimals it has, without trailing zeros.
    local function toTyped(value)
        local typed = round(value * scale + offset, decimals)
        return typed, countDecimals(typed)
    end

    return {
        scale = scale,
        offset = offset,
        numeric = scale == 1 and offset == 0 and decimals == 0 and range.min >= 0,
        write = function(value)
            local typed, shown = toTyped(value)
            if kind == nil and format ~= nil then
                return formatRange(item.values.range, typed, shown)
            end
            return write(typed, shown)
        end,
        text = function(value)
            local typed, shown = toTyped(value)
            local text = ("%." .. shown .. "f"):format(typed)
            return (text:gsub("%.", Format.GetDecimalMark()))
        end,
    }
end

--- Reads the value a player typed on a range row: a number in the row's typing
--- unit, within the range (half a step past an end counts as the end), snapped to a
--- step.
---@param item table The row's item.
---@param text string What the player typed, trimmed.
---@return boolean ok
---@return any value The value; the reason why not when ok is false.
function Values.ReadTypedRange(item, text)
    local range = Values.GetRange(item)
    local unit = getTypingUnit(item)
    local typed = Format.ParseNumber(text)
    if not typed then return false, Util.GetText("values.number") end

    local value = (typed - unit.offset) / unit.scale
    local slack = range.step / 2
    if value < range.min - slack or value > range.max + slack then
        return false, Util.GetText("values.between", {
            min = unit.write(range.min),
            max = unit.write(range.max),
        })
    end

    return true, Values.Step(Util.Clamp(value, range.min, range.max), 0, range.min, range.max, range.step, false, range.decimals)
end

--- Waits for the player to close the keyboard opened for a row, then finds the
--- row again under its menu's key, as the menu may have been defined again
--- meanwhile. Only a thread can call it.
---@param id any The keyboard's id, from Keyboard.Show.
---@param menu table The menu the row was on.
---@param item table The row's item.
---@param kind string The kind of value the row had.
---@param session table? The session the keyboard was opened in.
---@return string? text What the player typed, trimmed; nil when they canceled,
--- the shop closed, or the row is gone or has another kind of value.
---@return table? current The row's menu.
---@return table? row The row's item.
local function waitForTyped(id, menu, item, kind, session)
    local result = NativeShop.Keyboard.Take(id)
    while not result do
        Wait(0)
        result = NativeShop.Keyboard.Take(id)
    end

    local current = NativeShop.State.GetMenu(menu.key)
    local row = current and current.byId[item.id]
    if result.status ~= "done" or not row or NativeShop.Nav.session ~= session or Values.GetKind(row) ~= kind then
        return nil
    end

    return (result.text or ""):match("^%s*(.-)%s*$"), current, row
end

--- Shows why what the player typed can't be used, on the row's tooltip, with the
--- error sound.
---@param menu table The row's menu.
---@param row table The row's item.
---@param reason any Why, as a text.
local function showTypedError(menu, row, reason)
    NativeShop.Results.Show(menu, row.id, false, reason)
    Util.PlaySound("NAV_ERROR")
end

--- Creates the keyboard definition for typing a value on a range or options row.
---@param item table The row's item.
---@param kind string? The row's kind of value.
---@return table? definition Nil for a row of another kind.
local function createTypingDefinition(item, kind)
    local definition = { title = item.values.label }
    if kind == "range" then
        local range = Values.GetRange(item)
        local unit = getTypingUnit(item)
        definition.description = Util.GetText("values.between", {
            min = unit.write(range.min),
            max = unit.write(range.max),
        })
        definition.default = unit.text(range.value)
        definition.type = unit.numeric and "numeric" or "default"
        definition.maxLength = 20
        return definition
    end

    if kind ~= "options" then return nil end

    definition.description = Util.GetText("values.typeOption")
    definition.default = ""
    definition.maxLength = 60
    return definition
end

--- Reads what the player typed on a range or options row.
---@param row table The row's item.
---@param kind string "range" or "options".
---@param text string What the player typed, trimmed.
---@return boolean ok Whether the row can move to it.
---@return any value The range's number or the option's position, else why not.
local function readTypedValue(row, kind, text)
    if kind == "range" then return Values.ReadTypedRange(row, text) end

    local value = Values.MatchOption(row, text)
    if value == nil then return false, Util.GetText("values.noOption", { text = text }) end
    return true, value
end

--- Opens the keyboard on a range or options row, as its Type prompt is pressed, to
--- jump straight to a value: a number on a range, an option's name or number on
--- options. A value that can't be used shows why on the row's tooltip, with the
--- error sound.
---@param menu table The menu.
---@param item table The row's item.
---@param apply fun(menu: table, item: table, value: any) Moves the row to the
--- value typed: a range's number or an option's position.
function Values.TypeIn(menu, item, apply)
    local kind = Values.GetKind(item)
    local definition = createTypingDefinition(item, kind)
    if not definition then return end

    local id = NativeShop.Keyboard.Show(menu.owner, definition)
    if not id then return end

    -- Wait for the player's text in a thread, then move the row to it
    local session = NativeShop.Nav.session
    CreateThread(function()
        local text, current, row = waitForTyped(id, menu, item, kind, session)
        if not text or text == "" then return end

        local ok, value = readTypedValue(row, kind, text)
        if not ok then
            showTypedError(current, row, value)
            return
        end

        apply(current, row, value)
    end)
end

-- ===================================================================
-- Input
-- ===================================================================

--- Checks a number against an input's min and max.
---@param input table The row's input.
---@param number number The number.
---@return boolean ok
---@return any? reason Why not.
local function checkBounds(input, number)
    local min = tonumber(input.min)
    local max = tonumber(input.max)
    if min and max and (number < min or number > max) then
        return false, Util.GetText("values.between", {
            min = Format.Number(min, countDecimals(min)),
            max = Format.Number(max, countDecimals(max)),
        })
    end

    if min and number < min then
        return false, Util.GetText("values.atLeast", {
            min = Format.Number(min, countDecimals(min)),
        })
    end
    if max and number > max then
        return false, Util.GetText("values.atMost", {
            max = Format.Number(max, countDecimals(max)),
        })
    end
    return true
end

--- Checks what the player typed with the core's own checks: required, then
--- validate's built-in check with input's min and max. A number input (type
--- "numeric") checks as a number.
---@param item table The row's item.
---@param text string What the player typed, trimmed.
---@return boolean ok
---@return any value The value to keep: a number for integer and number,
--- coordinates written out evenly, else the text; nil for nothing typed. The reason
--- why not when ok is false.
function Values.CheckInput(item, text)
    local input = item.values.input
    if text == "" then
        if input.required then return false, Util.GetText("values.required") end
        return true, nil
    end

    local check = item.values.validate
    if check == nil and input.type == "numeric" then
        check = "number"
    end

    if check == "integer" or check == "number" then
        local number = tonumber(text)
        if not number or number ~= number or number == math.huge or number == -math.huge then
            return false, Util.GetText("values." .. check)
        end

        if check == "integer" and number ~= math.floor(number) then
            return false, Util.GetText("values.integer")
        end

        local ok, reason = checkBounds(input, number)
        if not ok then return false, reason end
        if check == "integer" then return true, math.floor(number) end
        return true, number
    end

    if check == "coords" then
        local numbers = parseCoords(text)
        if not numbers then return false, Util.GetText("values.coords") end

        local parts = {}
        for index, number in ipairs(numbers) do
            parts[index] = ("%.2f"):format(number)
        end

        return true, table.concat(parts, ", ")
    end

    return true, text
end

--- Asks a row's validate function, in its resource, whether to keep what the player
--- typed, and waits with the row busy. Call it from a thread.
---@param menu table The menu.
---@param item table The row's item.
---@param event table The row's event, with value (the text typed).
---@return boolean ok
---@return any? reason Why not.
local function askValidate(menu, item, event)
    Values.serial = Values.serial + 1
    local token = Values.serial
    local session = NativeShop.Nav.session
    Values.validations[token] = { owner = menu.owner }
    local busy = NativeShop.Busy.Start(menu.owner, {
        scope = "item",
        key = menu.key,
        id = item.id,
        press = true,
    })
    local answer = NativeShop.Bridge.Validate(menu.owner, item.values.validate, token, event)

    -- Wait for a validator that waits, as long as the shop stays open
    if answer == "waiting" then
        while Values.validations[token] and not Values.validations[token].answer and NativeShop.Nav.session == session do
            Wait(0)
        end

        answer = Values.validations[token] and Values.validations[token].answer
    end

    Values.validations[token] = nil
    NativeShop.Busy.Finish(busy)
    if type(answer) ~= "table" then return false, nil end

    return answer.ok ~= false, answer.reason
end

--- Takes the answer of a validate function that waited, from the export its
--- resource calls once it returns.
---@param owner string The resource that answers.
---@param token integer The validation's token, from the "validate" call.
---@param ok any What the function returned first; only false refuses.
---@param reason any? Why not, when it refuses.
function Values.FinishValidate(owner, token, ok, reason)
    local validation = Values.validations[token]
    if not validation or validation.owner ~= owner then return end

    validation.answer = { ok = ok, reason = reason }
end

--- Checks what the player typed on an input row: the core's checks, then the
--- row's validate function. Call it from a thread.
---@param menu table The row's menu.
---@param row table The row's item.
---@param text string What the player typed, trimmed.
---@param createEvent fun(): table Creates the row's event.
---@return boolean ok Whether the row keeps it.
---@return any kept The value to keep, else why not.
local function checkTypedInput(menu, row, text, createEvent)
    local ok, kept = Values.CheckInput(row, text)
    if not ok or type(row.values.validate) ~= "string" or Util.Contains(Values.CHECKS, row.values.validate) then
        return ok, kept
    end

    local event = createEvent()
    event.value = text
    local valid, reason = askValidate(menu, row, event)
    if not valid then return false, reason end
    return ok, kept
end

--- Keeps a typed value on an input row and runs the change, unless a "before"
--- handler keeps the old value.
---@param menu table The row's menu.
---@param row table The row's item.
---@param text string What the player typed, trimmed.
---@param kept any The value to keep.
---@param createEvent fun(): table Creates the row's event.
local function keepTypedInput(menu, row, text, kept, createEvent)
    -- Build the event with the new value, putting the old one back until the
    -- "before" handlers allow it
    local previous = Values.Get(row)
    local old = row.values.value
    row.values.value = kept
    local event = createEvent()
    event.value = Values.Get(row)
    event.previous = previous
    event.text = text
    row.values.value = old
    if not NativeShop.Bridge.Check(menu.owner, "change", Util.Copy(event)) then return end

    -- Keep it, write the row and run the change
    row.values.value = kept
    NativeShop.List.UpdateRow(row)
    NativeShop.Render.WriteDetails()
    NativeShop.Render.WritePrompts()
    Values.Change(menu, row, event, { previous = old })
end

--- Edits an input row as Select is pressed: shows the keyboard with its value,
--- checks what the player typed, then keeps it and runs the change, or shows why
--- not on the row.
---@param menu table The menu.
---@param item table The row's item.
---@param createEvent fun(): table Creates the row's event.
function Values.Edit(menu, item, createEvent)
    -- Show the keyboard with the row's value
    local input = item.values.input
    local value = item.values.value
    local id = NativeShop.Keyboard.Show(menu.owner, {
        title = input.title or item.values.label,
        description = input.description,
        default = value ~= nil and tostring(value) or "",
        maxLength = input.maxLength,
        type = input.type,
    })
    if not id then return end

    -- Wait for the player's text in a thread, then check it
    local session = NativeShop.Nav.session
    CreateThread(function()
        local text, current, row = waitForTyped(id, menu, item, "input", session)
        if not text then return end

        local ok, kept = checkTypedInput(current, row, text, createEvent)
        if not ok then
            showTypedError(current, row, kept)
            return
        end

        -- Keep the new value unless it is the same
        if kept ~= row.values.value then
            keepTypedInput(current, row, text, kept, createEvent)
        end
    end)
end
