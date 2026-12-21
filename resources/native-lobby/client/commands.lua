-- /native_lobby: the resource's own command, for integrators checking what is
-- open
--   /native_lobby state   prints the open lobby's owner, team, players and focus

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Lobby <const> = NativeLobby.Lobby
local Render <const> = NativeLobby.Render

--- Prints the open lobby.
local function printState()
    local session = Lobby.session
    if not session then
        Util.Log("No lobby is open.")
        return
    end

    local focus = session.focus
    local index = Render.GetTeamIndex(session)
    local lines = {
        { "Owner", session.owner or "unknown" },
        { "Title", Text.ToString(Render.Read(session, "lobby", "lobby", "title")) },
        { "Team shown", index and tostring(session.lists.team[index]) or "none" },
        { "Focused", focus and ("%s '%s'"):format(focus.kind, tostring(focus.id)) or "nothing" },
        { "Player chosen", session.selected ~= nil and tostring(session.selected) or "none" },
        { "Teams", tostring(#session.lists.team) },
        { "Outfits", tostring(#session.lists.outfit) },
    }

    for _, id in ipairs(session.lists.player) do
        local team = Render.Read(session, "player", id, "team")
        lines[#lines + 1] = {
            tostring(id),
            ("%s (team %s)"):format(Text.ToString(Render.Read(session, "player", id, "name")), tostring(team)),
        }
    end

    Util.Log("The open lobby:", lines)
end

RegisterCommand("native_lobby", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_lobby state")
end, false)
