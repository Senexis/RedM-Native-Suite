-- The role progression app's UI events: focus, accepting a card, the cards' unlock
-- prompt, the kit items' prompts, the tier tab, backing out of a role's page and
-- the toasts' prompts. Navigation (a role's page, a tab) happens here; every
-- action (unlock, claim, buy, tokens) is sent to the resources listening as an
-- event with the role and the item, and changes nothing until one of them sets
-- the properties. A handler that refuses shows its text as the tooltip until the
-- focus moves: in red on the role cards, plain on a role's page

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Prompts <const> = NativeLib.Prompts
local Consumers <const> = NativeLib.Consumers
local Render <const> = NativeRoles.Render
local Config <const> = NativeRoles.Config
local State <const> = NativeRoles.State
local Toasts <const> = NativeRoles.Toasts
local Texts <const> = NativeRoles.Texts

---@class Events
local Events = {}
NativeRoles.Events = Events

-- The UI event types the app sends
local ITEM_FOCUSED <const> = Util.ToUnsigned(`ITEM_FOCUSED`)
local ITEM_UNFOCUSED <const> = Util.ToUnsigned(`ITEM_UNFOCUSED`)
local ITEM_SELECTED <const> = Util.ToUnsigned(`ITEM_SELECTED`)
local TAB_INCREMENT <const> = Util.ToUnsigned(`TAB_PAGE_INCREMENT`)
local TAB_DECREMENT <const> = Util.ToUnsigned(`TAB_PAGE_DECREMENT`)
local FEED_INTERACTED <const> = Util.ToUnsigned(`FEED_MESSAGE_INTERACTED`)

-- The hash Back on a role's page sends
local BACK_OUT <const> = Util.ToUnsigned(`RP_UI_EVENT_PROGRESSION_BACK_OUT`)

-- The hashes the cards' and kit items' prompts send
local CARD <const> = Util.ToUnsigned(joaat(Render.EVENTS.card))
local UNLOCK <const> = Util.ToUnsigned(joaat(Render.EVENTS.unlock))
local KIT <const> = Util.ToUnsigned(joaat(Render.EVENTS.kit))
local TOKENS <const> = Util.ToUnsigned(joaat(Render.EVENTS.tokens))

--- Plays one of the sounds Config.sounds names.
---@param name string The sound's key.
local function playSound(name)
    local sound = Config.sounds[name]
    if sound then
        Prompts.PlaySound(sound[1], sound[2])
    end
end

-- The number the next action event gets
local nextSerial = 1

--- Sends an event to the resources listening. An action's event is numbered, so a
--- handler can refuse it.
---@param name string The event's name.
---@param event table Its fields: role, rank, item.
---@param action boolean? Whether it is an action a handler can refuse.
function Events.Send(name, event, action)
    local session = State.session
    if action and session then
        event.serial = nextSerial
        nextSerial = nextSerial + 1
        session.serials[event.serial] = true
    end

    Consumers.Emit(nil, name, event)
end

--- Shows why a handler refused an action of the open session, as the tooltip.
---@param serial integer The action's number.
---@param text any The text: a string or a text value; nil shows nothing.
function Events.Refuse(serial, text)
    local session = State.session
    if not session or not session.serials[serial] or text == nil then return end

    session.warning = Text.ToString(text)
    State.dirty = true
end

--- Plays the unlock sound when a handler unlocked a role while the app is open.
---@param roleId string The role's id.
function Events.OnUnlocked(roleId)
    if State.session and State.byId[roleId] then
        playSound("unlock")
    end
end

--- Plays the take sound when a handler gave the player a kit item while the app is
--- open.
---@param roleId string The role's id.
---@param itemId string The item's id.
function Events.OnOwned(roleId, itemId)
    local session = State.session
    if session and session.role == roleId and itemId then
        playSound("take")
    end
end

--- Shows the role's page a toast's prompt was for, on the tab of the rank it sent.
---@param hash integer The toast's hash, unsigned.
---@param rank integer The rank it sent.
---@return boolean shown
function Events.OpenToast(hash, rank)
    local roleId = Toasts.FindRole(hash)
    if not roleId or not State.session then return false end

    local tab = rank > 0 and State.GetTab(rank) or nil
    Render.ShowRole(roleId, tab, rank > 0 and (rank - 1) % State.TAB_SIZE + 1 or nil)
    Events.Send("page", { role = roleId })
    return true
end

--- Handles a focus on a container.
---@param session table The session.
---@param slot table? The container.
local function focus(session, slot)
    session.focus = slot
    session.warning = nil

    if slot and slot.kind == "card" then
        local role = Render.GetCardRole(slot)
        Render.FocusCard(slot)
        if role then
            Events.Send("focus", { role = role.id })
        end

        return
    end

    Render.Focus(slot)
    if not session.role or not slot then return end

    local entry, rank = Render.GetEntry(slot)
    if slot.kind == "kit" then
        Events.Send("focus", { role = session.role, rank = rank, item = entry and entry.id })
    else
        Events.Send("focus", { role = session.role, rank = rank })
    end
end

--- Sends the action of a kit item's prompt: claim or buy from the accept prompt
--- (by its price), tokens from the held one. Only a prompt the item shows sends.
---@param datastore integer The event's datastore: the item's container.
---@param byTokens boolean Whether it was the held prompt.
local function takeItem(datastore, byTokens)
    local slot = Render.FindSlot(datastore)
    if not slot or slot.kind ~= "kit" then return end

    local item = Render.GetEntry(slot)
    if not item or not item.unlocked or item.owned then return end

    local event = { role = State.session.role, item = item.id }
    if byTokens then
        if item.tokens then
            Events.Send("tokens", event, true)
        end
    elseif item.price then
        Events.Send(Texts.IsFree(item.price) and "claim" or "buy", event, true)
    end
end

--- Gets the role a role card container stands for.
---@param datastore integer The event's datastore: the card's container.
---@return table? role
local function getCardRole(datastore)
    local slot = Render.FindSlot(datastore)
    return slot and slot.kind == "card" and Render.GetCardRole(slot) or nil
end

--- Goes back from a role's page to the list of roles.
local function backOut()
    local session = State.session
    session.role = nil
    session.focus = nil
    session.warning = nil
    Render.image:Show(nil)
    Render.All()
end

-- The handlers of ITEM_SELECTED, by the event's hash
local selectHandlers = {
    [CARD] = function(datastore)
        local role = getCardRole(datastore)
        if not role then return end

        Render.ShowRole(role.id)
        Events.Send("page", { role = role.id })
    end,
    [UNLOCK] = function(datastore)
        local role = getCardRole(datastore)
        if role and role.locked and role.unlockPrice then
            Events.Send("unlock", { role = role.id }, true)
        end
    end,
    [KIT] = function(datastore)
        takeItem(datastore, false)
    end,
    [TOKENS] = function(datastore)
        takeItem(datastore, true)
    end,
    [BACK_OUT] = backOut,
}

--- Handles one UI event from the app's channel.
---@param event table event, intParam, hash, datastore, as NativeLib.UiEvents gives
--- it.
function Events.Handle(event)
    local session = State.session
    if not session then return end

    if event.event == ITEM_FOCUSED then
        focus(session, Render.FindSlot(event.datastore))
    elseif event.event == ITEM_UNFOCUSED then
        focus(session, nil)
    elseif event.event == TAB_INCREMENT or event.event == TAB_DECREMENT then
        local tab = Render.ReadTab()
        if session.role and tab ~= session.tab then
            Render.ShowRole(session.role, tab, 1)
        end
    elseif event.event == FEED_INTERACTED then
        Events.OpenToast(event.hash, event.intParam)
    elseif event.event == ITEM_SELECTED then
        local handler = selectHandlers[Util.ToUnsigned(event.hash)]
        if handler then
            handler(event.datastore)
        end
    end
end
