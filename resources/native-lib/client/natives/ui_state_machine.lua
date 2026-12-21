-- The UISTATEMACHINE natives: flow blocks and the state machines on them. A flow
-- block is a part of the game's UI flow, requested by the hash of its name,
-- polled until it loads and entered at an entry point (0 is the default). A state
-- machine, named by a hash, is then created on the entered block and driven by
-- transitions or an exit. Teardown goes in this order: destroy the state machine,
-- then release the block. The handle RequestFlowBlock gives is not the hash it
-- was asked for (3781 for -1536154840): keep the returned handle.
--
-- Not wrapped:
--   UI_STATE_MACHINE_DESTROY_AND_CLEAR: DestroyStateMachine does the same without
--     a pointer; whether it zeroes the variable it is given is unverified

local Util <const> = NativeLib.Util

---@class NativeLibNativesUiStateMachine
local UiStateMachine = {}
NativeLib.Natives.UiStateMachine = UiStateMachine

-- ===================================================================
-- Flow Blocks
-- ===================================================================

--- Requests a flow block, which starts streaming its resources.
---
--- Native: `_UIFLOWBLOCK_REQUEST` (0xC0081B34E395CE48).
--- Poll IsFlowBlockLoaded before entering it. A name that doesn't hash to the
--- block's hash never loads. 0 means the request failed. The handle is not the
--- name's hash; pass it to the other flow block functions.
---@param name string|integer The flow block's name or hash.
---@return integer block The flow block's handle; 0 when the request failed.
function UiStateMachine.RequestFlowBlock(name)
    return UiflowblockRequest(Util.ToHash(name))
end

--- Checks whether a requested flow block has loaded.
---
--- Native: `_UIFLOWBLOCK_IS_LOADED` (0x10A93C057B6BD944).
--- A flow block can only be entered once this is true. It loaded within 60 ms in
--- game.
---@param block integer The flow block's handle.
---@return boolean loaded Whether the flow block has loaded.
function UiStateMachine.IsFlowBlockLoaded(block)
    return Util.IsTrue(UiflowblockIsLoaded(block))
end

--- Enters a loaded flow block at an entry point.
---
--- Native: `_UIFLOWBLOCK_ENTER` (0x3B7519720C9DCB45).
--- Callers then create the state machine. Entering a block whose state machine
--- still runs corrupts the UI, so destroy it first.
---@param block integer The flow block's handle.
---@param entry string|integer|nil The entry point's name or hash; nil or 0 is the
--- default.
---@return boolean entered Whether the flow block was entered.
function UiStateMachine.EnterFlowBlock(block, entry)
    return Util.IsTrue(UiflowblockEnter(block, Util.ToHash(entry)))
end

--- Releases a flow block.
---
--- Native: `_UIFLOWBLOCK_RELEASE` (0xF320A77DD5F781DF).
--- The native takes a pointer to the handle, unlike the other flow natives. Destroy
--- the block's state machine first. The wrapper passes a copy, so a caller clears
--- its own handle.
---@param block integer The flow block's handle.
function UiStateMachine.ReleaseFlowBlock(block)
    Citizen.InvokeNative(0xF320A77DD5F781DF, Citizen.PointerValueIntInitialized(block)) -- _UIFLOWBLOCK_RELEASE
end

-- ===================================================================
-- State Machines
-- ===================================================================

--- Creates a state machine on an entered flow block.
---
--- Native: `UI_STATE_MACHINE_CREATE` (0x4C6F2C4B7A03A266).
---@param machine string|integer The state machine's name or hash.
---@param block integer The flow block's handle.
---@return boolean created Whether the state machine was created.
function UiStateMachine.CreateStateMachine(machine, block)
    return Util.IsTrue(UiStateMachineCreate(Util.ToHash(machine), block))
end

--- Checks whether a state machine exists.
---
--- Native: `UI_STATE_MACHINE_EXISTS` (0x5D15569C0FEBF757).
--- The game's scripts check it before they create, destroy or exit a machine.
---@param machine string|integer The state machine's name or hash.
---@return boolean exists Whether the state machine exists.
function UiStateMachine.IsStateMachineCreated(machine)
    return Util.IsTrue(UiStateMachineExists(Util.ToHash(machine)))
end

--- Destroys a state machine.
---
--- Native: `UI_STATE_MACHINE_DESTROY` (0x4EB122210A90E2D8).
--- Always before ReleaseFlowBlock.
---@param machine string|integer The state machine's name or hash.
function UiStateMachine.DestroyStateMachine(machine)
    UiStateMachineDestroy(Util.ToHash(machine))
end

-- ===================================================================
-- Transitions & Exit
-- ===================================================================

--- Checks whether a state machine takes a transition or an exit now.
---
--- Native: `UI_STATE_MACHINE_CAN_REQUEST_TRANSITION` (0xF7C180F57F85D0B8).
--- True when the machine rests in a state, false while it moves to one and false
--- when the machine does not exist. A new machine takes a request after about
--- 200 ms.
---@param machine string|integer The state machine's name or hash.
---@return boolean canRequest Whether it takes a request now.
function UiStateMachine.CanRequestTransition(machine)
    return Util.IsTrue(UiStateMachineCanRequestTransition(Util.ToHash(machine)))
end

--- Fires a transition on a state machine.
---
--- Native: `UI_STATE_MACHINE_REQUEST_TRANSITION` (0x7EA9C3547E80350E).
--- The transition is a link name of the flow, such as TO_FOLDER, EXIT or BACK.
--- Most scripts check CanRequestTransition first. The native's return value is
--- never used, so nothing is returned.
---@param machine string|integer The state machine's name or hash.
---@param transition string|integer The transition's name or hash.
function UiStateMachine.RequestTransition(machine, transition)
    UiStateMachineRequestTransition(Util.ToHash(machine), Util.ToHash(transition))
end

--- Asks a state machine to run its exit path.
---
--- Native: `UI_STATE_MACHINE_REQUEST_EXIT` (0x6B9FE4F0BA521A19).
--- Then poll IsExiting until it is false, and destroy the
--- machine. The game's scripts check CanRequestTransition first. The flags
--- parameter is 0 in every script call and its meaning is **(unverified)**.
---@param machine string|integer The state machine's name or hash.
---@param flags integer? The unknown second argument; 0 when nil.
function UiStateMachine.RequestStateMachineExit(machine, flags)
    UiStateMachineRequestExit(Util.ToHash(machine), flags or 0)
end

--- Checks whether a state machine's exit is still going. Its result is the
--- native's own, not inverted, and reads backwards from the native's name.
---
--- Native: `_UI_STATE_MACHINE_IS_EXITED` (0x11E73195E735B25B).
--- The name says "is exited" but the game's scripts proceed when it returns FALSE
--- after RequestStateMachineExit: true means the exit has not finished, false
--- means it is done (native-hud waits the same way). Call it only after an exit
--- was requested, and treat a machine that no longer exists (see
--- IsStateMachineCreated) as done. The player menu's machine stayed true for about
--- 350 ms after the request and the machine still existed; a flow that exits at
--- once never showed true. It is false for a machine that does not exist and for
--- an existing machine never asked to exit.
---@param machine string|integer The state machine's name or hash.
---@return boolean stillExiting True while the exit has not finished; false when it
--- is done.
function UiStateMachine.IsExiting(machine)
    return Util.IsTrue(UiStateMachineIsExited(Util.ToHash(machine)))
end
