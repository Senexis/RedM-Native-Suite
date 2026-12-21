-- Extra prompts are prompts on controls of their own, drawn next to a UI's own
-- prompts, as the game's shops add "Use Gold" and "Offers & Rewards" and its
-- catalog adds its item prompts. The resource decides which show and when they
-- may be used; this collects them from prompt tables, keeps the game's prompts
-- for them and reports presses

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Prompts <const> = NativeLib.Prompts
local Natives <const> = NativeLib.Natives.UiPrompt

---@class NativeLibExtraPrompts
---@field shown table[] The prompts shown, in order: name, control, hash, label,
--- enabled, hold, prompt and done.
---@field signature string The names, controls and modes of the prompts shown, in
--- order.
local ExtraPrompts = {
    shown = {},
    signature = "",
}
NativeLib.ExtraPrompts = ExtraPrompts

-- The priority the game's shops give their extra prompts (critical)
local PRIORITY <const> = 3

-- The prompt type. While a shop is open, native-shop lets only prompts of type 0
-- show, the type the game's shop gives its own extra prompts (the wardrobe's View)
local TYPE <const> = 0

--- Creates the game's prompt for an extra prompt.
---@param extra table The extra prompt, from ExtraPrompts.shown.
---@return integer prompt The prompt's handle.
local function createPrompt(extra)
    -- The attributes the game's shops give their extra prompts; 17
    -- (kPromptAttrib_NoGroupCheck) shows them in any active prompt group
    return Prompts.Create(extra.hash, extra.label, {
        type = TYPE,
        priority = PRIORITY,
        transportMode = 0,
        standardizedHold = extra.hold and `SHORT_TIMED_EVENT` or nil,
        press = not extra.hold,
        attributes = { 14, 17, 18 },
        enabled = extra.enabled,
    })
end

--- Lists the extra prompt names in a list of prompt tables, each once.
---@param sources table[] Prompt tables, the one that wins first.
---@param isExtra fun(name: any): boolean Checks whether a name is an extra prompt.
---@return any[] names The extra prompt names.
local function collectNames(sources, isExtra)
    local names = {}
    local seen = {}
    for _, source in ipairs(sources) do
        for name in pairs(source) do
            if isExtra(name) and not seen[name] then
                seen[name] = true
                names[#names + 1] = name
            end
        end
    end

    return names
end

--- Completes an extra's state with its name, control, order and hold: the
--- state's, else the first prompt table's that gives one.
---@param sources table[] Prompt tables, the one that wins first.
---@param name any The extra prompt's name.
---@param state table The extra's state.
---@return boolean complete Whether the extra has a control; its state is left as
--- it was otherwise.
local function completeState(sources, name, state)
    local control = state.control
    local order = state.order
    local hold = state.hold
    for _, source in ipairs(sources) do
        local value = source[name]
        if type(value) == "table" then
            control = control or value.control
            order = order or value.order
            if hold == nil then
                hold = value.hold
            end
        end
    end

    if type(control) ~= "string" then return false end

    state.name = name
    state.control = control
    state.order = tonumber(order) or 0
    state.hold = hold == true
    return true
end

--- Collects the shown extra prompts named in a list of prompt tables. Control,
--- order and hold come from the state, else from the first table that gives one.
---@param sources table[] Prompt tables, the one that wins first.
---@param isExtra fun(name: any): boolean Checks whether a name is an extra prompt.
---@param stateOf fun(name: any): table? The extra's state, such as { label,
--- enabled }; nil when hidden.
---@param noControl fun(name: any) Called for a shown extra that has no control.
---@return table[] extras The states with name, control, order and hold, by order
--- then name.
function ExtraPrompts.Collect(sources, isExtra, stateOf, noControl)
    -- Complete the state of each shown extra, leaving out those with no control
    local extras = {}
    for _, name in ipairs(collectNames(sources, isExtra)) do
        local state = stateOf(name)
        if state and completeState(sources, name, state) then
            extras[#extras + 1] = state
        elseif state then
            noControl(name)
        end
    end

    -- Sort them by order, then name
    table.sort(extras, function(first, second)
        if first.order ~= second.order then return first.order < second.order end
        return first.name < second.name
    end)

    return extras
end

--- Removes every extra prompt.
function ExtraPrompts.Clear()
    for _, extra in ipairs(ExtraPrompts.shown) do
        Prompts.Delete(extra.prompt)
    end

    ExtraPrompts.shown = {}
    ExtraPrompts.signature = ""
end

--- Shows these extra prompts, in order. When any name, control or mode changes,
--- all game prompts are made again; otherwise only labels and states update.
---@param list table[] The prompts in order, each with name, control, label,
--- enabled and hold.
function ExtraPrompts.Show(list)
    local parts = {}
    for index, extra in ipairs(list) do
        parts[index] = ("%s=%s/%s"):format(extra.name, extra.control, extra.hold and "hold" or "press")
    end

    local signature = table.concat(parts, ";")
    if signature ~= ExtraPrompts.signature then
        ExtraPrompts.Clear()
        for index, extra in ipairs(list) do
            local shown = {
                name = extra.name,
                control = extra.control,
                hash = Util.GetHash(extra.control),
                label = extra.label,
                enabled = extra.enabled,
                hold = extra.hold,
                done = false,
            }
            shown.prompt = createPrompt(shown)
            ExtraPrompts.shown[index] = shown
        end

        ExtraPrompts.signature = signature
        Util.Trace("Showing new extra prompts.", {
            { "Prompts", signature == "" and "none" or signature },
        })
        return
    end

    for index, extra in ipairs(list) do
        local shown = ExtraPrompts.shown[index]
        if Text.ToString(shown.label) ~= Text.ToString(extra.label) then
            shown.label = extra.label
            Prompts.SetText(shown.prompt, extra.label)
        end

        if shown.enabled ~= extra.enabled then
            shown.enabled = extra.enabled
            Natives.SetEnabled(shown.prompt, extra.enabled)
        end
    end
end

--- Runs one frame: shows or hides the prompts, and reports each completed press or
--- hold once. A completed hold makes its prompt again, so it can be held once more.
---@param visible boolean Whether the prompts may show and be used this frame.
---@param onPress fun(name: string) Called for each prompt used.
function ExtraPrompts.RunFrame(visible, onPress)
    local pressed = nil
    for _, extra in ipairs(ExtraPrompts.shown) do
        if extra.visible ~= visible then
            extra.visible = visible
            Natives.SetVisible(extra.prompt, visible)
        end

        local done = false
        if visible and extra.enabled then
            if extra.hold then
                done = Natives.HasHoldModeCompleted(extra.prompt)
            else
                done = Natives.HasStandardModeCompleted(extra.prompt)
            end
        end

        if done and not extra.done then
            pressed = pressed or {}
            pressed[#pressed + 1] = extra
        end

        extra.done = done
    end

    -- A completed hold prompt is made again so it can be held once more
    if not pressed then return end

    for _, extra in ipairs(pressed) do
        if extra.hold then
            Prompts.Delete(extra.prompt)
            extra.prompt = createPrompt(extra)
            extra.visible = nil
            extra.done = false
        end

        onPress(extra.name)
    end
end

-- The game's prompts outlive the resource that made them
AddEventHandler("onResourceStop", function(name)
    if name == NativeLib.RESOURCE then
        ExtraPrompts.Clear()
    end
end)
