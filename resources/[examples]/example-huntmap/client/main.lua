-- The hunt map example: /huntmap opens the game's hand-drawn map in the player's
-- hands, with the areas this example marks. The other actions change what it
-- marks, and work while the map is open too:
--   /huntmap treasure        marks a few areas at random for a treasure hunt
--   /huntmap animal <1-14>   unlocks a legendary animal: its two areas show, as
--                            Red Dead Online's map shows them
--   /huntmap all             unlocks every animal
--   /huntmap swap <zone> <from>
--                            draws an area with another area's animal
--   /huntmap clear           blanks the map
--   /huntmap close           puts the map away
-- Put Away (F) puts the map away too. The choices are ExampleHuntMap.Hunts
-- (client/hunts.lua); native-huntmap only shows the areas, through NativeHuntMap
-- from @native-huntmap/client/api.lua

local Hunts <const> = ExampleHuntMap.Hunts

-- What /huntmap can do, for its usage line
local USAGE <const> = "/huntmap [treasure | animal <1-14> | all | swap <zone> <from> | clear | close]"

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleHuntMap] " .. text)
end

--- Opens the map, saying why when it doesn't open.
local function open()
    if NativeHuntMap.IsOpen() then return end

    local ok, reason = NativeHuntMap.Open({
        onClose = function(event)
            say(("The map was put away (%s)."):format(event.reason))
        end,
    })
    if not ok then
        say(("The map didn't open (%s)."):format(tostring(reason)))
    end
end

--- Runs one /huntmap action.
---@param arguments string[] The command's arguments.
local function run(arguments)
    local action = arguments[1]
    if action == nil then
        open()
    elseif action == "treasure" then
        Hunts.StartTreasure()
        open()
    elseif action == "animal" and Hunts.Unlock(tonumber(arguments[2])) then
        open()
    elseif action == "all" then
        Hunts.UnlockAll()
        open()
    elseif action == "swap" and Hunts.Swap(tonumber(arguments[2]), tonumber(arguments[3])) then
        open()
    elseif action == "clear" then
        Hunts.Clear()
    elseif action == "close" then
        NativeHuntMap.Close()
    else
        say(USAGE)
    end
end

RegisterCommand("huntmap", function(_, arguments)
    run(arguments)
end, false)

-- When native-huntmap starts, the keys this example set are there again, so only
-- a notice is printed
NativeHuntMap.AddEventHandler("start", function()
    say("native-huntmap started again.")
end)

-- Draws the areas from a thread, once every script has loaded
CreateThread(Hunts.Apply)
