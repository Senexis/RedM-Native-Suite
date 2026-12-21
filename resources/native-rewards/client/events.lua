-- The rewards app's UI events: focus, the rewards' prompts, the VIP pages, page
-- changes and the toasts' prompts. Navigation (a page, a VIP page) happens here;
-- every action (claim, skip, buyVip) is sent to the resources listening as an
-- event with the rank and the reward, and changes nothing until one of them sets
-- the properties. A handler that refuses shows its text as the tooltip (or under
-- the VIP purchase page's text), in red, until the focus moves

local Util <const> = NativeLib.Util
local App <const> = NativeLib.App
local Text <const> = NativeLib.Text
local Prompts <const> = NativeLib.Prompts
local Consumers <const> = NativeLib.Consumers
local State <const> = NativeRewards.State
local Config <const> = NativeRewards.Config
local Toasts <const> = NativeRewards.Toasts
local Render <const> = NativeRewards.Render

---@class Events
local Events = {}
NativeRewards.Events = Events

-- The UI app, whose state machine the welcome transition goes to
local APP <const> = "rewards"
local TO_WELCOME <const> = "to_vip_pass_welcome"

-- The UI event types the app sends
local ITEM_FOCUSED <const> = Util.ToUnsigned(`ITEM_FOCUSED`)
local ITEM_UNFOCUSED <const> = Util.ToUnsigned(`ITEM_UNFOCUSED`)
local ITEM_SELECTED <const> = Util.ToUnsigned(`ITEM_SELECTED`)
local TAB_INCREMENT <const> = Util.ToUnsigned(`TAB_PAGE_INCREMENT`)
local TAB_DECREMENT <const> = Util.ToUnsigned(`TAB_PAGE_DECREMENT`)
local FEED_INTERACTED <const> = Util.ToUnsigned(`FEED_MESSAGE_INTERACTED`)

-- The names the trace shows for the UI events and hashes the app sends
local TRACE_NAMES <const> = {}
for _, name in ipairs({
    "ITEM_FOCUSED",
    "ITEM_UNFOCUSED",
    "ITEM_SELECTED",
    "TAB_PAGE_INCREMENT",
    "TAB_PAGE_DECREMENT",
    "FEED_MESSAGE_INTERACTED",
    "SR_UI_EVENT_RANK_ITEM",
    "SR_UI_EVENT_VIP_ITEM",
    "SR_UI_EVENT_RANK_ITEM_RANK_SKIP",
    "SR_UI_EVENT_VIP_ITEM_RANK_SKIP",
    "SR_UI_EVENT_SCREEN_VIP_PURCHASE",
    "SR_UI_EVENT_SCREEN_VIP_WELCOME",
    "SR_UI_EVENT_SCREEN_VIP_MORE_INFO",
    "SR_UI_EVENT_BUY_VIP_PASS",
    "SR_UI_EVENT_BUY_VIP_PASS_BACK",
    "SR_UI_EVENT_TAB_FILTER_PROGRESS",
}) do
    TRACE_NAMES[Util.ToUnsigned(joaat(name))] = name
end

--- Gets a UI event's type or hash as the trace shows it: its name, else in hex.
---@param hash integer? The hash.
---@return string name
local function getTraceName(hash)
    local unsigned = Util.ToUnsigned(hash or 0)
    return TRACE_NAMES[unsigned] or ("0x%08X"):format(unsigned)
end

--- Plays the sounds asked for since the last frame, each once.
function Events.PlaySounds()
    for name in pairs(State.sounds) do
        local sound = Config.sounds[name]
        if sound then
            Prompts.PlaySound(sound[1], sound[2])
        end
    end

    State.sounds = {}
end

--- Asks for one of the sounds Config.sounds names on the next frame, while the app
--- is open.
---@param name string The sound's key.
local function queueSound(name)
    if State.session then
        State.sounds[name] = true
    end
end

-- The number the next action event gets
local nextSerial = 1

--- Sends an event to the resources listening. An action's event is numbered, so a
--- handler can refuse it.
---@param name string The event's name.
---@param event table Its fields: rank, track, slot, page.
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

--- Shows why a handler refused an action of the open session: as the tooltip, or
--- on the purchase page while it shows.
---@param serial integer The action's number.
---@param text any The text: a string or a text value; nil shows nothing.
function Events.Refuse(serial, text)
    local session = State.session
    if not session or not session.serials[serial] or text == nil then return end

    session.warning = Text.ToString(text)
    State.dirty = true
end

--- Plays the claim sound when a handler gave the player a reward while the app is
--- open.
function Events.OnOwned()
    queueSound("claim")
end

--- Plays the rank sound when a handler lit a rank's ruler (the player reached it)
--- while the app is open, as after buying ranks.
function Events.OnReached()
    queueSound("rank")
end

--- Plays the VIP sound when a handler gave the player the VIP track while the app
--- is open, and moves the purchase page on to the welcome page, as the game does.
function Events.OnVip()
    local session = State.session
    if not session then return end

    Util.Trace("The VIP track was given while the page is open:", {
        { "VIP page", tostring(session.infoPage) },
    })
    queueSound("vip")
    if session.infoPage == 0 then
        session.infoPage = 1
        session.warning = nil
        App.RequestTransition(APP, TO_WELCOME)
        Events.Send("info", { page = "welcome" })
    end
end

--- Moves the page to the rank a toast's prompt was for.
---@param hash integer The toast's hash, unsigned.
---@param rank integer The rank it sent.
function Events.OpenToast(hash, rank)
    if not State.pass then return end

    if hash == Util.ToUnsigned(joaat(Toasts.RANK_UP)) and rank > 0 then
        Render.SetPage(State.GetPage(rank), (rank - 1) % State.COLUMNS + 1)
    elseif hash == Util.ToUnsigned(joaat(Toasts.NEW_PASS)) then
        Render.SetPage(1, 1)
    end
end

--- Gets the fields of an event about a reward container.
---@param slot table The container.
---@return table event rank, track, slot.
local function getRewardEvent(slot)
    return { rank = Render.GetRank(slot), track = slot.track, slot = slot.vipSlot }
end

--- Sends the action of a reward's prompt. Only the prompt the reward shows sends.
---@param datastore integer The event's datastore: the reward's container.
---@param prompt string "claim" or "skip".
local function useReward(datastore, prompt)
    local slot = Render.FindSlot(datastore)
    local reward = slot and Render.GetReward(slot)
    if not reward or reward.prompt ~= prompt or not reward.promptEnabled then return end

    Events.Send(prompt, getRewardEvent(slot), true)
end

--- Shows one of the VIP pages, as the UI moved to it.
---@param page integer 0 purchase, 1 welcome, 2 info.
local function showInfoPage(page)
    local session = State.session
    session.infoPage = page
    session.warning = nil
    Render.InfoPage(page)
    Events.Send("info", { page = Render.PAGES[page + 1] })
end

-- The handlers of ITEM_SELECTED, by the event's hash
local selectHandlers = {
    [Util.ToUnsigned(`SR_UI_EVENT_SCREEN_VIP_PURCHASE`)] = function()
        showInfoPage(0)
    end,
    [Util.ToUnsigned(`SR_UI_EVENT_SCREEN_VIP_WELCOME`)] = function()
        showInfoPage(1)
    end,
    [Util.ToUnsigned(`SR_UI_EVENT_SCREEN_VIP_MORE_INFO`)] = function()
        showInfoPage(2)
    end,
    [Util.ToUnsigned(`SR_UI_EVENT_BUY_VIP_PASS`)] = function()
        if State.session.infoPage == 0 and State.pass.buyEnabled then
            Events.Send("buyVip", {}, true)
        end
    end,
    [Util.ToUnsigned(`SR_UI_EVENT_RANK_ITEM`)] = function(datastore)
        useReward(datastore, "claim")
    end,
    [Util.ToUnsigned(`SR_UI_EVENT_VIP_ITEM`)] = function(datastore)
        useReward(datastore, "claim")
    end,
    [Util.ToUnsigned(`SR_UI_EVENT_RANK_ITEM_RANK_SKIP`)] = function(datastore)
        useReward(datastore, "skip")
    end,
    [Util.ToUnsigned(`SR_UI_EVENT_VIP_ITEM_RANK_SKIP`)] = function(datastore)
        useReward(datastore, "skip")
    end,
}

--- Handles a focus on a reward container, or on none.
---@param session table The session.
---@param slot table? The container.
local function focus(session, slot)
    Util.Trace("A reward was focused:", {
        { "Reward", slot and ("%s %s"):format(Render.GetRank(slot), slot.track) or "none" },
        { "VIP page before", tostring(session.infoPage) },
    })
    session.focus = slot
    session.warning = nil
    if slot then
        -- A reward has the focus, so the season page shows rather than a VIP page
        session.infoPage = nil
    end

    Render.Focus(slot)
    Events.Send("focus", slot and getRewardEvent(slot) or {})
end

--- Handles one UI event from the app's channel.
---@param event table event, intParam, hash, datastore, as NativeLib.UiEvents gives
--- it.
function Events.Handle(event)
    local session = State.session
    if not session or not State.pass then return end

    if Util.IsTracing() then
        local slot = Render.FindSlot(event.datastore)
        Util.Trace("A UI event arrived:", {
            { "Event", getTraceName(event.event) },
            { "Hash", getTraceName(event.hash) },
            {
                "Reward",
                slot and ("rank %d %s %d"):format(Render.GetRank(slot), slot.track, slot.vipSlot) or "none",
            },
        })
    end

    if event.event == ITEM_FOCUSED then
        focus(session, Render.FindSlot(event.datastore))
    elseif event.event == ITEM_UNFOCUSED then
        focus(session, nil)
    elseif event.event == TAB_INCREMENT or event.event == TAB_DECREMENT then
        local page = Render.ReadPage()
        if page ~= State.page then
            session.focus = nil
            Render.SetPage(page, 1)
            Render.Focus(nil)
            Events.Send("page", { page = page })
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
