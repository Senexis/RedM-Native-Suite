-- The score stack: the bottom right list of rows the game's MP HUD keeps under
-- MpHudDataStore.bottomRightStack. It has its own owner and handle, apart from
-- the central block: one stack at a time, next to a HUD or alone. Each row is
-- one of the stack's templates in its own container; the list is refilled only
-- when its containers or their order change

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Keys <const> = NativeLib.Keys
local Consumers <const> = NativeLib.Consumers
local State <const> = NativeHud.State

---@class StackState
---@field current table? The stack on screen: { id, owner, visible, rows, serial }.
---@field serial integer The last stack id handed out.
---@field sequence string? The list's containers and templates as last inserted.
---@field entries table<string, true> The row containers written, by path.
local Stack = {
    current = nil,
    serial = 0,
    sequence = nil,
    entries = {},
}
NativeHud.Stack = Stack

local ROOT <const> = "MpHudDataStore.bottomRightStack"
local LIST <const> = ROOT .. ".itemCreationList"

-- The row templates the stack's item creator knows, by row kind. The fourth one,
-- item_text_with_pickups, has no widget in the game's UI files, so it isn't
-- offered
local TEMPLATES <const> = {
    texts = "item_two_textfields",
    time = "item_text_with_time",
    meter = "item_text_with_meter",
}

-- The kind a row is when it names none
local DEFAULT_KIND <const> = "texts"

-- A row's default colors, as the game's UI files set them; the background draws
-- at the widget's own alpha
local BACKGROUND_COLOR <const> = "COLOR_BLACK"
local TRACK_COLOR <const> = "COLOR_WHITE"
local FILL_COLOR <const> = "COLOR_RED"

-- The keys a row takes, and what kind of value each is. Keys another kind of row
-- uses are kept, so switching kind shows them
local ROW_KEYS <const> = {
    id = "id",
    kind = "kind",
    text = "text",
    rightText = "text",
    time = "duration",
    value = "number",
    fillColor = "color",
    trackColor = "color",
    backgroundColor = "color",
}

-- The keys the stack takes besides its rows
local STACK_KEYS <const> = {
    visible = "boolean",
}

-- The kinds of value only the stack takes, besides NativeLib.Keys' own
local KINDS <const> = {
    id = function(value)
        return type(value) == "string" or type(value) == "number"
    end,
    kind = function(value)
        return TEMPLATES[value] ~= nil
    end,
    color = function(value)
        return type(value) == "string" or type(value) == "number"
    end,
    text = function(value)
        return type(value) == "string" or type(value) == "number" or (type(value) == "table" and type(value.gameText) == "string")
    end,
    duration = function(value)
        return type(value) == "number" and value >= 0 and value < math.huge
    end,
}

--- Gets a color's hash from its name or hash.
---@param color any A color name such as "COLOR_BLUE", a hash, or nil.
---@param default string The color when none is given.
---@return integer hash
local function getColor(color, default)
    if type(color) == "number" then return color end
    return Util.GetHash(color or default)
end

-- The string a text value shows, as the HUD's parts get it
local getText <const> = NativeHud.Render.GetText

--- Drops unknown keys and keys of the wrong kind, with a warning.
---@param owner string The resource that gave them.
---@param what string What they are, for the warning.
---@param value table The keys.
---@param keys table<string, string> The keys it takes and their kinds.
---@return table value The keys it takes.
local function checkKeys(owner, what, value, keys)
    return Keys.Check(value, keys, {
        owner = owner,
        what = what,
        kinds = KINDS,
        copy = false,
    })
end

-- ===================================================================
-- Fields
-- ===================================================================

--- Gets the kind a row shows as.
---@param row table
---@return string kind
local function getKind(row)
    return row.values.kind or DEFAULT_KIND
end

--- Writes one row's container. A kind change gets a new container, as a list
--- row's template can't change in place.
---@param row table The row: { serial, values }.
---@return string path The container.
---@return string template
local function writeRow(row)
    local values = row.values
    local kind = getKind(row)
    local path = ("%s.row%d_%s"):format(ROOT, row.serial, kind)

    Bind.Set(path .. ".backgroundColor", "hash", getColor(values.backgroundColor, BACKGROUND_COLOR))
    if kind == "texts" then
        Bind.Set(path .. ".leftTextfield", "raw", getText(values.text))
        Bind.Set(path .. ".rightTextfield", "raw", getText(values.rightText))
    elseif kind == "time" then
        Bind.Set(path .. ".text", "raw", getText(values.text))
        -- The game's time converter (HH_MM_SS) formats milliseconds as H:MM:SS
        -- and shows 0:00:00 for anything else, strings included
        Bind.Set(path .. ".time", "int", math.floor(values.time or 0))
    else
        Bind.Set(path .. ".text", "raw", getText(values.text))
        Bind.Set(path .. ".value", "float", Util.Clamp(values.value or 0, 0, 1))
        Bind.Set(path .. ".trackColor", "hash", getColor(values.trackColor, TRACK_COLOR))
        Bind.Set(path .. ".fillColor", "hash", getColor(values.fillColor, FILL_COLOR))
    end

    return path, TEMPLATES[kind]
end

--- Writes the stack's rows and visibility, refilling the list when needed. The
--- panel draws its list bottom up, so rows go in bottom first.
---@param stack table? The stack, or nil to empty the list.
local function render(stack)
    local entries = {}
    local order = {}
    local rows = stack and stack.rows or {}
    for index = #rows, 1, -1 do
        local path, template = writeRow(rows[index])
        entries[#entries + 1] = { path, template }
        order[#order + 1] = path .. "=" .. template
    end

    Bind.Set(ROOT .. ".isVisible", "bool", stack ~= nil and stack.visible and #rows > 0)

    local sequence = table.concat(order, " ")
    if sequence == Stack.sequence then return end

    Bind.MarkList(LIST)
    Bind.ClearList(LIST)
    for index, entry in ipairs(entries) do
        Bind.Insert(LIST, entry[1], entry[2], index - 1)
    end

    -- Containers of rows that went, or changed kind, are removed and forgotten
    local used = {}
    for _, entry in ipairs(entries) do
        used[entry[1]] = true
    end

    for path in pairs(Stack.entries) do
        if not used[path] then
            Bind.Remove(path)
        end
    end

    Stack.entries = used
    Stack.sequence = sequence
end

--- Writes the stack, logging a failed write instead of throwing it.
---@param stack table? The stack, or nil to empty the list.
local function apply(stack)
    local ok, reason = pcall(render, stack)
    if not ok then
        Util.Error("Writing the score stack failed:", {
            { "Resource", stack and stack.owner or "none" },
            { "Reason", tostring(reason) },
        })
    end
end

-- ===================================================================
-- Rows
-- ===================================================================

--- Makes a row from its keys.
---@param stack table The stack it joins.
---@param values table The row's keys.
---@return table row { serial, values }.
local function newRow(stack, values)
    stack.serial = stack.serial + 1
    local row = { serial = stack.serial, values = {} }
    if type(values) == "table" then
        State.Merge(row.values, checkKeys(stack.owner, "A score stack row", values, ROW_KEYS))
    end

    return row
end

--- Finds a row of the stack by its serial.
---@param stack table
---@param serial integer
---@return table? row
---@return integer? position From 1 at the top.
local function findRow(stack, serial)
    for position, row in ipairs(stack.rows) do
        if row.serial == serial then return row, position end
    end

    return nil, nil
end

--- Lists the serials of the stack's rows, top to bottom.
---@param stack table
---@return integer[] serials
local function getSerials(stack)
    local serials = {}
    for _, row in ipairs(stack.rows) do
        serials[#serials + 1] = row.serial
    end

    return serials
end

--- Replaces every row of the stack.
---@param stack table
---@param rows table[] The rows' keys, top to bottom.
local function setRows(stack, rows)
    stack.rows = {}
    for _, values in ipairs(rows) do
        stack.rows[#stack.rows + 1] = newRow(stack, values)
    end
end

--- Merges the stack's own keys and its rows from a definition or a patch.
---@param stack table
---@param patch table visible, rows.
local function mergeStack(stack, patch)
    if patch.rows ~= nil then
        setRows(stack, type(patch.rows) == "table" and patch.rows or {})
    end

    local own = {}
    for key, value in pairs(patch) do
        if key ~= "rows" then
            own[key] = value
        end
    end

    own = checkKeys(stack.owner, "The score stack", own, STACK_KEYS)
    if own.visible ~= nil then
        stack.visible = own.visible == true
    end
end

--- Clamps a position from 1 at the top into the rows' range.
---@param position any The position, or nil for the bottom.
---@param count integer How many places there are.
---@return integer position
local function clampPosition(position, count)
    position = math.tointeger(tonumber(position)) or count
    return Util.Clamp(position, 1, math.max(count, 1))
end

-- ===================================================================
-- The Stack on Screen
-- ===================================================================

--- Gets the stack on screen when it has an id.
---@param id integer The stack's id.
---@return table? stack Nil when that stack was hidden or replaced.
function Stack.Get(id)
    local stack = Stack.current
    if stack and stack.id == id then return stack end
    return nil
end

--- Gets the stack on screen when the caller owns it and it has an id, warning in
--- debug mode otherwise.
---@param id integer The stack's id.
---@param call string The call's name, for the warning.
---@return table? stack
local function getOwned(id, call)
    local stack = Stack.Get(id)
    local caller = Consumers.GetCaller()
    if not stack or stack.owner ~= caller then
        Util.DebugWarn(caller, "A score stack call was for a stack that was hidden or replaced, so it does nothing:", { { "Call", call }, { "Stack", id } }, "stackStale:" .. call)
        return nil
    end

    return stack
end

--- Shows a new stack, replacing the one on screen.
---@param owner string The resource showing it.
---@param definition table rows, visible.
---@return integer id The stack's id.
---@return integer[] rows The rows' serials, top to bottom.
function Stack.Show(owner, definition)
    local previous = Stack.current
    Stack.serial = Stack.serial + 1
    local stack = {
        id = Stack.serial,
        owner = owner,
        visible = true,
        rows = {},
        serial = 0,
    }

    mergeStack(stack, definition)
    Stack.current = stack

    if previous and previous.owner ~= owner then
        TriggerEvent(NativeHud.NAME .. ":stackReplaced", previous.owner, owner)
    end

    apply(stack)
    TriggerEvent(NativeHud.NAME .. ":stackShown", owner)
    return stack.id, getSerials(stack)
end

--- Hides the stack on screen.
---@param id integer? The stack's id; nil hides whatever stack is on screen.
---@return boolean ok False when that stack was already hidden or replaced.
function Stack.Hide(id)
    local stack = Stack.current
    if not stack or (id ~= nil and stack.id ~= id) then return false end

    Stack.current = nil
    apply(nil)
    TriggerEvent(NativeHud.NAME .. ":stackHidden", stack.owner)
    return true
end

--- Hides the stack on screen when a resource owns it.
---@param owner string The resource's name.
---@return boolean ok False when that resource has no stack on screen.
function Stack.HideOwnedBy(owner)
    local stack = Stack.current
    if not stack or stack.owner ~= owner then return false end
    return Stack.Hide(stack.id)
end

--- Takes the stack off at once, for when this resource stops.
function Stack.Release()
    Stack.current = nil
    apply(nil)
end

-- ===================================================================
-- Exports
-- ===================================================================

exports("ShowStack", function(definition)
    return Stack.Show(Consumers.GetCaller(), type(definition) == "table" and definition or {})
end)

exports("UpdateStack", function(id, patch)
    local stack = getOwned(id, "UpdateStack")
    if not stack then return false, nil end

    mergeStack(stack, type(patch) == "table" and patch or {})
    apply(stack)
    return true, getSerials(stack)
end)

exports("GetStack", function(id, key)
    local stack = Stack.Get(id)
    if not stack then return nil end
    if key == "visible" then return stack.visible end
    if key == "rows" then return getSerials(stack) end
    return nil
end)

exports("HideStack", function(id)
    if id == nil then return Stack.HideOwnedBy(Consumers.GetCaller()) end
    if not getOwned(id, "HideStack") then return false end
    return Stack.Hide(id)
end)

exports("IsStackShown", function(id)
    if id == nil then return Stack.current ~= nil end
    return Stack.Get(id) ~= nil
end)

exports("AddStackRow", function(id, values, position)
    local stack = getOwned(id, "AddStackRow")
    if not stack then return nil end

    local row = newRow(stack, values)
    table.insert(stack.rows, clampPosition(position, #stack.rows + 1), row)
    apply(stack)
    return row.serial
end)

exports("UpdateStackRow", function(id, serial, patch)
    local stack = getOwned(id, "UpdateStackRow")
    local row = stack and findRow(stack, serial)
    if not row then return false end

    State.Merge(row.values, checkKeys(stack.owner, "A score stack row", type(patch) == "table" and patch or {}, ROW_KEYS))
    apply(stack)
    return true
end)

exports("GetStackRow", function(id, serial, key)
    local stack = Stack.Get(id)
    if not stack then return nil end

    local row, position = findRow(stack, serial)
    if not row then return nil end
    if key == "position" then return position end
    if key == "kind" then return getKind(row) end
    return Util.Copy(row.values[key])
end)

exports("FindStackRow", function(id, rowId)
    local stack = Stack.Get(id)
    if not stack then return nil end

    for _, row in ipairs(stack.rows) do
        if row.values.id == rowId then return row.serial end
    end

    return nil
end)

exports("MoveStackRow", function(id, serial, position)
    local stack = getOwned(id, "MoveStackRow")
    if not stack then return false end

    local row, current = findRow(stack, serial)
    if not row then return false end

    table.remove(stack.rows, current)
    table.insert(stack.rows, clampPosition(position, #stack.rows + 1), row)
    apply(stack)
    return true
end)

exports("RemoveStackRow", function(id, serial)
    local stack = getOwned(id, "RemoveStackRow")
    if not stack then return false end

    local _, position = findRow(stack, serial)
    if not position then return false end

    table.remove(stack.rows, position)
    apply(stack)
    return true
end)

-- A resource's stack goes when the resource does, and every stack when this one
-- stops
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Stack.Release()
        return
    end

    Stack.HideOwnedBy(resource)
end)
