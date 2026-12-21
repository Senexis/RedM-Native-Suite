-- Cooldowns: how long a row or one of its prompts stays grayed out after it was
-- used. A row's cooldown covers every prompt that acts on it (all but Adjust, Back
-- and the core's currency and view switches); a prompt's covers only that prompt.
-- A press starts them and a failed press gives them back. Cooldowns outlive the
-- menu and the shop; the server still has to check its own limits

local Format <const> = NativeLib.Format
local Util <const> = NativeLib.Util
local Nav <const> = NativeShop.Nav

---@class Cooldowns
---@field list table<string, table<any, table<string, table>>> Each running
--- cooldown, by menu key, item id and slot ("row" or a prompt name): { untilMs,
--- press }.
---@field shownSeconds integer? The seconds the focused row's countdown last
--- showed.
local Cooldowns = {
    list = {},
    shownSeconds = nil,
}
NativeShop.Cooldowns = Cooldowns

local ROW <const> = "row"

--- Checks whether a row's own cooldown covers a prompt.
---@param name string The prompt's name.
---@return boolean
local function isCovered(name)
    return name ~= "back" and name ~= "adjust"
end

--- Gets the cooldowns of a row, forgetting the ones that have ended.
---@param menu table The menu.
---@param id any The item id.
---@param create boolean? Whether to create the row's table when it has none.
---@return table? slots The row's cooldowns by slot.
local function getSlots(menu, id, create)
    if id == nil then return nil end

    local rows = Cooldowns.list[menu.key]
    if not rows then
        if not create then return nil end

        rows = {}
        Cooldowns.list[menu.key] = rows
    end

    local slots = rows[id]
    if not slots then
        if not create then return nil end

        slots = {}
        rows[id] = slots
    end

    local now = GetGameTimer()
    for slot, cooldown in pairs(slots) do
        if cooldown.untilMs <= now then
            slots[slot] = nil
        end
    end

    return slots
end

--- Starts a cooldown on a row or one of its prompts. A cooldown that runs longer
--- already stays.
---@param menu table The menu.
---@param id any The item id.
---@param slot string? A prompt's name; nil for the whole row.
---@param durationMs integer How long it lasts, in milliseconds.
---@param press boolean? Whether a press started it, so a failure gives it back.
function Cooldowns.Start(menu, id, slot, durationMs, press)
    local slots = getSlots(menu, id, true)
    if not slots or type(durationMs) ~= "number" or durationMs <= 0 then return end

    slot = slot or ROW
    local untilMs = GetGameTimer() + math.floor(durationMs)
    local running = slots[slot]
    if running and running.untilMs >= untilMs then
        running.press = running.press and press == true
        return
    end

    slots[slot] = { untilMs = untilMs, press = press == true }
    Cooldowns.OnChange(menu, id)
end

--- Starts the cooldowns a prompt press uses: the row's, and the prompt's own.
---@param menu table The menu.
---@param item table? The pressed row's item.
---@param name string The prompt's name.
---@param state table The prompt's state, with its cooldown.
function Cooldowns.StartPress(menu, item, name, state)
    if not item or state.free then return end

    if isCovered(name) and type(item.values.cooldown) == "number" then
        Cooldowns.Start(menu, item.id, nil, item.values.cooldown, true)
    end

    if type(state.cooldown) == "number" then
        Cooldowns.Start(menu, item.id, name, state.cooldown, true)
    end
end

--- Ends a row's cooldowns: every one, or only the one of a slot, or only the ones a
--- press started.
---@param menu table The menu.
---@param id any The item id.
---@param slot string? "row", a prompt's name, or nil for every slot.
---@param pressOnly boolean? Whether to end only the cooldowns a press started.
function Cooldowns.Clear(menu, id, slot, pressOnly)
    local slots = getSlots(menu, id)
    if not slots then return end

    local changed = false
    for name, cooldown in pairs(slots) do
        if (slot == nil or name == slot) and (not pressOnly or cooldown.press) then
            slots[name] = nil
            changed = true
        end
    end

    if changed then
        Cooldowns.OnChange(menu, id)
    end
end

--- Gets how long is left of a prompt's cooldown on a row: the longer of the row's
--- and the prompt's own.
---@param menu table The menu.
---@param id any The item id.
---@param name string? A prompt's name; nil for the longest cooldown on the row.
---@return integer remainingMs 0 when none runs.
function Cooldowns.GetRemaining(menu, id, name)
    local slots = getSlots(menu, id)
    if not slots then return 0 end

    local now = GetGameTimer()
    local remaining = 0
    for slot, cooldown in pairs(slots) do
        if name == nil or slot == name or (slot == ROW and isCovered(name)) then
            remaining = math.max(remaining, cooldown.untilMs - now)
        end
    end

    return remaining
end

--- Gets the seconds a countdown shows for what is left: whole seconds, rounded up.
---@param remainingMs integer What is left, in milliseconds.
---@return integer seconds
local function getSeconds(remainingMs)
    return math.max(math.ceil(remainingMs / 1000), 1)
end

--- Gets the tooltip of a row while one of its cooldowns runs: "Wait 5 s before
--- trying again.", counting down.
---@param menu table The menu.
---@param item table? The item.
---@return string? tooltip Nil when no cooldown runs on the row.
function Cooldowns.GetTooltip(menu, item)
    local remaining = Cooldowns.GetRemaining(menu, item and item.id)
    if remaining <= 0 then return nil end

    local text = NativeLib.Translations.Translate("native-lib", "requests.tooSoon", {
        time = Format.Duration(getSeconds(remaining)),
    }, Util.GetTextString)
    return Util.GetErrorText(text)
end

--- Redraws the focused row's prompts and tooltip when one of its cooldowns started
--- or ended.
---@param menu table The menu.
---@param id any The item id.
function Cooldowns.OnChange(menu, id)
    if Nav.GetCurrentKey() ~= menu.key or not NativeShop.Render.focused or NativeShop.Render.focused.id ~= id then
        return
    end

    Cooldowns.shownSeconds = nil
    NativeShop.Render.dirty.prompts = true
    NativeShop.Render.dirty.details = true
end

--- Counts the focused row's cooldown down: redraws its tooltip each second and its
--- prompts once it ends. Called every frame by render.lua.
---@param menu table? The menu on screen.
function Cooldowns.RunFrame(menu)
    local item = NativeShop.Render.focused
    local remaining = menu and item and Cooldowns.GetRemaining(menu, item.id) or 0
    if remaining <= 0 then
        if Cooldowns.shownSeconds then
            Cooldowns.shownSeconds = nil
            NativeShop.Render.dirty.prompts = true
            NativeShop.Render.dirty.details = true
        end

        return
    end

    local seconds = getSeconds(remaining)
    if seconds ~= Cooldowns.shownSeconds then
        Cooldowns.shownSeconds = seconds
        NativeShop.Render.dirty.details = true
    end
end

-- A resource that stops takes its menus' cooldowns, so a restart starts clean
AddEventHandler("onResourceStop", function(name)
    local prefix = name .. ":"
    for key in pairs(Cooldowns.list) do
        if key:sub(1, #prefix) == prefix then
            Cooldowns.list[key] = nil
        end
    end
end)
