-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets and the board it shows
-- are its own, and only the resource that opened a browse may change or close it.
-- Events reach each resource through its dispatcher (NativeLib.Consumers)

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local Board <const> = NativeBounties.Board
local Browse <const> = NativeBounties.Browse

--- Checks that the caller opened the browse, saying in debug mode when it didn't.
---@param call string The call's name, for the warning.
---@return boolean
local function ownsBrowse(call)
    return Consumers.CheckOwner(Browse.session, call, "A bounty board call was for a browse this resource didn't open, so it does nothing:")
end

Consumers.AddExports()

exports("SetListening", function(name, phase, all, on)
    Consumers.SetListening(Consumers.GetCaller(), name, phase, all == true, on == true)
end)

exports("SetKey", function(id, key, value)
    return Board.Set(id, key, value, Consumers.GetCaller())
end)

exports("GetKey", function(id, key)
    return Board.Get(id, key)
end)

exports("Show", function()
    Board.Show(Consumers.GetCaller())
end)

exports("Hide", function()
    Board.Hide(Consumers.GetCaller())
end)

exports("IsShown", function()
    return Board.IsShown()
end)

exports("Open", function(options)
    return Browse.Open(Consumers.GetCaller(), options)
end)

exports("Close", function(reason, options)
    local keepCamera = type(options) == "table" and options.keepCamera == true

    -- A camera kept after the browse closed goes when its owner closes again
    local camera = Browse.camera
    if not Browse.session and camera and camera.owner == Consumers.GetCaller() then
        Browse.Close("script", keepCamera)
        return
    end

    if ownsBrowse("Close") then
        Browse.Close(type(reason) == "string" and reason ~= "" and reason or "script", keepCamera)
    end
end)

exports("IsOpen", function()
    return Browse.session ~= nil
end)

exports("SetPrompt", function(name, value)
    if not ownsBrowse("SetPrompt") then return false end
    return Browse.SetPrompt(name, value)
end)

exports("SetFocus", function(slot)
    if not ownsBrowse("SetFocus") then return false end
    return Browse.SetFocus(slot)
end)

exports("GetFocus", function()
    return Browse.GetFocus()
end)

exports("SetDebug", function(on)
    Util.SetDebug(NativeLib.RESOURCE, on == true)
end)

-- A resource's keys go back to their defaults and its browse closes when it stops;
-- everything goes off the board when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Browse.Close("stopped")
        Browse.StopCamera()
        Board.Release()
        return
    end

    local session = Browse.session
    if session and session.owner == resource then
        Browse.Close("stopped")
    end

    local camera = Browse.camera
    if camera and camera.owner == resource then
        Browse.StopCamera()
    end

    Consumers.Forget(resource)
    Board.Forget(resource)
end)

-- The board's scene has the container from the start, with every poster hidden
Board.Start()
