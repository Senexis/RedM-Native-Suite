-- The UI events of the coupons page: its paged list (made, reset, a window of
-- rows asked for), the focus and a coupon's hold prompt. Focus writes the card;
-- the prompt is sent to the resources listening as a "use" event with the coupon,
-- and changes nothing until one of them sets its keys. The hub page's own events
-- are only traced: its tiles follow flow links or the game's feed

local Util <const> = NativeLib.Util
local Consumers <const> = NativeLib.Consumers
local State <const> = NativeHub.State
local Render <const> = NativeHub.Render

---@class Events
---@field pendingCollection integer? A collection the UI made before the page was
--- taken over, as when the hub launched it.
---@field cardAgain integer The frames left until the card is written once more,
--- after the game's script answered the same focus; 0 for none.
local Events = {
    pendingCollection = nil,
    cardAgain = 0,
}
NativeHub.Events = Events

-- The UI event types the pages send
local ITEM_FOCUSED <const> = Util.ToUnsigned(`ITEM_FOCUSED`)
local ITEM_SELECTED <const> = Util.ToUnsigned(`ITEM_SELECTED`)
local COLLECTION_INITIALIZED <const> = 0xF8D8E7EA
local COLLECTION_RESET <const> = 0xF9307213
local COLLECTION_REQUEST <const> = 0x15F05555
local USE <const> = Util.ToUnsigned(joaat(Render.USE_HASH))

-- The names the trace shows for the event types
local TRACE_NAMES <const> = {
    [ITEM_FOCUSED] = "ITEM_FOCUSED",
    [ITEM_SELECTED] = "ITEM_SELECTED",
    [COLLECTION_INITIALIZED] = "COLLECTION_INITIALIZED",
    [COLLECTION_RESET] = "COLLECTION_RESET",
    [COLLECTION_REQUEST] = "COLLECTION_REQUEST",
}

--- Traces one UI event.
---@param page string The page it came from.
---@param event table The event.
local function trace(page, event)
    if not Util.IsTracing() then return end

    Util.Trace("A UI event arrived:", {
        { "Page", page },
        { "Event", TRACE_NAMES[event.event] or Util.ToHex(event.event) },
        { "Int", event.intParam },
        { "Hash", Util.ToHex(event.hash) },
    })
end

--- Sends an event to the resources listening.
---@param name string The event's name.
---@param event table Its fields.
function Events.Send(name, event)
    Consumers.Emit(nil, name, event)
end

--- Moves the focus to a coupon and writes its card.
---@param index integer The coupon's 0-based index.
local function focus(index)
    Render.focus = index
    Render.Card()
    -- Update runs later in the same frame, so 2 writes it on the next one
    Events.cardAgain = 2
    Events.Send("focus", { coupon = State.coupons[index + 1].id })
end

--- Sends the use event of a coupon whose prompt shows and is enabled.
---@param index integer? The coupon's 0-based index.
local function use(index)
    local coupon = index and State.coupons[index + 1]
    if not coupon then return end

    local keys = coupon.keys
    if keys.prompt == false or not keys.promptEnabled then return end
    Events.Send("use", { coupon = coupon.id })
end

--- Handles one UI event of the coupons page while it is open.
---@param event table event, intParam, hash, rawHash, datastore, as
--- NativeLib.UiEvents gives it.
function Events.Handle(event)
    trace("coupons", event)
    local kind = event.event
    if kind == COLLECTION_INITIALIZED or kind == COLLECTION_RESET then
        Render.TakeCollection(event.rawHash)
    elseif kind == COLLECTION_REQUEST then
        Render.WriteRows(event.intParam, event.hash)
    elseif kind == ITEM_FOCUSED then
        local index = Render.FindIndex(event.datastore, event.intParam)
        if index then
            focus(index)
        end
    elseif kind == ITEM_SELECTED and event.hash == USE then
        use(Render.FindIndex(event.datastore, event.intParam))
    end
end

--- Keeps the list the UI made while the coupons page wasn't taken over yet.
---@param event table The event.
function Events.HandleIdle(event)
    if event.event == COLLECTION_INITIALIZED or event.event == COLLECTION_RESET then
        Events.pendingCollection = event.rawHash
    end
end

--- Traces one UI event of the hub page.
---@param event table The event.
function Events.HandleHub(event)
    trace("hub", event)
end

--- Writes the focused card once more, a frame after a focus.
function Events.Update()
    if Events.cardAgain <= 0 then return end

    Events.cardAgain = Events.cardAgain - 1
    if Events.cardAgain == 0 then
        Render.Reassert("coupons")
    end
end
