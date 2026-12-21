-- Helpers for the tests of the emote wheel: its fields, its state machine's
-- transitions, the kit emotes equipped, and the player's input as the game
-- prompt, the controls and the UI send it

local EmoteWheel = {}

-- The wheel's state machine and flow block
EmoteWheel.STATE_MACHINE = 255164800
EmoteWheel.FLOW_BLOCK = 4294967296 - 374324888

-- The control the game's emote prompt holds
local HOLD <const> = "INPUT_INTERACT_LOCKON"

-- The game's emote prompt, as EVENT_PLAYER_PROMPT_TRIGGERED gives it
local EMOTE_PROMPT <const> = 55

--- Reads a field of the wheel's databinding.
---@param Mock table The mock.
---@param path string The path under gesturewheel.
---@return any
function EmoteWheel.Read(Mock, path)
    return Mock.get("gesturewheel." .. path)
end

--- Gets the text a hash or label field of the wheel shows.
---@param Mock table The mock.
---@param path string The path under gesturewheel.
---@return string?
function EmoteWheel.ReadText(Mock, path)
    return Mock.text(EmoteWheel.Read(Mock, path))
end

--- Gets the kit emote last equipped for an emote type.
---@param Mock table The mock.
---@param emoteType integer 2 for taunts, 3 for greets.
---@return integer? emote Unsigned; 0 for none, nil when never equipped.
function EmoteWheel.GetEquipped(Mock, emoteType)
    for index = #(Mock.natives or {}), 1, -1 do
        local call = Mock.natives[index]
        if call.hash == 0xBB6EA5D59E926095 and call.args[1] == emoteType then -- _SET_EQUIPPED_EMOTE
            return Mock.u32(call.args[2])
        end
    end

    return nil
end

--- Counts the calls of a native the mock recorded.
---@param Mock table The mock.
---@param nativeHash integer
---@return integer count
function EmoteWheel.CountNative(Mock, nativeHash)
    local count = 0
    for _, call in ipairs(Mock.natives or {}) do
        if call.hash == nativeHash then
            count = count + 1
        end
    end

    return count
end

--- Gets the wheel's last state machine transition.
---@param Mock table The mock.
---@return integer? transition
function EmoteWheel.GetLastTransition(Mock)
    local machine = Mock.machines[EmoteWheel.STATE_MACHINE]
    return machine and machine.transitions[#machine.transitions]
end

--- Posts a UI event on the wheel's channel, then runs a frame.
---@param Mock table The mock.
---@param event string The event's name.
---@param hash string? The hash parameter's name.
---@param index integer? The index parameter.
function EmoteWheel.Send(Mock, event, hash, index)
    Mock.PostUiEvent("EMOTES_CHANNEL", { event = event, hash = hash, intParam = index })
    Mock.tick()
end

--- Fires the game's emote prompt with the emote control held, then runs a frame.
---@param Mock table The mock.
function EmoteWheel.PressPrompt(Mock)
    -- The event's ten fields: the prompt, then nothing the wheel reads
    local data = { EMOTE_PROMPT }
    for index = 2, 10 do
        data[index] = 0
    end

    Mock.pressed[Mock.u32(Mock.joaat(HOLD))] = true
    Mock.RaiseGameEvent("EVENT_PLAYER_PROMPT_TRIGGERED", data)
    Mock.tick()
end

--- Presses a control for the next frame.
---@param Mock table The mock.
---@param name string The control's name.
function EmoteWheel.Press(Mock, name)
    Mock.justPressed[Mock.u32(Mock.joaat(name))] = true
end

--- Lets go of every control.
---@param Mock table The mock.
function EmoteWheel.ReleaseControls(Mock)
    Mock.pressed = {}
    Mock.justPressed = {}
end

return EmoteWheel
