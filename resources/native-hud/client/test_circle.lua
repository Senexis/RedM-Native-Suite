-- /test_circle: countdown circle checks that the example can't show
--   /test_circle context   the circle with the out-of-area HUD context on
--   /test_circle central   the circle over the central block's timer

local Util <const> = NativeLib.Util
local State <const> = NativeHud.State

-- How long each case shows the circle
local SHOW_MS <const> = 5000

-- The HUD context the game's scripts enable while the circle counts a player
-- back into the area
local OUT_OF_AREA_CONTEXT <const> = `HUD_CTX_MP_OUT_OF_AREA_BOUNDS`

--- Shows the circle for five seconds, then hides the HUD.
---@param definition table The HUD's definition.
---@param onEnd function? Runs once the HUD is hidden.
local function showForAWhile(definition, onEnd)
    local id = State.Show(NativeHud.NAME, definition)
    if not id then return end

    CreateThread(function()
        Wait(SHOW_MS)
        State.Hide(id)
        if onEnd then
            onEnd()
        end
    end)
end

RegisterCommand("test_circle", function(_, arguments)
    local action = arguments[1]
    if action == "context" then
        EnableHudContext(OUT_OF_AREA_CONTEXT)
        showForAWhile({ circle = 7 }, function()
            DisableHudContext(OUT_OF_AREA_CONTEXT)
        end)
    elseif action == "central" then
        showForAWhile({ layout = "timer", timer = { text = "1:00" }, circle = 7 })
    else
        Util.Log("Usage: /test_circle context | central")
    end
end, false)
