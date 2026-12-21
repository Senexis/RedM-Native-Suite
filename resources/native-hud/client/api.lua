-- Native HUD API, loaded in any resource with:
--     client_script "@native-hud/client/api.lua"
-- It defines the global NativeHud in that resource. Definitions are copied into
-- the core, but functions stay here: onTimerEnd is kept by HUD id and run when
-- the core says the timer ended. When native-hud restarts, this resource's bait
-- counter keys are set again, and the counter shown again if it was

if NativeHud and NativeHud.__api then return end

-- This resource, and the core resource we talk to
local RESOURCE <const> = GetCurrentResourceName()
local CORE <const> = "native-hud"

NativeHud = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeHud] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeHud",
    namespace = NativeHud,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local runInThread <const> = helpers.RunInThread
local setEach <const> = helpers.SetEach
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex

--- The value that clears a bait counter key in a patch, since a nil in a patch
--- leaves the key as it is.
NativeHud.unset = { __nativeHudUnset = true }

---@class Hud
---@field id integer The HUD's id in the core.
local Hud = {}

-- The onTimerEnd handler of this resource's HUD on screen, by HUD id
local timerEnds = {}

local HudMetatable <const> = { __index = createDynamicIndex(Hud) }

--- Marks a game text by its text key, for any text in a HUD. A label with no
--- text loaded (a mission's own text) shows its key.
---@param key string The game's text key.
---@return table text A game text.
function NativeHud.GetGameText(key)
    return { gameText = key }
end

--- Turns an index -> value table into { index, value } entries, since a list
--- with gaps doesn't cross resources whole.
---@param byIndex table|false? Index -> meter, or false.
---@return table|false? entries
local function toEntries(byIndex)
    if type(byIndex) ~= "table" then return byIndex end

    local entries = {}
    for index, value in pairs(byIndex) do
        entries[#entries + 1] = { index = index, value = value }
    end

    return entries
end

--- Turns { index, value } entries back into index -> value.
---@param entries table? The entries, as the core sends them.
---@return table? byIndex
local function fromEntries(entries)
    if type(entries) ~= "table" then return entries end

    local byIndex = {}
    for _, entry in ipairs(entries) do
        byIndex[entry.index] = entry.value
    end

    return byIndex
end

--- Copies a table without one key.
---@param source table
---@param left string The key to leave out.
---@return table copy
local function without(source, left)
    local copy = {}
    for key, value in pairs(source) do
        if key ~= left then
            copy[key] = value
        end
    end

    return copy
end

--- Copies parts for the core: functions stay here, indexed parts become entries.
---@param parts table The definition or patch.
---@return table copy
local function toCore(parts)
    local copy = {}
    for key, value in pairs(parts) do
        if type(value) ~= "function" then
            copy[key] = value
        end
    end

    copy.onTimerEnd = nil
    copy.meters = toEntries(parts.meters)
    copy.avatars = toEntries(parts.avatars)
    copy.corner = toEntries(parts.corner)
    return copy
end

--- Shows a HUD, replacing the one on screen (this resource's or another's).
---@param definition table `layout` (optional), any parts and `onTimerEnd`.
---@return Hud? hud Nil for an unknown layout or when the core isn't running.
function NativeHud.Show(definition)
    local id = getCore():Show(toCore(definition))
    if not id then return nil end

    timerEnds = { [id] = definition.onTimerEnd }
    return setmetatable({ id = id }, HudMetatable)
end

--- Hides the HUD this resource showed. Another resource's HUD stays.
---@return boolean hidden False when this resource has no HUD on screen.
function NativeHud.Hide()
    return getCore():Hide(nil)
end

--- Checks whether any HUD is on screen.
---@return boolean shown True when any resource's HUD is on screen.
function NativeHud.IsShown()
    return getCore():IsShown(nil)
end

--- Lists every layout with the parts it shows.
---@return table[] layouts { name, entry, meters, avatars } plus part flags.
function NativeHud.GetLayouts()
    return getCore():GetLayouts()
end

--- Merges parts into the HUD: keys left out stay, part = false hides that part.
---@param parts table Any parts, and onTimerEnd.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:Update(parts)
    if parts.onTimerEnd ~= nil then
        timerEnds[self.id] = parts.onTimerEnd or nil
    end

    return getCore():Update(self.id, toCore(parts))
end

--- Sets one part, or several with a table. Same as hud:Set<Part>(value) and
--- hud:Update(table); "layout" switches the layout as hud:SetLayout does.
---@param key string|table The part, or a table of part -> new value.
---@param value any Its new value; false hides the part.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:Set(key, value)
    if type(key) == "table" then
        if key.layout ~= nil then
            local parts = without(key, "layout")
            return self:SetLayout(key.layout, parts)
        end

        return self:Update(key)
    end

    if key == "layout" then return self:SetLayout(value) end
    return self:Update({ [key] = value })
end

--- Gets one part as the HUD shows it. Same as hud:Get<Part>().
---@param key string The part, or "layout" for the layout's name.
---@return any value A copy, or nil for a missing part or a HUD that is gone.
function Hud:Get(key)
    if key == "onTimerEnd" then return timerEnds[self.id] end

    local value = getCore():Get(self.id, key)
    if key == "meters" or key == "avatars" or key == "corner" then return fromEntries(value) end

    return value
end

--- Switches the HUD to another layout. Parts the new layout has keep their
--- values.
---@param layout string|false The layout's name, or false for none.
---@param parts table? Parts to change at the same time.
---@return boolean ok False when the HUD is gone or the layout is unknown.
function Hud:SetLayout(layout, parts)
    return getCore():SetLayout(self.id, layout, parts and toCore(parts) or nil)
end

--- Replaces the timer.
---@param timer table|false The timer's keys, or false to clear it.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetTimer(timer)
    return self:Update({ timer = timer })
end

--- Pauses a counting timer at the time it shows.
---@return boolean ok False when the HUD is gone or has no timer.
function Hud:PauseTimer()
    return getCore():PauseTimer(self.id, true)
end

--- Carries a paused timer on.
---@return boolean ok False when the HUD is gone or has no timer.
function Hud:ResumeTimer()
    return getCore():PauseTimer(self.id, false)
end

--- Gets the ms left on a countdown or gone on a count up.
---@return integer? ms Nil for fixed text, no timer, or a HUD no longer on screen.
function Hud:GetTimeMs()
    return getCore():GetTimeMs(self.id)
end

--- Sets a message in the timer's place; the timer's text stays empty while it
--- shows.
---@param text any The text, or nil to clear it.
---@param low boolean? Whether it shows red.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetMessage(text, low)
    if text == nil then return self:Update({ message = false }) end
    return self:Update({ message = { text = text, low = low == true } })
end

--- Sets one score's value.
---@param side string "left" or "right".
---@param value any The score.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetScore(side, value)
    return self:Update({ scores = { [side] = { value = value } } })
end

--- Sets both sides of the tug bar.
---@param left number The left side's fill, 0-100.
---@param right number The right side's fill, 0-100.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetTug(left, right)
    return self:Update({ tug = { left = { value = left }, right = { value = right } } })
end

--- Merges keys into one meter.
---@param index integer The meter's index, from 1.
---@param meter table|false Its keys, or false to hide it.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetMeter(index, meter)
    return self:Update({ meters = { [index] = meter } })
end

--- Merges keys into one avatar.
---@param index integer The avatar's index, from 1.
---@param avatar table|false Its keys, or false to hide it.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetAvatar(index, avatar)
    return self:Update({ avatars = { [index] = avatar } })
end

--- Merges keys into one of the two lines in the top right corner.
---@param index integer The line, 1 or 2.
---@param line table|false { label, value }, or false to empty it.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetCorner(index, line)
    return self:Update({ corner = { [index] = line } })
end

--- Shows the generic MP HUD's countdown circle in the upper middle of the screen,
--- or takes it off.
---@param text any The text in the circle, or nil to take it off.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetCircle(text)
    if text == nil then return self:Update({ circle = false }) end
    return self:Update({ circle = { text = text } })
end

--- Shows the countdown splash in the upper middle of the screen, or takes it off.
---@param text any The text in the circle, or nil to take it off.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetSplash(text)
    if text == nil then return self:Update({ splash = false }) end
    return self:Update({ splash = { text = text } })
end

--- Merges keys into the transition screen. Its screen key picks which one
--- shows; the other keys fill its fields.
---@param transition table|false Its keys, or false to take it off.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetTransition(transition)
    return self:Update({ transition = transition })
end

--- Merges keys into the corona's title card on the game's corona prop.
---@param corona table|false { gameMode, playerCount }, or false to let it go.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetCorona(corona)
    return self:Update({ corona = corona })
end

--- Shows the capitale counter in the top right, or takes it off.
---@param text any The text beside the icon, or nil to take it off.
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetCapitale(text)
    if text == nil then return self:Update({ capitale = false }) end
    return self:Update({ capitale = { text = text } })
end

--- Plays one meter's pulse.
---@param index integer The meter's index, from 1.
---@return boolean ok False when the HUD is gone or has no such meter.
function Hud:Pulse(index)
    return getCore():Pulse(self.id, index)
end

--- Plays the 3-2-1 countdown, on the layouts that have it.
---@return boolean ok False when the HUD is gone or its layout has no countdown.
function Hud:PlayCountdown()
    return getCore():PlayCountdown(self.id)
end

--- Shows or hides the wrong-way warning (raceTimer only).
---@param shown boolean
---@return boolean ok False when this HUD was hidden or replaced.
function Hud:SetWrongWay(shown)
    return self:Update({ wrongWay = shown == true })
end

--- Hides the HUD.
---@return boolean ok False when it was already hidden or replaced.
function Hud:Hide()
    timerEnds[self.id] = nil
    return getCore():Hide(self.id)
end

--- Checks whether this HUD is the one on screen.
---@return boolean shown True when this HUD is the one on screen.
function Hud:IsShown()
    return getCore():IsShown(self.id)
end

-- ===================================================================
-- Bait Counter
-- ===================================================================

-- The bait counter's keys we set, and whether we showed it
local baitKeys = {}
local baitShown = false

local BaitCounter = {}
local baitHandle = setmetatable({ __nativeHudBaitCounter = true }, {
    __index = createDynamicIndex(BaitCounter),
})

--- Sets one bait counter key (visible, name, count, icon), or several from a
--- table. The last resource to set a key wins.
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; nil gives it back to its default.
---@return boolean ok False when native-hud refused the key or value.
function BaitCounter:Set(key, value)
    if type(key) == "table" then return self:Update(key) end

    if isRunning() then
        local ok, problem = getCore():SetBaitKey(key, value)
        if not ok then
            printWarning("A bait counter value was refused. Ignoring it.", {
                { "Key", tostring(key) },
                { "Problem", problem },
            })
            return false
        end
    end

    baitKeys[key] = value
    return true
end

--- Changes several keys of the bait counter at once. NativeHud.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when any key was refused.
function BaitCounter:Update(patch)
    return setEach(self, patch)
end

--- Gets one bait counter key as it shows, whichever resource set it.
---@param key string The key.
---@return any value The key's value; its default while no resource has set it.
function BaitCounter:Get(key)
    if not isRunning() then return baitKeys[key] end
    return getCore():GetBaitKey(key)
end

--- Shows the bait counter until bait:Hide() or this resource stops.
---@return boolean asked False when native-hud doesn't run.
function BaitCounter:Show()
    baitShown = true
    if not isRunning() then return false end
    return getCore():ShowBait() == true
end

--- Hides the bait counter.
---@return boolean asked False when native-hud doesn't run.
function BaitCounter:Hide()
    baitShown = false
    if not isRunning() then return false end
    return getCore():HideBait() == true
end

--- Checks whether the bait counter is up, whichever resource showed it.
---@return boolean shown True when any resource's bait counter is up.
function BaitCounter:IsShown()
    if not isRunning() then return false end
    return getCore():IsBaitShown() == true
end

--- Gets the bait counter's handle, the top right line showing the bait or lure
--- and how many are left.
---@return table bait The counter's one handle.
function NativeHud.GetBaitCounter()
    return baitHandle
end

-- A restarted core gets this resource's counter keys and shown state again
AddEventHandler("onClientResourceStart", function(resource)
    if resource ~= CORE then return end

    for key, value in pairs(baitKeys) do
        getCore():SetBaitKey(key, value)
    end

    if baitShown then
        getCore():ShowBait()
    end
end)

-- ===================================================================
-- Score Stack
-- ===================================================================

---@class Stack
---@field id integer The stack's id in the core.
local Stack = {}

---@class StackRow
---@field stack Stack The stack the row is in.
---@field serial integer The row's id in the stack.
local StackRow = {}

local StackMetatable <const> = { __index = createDynamicIndex(Stack) }
local StackRowMetatable <const> = { __index = createDynamicIndex(StackRow) }

--- Makes the handles of a stack's rows from their ids in the core.
---@param stack Stack
---@param serials integer[]? The rows' ids, top to bottom.
---@return StackRow[] rows
local function toRows(stack, serials)
    local rows = {}
    for _, serial in ipairs(serials or {}) do
        rows[#rows + 1] = setmetatable({ stack = stack, serial = serial }, StackRowMetatable)
    end

    return rows
end

--- Shows the score stack at the bottom right, replacing the one on screen. It
--- shows apart from the HUD.
---@param definition table? rows (top to bottom) and visible.
---@return Stack? stack Nil when the core isn't running.
---@return StackRow[]? rows The rows' handles, top to bottom.
function NativeHud.ShowStack(definition)
    local id, serials = getCore():ShowStack(definition or {})
    if not id then return nil, nil end

    local stack = setmetatable({ id = id }, StackMetatable)
    return stack, toRows(stack, serials)
end

--- Hides the score stack this resource showed. Another resource's stack stays.
---@return boolean hidden False when this resource has no stack on screen.
function NativeHud.HideStack()
    return getCore():HideStack(nil) == true
end

--- Checks whether any score stack is on screen.
---@return boolean shown True when any resource's stack is on screen.
function NativeHud.IsStackShown()
    return getCore():IsStackShown(nil) == true
end

--- Merges keys into the stack: rows replaces every row, visible shows or hides
--- it.
---@param patch table Any of rows and visible.
---@return boolean ok False when this stack was hidden or replaced.
---@return StackRow[]? rows The rows' handles, top to bottom.
function Stack:Update(patch)
    local ok, serials = getCore():UpdateStack(self.id, patch or {})
    if not ok then return false, nil end
    return true, toRows(self, serials)
end

--- Sets one key, or several with a table. Same as stack:Set<Key>(value) and
--- stack:Update(table).
---@param key string|table The key (rows, visible), or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when this stack was hidden or replaced.
---@return StackRow[]? rows The rows' handles, top to bottom.
function Stack:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    return self:Update({ [key] = value })
end

--- Gets one key as the stack has it. Same as stack:Get<Key>().
---@param key string "visible", or "rows" for the rows' handles.
---@return any value Nil for a stack no longer on screen.
function Stack:Get(key)
    local value = getCore():GetStack(self.id, key)
    if key == "rows" and value then return toRows(self, value) end
    return value
end

--- Replaces every row.
---@param rows table[] The rows' keys, top to bottom.
---@return boolean ok False when this stack was hidden or replaced.
---@return StackRow[]? rows The rows' handles, top to bottom.
function Stack:SetRows(rows)
    return self:Update({ rows = rows })
end

--- Gets the rows' handles, top to bottom.
---@return StackRow[] rows Empty for a stack no longer on screen.
function Stack:GetRows()
    return self:Get("rows") or {}
end

--- Shows or hides the stack while its rows stay.
---@param visible boolean
---@return boolean ok False when this stack was hidden or replaced.
function Stack:SetVisible(visible)
    return (self:Update({ visible = visible == true }))
end

--- Adds a row.
---@param row table The row's keys; kind is "texts", "time" or "meter".
---@param position integer? Its place from 1 at the top; at the bottom by default.
---@return StackRow? row Nil when this stack was hidden or replaced.
function Stack:AddRow(row, position)
    local serial = getCore():AddStackRow(self.id, row or {}, position)
    if not serial then return nil end
    return toRows(self, { serial })[1]
end

--- Finds a row by the id it was given.
---@param id any The row's id key.
---@return StackRow? row Nil when no row has that id.
function Stack:GetRow(id)
    local serial = getCore():FindStackRow(self.id, id)
    if not serial then return nil end
    return toRows(self, { serial })[1]
end

--- Hides the stack.
---@return boolean ok False when it was already hidden or replaced.
function Stack:Hide()
    return getCore():HideStack(self.id) == true
end

--- Checks whether this stack is the one on screen.
---@return boolean shown True when this stack is the one on screen.
function Stack:IsShown()
    return getCore():IsStackShown(self.id) == true
end

--- Merges keys into the row; a key set to false goes back to the game's default.
---@param patch table Any row keys.
---@return boolean ok False when the row or its stack is gone.
function StackRow:Update(patch)
    return getCore():UpdateStackRow(self.stack.id, self.serial, patch or {}) == true
end

--- Sets one key, or several with a table. Same as row:Set<Key>(value) and
--- row:Update(table).
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; false gives it back to the game's default.
---@return boolean ok False when the row or its stack is gone.
function StackRow:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    return self:Update({ [key] = value })
end

--- Gets one key as the row has it. Same as row:Get<Key>().
---@param key string A row key, or "position" for its place from 1 at the top.
---@return any value Nil for a key not set, or a row that is gone.
function StackRow:Get(key)
    return getCore():GetStackRow(self.stack.id, self.serial, key)
end

--- Moves the row to another place.
---@param position integer Its new place from 1 at the top.
---@return boolean ok False when the row or its stack is gone.
function StackRow:MoveTo(position)
    return getCore():MoveStackRow(self.stack.id, self.serial, position) == true
end

--- Removes the row.
---@return boolean ok False when it was already gone.
function StackRow:Remove()
    return getCore():RemoveStackRow(self.stack.id, self.serial) == true
end

--- Checks whether the row is still in a stack on screen.
---@return boolean exists True when the row is in the stack on screen.
function StackRow:Exists()
    return self:Get("position") ~= nil
end

-- Run this resource's onTimerEnd when its HUD's countdown reaches zero
AddEventHandler("native-hud:timerEnded", function(owner, id)
    if owner ~= RESOURCE then return end

    local handler = timerEnds[id]
    if not handler then return end

    runInThread(handler, nil, "A HUD's onTimerEnd")
end)
