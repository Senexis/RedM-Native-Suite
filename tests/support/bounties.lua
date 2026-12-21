-- Helpers for the tests of the bounty board: its fields, its flow block and
-- state machine, its prompts found by their controls and the cameras alive

local lu = require("luaunit")

local BountyBoard = {}

-- The state machine the board's flow block makes
local MACHINE <const> = 0xAA5FE152

--- Reads one of the board's fields.
---@param Mock table The mock.
---@param container string Such as "Poster0".
---@param name string The field.
---@return any
function BountyBoard.Read(Mock, container, name)
    return Mock.get("bounty_board_data." .. container .. "." .. name)
end

--- Gets the board's flow block, as the mock keeps it.
---@param Mock table The mock.
---@return table? flow { entered, released, ... }
function BountyBoard.GetFlow(Mock)
    return Mock.flows[Mock.u32(Mock.joaat("mp_bounty_board/bounty_board_flow"))]
end

--- Forgets the board's flow block, so the next Show loads it again.
---@param Mock table The mock.
function BountyBoard.ForgetFlow(Mock)
    Mock.flows[Mock.u32(Mock.joaat("mp_bounty_board/bounty_board_flow"))] = nil
end

--- Gets the hash of the flow block's entry the board enters.
---@param Mock table The mock.
---@return integer
function BountyBoard.GetEntry(Mock)
    return Mock.u32(Mock.joaat("bounty_board"))
end

--- Checks whether the board's state machine exists, which draws the board.
---@param Mock table The mock.
---@return boolean
function BountyBoard.IsDrawn(Mock)
    return Mock.machines[MACHINE] ~= nil
end

--- Gets the live prompt on a control.
---@param Mock table The mock.
---@param control string The control's name.
---@return table? prompt
function BountyBoard.FindPrompt(Mock, control)
    local hash = Mock.u32(Mock.joaat(control))
    for _, prompt in ipairs(Mock.prompts) do
        if prompt.control == hash and not prompt.deleted then return prompt end
    end

    return nil
end

--- Gets the text a prompt shows.
---@param Mock table The mock.
---@param control string The control's name.
---@return string?
function BountyBoard.GetPromptText(Mock, control)
    local prompt = BountyBoard.FindPrompt(Mock, control)
    return prompt and Mock.varText[prompt.text]
end

--- Uses the prompt on a control for one frame, then runs three more.
---@param Mock table The mock.
---@param control string The control's name.
function BountyBoard.Press(Mock, control)
    local prompt = BountyBoard.FindPrompt(Mock, control)
    lu.assertNotNil(prompt, "a prompt shows on " .. control)
    prompt.completed = true
    Mock.tick()
    prompt.completed = false
    Mock.ticks(3)
end

--- Counts the cameras alive now.
---@param game table The game table of tests/mocks/bounties.lua.
---@return integer count
function BountyBoard.CountLiveCameras(game)
    local count = 0
    for _, cam in pairs(game.cameras.made) do
        if cam.alive then
            count = count + 1
        end
    end

    return count
end

return BountyBoard
