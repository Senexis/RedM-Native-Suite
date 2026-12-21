-- The abilities app's UI events: focus, select and category changes. Navigation
-- (opening a page, a category tab) happens here; every action (buy, upgrade,
-- equip, unequip) is sent to the resources listening as an event with the card and
-- slot, and changes nothing until one of them sets the properties. A handler that
-- refuses shows its text in the footer, in the warning state

local Util <const> = NativeLib.Util
local Flow <const> = NativeLib.Flow
local Consumers <const> = NativeLib.Consumers
local Text <const> = NativeLib.Text
local Databinding <const> = NativeLib.Natives.Databinding
local State <const> = NativeAbilities.State
local Render <const> = NativeAbilities.Render

---@class Events
local Events = {}
NativeAbilities.Events = Events

-- The app's state machine and its transitions
local MACHINE <const> = `abilities`
local TO_SLOT <const> = `to_skillslot`
local TO_UPGRADES <const> = `to_view_upgrades`
local BACK <const> = `back`

-- The UI event types the app sends
local ITEM_FOCUSED <const> = Util.ToUnsigned(`ITEM_FOCUSED`)
local ITEM_SELECTED <const> = Util.ToUnsigned(`ITEM_SELECTED`)
local TAB_INCREMENT <const> = Util.ToUnsigned(`TAB_PAGE_INCREMENT`)
local TAB_DECREMENT <const> = Util.ToUnsigned(`TAB_PAGE_DECREMENT`)

--- Requests a transition of the app's state machine, when it can take one now.
---@param name integer The transition's hash.
---@return boolean requested
local function transition(name)
    if not Flow.CanRequestTransition(MACHINE) then return false end
    return Flow.RequestTransition(MACHINE, name)
end

-- The number the next action event gets
local nextSerial = 1

--- Sends an action to the resources listening, numbered so a handler can refuse
--- it.
---@param name string The event's name.
---@param event table Its fields: card, slot, tier.
function Events.Send(name, event)
    local session = State.session
    if not session then return end

    event.serial = nextSerial
    nextSerial = nextSerial + 1
    session.serials[event.serial] = true
    Consumers.Emit(nil, name, event)
end

--- Shows why a handler refused an action of the open session, in the footer.
---@param serial integer The action's number.
---@param text any The text: a string or a text value; nil shows nothing.
function Events.Refuse(serial, text)
    local session = State.session
    if not session or not session.serials[serial] then return end
    if text == nil then return end

    session.warning = Text.ToString(text)
    Render.Footer(session.warning, true)
end

--- Goes back to the loadout once the slot being equipped holds the card a handler
--- set in it.
---@param number integer The slot's number.
---@param id string|false The card now in it.
function Events.OnSlotCardSet(number, id)
    local session = State.session
    local equipping = session and session.equipping
    if not equipping or equipping.slot ~= number or equipping.card ~= id then return end

    session.equipping = nil
    transition(BACK)
end

--- Reads the card a UI event's datastore holds.
---@param datastore integer The event's datastore.
---@return table? card
local function readCard(datastore)
    return State.GetCardByHash(Databinding.ReadDataHashFromParent(datastore, "ability_card_ability_hash"))
end

--- Reads the loadout slot a UI event's datastore holds.
---@param datastore integer The event's datastore.
---@return integer slot 1-4.
local function readSlot(datastore)
    return Databinding.ReadDataIntFromParent(datastore, "ability_card_loadout_index") + 1
end

--- Reads the upgrade tier a UI event's datastore holds.
---@param datastore integer The event's datastore.
---@return integer tier 1-3.
local function readTier(datastore)
    return Databinding.ReadDataIntFromParent(datastore, "ability_card_upgrade_tier_index") + 1
end

--- Writes the focused card's details and the footer again, as after a focus change
--- or a change to a card or slot. A refusal stays in the footer until the focus
--- moves.
---@param keepWarning boolean? Whether a refusal showing now stays.
function Events.RenderFocus(keepWarning)
    local session = State.session
    local focus = session and session.focus
    if not focus then return end

    if focus.page == "loadout" then
        Render.Focus("loadout", State.GetCard(State.slots[focus.slot].card))
    else
        Render.Focus(focus.page, State.GetCard(focus.card), focus.tier)
    end

    if keepWarning and session.warning then return end

    local card = State.GetCard(focus.card)
    local text = ""
    if focus.page == "loadout" then
        text = Render.GetSlotFooter(focus.slot)
    elseif card then
        text = Render.GetCardFooter(card)
    end

    session.warning = nil
    Render.Footer(text, false)
end

--- Writes every page and the focused card again, as after a card or slot changed.
function Events.Refresh()
    if not State.session then return end
    Render.All()
    Events.RenderFocus(true)
end

-- ===================================================================
-- Handlers, by the event's hash parameter
-- ===================================================================

local focusHandlers = {
    [`ABILITY_CARD_UI_EVENT_LOADOUT_CARD_FOCUS_EVENT`] = function(datastore)
        local session = State.session
        local slot = readSlot(datastore)
        session.slot = slot
        session.focus = { page = "loadout", slot = slot }
        Events.RenderFocus()
        Consumers.Emit(nil, "focus", {
            page = "loadout",
            slot = slot,
            card = State.slots[slot].card or nil,
        })
    end,

    [`ABILITY_CARD_UI_EVENT_FOCUS_EVENT`] = function(datastore)
        local card = readCard(datastore)
        State.session.focus = { page = "browse", card = card and card.id }
        Events.RenderFocus()
        Consumers.Emit(nil, "focus", { page = "browse", card = card and card.id })
    end,

    [`ABILITY_CARD_UI_EVENT_UPGRADE_CARD_FOCUS_EVENT`] = function(datastore)
        local session = State.session
        local tier = readTier(datastore)
        session.focus = { page = "upgrade", card = session.upgradeCard, tier = tier }
        Events.RenderFocus()
        Consumers.Emit(nil, "focus", { page = "upgrade", card = session.upgradeCard, tier = tier })
    end,
}

local selectHandlers = {
    [`ABILITY_CARD_UI_EVENT_LOADOUT_CARD_SELECT_SLOT_EVENT`] = function(datastore)
        local session = State.session
        local slot = readSlot(datastore)
        if session.remote or State.slots[slot].locked then return end

        session.slot = slot
        State.SetCategoryForSlot(slot)
        Render.All()
        transition(TO_SLOT)
    end,

    [`ABILITY_CARD_UI_EVENT_LOADOUT_CARD_REMOVE_CARD_EVENT`] = function(datastore)
        local slot = readSlot(datastore)
        local card = State.slots[slot].card
        if State.session.remote or not card then return end
        Events.Send("unequip", { slot = slot, card = card })
    end,

    [`ABILITY_CARD_UI_EVENT_EQUIP_CARD_EVENT`] = function(datastore)
        local session = State.session
        local card = readCard(datastore)
        if session.remote or not card then return end

        session.equipping = { card = card.id, slot = session.slot }
        Events.Send("equip", { card = card.id, slot = session.slot })
    end,

    [`ABILITY_CARD_UI_EVENT_BUY_CARD_EVENT`] = function(datastore)
        local card = readCard(datastore)
        if State.session.remote or not card then return end
        Events.Send("buy", { card = card.id, tier = 1 })
    end,

    [`ABILITY_CARD_UI_EVENT_VIEW_UPGRADES_EVENT`] = function(datastore)
        local card = readCard(datastore)
        if State.session.remote or not card then return end

        State.session.upgradeCard = card.id
        Render.Upgrades()
        transition(TO_UPGRADES)
    end,

    [`ABILITY_CARD_UI_EVENT_UPGRADE_CARD_EVENT`] = function(datastore)
        local session = State.session
        local card = State.GetCard(session.upgradeCard)
        if session.remote or not card then return end
        Events.Send("upgrade", { card = card.id, tier = readTier(datastore) })
    end,
}

--- Moves the browser to the next or previous category of the same kind.
---@param step integer 1 or -1.
local function stepCategory(step)
    if not State.StepCategory(step) then return end

    Render.All()
    State.session.warning = nil
    Render.Footer("", false)
    Consumers.Emit(nil, "category", { category = State.GetCategory().id })
end

--- Handles one UI event from the app's channel.
---@param event table event, hash, datastore, as NativeLib.UiEvents gives it.
function Events.Handle(event)
    if not State.session then return end

    local handlers
    if event.event == ITEM_FOCUSED then
        handlers = focusHandlers
    elseif event.event == ITEM_SELECTED then
        handlers = selectHandlers
    elseif event.event == TAB_INCREMENT or event.event == TAB_DECREMENT then
        if event.hash == Util.ToUnsigned(`ABILITY_CARD_UI_EVENT_CATEGORY_FILTER_EVENT`) then
            stepCategory(event.event == TAB_INCREMENT and 1 or -1)
        end

        return
    end

    local handler = handlers and (handlers[event.hash] or handlers[Util.ToSigned(event.hash)])
    if not handler then return end

    local ok, message = pcall(handler, event.datastore)
    if not ok then
        Util.Error("A UI event's handler failed:", {
            { "Event", Util.ToHex(event.hash) },
            tostring(message),
        })
    end
end
