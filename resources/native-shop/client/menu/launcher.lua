-- Keys that open a menu from gameplay. Pressing a bound control shows a hold
-- prompt; holding it to the end opens the menu, and letting go early leaves the
-- control its normal action. One binding per control across resources, one prompt
-- at a time. Controls are checked every watch interval while no shop is open

local Util <const> = NativeLib.Util
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Watches <const> = NativeLib.Watches
local Config <const> = NativeShop.Config

---@class Launcher
---@field bindings table<integer, table> Each binding by control hash: owner, key,
--- control, hash, text, hold, slot, and held (whether the control was held at the
--- last check).
---@field active table? The prompt that shows: binding, prompt and filling.
---@field checkedAt integer? The game time the controls were last checked.
---@field IsShopOpen fun(): boolean Checks whether a shop is open or its app runs,
--- which keeps prompts from showing. Set by hooks.lua.
---@field HasShopSession fun(): boolean Checks whether the shop has an open
--- session. Set by hooks.lua.
---@field HasMenu fun(key: string): boolean Checks whether a menu exists. Set by
--- hooks.lua.
---@field OnHeld fun(binding: table) Opens a binding's menu, once its prompt was
--- held to the end. Set by hooks.lua.
local Launcher = {
    bindings = {},
    active = nil,
    checkedAt = nil,
}
NativeShop.Launcher = Launcher

Launcher.IsShopOpen = function()
    return false
end
Launcher.HasShopSession = function()
    return false
end
Launcher.HasMenu = function()
    return false
end
Launcher.OnHeld = function() end

local DEFAULT_TEXT <const> = Util.GetGameText("OPEN")

--- Checks whether a control is enabled. Other scripts and the game disable controls
--- they take over.
---@param hash integer The control's hash.
---@return boolean
local function isEnabled(hash)
    return Util.IsTrue(IsControlEnabled(0, hash))
end

--- Checks whether a control is held down.
---@param hash integer The control's hash.
---@return boolean
local function isHeld(hash)
    return Util.IsTrue(IsControlPressed(0, hash))
end

--- Creates the hold prompt for a binding.
---@param binding table The binding, from Launcher.bindings.
---@return integer prompt The prompt's handle.
local function createPrompt(binding)
    -- 10 (kPromptAttrib_NoButtonReleaseCheck) counts it as pressed at once, by the
    -- press that made it
    -- 17 (kPromptAttrib_NoGroupCheck) shows it in any active prompt group
    return Util.CreatePrompt(binding.hash, binding.text, {
        holdMode = binding.hold,
        attributes = { 2, 4, 9, 10, 17 },
    })
end

--- Removes the prompt that shows, if any, and goes back to checking the controls.
local function stopPrompt()
    local active = Launcher.active
    if not active then return end

    Util.DeletePrompt(active.prompt)
    Launcher.active = nil
    Watches.Start()
end

--- Follows the shown prompt: opens the menu when the hold completes, else removes
--- it when let go or cancelled. Progress reads 0 for the first frames of a hold.
local function followPrompt()
    local active = Launcher.active
    local binding = active.binding
    if Launcher.bindings[binding.hash] ~= binding or not isEnabled(binding.hash) or Launcher.IsShopOpen() then
        stopPrompt()
        return
    end

    local progress = UiPrompt.GetProgress(active.prompt)
    if progress >= 1.0 then
        stopPrompt()
        Launcher.OnHeld(binding)
    elseif progress > 0.0 then
        active.filling = true
    elseif active.filling or not isHeld(binding.hash) then
        stopPrompt()
    end
end

local startPromptLoop = Util.CreateLoop("key binding prompt", function()
    return Launcher.active ~= nil
end, function()
    if Launcher.active then
        followPrompt()
    end
end)

--- Checks the bound controls, and starts a prompt for one that was pressed since
--- the last check. A control already held at the first check after a pause (such as
--- while a shop was open) waits to be let go first.
local function checkControls()
    if Launcher.IsShopOpen() then
        Launcher.checkedAt = nil
        return
    end

    local now = GetGameTimer()
    local fresh = Launcher.checkedAt ~= nil and now - Launcher.checkedAt <= NativeLib.GetWatchIntervalMs() * 3
    Launcher.checkedAt = now
    for hash, binding in pairs(Launcher.bindings) do
        local held = isHeld(hash)
        local pressed = held and fresh and binding.held == false
        binding.held = held
        if pressed and isEnabled(hash) and Launcher.HasMenu(binding.key) then
            Launcher.active = {
                binding = binding,
                prompt = createPrompt(binding),
                filling = false,
            }
            Launcher.checkedAt = nil
            startPromptLoop()
            return
        end
    end
end

Watches.Add("key bindings", function()
    return next(Launcher.bindings) ~= nil and Launcher.active == nil and not Launcher.HasShopSession()
end, checkControls)

--- Binds a control to open a menu. A control already bound by another resource
--- stays with it; binding it again from the same resource replaces the binding.
---@param owner string The resource that binds the control.
---@param key string The menu's key.
---@param definition table Takes control, text, hold and slot.
---@return boolean ok Whether the control is bound.
function Launcher.Bind(owner, key, definition)
    local control = definition.control
    if type(control) ~= "string" or control == "" then
        Util.Warn("A key binding has no control name, such as 'INPUT_PHOTO_MODE'. Not binding it.", {
            { "Menu", key },
        })
        return false
    end

    local hold = definition.hold or Config.bindKeyHoldMs
    if type(hold) ~= "number" or hold <= 0 then
        Util.Warn("A key binding's hold time is not valid. Not binding it.", {
            { "Menu", key },
            { "Control", control },
            { "Expected", "a number of milliseconds above 0" },
        })
        return false
    end

    if definition.text ~= nil and not Util.IsText(definition.text) then
        Util.Warn("A key binding's text is not text. Not binding it.", {
            { "Menu", key },
            { "Control", control },
        })
        return false
    end

    local hash = Util.GetHash(control)
    local existing = Launcher.bindings[hash]
    if existing and existing.owner ~= owner then
        Util.Warn(("Control '%s' already opens '%s' for another resource. Not binding it."):format(control, existing.key), {
            { "Resource", existing.owner },
            { "Menu", key },
        })
        return false
    end

    if not Launcher.HasMenu(key) then
        Util.DebugWarn(owner, ("Menu '%s' does not exist yet. Its key does nothing until it does."):format(key), {
            { "Control", control },
        })
    end

    Launcher.bindings[hash] = {
        owner = owner,
        key = key,
        control = control,
        hash = hash,
        text = definition.text or DEFAULT_TEXT,
        hold = math.floor(hold),
        slot = definition.slot,
    }
    Watches.Start()

    return true
end

--- Removes a resource's binding of a control.
---@param owner string The resource that bound the control.
---@param control string The control's name.
function Launcher.Unbind(owner, control)
    if type(control) ~= "string" then return end

    local hash = Util.GetHash(control)
    local binding = Launcher.bindings[hash]
    if binding and binding.owner == owner then
        Launcher.bindings[hash] = nil
    end
end

--- Removes every binding of a resource.
---@param owner string The resource whose bindings to remove.
function Launcher.RemoveOwner(owner)
    for hash, binding in pairs(Launcher.bindings) do
        if binding.owner == owner then
            Launcher.bindings[hash] = nil
        end
    end
end

AddEventHandler("onResourceStop", function(name)
    if name == Util.RESOURCE then
        stopPrompt()
    end
end)
