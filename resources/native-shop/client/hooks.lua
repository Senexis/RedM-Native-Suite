-- Connects the generic modules to the shop. Interrupts, Keyboard, Launcher,
-- Permissions, PlayerSettings and Busy know nothing of the shop's menus or
-- bridge: each calls hooks that do nothing until the shop sets them here

local Util <const> = NativeLib.Util
local Interrupts <const> = NativeShop.Interrupts
local Nav <const> = NativeShop.Nav
local Keyboard <const> = NativeShop.Keyboard
local Launcher <const> = NativeShop.Launcher
local State <const> = NativeShop.State
local Bridge <const> = NativeShop.Bridge
local Permissions <const> = NativeShop.Permissions
local PlayerSettings <const> = NativeShop.PlayerSettings
local Busy <const> = NativeShop.Busy
local Render <const> = NativeShop.Render
local Results <const> = NativeShop.Results

-- ===================================================================
-- Interrupts
-- ===================================================================

--- Closes the open shop with reason "disabled", and forgets a hidden shop.
---@return boolean open Whether a shop was open.
Interrupts.OnDisable = function()
    local open = Nav.session ~= nil
    if Nav.session then
        Nav.Close("disabled")
    end

    Nav.hidden = nil
    return open
end

-- ===================================================================
-- Keyboard
-- ===================================================================

--- Gets the open shop's session.
---@return table? session
Keyboard.GetShop = function()
    return Nav.session
end

--- Gets the shop's session while one of its menus shows.
---@return table? session
Keyboard.GetShownShop = function()
    local session = Nav.session
    if session and session.current then return session end
    return nil
end

--- Opens the shop's menu again where it was.
---@return boolean ok Whether the shop opens.
---@return string? reason Why it does not open.
Keyboard.ReopenShop = function()
    Nav.Hide()
    return Nav.Resume()
end

-- ===================================================================
-- Launcher
-- ===================================================================

Launcher.IsShopOpen = Nav.IsOpen

--- Checks whether the shop has an open session.
---@return boolean
Launcher.HasShopSession = function()
    return Nav.session ~= nil
end

--- Checks whether a menu exists.
---@param key string The menu's key.
---@return boolean
Launcher.HasMenu = function(key)
    return State.GetMenu(key) ~= nil
end

--- Runs the binding's handler, which opens its menu.
---@param binding table The binding, from Launcher.bindings.
Launcher.OnHeld = function(binding)
    Bridge.RunHandler(binding.owner, binding.slot, { menu = binding.key })
end

-- ===================================================================
-- Permissions
-- ===================================================================

--- Redraws the menu on screen, whose rows, tooltip and prompts may follow a
--- permission that changed.
Permissions.OnChange = function()
    local menu = State.GetMenu(Nav.GetCurrentKey())
    if not menu then return end

    State.OnChange(menu, nil, { shape = true, details = true, prompts = true })
end

--- Tells the permission's resource, for its permission event.
---@param permission table The permission.
Permissions.OnAllowedChange = function(permission)
    Bridge.Emit(permission.owner, "permission", {
        permission = permission.name,
        allowed = permission.allowed,
    })
end

-- ===================================================================
-- Player Settings
-- ===================================================================

--- Changes hold-to-close at once in the open shop, unless the shop set it itself.
---@param name string The setting's name.
PlayerSettings.OnChange = function(name)
    local session = Nav.session
    if name == "holdToClose" and session and not session.ownHoldToClose then
        session.options.holdToClose = PlayerSettings.GetHoldToClose()
    end
end

PlayerSettings.HasMenu = Launcher.HasMenu

-- ===================================================================
-- Busy
-- ===================================================================

--- Redraws a busy row with its tooltip and prompts, or every row and the prompts
--- of a busy menu on screen.
---@param entry BusyEntry The busy.
Busy.OnChange = function(entry)
    local menu = entry.key and State.GetMenu(entry.key)
    if not menu then return end

    if entry.scope == "item" then
        local item = menu.byId[entry.id]
        if item then
            Render.Mark(menu, item, { row = true, details = true, prompts = true })
        end
    elseif entry.scope == "menu" and Nav.GetCurrentKey() == entry.key then
        -- Every row grays out while a busy menu can't be canceled
        Render.dirty.prompts = true
        for _, item in ipairs(menu.items) do
            Render.dirty.rows[item] = true
        end
    end
end

--- Tells the busy's owner, for its onCancel and onDone.
---@param entry BusyEntry The busy.
---@param what string "cancel", "done" or "end".
Busy.OnNotify = function(entry, what)
    Bridge.NotifyBusy(entry.owner, entry.serial, what)
end

--- Shows "Canceled." on the canceled busy's row.
---@param entry BusyEntry The busy.
Busy.OnCanceled = function(entry)
    local menu = State.GetMenu(entry.key)
    if menu and entry.id ~= nil and menu.byId[entry.id] then
        Results.Show(menu, entry.id, true, Util.GetText("busy.canceled"))
    end
end

Busy.GetShownKey = Nav.GetCurrentKey
