-- The crafting menu's prompts: script prompts on the game's menu controls, as the
-- game's simple_crafting script makes them (Craft, Leave, Recipe, Effects, Show
-- Craftable and Change Quantity). They are made when the menu opens and shown,
-- hidden, renamed or disabled as the focused recipe changes; presses are read from
-- the prompts themselves

local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Prompts <const> = NativeLib.Prompts
local Text <const> = NativeLib.Text

---@class MenuPrompts
---@field prompts table<string, table> The prompts by name: handle, definition, and
--- the visible, label and enabled last set.
local MenuPrompts = {
    prompts = {},
}
NativeCrafting.MenuPrompts = MenuPrompts

-- The prompts, in the order the game makes them. Recipe holds both of its controls
local DEFINITIONS <const> = {
    { name = "leave", controls = { "INPUT_GAME_MENU_CANCEL" }, label = "CAMP_REC_QUIT" },
    { name = "craft", controls = { "INPUT_GAME_MENU_ACCEPT" }, label = "CAMP_REC_MAKE" },
    { name = "filter", controls = { "INPUT_GAME_MENU_EXTRA_OPTION" }, label = "CAMP_REC_AVL" },
    {
        name = "variants",
        controls = { "INPUT_GAME_MENU_LEFT", "INPUT_GAME_MENU_RIGHT" },
        label = "RECIPE",
    },
    { name = "effects", controls = { "INPUT_GAME_MENU_OPTION" }, label = "INFO" },
    { name = "quantity", controls = { "INPUT_GAME_MENU_LS" }, label = "CAMP_REC_BATCH" },
}

-- The priority the game gives its crafting prompts
local PRIORITY <const> = 3

--- Creates one prompt, hidden.
---@param definition table An entry of DEFINITIONS.
---@return integer handle
local function createPrompt(definition)
    local handle = UiPrompt.RegisterBegin()
    for _, control in ipairs(definition.controls) do
        UiPrompt.SetControlAction(handle, joaat(control))
    end

    UiPrompt.SetText(handle, Text.CreateVarString(Text.GetGameString(definition.label, "")))
    UiPrompt.SetPriority(handle, PRIORITY)
    UiPrompt.SetTransportMode(handle, 0)
    UiPrompt.SetAttribute(handle, 18, true)
    UiPrompt.SetStandardMode(handle, false)
    UiPrompt.SetVisible(handle, false)
    UiPrompt.RegisterEnd(handle)
    return Prompts.Track(handle)
end

--- Makes the menu's prompts, all hidden.
function MenuPrompts.Start()
    MenuPrompts.Stop()
    for _, definition in ipairs(DEFINITIONS) do
        MenuPrompts.prompts[definition.name] = {
            handle = createPrompt(definition),
            definition = definition,
        }
    end
end

--- Removes the menu's prompts.
function MenuPrompts.Stop()
    for _, prompt in pairs(MenuPrompts.prompts) do
        Prompts.Delete(prompt.handle)
    end

    MenuPrompts.prompts = {}
end

--- Shows a prompt with a label, or hides it. Only changes reach the game.
---@param name string The prompt's name.
---@param shown table? { label, enabled }; nil hides it. The label is the game's by
--- default.
function MenuPrompts.Show(name, shown)
    local prompt = MenuPrompts.prompts[name]
    if not prompt then return end

    local visible = shown ~= nil
    if prompt.visible ~= visible then
        prompt.visible = visible
        UiPrompt.SetVisible(prompt.handle, visible)
    end

    if not visible then return end

    local label = shown.label or Text.GetGameString(prompt.definition.label, "")
    if prompt.label ~= label then
        prompt.label = label
        UiPrompt.SetText(prompt.handle, Text.CreateVarString(label))
    end

    local enabled = shown.enabled ~= false
    if prompt.enabled ~= enabled then
        prompt.enabled = enabled
        UiPrompt.SetEnabled(prompt.handle, enabled)
    end
end

--- Hides every prompt, as while a craft plays.
function MenuPrompts.HideAll()
    for name in pairs(MenuPrompts.prompts) do
        MenuPrompts.Show(name, nil)
    end
end

--- Checks whether a shown, enabled prompt was used this frame. Recipe tells its two
--- controls apart by index: 0 for left, 1 for right.
---@param name string The prompt's name.
---@param index integer? The control's index; 0 by default.
---@return boolean
function MenuPrompts.WasUsed(name, index)
    local prompt = MenuPrompts.prompts[name]
    if not prompt or not prompt.visible or prompt.enabled == false then return false end
    return UiPrompt.HasStandardModeCompleted(prompt.handle, index or 0)
end
