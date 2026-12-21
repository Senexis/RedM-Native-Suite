-- The game's event queue: what happened in the world this frame (an entity
-- damaged, a ped killed, an item picked up), read as the game's own scripts read
-- it. RedM raises no gameEventTriggered for most of these, and an event only stays
-- in the queue for the frame it was raised in, so a reader reads every frame while
-- it needs them

local Util <const> = NativeLib.Util
local DataView <const> = NativeLib.DataView

---@class NativeLibGameEvents
local GameEvents = {}
NativeLib.GameEvents = GameEvents

--- Calls a native the runtime may not define.
---@param name string The native's global name.
---@param ... any The native's arguments.
---@return any result Nil when the runtime has no such native.
local function callNative(name, ...)
    if type(_G[name]) ~= "function" then return nil end
    return _G[name](...)
end

--- Reads one event's data.
---@param group integer The event group: 0 for the AI and world events, 1 for the
--- network's.
---@param index integer The event's index in the queue.
---@param fieldCount integer How many 8-byte fields its data has.
---@return DataView? view The data, or nil when the game gave none.
function GameEvents.GetData(group, index, fieldCount)
    local view = DataView.ArrayBuffer(fieldCount * 8)
    local ok = Citizen.InvokeNative(0x57EC5FA4D4D6AFCA, group, index, view:Buffer(), fieldCount) -- GET_EVENT_DATA
    if not Util.IsTrue(ok) then return nil end
    return view
end

--- Calls an event handler, printing its error when it fails.
---@param handler fun(view: DataView, index: integer) The handler.
---@param view DataView The event's data.
---@param index integer The event's index in the queue.
---@param eventHash integer The event's hash, for the error.
local function runHandler(handler, view, index, eventHash)
    local ok, reason = pcall(handler, view, index)
    if ok then return end

    Util.Error("A game event handler failed:", {
        { "Event", Util.ToHex(eventHash) },
        tostring(reason),
    })
end

--- Calls handler for each event of a kind in this frame's queue, with its data.
--- Field n (from 0) reads with view:GetInt32(n * 8) or GetFloat32.
---@param group integer The event group: 0 for the AI and world events, 1 for the
--- network's.
---@param eventHash integer|string The event's name or hash, such as
--- "EVENT_ENTITY_DAMAGED".
---@param fieldCount integer How many 8-byte fields its data has.
---@param handler fun(view: DataView, index: integer) Gets each event's data and
--- its index in the queue.
---@return integer count How many events of the kind were read.
function GameEvents.ForEach(group, eventHash, fieldCount, handler)
    if type(eventHash) == "string" then
        eventHash = joaat(eventHash)
    end

    local wanted = Util.ToUnsigned(eventHash)
    local count = 0
    local total = tonumber(callNative("GetNumberOfEvents", group)) or 0
    for index = 0, total - 1 do
        if Util.ToUnsigned(callNative("GetEventAtIndex", group, index) or 0) == wanted then
            local view = GameEvents.GetData(group, index, fieldCount)
            if view then
                count = count + 1
                runHandler(handler, view, index, wanted)
            end
        end
    end

    return count
end
