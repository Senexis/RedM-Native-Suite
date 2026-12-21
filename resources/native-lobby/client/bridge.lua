-- The exports api.lua calls, and forgetting a resource that stopped. Every call is
-- made as the calling resource: the lobby it opens is its own, and only it may
-- change that lobby. Events reach each resource through its dispatcher
-- (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Lobby <const> = NativeLobby.Lobby

--- Checks that the caller owns the open lobby, saying in debug mode when it
--- doesn't.
---@param call string The call's name, for the warning.
---@return boolean
local function ownsLobby(call)
    return Consumers.CheckOwner(Lobby.session, call, "A lobby call was for a lobby this resource didn't open, so it does nothing:")
end

Consumers.AddExports()

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

exports("Open", function(definition)
    return Lobby.Open(Consumers.GetCaller(), definition)
end)

exports("Close", function()
    if ownsLobby("Close") then
        Lobby.Close("script")
    end
end)

exports("IsOpen", function()
    return Lobby.IsOpen()
end)

exports("Update", function(kind, id, patch)
    if not ownsLobby("Update") then return false end
    return Lobby.Update(kind, id, patch)
end)

exports("Get", function(kind, id)
    if not ownsLobby("Get") then return nil end
    return Lobby.Get(kind, id)
end)

exports("SetList", function(kind, list)
    if not ownsLobby("SetList") then return false end
    return Lobby.SetList(kind, list)
end)

exports("GetList", function(kind)
    if not ownsLobby("GetList") then return nil end
    return Lobby.GetList(kind)
end)

exports("AddItem", function(kind, item)
    if not ownsLobby("AddItem") then return false end
    return Lobby.AddItem(kind, item)
end)

exports("RemoveItem", function(kind, id)
    if not ownsLobby("RemoveItem") then return false end
    return Lobby.RemoveItem(kind, id)
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Lobby.CloseNow()
        return
    end

    Consumers.Forget(resource)
    local session = Lobby.session
    if session and session.owner == resource then
        Lobby.Close("stopped")
    end
end)

-- Close a lobby a stopped copy of the resource left open, as nothing would handle
-- it
Lobby.CloseNow()
