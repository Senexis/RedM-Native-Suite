-- Prompts: the seven buttons at the bottom of the shop. Each maps to
-- GenericShop.Prompts fields <Name>Label (raw), <Name>Enabled, <Name>Visible, and
-- for the three that can be held <Name>HeldEnabled / <Name>HeldVisible. A held
-- prompt fires the same event as the plain one once the hold completes. The key
-- prompts are script prompts on fixed controls the seven leave free; any other
-- name is an extra prompt on a control the caller gives. Both run onPrompt

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Types <const> = NativeShop.Types

local Prompts = {}
NativeShop.Prompts = Prompts

Prompts.order = { "select", "option", "toggle", "info", "adjust", "modify", "back" }

Prompts.list = {
    select = { field = "Select", hold = true, event = "GENERIC_SHOP_UI_SELECT" },
    option = { field = "Option", hold = true, event = "GENERIC_SHOP_UI_SELECT_OPTION" },
    toggle = { field = "Toggle", hold = true, event = "GENERIC_SHOP_UI_SELECT_TOGGLE" },
    info = { field = "Info", event = "GENERIC_SHOP_UI_SELECT_INFO" },
    adjust = { field = "Adjust" },
    modify = { field = "Modify", event = "GENERIC_SHOP_UI_SELECT_MODIFY" },
    back = { field = "Back" },
}

-- The key prompts' controls: those the game's shops draw their own script prompts
-- on (the horse shop's zoom, Offers & Rewards) that draw over the shop menu, none
-- of which the seven use. INPUT_GAME_MENU_LS draws only while standing still
Prompts.keys = {
    secondaryLeft = "INPUT_GAME_MENU_TAB_LEFT_SECONDARY",
    secondaryRight = "INPUT_GAME_MENU_TAB_RIGHT_SECONDARY",
    stick = "INPUT_GAME_MENU_LS",
}

-- How long a prompt stays grayed out on a row after it was used, in ms (a day at
-- most)
Prompts.COOLDOWN = Types.CreateRangeCheck(0, 86400000, true)

-- What a press makes busy while its handler runs (busy.lua): "menu", "item", false
-- for nothing, or { scope, text, cancel, spinner }
Prompts.BUSY = Types.CreateEitherCheck(
    Types.CreateOneOfCheck("menu", "item", false),
    Types.CreateShapeCheck({
        scope = Types.CreateOneOfCheck("menu", "item"),
        text = "text",
        cancel = Types.CreateEitherCheck("bool", "text"),
        spinner = "bool",
        showDelayMs = "number",
    })
)

--- Creates the check of a prompt value: false (hidden), a label, or a table of
--- these fields.
---@param fields table The table's fields and their checks.
---@return function check
local function createPromptCheck(fields)
    return Types.CreateEitherCheck("false", "text", Types.CreateShapeCheck(fields))
end

-- One of the seven: false (hidden), a label, or { label, enabled, reason, visible,
-- hold, permission, cooldown, busy }; reason is the row's tooltip while the prompt
-- is grayed out
local promptCheck = createPromptCheck({
    label = "text",
    enabled = "bool",
    reason = "text",
    visible = "bool",
    hold = "bool",
    permission = "string",
    cooldown = Prompts.COOLDOWN,
    busy = Prompts.BUSY,
})

-- The keys of an extra prompt's table, and of a key prompt's without control
local EXTRA_FIELDS <const> = {
    label = "text",
    control = "string",
    enabled = "bool",
    reason = "text",
    visible = "bool",
    hold = "bool",
    order = "number",
    permission = "string",
    cooldown = Prompts.COOLDOWN,
    busy = Prompts.BUSY,
}

local keyFields = {}
for field, fieldCheck in pairs(EXTRA_FIELDS) do
    if field ~= "control" then
        keyFields[field] = fieldCheck
    end
end

-- An extra prompt: false (hidden), a label (for an extra the menu gives a
-- control), or { label, control, enabled, reason, visible, hold, order,
-- permission, cooldown, busy }
local extraCheck = createPromptCheck(EXTRA_FIELDS)

-- A key prompt: as an extra prompt, but its control is fixed
local keyCheck = createPromptCheck(keyFields)

--- Checks a prompts table: the seven and the key prompts by name, and extra
--- prompts under any other name.
---@param value any The prompts table.
---@return boolean ok Whether the value is valid.
---@return string? reason What the value should be.
function Prompts.Check(value)
    if type(value) ~= "table" then return false, "a table of prompts" end

    for name, promptValue in pairs(value) do
        if type(name) ~= "string" or name == "" then
            return false, ("a string as each prompt name, not '%s'"):format(tostring(name))
        end

        local check = extraCheck
        if Prompts.list[name] then
            check = promptCheck
        elseif Prompts.keys[name] then
            check = keyCheck
        end

        local ok, why = Types.Check(check, promptValue)
        if not ok then return false, ("'%s' as %s"):format(name, why) end
    end

    return true
end

--- Checks whether a prompt name is a script prompt beside the seven: a key prompt
--- or an extra prompt.
---@param name string The prompt's name.
---@return boolean
function Prompts.IsExtra(name)
    return Prompts.list[name] == nil
end

--- Gets the fixed control of a key prompt.
---@param name string The prompt's name, such as "secondaryLeft".
---@return string? control The control's name; nil for any other prompt.
function Prompts.GetKeyControl(name)
    return Prompts.keys[name]
end

--- Turns a prompt value into its on-screen state: { label, enabled, visible, hold,
--- control, order, permission, cooldown, busy }, or nil when hidden.
---@param value any False, a label, or { label, enabled, visible, hold, control,
--- order, permission, cooldown, busy }.
---@return table? state Nil when the prompt is hidden.
function Prompts.Normalize(value)
    if value == nil or value == false then return nil end
    if Util.IsText(value) then
        return { label = value, enabled = true, visible = true, hold = false }
    end

    if type(value) == "table" then
        if value.visible == false then return nil end

        return {
            label = value.label,
            enabled = value.enabled ~= false,
            visible = true,
            hold = value.hold == true,
            control = value.control,
            order = value.order,
            permission = value.permission,
            cooldown = value.cooldown,
            busy = value.busy,
        }
    end
end

--- Writes one prompt.
---@param name string The prompt, such as "select".
---@param state table? The state from Prompts.Normalize; nil hides the prompt.
function Prompts.Write(name, state)
    local prompt = Prompts.list[name]
    local writer = Bind.CreateWriter("GenericShop.Prompts")
    local field = prompt.field
    local held = state ~= nil and state.hold and prompt.hold
    writer:WriteRaw(field .. "Label", state and Util.GetTextString(state.label) or "")
    writer:WriteBool(field .. "Enabled", state ~= nil and state.enabled and not held)
    writer:WriteBool(field .. "Visible", state ~= nil and not held)

    if prompt.hold then
        -- Write held in place of the plain prompt, since with both on, both show
        writer:WriteBool(field .. "HeldEnabled", held == true and state.enabled)
        writer:WriteBool(field .. "HeldVisible", held == true)
    end
end
