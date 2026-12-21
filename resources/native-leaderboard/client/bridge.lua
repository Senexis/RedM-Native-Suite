-- The core's side of the API, with one export for each call api.lua makes. The
-- owner of a call is the resource that invoked it; a board's id names which board
-- a call is for, so a call for a board that was replaced or removed does nothing

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local State <const> = NativeLeaderboard.State
local Render <const> = NativeLeaderboard.Render
local Screen <const> = NativeLeaderboard.Screen

---@class Bridge
local Bridge = {}
NativeLeaderboard.Bridge = Bridge

--- Gets the board when the caller owns it and it has the id, warning in debug mode
--- otherwise.
---@param id integer The board's id.
---@param call string The call's name, for the warning.
---@return table? board
local function getOwned(id, call)
    local board = State.Get(id)
    if Consumers.CheckOwner(board, call, "A leaderboard call was for a board that was replaced or removed, so it does nothing:", { { "Board", tostring(id) } }) then
        return board
    end
end

--- Writes the board again after a change, and follows its mini leaderboard and hold
--- key.
---@param board table
local function refresh(board)
    Render.All(board)
    Screen.UpdateMini()
    NativeLib.Watches.Start()
end

--- Removes the current board: closes its screen, tells its owner and clears the
--- datastore.
---@param reason string "removed" or "replaced".
function Bridge.RemoveCurrent(reason)
    local board = State.current
    if not board then return end

    State.current = nil
    Screen.Close(reason)
    if reason == "replaced" then
        Screen.Tell(board, "replaced")
    end

    Render.Clear()
    Screen.UpdateMini()
end

Consumers.AddExports()

exports("Create", function(definition)
    if type(definition) ~= "table" then
        Util.Warn("A leaderboard needs a definition table, so it isn't made:", {
            { "Resource", Consumers.GetCaller() },
        })
        return nil
    end

    Bridge.RemoveCurrent("replaced")
    local board = State.Create(Consumers.GetCaller(), definition)
    refresh(board)
    return board.id
end)

exports("Update", function(id, parts)
    local board = getOwned(id, "Update")
    if not board or type(parts) ~= "table" then return false end

    State.Merge(board, parts)
    refresh(board)
    return true
end)

exports("Get", function(id, key)
    local board = State.Get(id)
    if not board then return nil end
    return State.GetPart(board, key)
end)

exports("SetRow", function(id, rowId, patch)
    local board = getOwned(id, "SetRow")
    if not board or not State.PatchRow(board, rowId, patch) then return false end

    refresh(board)
    return true
end)

exports("Open", function(id, screen, options)
    local board = getOwned(id, "Open")
    if not board then return false, "replaced" end
    return Screen.Open(board, screen, options)
end)

exports("Close", function(id)
    if not getOwned(id, "Close") or Screen.board == nil then return false end

    Screen.Close("script")
    return true
end)

exports("Reveal", function(id, shown)
    local board = getOwned(id, "Reveal")
    if not board then return false end

    board.revealed = shown == true
    Render.Results(board)
    return true
end)

exports("GetVote", function(id)
    local board = State.Get(id)
    return board and board.vote or nil
end)

exports("IsOpen", function(id)
    if id ~= nil and (not State.Get(id) or Screen.board ~= State.current) then return false, nil end
    return Screen.open ~= nil, Screen.open
end)

exports("Remove", function(id)
    local board = State.current
    if not board or board.owner ~= Consumers.GetCaller() then return false end
    if id ~= nil and board.id ~= id then return false end

    Bridge.RemoveCurrent("removed")
    return true
end)

exports("SetDebug", function(on)
    Util.SetDebug(Consumers.GetCaller(), on == true)
end)

-- A resource's board goes when the resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        Screen.CloseNow()
        Screen.ReleaseMini()
        if State.current then
            State.current = nil
            Render.Clear()
        end

        return
    end

    Consumers.Forget(resource)
    local board = State.current
    if board and board.owner == resource then
        Bridge.RemoveCurrent("removed")
    end
end)

-- Texts are written as they read now, so a new language writes the board again, a
-- frame later so the library has forgotten the old language's texts first
AddEventHandler("native-lib:languageChanged", function()
    CreateThread(function()
        Wait(0)
        if State.current then
            Render.All(State.current)
        end
    end)
end)

-- Close a leaderboard a stopped copy of the resource left open, as nothing would
-- handle it
Screen.CloseNow()
