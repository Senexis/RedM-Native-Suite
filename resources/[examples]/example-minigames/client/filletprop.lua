-- The five finger fillet prop screen in the example: /filletprop hangs a fillet
-- prop in front of the camera, beside you, and shows its six key icons, then
-- cycles them: each icon pulses in turn, hides in turn, and the first swaps to the
-- mouse icon and back. native-minigames only draws the icons; which ones show, and
-- when, is set here. The prop is the example's: it is deleted when the screen
-- stops

local Util <const> = NativeLib.Util

-- The prop the flow draws on, and where it hangs from the gameplay camera: close
-- ahead so the small icons read, to the right of the view so your body doesn't
-- hide them, and just below the camera's height
local MODEL <const> = `p_fivefingerfillet_rt`
local AHEAD_M <const> = 0.8
local RIGHT_M <const> = 0.25
local BELOW_M <const> = 0.05
local MODEL_TIMEOUT_MS <const> = 5000

-- How long each step of the cycle shows
local STEP_MS <const> = 1500

-- The input each icon shows: the game's fillet keys, and the mouse for the zoom
local NAMES <const> = {
    "INPUT_MINIGAME_FFF_A",
    "INPUT_MINIGAME_FFF_X",
    "INPUT_MINIGAME_FFF_Y",
    "INPUT_MINIGAME_FFF_B",
    "INPUT_MINIGAME_FFF_A",
    "INPUT_MINIGAME_FFF_X",
}
local ZOOM <const> = "INPUT_MINIGAME_FFF_ZOOM"

---@class FilletProp
---@field run integer The current screen's number: a new one stops the one before.
---@field prop integer? The prop the example stood.
local FilletProp = {
    run = 0,
}
ExampleMinigames.FilletProp = FilletProp

--- Prints a line in the F8 console.
---@param text string
local function say(text)
    print("[ExampleMinigames] " .. text)
end

--- Deletes the prop the example stood.
local function removeProp()
    if FilletProp.prop and DoesEntityExist(FilletProp.prop) then
        DeleteEntity(FilletProp.prop)
    end

    FilletProp.prop = nil
end

--- Hangs a fillet prop in front of the gameplay camera, facing it.
---@return integer? prop Nil when the model didn't load.
local function standProp()
    RequestModel(MODEL, false)
    if not Util.WaitFor(function()
        return Util.IsTrue(HasModelLoaded(MODEL))
    end, MODEL_TIMEOUT_MS) then
        say("The model p_fivefingerfillet_rt did not load.")
        return nil
    end

    local camera = GetGameplayCamCoord()
    local heading = GetGameplayCamRot(2).z
    local radians = math.rad(heading)
    local forwardX = -math.sin(radians)
    local forwardY = math.cos(radians)
    local x = camera.x + forwardX * AHEAD_M + forwardY * RIGHT_M
    local y = camera.y + forwardY * AHEAD_M - forwardX * RIGHT_M
    local prop = CreateObject(MODEL, x, y, camera.z - BELOW_M, false, false, false, false, false)

    -- Standing in portrait, the icons upright, facing the camera: the second angle
    -- stands the card up and the third turns it to the heading the camera looks
    -- along. Only the front face draws, and only the icons: the card is clear
    SetEntityRotation(prop, 0.0, -90.0, heading + 90.0, 2, true)
    FreezeEntityPosition(prop, true)
    SetEntityCollision(prop, false, false)
    SetModelAsNoLongerNeeded(MODEL)
    return prop
end

--- Waits for a step's time, and checks whether the screen still runs.
---@param run integer The screen's number.
---@return boolean running False once the screen stopped.
local function hold(run)
    Wait(STEP_MS)
    return FilletProp.run == run
end

--- Cycles the icons once.
---@param run integer The screen's number.
---@param screen table The prop screen's handle.
---@return boolean running False once the screen stopped.
local function cycle(run, screen)
    -- Show every icon with its input
    for index, name in ipairs(NAMES) do
        screen:GetIcon(index):Update({ name = name, visible = true, pulsing = false })
    end

    if not hold(run) then return false end

    -- Pulse each icon in turn
    for index = 1, #NAMES do
        local icon = screen:GetIcon(index)
        icon:SetPulsing(true)
        if not hold(run) then return false end

        icon:SetPulsing(false)
    end

    -- Swap the first icon to the mouse and back
    local first = screen:GetIcon(1)
    first:SetName(ZOOM)
    if not hold(run) then return false end

    first:SetName(NAMES[1])

    -- Hide each icon in turn
    for index = 1, #NAMES do
        screen:GetIcon(index):SetVisible(false)
        if not hold(run) then return false end
    end

    return true
end

--- Stands the prop up and cycles its icons until stopped.
function FilletProp.Play()
    FilletProp.Stop()
    FilletProp.run = FilletProp.run + 1
    local run = FilletProp.run

    FilletProp.prop = standProp()
    if not FilletProp.prop then return end

    local screen = NativeMinigames.OpenFillet(FilletProp.prop)
    if not screen then
        removeProp()
        return
    end

    say("The fillet prop screen shows. /filletprop leave stops it.")
    while FilletProp.run == run do
        if not cycle(run, screen) then
            break
        end
    end
end

--- Stops the cycle, closes the prop screen and deletes the prop.
function FilletProp.Stop()
    FilletProp.run = FilletProp.run + 1
    NativeMinigames.CloseFillet()
    removeProp()
end

RegisterCommand("filletprop", function(_, arguments)
    CreateThread(function()
        if arguments[1] == "leave" then
            FilletProp.Stop()
        else
            FilletProp.Play()
        end
    end)
end, false)

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() then
        FilletProp.Stop()
    end
end)
