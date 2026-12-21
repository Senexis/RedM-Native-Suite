-- The exports api.lua calls, the server's open and close requests, and forgetting
-- a resource that stopped. Every call is made as the calling resource: the locker
-- it opens is its own, and only it may change that locker's weapons. Events reach
-- each resource through its dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Locker <const> = NativeLocker.Locker

--- Checks that the caller owns the open locker, saying in debug mode when it
--- doesn't.
---@param call string The call's name, for the warning.
---@return boolean
local function ownsLocker(call)
    return Consumers.CheckOwner(Locker.session, call, "A weapon locker call was for a locker this resource didn't open, so it does nothing:")
end

Consumers.AddExports()

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

exports("Open", function(definition)
    if type(definition) == "table" then
        definition.server = nil
    end

    return Locker.Open(Consumers.GetCaller(), definition)
end)

exports("Close", function()
    if ownsLocker("Close") then
        Locker.Close("script")
    end
end)

exports("IsOpen", function()
    return Locker.IsOpen()
end)

exports("SetWeapons", function(weapons)
    if not ownsLocker("SetWeapons") then return false end
    return Locker.SetWeapons(weapons)
end)

exports("UpdateWeapon", function(id, patch)
    if not ownsLocker("UpdateWeapon") then return false end
    return Locker.UpdateWeapon(id, patch)
end)

exports("ApplyMoves", function(moves)
    if not ownsLocker("ApplyMoves") then return false end
    return Locker.ApplyMoves(moves)
end)

exports("ShowReason", function(reason)
    if not ownsLocker("ShowReason") then return false end
    return Locker.ShowReason(reason)
end)

exports("SetTab", function(tab)
    if not ownsLocker("SetTab") then return false end
    return Locker.SetTab(tab)
end)

exports("GetWeapons", function()
    if not ownsLocker("GetWeapons") then return nil end
    return Locker.GetWeapons()
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

-- The server's NativeLocker.OpenFor and CloseFor
RegisterNetEvent(NativeLocker.NAME .. ":open", function(definition)
    if type(definition) ~= "table" then return end

    definition.server = true
    CreateThread(function()
        local ok, reason = Locker.Open(nil, definition)
        TriggerServerEvent(NativeLocker.NAME .. ":opened", ok, reason)
        if not ok then
            Util.DebugWarn(NativeLib.RESOURCE, "The server's OpenFor didn't open the weapon locker:", {
                { "Reason", tostring(reason) },
            })
        end
    end)
end)

RegisterNetEvent(NativeLocker.NAME .. ":close", function()
    local session = Locker.session
    if session and session.server then
        Locker.Close("server")
    end
end)

-- The server's ApplyMovesFor and UpdateWeaponFor, for a locker the server opened
RegisterNetEvent(NativeLocker.NAME .. ":applyMoves", function(moves)
    local session = Locker.session
    if session and session.server then
        Locker.ApplyMoves(moves)
    end
end)

RegisterNetEvent(NativeLocker.NAME .. ":updateWeapon", function(id, patch)
    local session = Locker.session
    if session and session.server then
        Locker.UpdateWeapon(id, patch)
    end
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Locker.CloseNow()
        return
    end

    Consumers.Forget(resource)
    local session = Locker.session
    if session and session.owner == resource then
        Locker.Close("stopped")
    end
end)

-- Close a locker a stopped copy of the resource left open, as nothing would handle
-- it
Locker.CloseNow()
