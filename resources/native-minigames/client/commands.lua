-- /native_minigames: the resource's own command, for integrators checking the
-- table HUD
--   /native_minigames
--       prints the open table: its game, set and owner, and every key its
--       owner set, and the open fillet prop screen with its entity and owner

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Table <const> = NativeMinigames.Table
local Fillet <const> = NativeMinigames.Fillet

--- Prints the open fillet prop screen, when there is one.
local function logFillet()
    local session = Fillet.session
    if not session then return end

    Util.Log("The open fillet prop screen:", {
        { "Entity", session.entity },
        { "Resource", session.owner },
    })
end

RegisterCommand("native_minigames", function()
    logFillet()

    local session = Table.session
    if not session then
        Util.Log("No minigame table is open.")
        return
    end

    local details = {
        { "Game", session.game },
        { "Set", session.set },
        { "Resource", session.owner },
    }

    -- List the keys the owner set, sorted by handle and key
    local lines = {}
    for id, keys in pairs(session.keys) do
        for key, value in pairs(keys) do
            lines[#lines + 1] = { ("%s.%s"):format(id, key), Text.ToString(value) }
        end
    end

    table.sort(lines, function(left, right)
        return left[1] < right[1]
    end)
    for _, line in ipairs(lines) do
        details[#details + 1] = line
    end

    Util.Log("The open minigame table:", details)
end, false)
