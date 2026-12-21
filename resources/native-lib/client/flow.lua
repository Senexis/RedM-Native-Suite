-- UI flow blocks and the state machines that run on them. A flow block is a part
-- of the game's UI flow (the shop's, the abilities', ...), requested by name and
-- entered at an entry point. A state machine on it moves the UI between states
-- through transitions. Names and hashes are both taken wherever the game takes a
-- hash

local Util <const> = NativeLib.Util
local UiStateMachine <const> = NativeLib.Natives.UiStateMachine

---@class NativeLibFlow
local Flow = {}
NativeLib.Flow = Flow

-- ===================================================================
-- Flow blocks
-- ===================================================================

--- Requests a flow block by name. Check Flow.IsLoaded before entering it.
---@param name string|integer The flow block's name or hash.
---@return integer block The flow block's handle.
function Flow.Request(name)
    return UiStateMachine.RequestFlowBlock(name)
end

--- Checks whether a requested flow block has loaded.
---@param block integer The flow block's handle.
---@return boolean
function Flow.IsLoaded(block)
    return UiStateMachine.IsFlowBlockLoaded(block)
end

--- Enters a loaded flow block at an entry point, then creates a state machine on it
--- unless one already exists.
---@param block integer The flow block's handle.
---@param entry string|integer The entry point's name or hash.
---@param machine string|integer The state machine's name or hash.
---@return boolean entered Whether the flow block was entered.
---@return boolean created Whether the state machine was created now.
function Flow.Enter(block, entry, machine)
    if not UiStateMachine.EnterFlowBlock(block, entry) then return false, false end

    if Flow.StateMachineExists(machine) then return true, false end
    return true, Flow.CreateStateMachine(machine, block)
end

--- Releases a flow block.
---@param block integer The flow block's handle.
function Flow.ReleaseBlock(block)
    UiStateMachine.ReleaseFlowBlock(block)
end

--- Destroys a holder's state machine and releases its flow block, whichever it
--- holds, and clears them on the holder.
---@param holder table Has machine (true while created) and block.
---@param machine string|integer The state machine's name or hash.
function Flow.Release(holder, machine)
    if holder.machine then
        Flow.DestroyStateMachine(machine)
        holder.machine = false
    end

    if holder.block then
        Flow.ReleaseBlock(holder.block)
        holder.block = nil
    end
end

-- ===================================================================
-- State machines
-- ===================================================================

--- Creates a state machine on a flow block.
---@param machine string|integer The state machine's name or hash.
---@param block integer The flow block's handle.
---@return boolean created
function Flow.CreateStateMachine(machine, block)
    return UiStateMachine.CreateStateMachine(machine, block)
end

--- Destroys a state machine.
---@param machine string|integer The state machine's name or hash.
function Flow.DestroyStateMachine(machine)
    UiStateMachine.DestroyStateMachine(machine)
end

--- Checks whether a state machine exists.
---@param machine string|integer The state machine's name or hash.
---@return boolean
function Flow.StateMachineExists(machine)
    return UiStateMachine.IsStateMachineCreated(machine)
end

--- Checks whether a state machine takes a transition now. It refuses while it is
--- still moving to a state.
---@param machine string|integer The state machine's name or hash.
---@return boolean
function Flow.CanRequestTransition(machine)
    return UiStateMachine.CanRequestTransition(machine)
end

--- Asks a state machine to take a transition, when it can take one now.
---@param machine string|integer The state machine's name or hash.
---@param transition string|integer The transition's name or hash.
---@return boolean requested Whether the state machine took the request.
function Flow.RequestTransition(machine, transition)
    if not Flow.CanRequestTransition(machine) then return false end

    UiStateMachine.RequestTransition(machine, transition)
    return true
end

--- Asks a state machine to leave its flow, when it can take a transition now.
---@param machine string|integer The state machine's name or hash.
---@return boolean requested Whether the state machine took the request.
function Flow.RequestExit(machine)
    if not Flow.CanRequestTransition(machine) then return false end

    UiStateMachine.RequestStateMachineExit(machine, 0)
    return true
end

--- Checks whether a state machine is still exiting after Flow.RequestExit.
---
--- False when the machine doesn't exist, or when its exit is done. What the game
--- answers for an existing machine that was never asked to exit is
--- **(unverified)**.
---@param machine string|integer The state machine's name or hash.
---@return boolean exiting
function Flow.IsExiting(machine)
    if not Flow.StateMachineExists(machine) then return false end

    return UiStateMachine.IsExiting(machine)
end

--- Waits until a state machine has finished exiting, or until the time runs out.
--- Only a thread can wait.
---@param machine string|integer The state machine's name or hash.
---@param timeoutMs integer How long to wait at most, in ms.
---@return boolean exited Whether the exit finished in time.
function Flow.WaitForExit(machine, timeoutMs)
    return Util.WaitFor(function()
        return not Flow.IsExiting(machine)
    end, timeoutMs)
end
