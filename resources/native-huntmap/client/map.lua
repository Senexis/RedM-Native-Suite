-- The hand-drawn map in the player's hands, as the game's legendary_animal_map
-- script shows it: it loads the map's flow block, enters it and starts its state
-- machine, writes the zones, then has the player take out the folded paper map
-- with an item interaction. The map is open as long as the player holds it:
-- putting it away ends the interaction, and we let the flow block go and remove
-- the container, as the game does

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Flow <const> = NativeLib.Flow
local Interrupts <const> = NativeLib.Interrupts
local Config <const> = NativeHuntMap.Config
local Zones <const> = NativeHuntMap.Zones

-- The flow block, its entry point and its state machine, by the names the game's
-- script hashes
local FLOW_BLOCK <const> = `MP_LEGENDARY_ANIMAL_MAP/LEGENDARY_ANIMAL_MAP_FLOW`
local ENTRY <const> = `LEGENDARY_ANIMAL_MAP`
local STATE_MACHINE <const> = `LEGENDARY_ANIMAL_MAP`

-- The item the player takes out, and the interaction that unfolds it
local ITEM <const> = `DOCUMENT_MAP_ROLE_NATURALIST_LEGENDARY_ANIMAL`
local INTERACTION <const> = `DOCUMENT_INSPECT@PAPER_W48-2_H32-2_FOLDVERTICALHORIZONTAL_INTRO`

-- How long the flow block may take to load, as the game's script waits for it
local LOAD_TIMEOUT_MS <const> = 10000

---@class Map
---@field current table? The open map: id, owner, onClose, notify, watch,
--- startedAt, shown, closeReason, block and machine.
---@field serial integer The last id given to an open map.
---@field closeMode string How Close puts the map away: "tasks", "secondary" or
--- "immediately" (ClearPedTasks, ClearPedSecondaryTask or
--- ClearPedTasksImmediately).
local Map = {
    current = nil,
    serial = 0,
    closeMode = "tasks",
}
NativeHuntMap.Map = Map

--- Takes the map out of the player's hands.
---@param ped integer The player's ped.
local function putAway(ped)
    if Map.closeMode == "secondary" then
        ClearPedSecondaryTask(ped)
    elseif Map.closeMode == "immediately" then
        ClearPedTasksImmediately(ped, false, true)
    else
        ClearPedTasks(ped, true, false)
    end
end

--- Ends the open map: lets the flow block go, removes the zones' container and
--- tells its owner why it closed.
---@param map table The open map.
---@param reason string Why it closed.
local function finish(map, reason)
    if Map.current ~= map then return end

    Map.current = nil
    Flow.Release(map, STATE_MACHINE)
    Zones.live = false
    Bind.Remove(Zones.ROOT)
    Util.Trace("The hunt map closed:", { { "Owner", map.owner }, { "Reason", reason } })

    if map.onClose then
        Util.CallOwned(map.owner, "A hunt map", "onClose", map.onClose, {
            reason = reason,
            shown = map.shown == true,
        })
    end
end

--- Loads the flow block and enters it, as the game's script does before it writes
--- the zones.
---@param map table The open map.
---@return boolean entered
local function enter(map)
    map.block = Flow.Request(FLOW_BLOCK)
    if not map.block or map.block == 0 then return false end

    local loaded = Util.WaitFor(function()
        return Map.current ~= map or Flow.IsLoaded(map.block)
    end, LOAD_TIMEOUT_MS)
    if not loaded or Map.current ~= map then return false end

    local entered, created = Flow.Enter(map.block, ENTRY, STATE_MACHINE)
    map.machine = created
    return entered
end

--- Runs one frame of the open map: notices when the player holds it and puts it
--- away, and puts it away for an interrupt or a Close call.
---@param map table The open map.
---@return boolean open Whether the map is still open.
local function runFrame(map)
    local ped = PlayerPedId()
    if Util.IsTrue(IsPedRunningTaskItemInteraction(ped)) then
        map.shown = true
    elseif map.shown or GetSystemTime() - map.startedAt > Config.showTimeoutMs then
        finish(map, map.closeReason or (map.shown and "player" or "error"))
        return false
    end

    -- Put the map away for a Close call or an interrupt
    Interrupts.Poll(map, Config.notifyDurationMs)

    if map.closeReason and map.shown and not map.puttingAway then
        map.puttingAway = true
        putAway(ped)
    end

    return true
end

--- Opens the map: loads and enters the flow block, writes the zones and has the
--- player take the map out. Runs in its own thread.
---@param map table The map being opened.
local function run(map)
    if not enter(map) then
        Util.Warn("The hunt map's flow block did not load or enter. Not opening it.", {
            { "Resource", map.owner },
        })
        finish(map, map.closeReason or "error")
        return
    end

    -- Write the zones, then take the map out
    Zones.live = true
    Zones.WriteAll()
    StartTaskItemInteraction(PlayerPedId(), ITEM, INTERACTION, 1, 0, -1.0)
    map.startedAt = GetSystemTime()

    while Map.current == map and runFrame(map) do
        Wait(0)
    end
end

--- Opens the map in the player's hands.
---@param owner string The resource that opens it.
---@param options table interrupts (a table over the config, or false for none)
--- and onClose.
---@return integer? id The open map's id; nil when it doesn't open.
---@return string? reason "busy", "disabled" or an interrupt's reason.
function Map.Open(owner, options)
    if Map.current then return nil, "busy" end

    local watch, reason = Interrupts.Start(options.interrupts, Config.notifyDurationMs)
    if not watch then return nil, reason end

    local notifyPlayer = options.interrupts ~= false
    Map.serial = Map.serial + 1
    local map = {
        id = Map.serial,
        owner = owner,
        onClose = options.onClose,
        notify = notifyPlayer,
        watch = watch,
        startedAt = GetSystemTime(),
        machine = false,
    }
    Map.current = map
    Util.Trace("The hunt map opens:", { { "Owner", owner } })

    CreateThread(function()
        run(map)
    end)

    return map.id, nil
end

--- Puts the open map away.
---@param id integer? The open map's id; any when nil.
---@param reason string? Why: "script" by default.
---@return boolean closing False when that map isn't open.
function Map.Close(id, reason)
    local map = Map.current
    if not map or (id ~= nil and map.id ~= id) then return false end

    map.closeReason = map.closeReason or reason or "script"
    return true
end

--- Closes the open map at once, as when the resource stops and no frame follows.
---@param reason string Why it closed.
function Map.CloseNow(reason)
    local map = Map.current
    if not map then return end

    if map.shown then
        putAway(PlayerPedId())
    end

    finish(map, reason)
end

-- Put the map away when any resource turns the suite's UIs off, and tell the
-- player why
Interrupts.OnDisable = function(text)
    local map = Map.current
    if not map then return end

    Map.Close(map.id, "disabled")
    if map.notify then
        Interrupts.Notify(text or Interrupts.GetReasonText("now"), Config.notifyDurationMs)
    end
end
