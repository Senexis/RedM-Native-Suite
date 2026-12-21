-- The core's side of the API, with one export for each call api.lua makes. The
-- owner of a call is the resource that invoked it; a board's id names which board
-- a call is for, so a call for a board that was hidden or replaced does nothing

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local State <const> = NativeBusiness.State
local Businesses <const> = NativeBusiness.Businesses
local TraderMenu <const> = NativeBusiness.TraderMenu
local Render <const> = NativeBusiness.Render

---@class Bridge
local Bridge = {}
NativeBusiness.Bridge = Bridge

--- Gets the board on screen when the caller owns it and it has an id, warning in
--- debug mode when it doesn't.
---@param id integer The board's id.
---@param call string The call's name, for the warning.
---@return table? board
local function getOwned(id, call)
    local board = State.Get(id)
    if Consumers.CheckOwner(board, call, "A board call was for a board that was hidden or replaced, so it does nothing:", { { "Board", tostring(id) } }) then
        return board
    end
end

exports("Show", function(definition)
    if type(definition) ~= "table" then
        Util.Warn("A board needs a definition table, so it doesn't show:", {
            { "Resource", Consumers.GetCaller() },
        })
        return nil
    end

    return State.Show(Consumers.GetCaller(), definition)
end)

exports("Update", function(id, patch)
    if not getOwned(id, "Update") then return false end
    return State.Update(id, type(patch) == "table" and patch or {})
end)

exports("Get", function(id, key)
    local board = State.Get(id)
    if not board then return nil end
    if key == "business" then return board.business end
    return Util.Copy(board.parts[key])
end)

exports("Hide", function(id)
    if id == nil then return State.HideOwnedBy(Consumers.GetCaller()) end
    if not getOwned(id, "Hide") then return false end
    return State.Hide(id)
end)

exports("IsShown", function(id)
    if id == nil then return State.current ~= nil end
    return State.Get(id) ~= nil
end)

exports("GetFlavors", function()
    return Businesses.GetFlavors()
end)

exports("OpenTrader", function(definition, options, callbacks)
    local owner = Consumers.GetCaller()
    if type(definition) ~= "table" then
        Util.Warn("A trader menu needs a definition table, so it doesn't open:", {
            { "Resource", owner },
        })
        return { ok = false, err = "bad menu" }
    end

    options = type(options) == "table" and options or {}
    callbacks = type(callbacks) == "table" and callbacks or {}
    local id, reason = TraderMenu.Open(owner, definition, {
        interrupts = options.interrupts,
        onAction = callbacks.onAction,
        onFocus = callbacks.onFocus,
        onDistance = callbacks.onDistance,
        onClose = callbacks.onClose,
    })

    return { ok = id ~= nil, id = id, err = reason }
end)

--- Gets the trader menu on screen when the caller opened it and it has an id,
--- warning in debug mode when it doesn't.
---@param id integer The menu's id.
---@param call string The call's name, for the warning.
---@return table? menu
local function getOwnedMenu(id, call)
    local menu = TraderMenu.Get(id)
    if Consumers.CheckOwner(menu, call, "A trader menu call was for a menu that closed, so it does nothing:", { { "Menu", tostring(id) } }) then
        return menu
    end
end

exports("UpdateTrader", function(id, patch)
    if not getOwnedMenu(id, "Update") then return false end
    return TraderMenu.Update(id, type(patch) == "table" and patch or {})
end)

exports("GetTrader", function(id, key)
    local menu = TraderMenu.Get(id)
    if not menu then return nil end
    return Util.Copy(menu.parts[key])
end)

exports("CloseTrader", function(id)
    if id == nil then
        local menu = TraderMenu.current
        if not menu or menu.owner ~= Consumers.GetCaller() then return false end
        return TraderMenu.Close(menu.id)
    end

    if not getOwnedMenu(id, "Close") then return false end
    return TraderMenu.Close(id)
end)

exports("IsTraderOpen", function(id)
    if id == nil then return TraderMenu.current ~= nil end
    return TraderMenu.Get(id) ~= nil
end)

exports("GetTraderFocus", function(id)
    local menu = TraderMenu.Get(id)
    return menu and menu.focus or nil
end)

-- A resource's board and menu go when the resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        TraderMenu.CloseNow("stop")
        local board = State.current
        if board then
            State.current = nil
            Render.Hide(board)
        end

        return
    end

    local menu = TraderMenu.current
    if menu and menu.owner == resource then
        -- Its callbacks can't run any more
        menu.callbacks = {}
        TraderMenu.CloseNow("stop")
    end

    State.HideOwnedBy(resource)
end)
