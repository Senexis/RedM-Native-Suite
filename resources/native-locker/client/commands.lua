-- /native_locker: the resource's own command, for integrators checking what
-- is open
--   /native_locker state   prints the open locker's owner, tab and weapons

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Locker <const> = NativeLocker.Locker

--- Prints the open locker.
local function printState()
    local session = Locker.session
    if not session then
        Util.Log("No weapon locker is open.")
        return
    end

    local lines = {
        { "Owner", session.owner or "the server" },
        { "Tab", session.tab },
        { "Off-hand", tostring(session.rules.offhand) },
        { "Horse", tostring(session.rules.horse) },
        { "Waiting on the server", tostring(session.pending == true) },
    }

    for _, record in ipairs(session.records) do
        local where = record.place .. (record.slot and (" (" .. record.slot .. ")") or "")
        lines[#lines + 1] = {
            tostring(record.id),
            ("%s: %s"):format(Text.ToString(record.label), where),
        }
    end

    Util.Log("The open weapon locker:", lines)
end

RegisterCommand("native_locker", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_locker state")
end, false)
