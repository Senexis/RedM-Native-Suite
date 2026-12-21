-- The playstyle example: /playstyle switches the playstyle, revokes it, blocks
-- switches and sets the icon by hand. The playstyle itself is ExamplePlaystyle
-- (client/playstyle.lua); native-playstyle only shows the icon, through
-- NativePlaystyle from @native-playstyle/client/api.lua

-- What /playstyle can do, for its usage line
local USAGE <const> = "/playstyle defensive | offensive | instant | revoke | block | icon <pending|defensive|revoked|off|reset> | state"

-- The icon keys /playstyle icon sets
local ICONS <const> = {
    pending = { visible = true, state = "pending" },
    defensive = { visible = true, state = "defensive" },
    revoked = { visible = true, state = "revoked" },
    off = { visible = false },
}

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExamplePlaystyle] " .. text)
end

--- Prints the mode, the time left and the icon.
local function printMode()
    local mode, msLeft = ExamplePlaystyle.GetMode()
    local icon = NativePlaystyle.GetIcon()
    say(("Mode: %s%s, Defensive: %s, icon: %s (%s)"):format(mode, msLeft and (" (%.0f s left)"):format(msLeft / 1000) or "", tostring(ExamplePlaystyle.IsDefensive()), icon:GetVisible() and "shown" or "hidden", icon:GetState()))
end

--- Prints what a switch did.
---@param ok boolean
---@param reason string?
local function printResult(ok, reason)
    if ok then
        printMode()
    else
        say("Nothing changed: " .. tostring(reason))
    end
end

-- Every change, from a command, the server or the game
ExamplePlaystyle.OnChange(function(event)
    say(("The playstyle went from %s to %s (%s)"):format(event.previous, event.mode, event.reason))
end)

RegisterCommand("playstyle", function(_, arguments)
    local action = arguments[1]
    if action == "defensive" then
        printResult(ExamplePlaystyle.SetDefensive(true))
    elseif action == "offensive" then
        printResult(ExamplePlaystyle.SetDefensive(false))
    elseif action == "instant" then
        printResult(ExamplePlaystyle.SetDefensive(not ExamplePlaystyle.IsDefensive(), {
            instant = true,
        }))
    elseif action == "revoke" then
        printResult(ExamplePlaystyle.Revoke(), "no Defensive to revoke")
    elseif action == "block" then
        ExamplePlaystyle.blocked = not ExamplePlaystyle.blocked
        say("Blocking switches: " .. tostring(ExamplePlaystyle.blocked))
    elseif action == "icon" and arguments[2] == "reset" then
        -- Back to what the mode shows
        ExamplePlaystyle.ShowIcon()
        printMode()
    elseif action == "icon" and ICONS[arguments[2]] then
        NativePlaystyle.GetIcon():Update(ICONS[arguments[2]])
        printMode()
    elseif action == "state" then
        printMode()
    else
        say(USAGE)
    end
end, false)
