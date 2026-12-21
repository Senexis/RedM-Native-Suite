-- /native_leaderboard: the leaderboard's own command, for integrators checking
-- what is shown
--   /native_leaderboard state
--       prints the board's owner, rows, open screen and mini leaderboard

local Util <const> = NativeLib.Util
local State <const> = NativeLeaderboard.State
local Screen <const> = NativeLeaderboard.Screen

--- Prints the board and what of it shows.
local function printState()
    local board = State.current
    if not board then
        Util.Log("No leaderboard is made:", { { "Screen open", tostring(Screen.open ~= nil) } })
        return
    end

    local counts = { team = 0, player = 0, blank = 0 }
    for _, row in ipairs(board.rows) do
        local kind = State.GetKind(row)
        counts[kind] = counts[kind] + 1
    end

    Util.Log("The leaderboard:", {
        { "Owner", board.owner },
        { "Board", board.id },
        {
            "Rows",
            ("%d players, %d teams, %d blanks"):format(counts.player, counts.team, counts.blank),
        },
        { "Screen", Screen.open and (Screen.open .. (Screen.held and ", held" or "")) or "none" },
        { "Results", board.results and "set" or "none" },
        { "Vote", board.vote or "none" },
        { "Mini", Screen.mini and "shown" or (board.mini and "hidden" or "off") },
        { "Hold", tostring(board.hold == true) },
    })
end

RegisterCommand("native_leaderboard", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_leaderboard state")
end, false)
