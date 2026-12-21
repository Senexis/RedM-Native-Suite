-- The honor example: /honor sets a level, holds the bar up, walks the icon along
-- the bar or turns a value into a level. Only the public API is used: NativeHonor
-- from @native-honor/client/api.lua

-- How long each level of a walk shows
local LEVEL_STEP_MS <const> = 600

-- A new walk bumps this, so an older one stops
local walk = 0

--- Holds the bar up and walks the icon from 1 to 16 and back, one level at a time.
--- A newer walk or /honor hide stops it.
local function walkLevels()
    walk = walk + 1
    local mine = walk

    NativeHonor.Show()
    for _, range in ipairs({ { 1, 16, 1 }, { 16, 1, -1 } }) do
        for level = range[1], range[2], range[3] do
            if walk ~= mine then return end

            NativeHonor.SetLevel(level, { show = false })
            Wait(LEVEL_STEP_MS)
        end
    end

    if walk == mine then
        NativeHonor.Hide()
    end
end

--- Prints the commands.
local function printUsage()
    print("/honor <1-16>: sets the level; the bar shows for a few seconds")
    print("/honor quiet <1-16>: sets the level without showing the bar")
    print("/honor value <points>: the level for points from -100 to 100")
    print("/honor walk: walks the icon from 1 to 16 and back")
    print("/honor show [ms] | hide | clear")
    print("/honor_points <points>: adds honor points on the server, which sets your level")
end

RegisterCommand("honor", function(_, arguments)
    local command = arguments[1]
    local number = tonumber(arguments[2])

    if tonumber(command) then
        NativeHonor.SetLevel(math.tointeger(tonumber(command)))
    elseif command == "quiet" and number then
        NativeHonor.SetLevel(math.tointeger(number), { show = false })
    elseif command == "value" and number then
        local level = NativeHonor.GetLevelFor(number, -100, 100)
        print(("%d points is level %d"):format(math.floor(number), level))
        NativeHonor.SetLevel(level)
    elseif command == "walk" then
        CreateThread(walkLevels)
    elseif command == "show" then
        NativeHonor.Show(number)
    elseif command == "hide" then
        walk = walk + 1
        NativeHonor.Hide()
    elseif command == "clear" then
        NativeHonor.SetLevel(nil)
    else
        printUsage()
    end
end, false)
