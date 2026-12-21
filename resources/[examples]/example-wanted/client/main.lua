-- The wanted example: /wanted plays Red Dead Online's wanted display, as the law
-- script shows it for a crime, or one step of it. The steps are
-- ExampleWanted.Steps (client/steps.lua); native-wanted only shows the messages,
-- through NativeWanted from @native-wanted/client/api.lua. Nothing here makes the
-- player wanted

local Steps <const> = ExampleWanted.Steps
local Config <const> = ExampleWanted.Config

-- What /wanted can do, for its usage line
local USAGE <const> = "/wanted [crime] | witness [crime] | reported | spotted [dollars|dead] [crime] | searching | cooldown <short|long> | hunters | bountyline [dollars|off] | custom <title> <line> | clear"

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleWanted] " .. text)
end

--- Gets the bounty a command gave: dollars, false for dead or alive, or nil for
--- the config's.
---@param argument string?
---@return number|boolean|nil bountyDollars
local function readBounty(argument)
    if argument == "dead" then return false end
    return tonumber(argument)
end

--- Runs one /wanted action. Steps that show for a while wait, so this runs in its
--- own thread.
---@param arguments string[] The command's arguments.
local function run(arguments)
    local action = arguments[1]
    if action == nil or Steps.IsCrime(action) then
        Steps.Play(action)
    elseif action == "witness" then
        Steps.Witness(arguments[2])
    elseif action == "reported" then
        Steps.Reported()
    elseif action == "spotted" then
        Steps.Spotted(readBounty(arguments[2]), arguments[3])
    elseif action == "searching" then
        Steps.Searching()
    elseif action == "cooldown" and (arguments[2] == "short" or arguments[2] == "long") then
        Steps.Cooldown(arguments[2])
    elseif action == "hunters" then
        Steps.Hunters()
    elseif action == "bountyline" then
        Steps.BountyLine(arguments[2] ~= "off" and (tonumber(arguments[2]) or Config.bountyDollars))
    elseif action == "custom" and arguments[2] then
        Steps.Custom(arguments[2], table.concat(arguments, " ", 3))
    elseif action == "clear" then
        Steps.Clear()
    else
        say(USAGE)
    end
end

-- The warning's texts from the config, set as the example starts
if Config.warningTitle or Config.warningText then
    NativeWanted.GetWarning():Update({
        title = Config.warningTitle or nil,
        text = Config.warningText or nil,
    })
end

RegisterCommand("wanted", function(_, arguments)
    CreateThread(function()
        run(arguments)
    end)
end, false)
