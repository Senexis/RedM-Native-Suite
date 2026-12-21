-- Opening and closing the game's lobbies menu app, and what happens while it is
-- open: one loop each frame reads its UI events from both channels it sends on (a
-- row focused or selected, a stepper turned, a team tab turned, a prompt used,
-- the leave alert answered) and closes it on the suite's interrupts. Each thing
-- the player does is an event with the element it was about; the lobby decides
-- nothing itself, so a resource sets what the lobby shows next through the
-- elements' setters. The pages, their back steps and the leave alert are the
-- game's own flow

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local App <const> = NativeLib.App
local Flow <const> = NativeLib.Flow
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local AppSession <const> = NativeLib.AppSession
local UiEvents <const> = NativeLib.UiEvents
local Config <const> = NativeLobby.Config
local Elements <const> = NativeLobby.Elements
local Render <const> = NativeLobby.Render

---@class Lobby
---@field session table? The open lobby; nil while it is shut.
---@field opening boolean Whether an open is waiting for the app.
local Lobby = {
    session = nil,
    opening = false,
}
NativeLobby.Lobby = Lobby

-- The UI app, its entry, and the state machine its flow runs
local APP <const> = "lobbies_menu"
local ENTRY <const> = "default_entry"
local MACHINE <const> = "LOBBIES_MENU"

-- How long an open waits for the dictionaries, and for the app to take its first
-- transition
local LOAD_WAIT_MS <const> = 2000
local TRANSITION_WAIT_MS <const> = 3000

-- The UI events the app sends
local ITEM_FOCUSED <const> = Util.GetHash("ITEM_FOCUSED")
local ITEM_SELECTED <const> = Util.GetHash("ITEM_SELECTED")
local TAB_PAGE_INCREMENT <const> = Util.GetHash("TAB_PAGE_INCREMENT")
local TAB_PAGE_DECREMENT <const> = Util.GetHash("TAB_PAGE_DECREMENT")

-- The event a stepper sends when the player turns it (name unknown)
local STEPPER_CHANGED <const> = Util.ToUnsigned(-1151569080)

-- The hashes the prompts and the leave alert send
local READY_UP <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_READY_UP")
local JOIN_TEAM <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_JOIN_TEAM")
local SHOW_STABLE <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_SHOW_STABLE")
local CHOOSE_ALERT <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_CHOOSE_ALERT_SCREEN")
local EXIT_LOBBY <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_EXIT_LOBBY")
local EXIT_WITH_POSSE <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_EXIT_WITH_POSSE")
local TEAMS_FILTER <const> = Util.GetHash("NET_UGC_LOBBY_TEAMS_FILTER_EVENT")

-- The hashes the side pages send: a weapon loadout slot (with its place on the
-- page), the purchases' hold to buy and Buy Max, the invite players page's Invite
-- All and profile, and the invites page's profile and delete prompts
local SLOT <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_SELECT_WEAPON_LOADOUT_TYPE")
local BUY <const> = Util.GetHash(Render.PURCHASE_HASH)
local BUY_MAX <const> = Util.GetHash(Render.PURCHASE_MAX_HASH)
local INVITE_ALL <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_INVITE_ALL_PLAYERS")
local VIEW_PROFILE <const> = Util.GetHash("NET_UGC_LOBBY_UI_EVENT_VIEW_PROFILE")
local INVITE_PROFILE <const> = Util.GetHash("PLAYER_MENU_INVITE_ITEM_R3_EVENT")
local INVITE_DELETE <const> = Util.GetHash("PLAYER_MENU_INVITE_ITEM_DELETION_EVENT")
local HORSE_INFO <const> = Util.ToUnsigned(Render.HORSE_INFO_HASH)

-- The side pages by the hash their tab sends when the player turns it
local PAGE_TABS <const> = {}
for id, page in pairs(Elements.PAGES) do
    PAGE_TABS[Util.GetHash(page.hash)] = id
end

-- The leave alert each exitAlert opens: the game's four, which differ in their
-- text and in offering to leave with the posse
local EXIT_ALERTS <const> = {
    solo = `TO_VERIFY_EXIT_SOLO`,
    posseLeader = `TO_VERIFY_EXIT_POSSE_LEADER`,
    posseMember = `TO_VERIFY_EXIT_POSSE_MEMBER`,
    posseLeaderWithPosse = 1037078506, -- the posse leader's alert without "Exit Alone" (name unknown)
}

-- The rows, game options and player options by the hash they send when focused or
-- selected, and the player options by the event their select sends
local BY_HASH <const> = {}
local ACTION_EVENTS <const> = {}
for _, row in ipairs(Elements.ROWS) do
    BY_HASH[Util.GetHash(row.hash)] = { kind = "row", id = row.id }
end

for _, option in ipairs(Elements.OPTIONS) do
    BY_HASH[Util.GetHash(option.hash)] = { kind = "option", id = option.id }
end

for _, action in ipairs(Elements.ACTIONS) do
    if action.hash then
        BY_HASH[Util.GetHash(action.hash)] = { kind = "action", id = action.id }
    end

    if action.event then
        ACTION_EVENTS[Util.GetHash(action.event)] = action.id
    end
end

-- The lobby's app session, made below once its event handlers are
local appSession

-- The lobby's own keys a definition may give at its top level
local LOBBY_KEYS <const> = {
    "title",
    "subtitle",
    "footer",
    "shownTeam",
    "currency",
    "ammo",
    "ammoClip",
    "ammoReserve",
    "queue",
    "photo",
    "description",
    "playerCount",
    "nominateTip",
    "mission",
    "exitAlert",
}

-- The definition's tables of fixed elements, by kind
local FIXED_TABLES <const> = {
    row = "rows",
    prompt = "prompts",
    timer = "timers",
    option = "options",
    action = "actions",
    page = "pages",
    slot = "slots",
}

-- The definition's lists, by kind
local LIST_TABLES <const> = {
    team = "teams",
    player = "players",
    outfit = "outfits",
    horse = "horses",
    item = "items",
    weapon = "weapons",
    purchase = "purchases",
    mission = "missions",
    invite = "invites",
    invitee = "invitees",
}

--- Checks whether a value is the unset marker, which gives a key back to its
--- default.
---@param value any
---@return boolean
local function isUnset(value)
    return type(value) == "table" and value.__nativeLobbyUnset == true
end

--- Applies a patch to an element's keys. The unset marker clears a key; the id
--- stays.
---@param record table
---@param patch table
local function applyPatch(record, patch)
    for key, value in pairs(patch) do
        if key ~= "id" then
            if isUnset(value) then
                record[key] = nil
            else
                record[key] = value
            end
        end
    end
end

--- Reads a list a resource gave into the session: each item's keys, by its id, in
--- order. Items without an id, or with one an earlier item has, are left out with a
--- debug warning.
---@param session table
---@param kind string
---@param list any
local function readList(session, kind, list)
    local ids = {}
    local records = {}
    for index, item in ipairs(type(list) == "table" and list or {}) do
        local id = type(item) == "table" and item.id or nil
        if id == nil or records[id] then
            Util.DebugWarn(NativeLib.RESOURCE, "The lobby leaves out a list item without an id of its own:", {
                { "Resource", session.owner or "the server" },
                { "List", LIST_TABLES[kind] },
                { "Item", tostring(index) },
            })
        else
            local record = {}
            applyPatch(record, item)
            records[id] = record
            ids[#ids + 1] = id
        end
    end

    session.elements[kind] = records
    session.lists[kind] = ids
end

--- Reads the elements a resource gave by their fixed ids into the session, such as
--- the rows. Ids the lobby doesn't have, and patches that aren't tables, are left
--- out.
---@param session table
---@param kind string
---@param patches any The keys by element id.
local function readFixed(session, kind, patches)
    for id, patch in pairs(type(patches) == "table" and patches or {}) do
        if Elements.IsFixed(kind, id) and type(patch) == "table" then
            local record = {}
            applyPatch(record, patch)
            session.elements[kind][id] = record
        end
    end
end

--- Makes a session from a definition.
---@param owner string? The resource that opens it.
---@param definition table
---@return table session
local function createSession(owner, definition)
    local session = {
        owner = owner,
        elements = {},
        lists = {},
        focus = nil,
        selected = nil,
        slot = nil,
        playerPage = "players",
    }

    for kind in pairs(Elements.KINDS) do
        session.elements[kind] = {}
    end

    local lobby = {}
    for _, key in ipairs(LOBBY_KEYS) do
        lobby[key] = definition[key]
    end
    session.elements.lobby.lobby = lobby

    for kind, name in pairs(FIXED_TABLES) do
        readFixed(session, kind, definition[name])
    end

    for kind, name in pairs(LIST_TABLES) do
        readList(session, kind, definition[name])
    end

    return session
end

--- Gets a value as a trace line shows it: a table's keys, else the value.
---@param value any
---@return string text
local function describe(value)
    if type(value) ~= "table" then return tostring(value) end

    local parts = {}
    for key, field in pairs(value) do
        parts[#parts + 1] = ("%s=%s"):format(tostring(key), tostring(field))
    end

    table.sort(parts)
    return "{ " .. table.concat(parts, ", ") .. " }"
end

--- Tells the listeners of an event of the open lobby.
---@param session table
---@param name string
---@param event table
local function emit(session, name, event)
    if Util.IsTracing() then
        local details = { { "Event", name }, { "Resource", session.owner or "the server" } }
        for key, value in pairs(event) do
            details[#details + 1] = { key, describe(value) }
        end

        Util.Trace("The lobby sent an event:", details)
    end

    Consumers.Emit(session.owner, name, event, true)
end

--- Prints a UI event the lobby got, when the trace is on.
---@param channel string The channel it came on.
---@param event table event, intParam, hash, datastore, as NativeLib.UiEvents gives
--- it.
local function traceUiEvent(channel, event)
    if not Util.IsTracing() then return end

    -- The main page's fixed rows send no container of their own, only their hash
    local element = Render.Find(event.datastore) or BY_HASH[event.hash]
    Util.Trace("The lobby got a UI event:", {
        { "Channel", channel },
        { "Event", Util.ToHex(event.event) },
        { "Hash", Util.ToHex(event.hash) },
        { "Number", tostring(event.intParam) },
        { "Datastore", tostring(event.datastore) },
        { "Element", element and ("%s %s"):format(element.kind, tostring(element.id)) or "none" },
    })
end

--- Ends the session after the app closed, and tells everyone.
---@param reason string Why it closed.
---@param interrupt string? Which interrupt closed it, for "interrupt".
local function finish(reason, interrupt)
    local session = Lobby.session
    if not session then return end

    Lobby.session = nil
    Render.Finish()
    Util.Trace("The lobby closed:", {
        { "Owner", session.owner or "the server" },
        { "Reason", reason },
        { "Interrupt", interrupt or "none" },
    })
    Interrupts.ShowReason(interrupt or reason, Config.notifyDurationMs)
    emit(session, "close", { reason = reason })
    TriggerEvent(NativeLobby.NAME .. ":closed", reason)
end

--- Gets the team shown now, as its id.
---@param session table
---@return any? team
local function getShownTeam(session)
    local index = Render.GetTeamIndex(session)
    return index and session.lists.team[index] or nil
end

--- Shows a team on the teams stepper and the players page, after the player
--- turned to it.
---@param session table
---@param index integer The team, from 1.
local function showTeam(session, index)
    local team = session.lists.team[index]
    if team == nil or team == getShownTeam(session) then return end

    session.elements.lobby.lobby.shownTeam = team
    Render.All(session)
    emit(session, "team", { team = team, index = index })
end

--- Handles a stepper the player turned: the teams or position row on the main
--- page, or a game option.
---@param session table
---@param element table { kind, id }.
---@param datastore integer The stepper's container.
local function handleStepper(session, element, datastore)
    local index = Render.ReadStepperIndex(datastore)
    if element.kind == "row" and element.id == "teams" then
        showTeam(session, index)
        return
    end

    local records = session.elements[element.kind]
    records[element.id] = records[element.id] or {}
    records[element.id].index = index
    Render.All(session)

    local values = Render.Read(session, element.kind, element.id, "values")
    local value = type(values) == "table" and values[index] or nil
    if element.kind == "row" then
        emit(session, "position", { index = index, value = value })
    else
        emit(session, "option", { option = element.id, index = index, value = value })
    end
end

--- Handles a focus: the footer shows the row's tooltip, and the listeners hear of
--- it.
---@param session table
---@param element table { kind, id }.
local function handleFocus(session, element)
    session.focus = element
    Render.Focus(session)

    local event = { [element.kind] = element.id }
    if element.kind == "action" then
        event.player = session.selected
    end

    emit(session, "focus", event)
end

--- Shows the tab the player turned a side page to.
---@param session table
---@param page string The page's id.
---@param step integer 1 for the next tab, -1 for the previous one.
local function showTab(session, page, step)
    local tab = Render.ReadTab(session, page, step)
    if tab == nil then return end

    session.elements.page[page] = session.elements.page[page] or {}
    session.elements.page[page].tab = tab
    Render.All(session)
    emit(session, "tab", { page = page, index = tab })
end

--- Handles a tab the player turned: the players page's team tab, or a side
--- page's.
---@param session table
---@param event table The UI event.
local function handleTab(session, event)
    if event.hash == TEAMS_FILTER then
        showTeam(session, Render.ReadTeamTab())
    elseif PAGE_TABS[event.hash] then
        showTab(session, PAGE_TABS[event.hash], event.event == TAB_PAGE_DECREMENT and -1 or 1)
    end
end

--- Handles a weapon loadout slot the player focused or picked, by its place on
--- the page: picking one shows its weapons.
---@param session table
---@param index integer The slot's place, from 0.
---@param selected boolean Whether it was picked rather than focused.
local function handleSlot(session, index, selected)
    local slot = Elements.SLOTS[index + 1]
    if not slot then return end

    local element = { kind = "slot", id = slot.id }
    if not selected then
        handleFocus(session, element)
        return
    end

    session.slot = slot.id
    session.focus = element
    Render.All(session)
    emit(session, "select", { slot = slot.id })
end

--- Gets the element a side page's prompt is about: the row it was sent from, else
--- the row focused, when it is of a kind.
---@param session table
---@param datastore integer The event's datastore.
---@param kind string
---@return any? id
local function getPromptTarget(session, datastore, kind)
    local element = Render.Find(datastore)
    if element and element.kind == kind then return element.id end

    local focus = session.focus
    if focus and focus.kind == kind then return focus.id end
    return nil
end

--- Opens the leave alert the lobby's exitAlert names.
---@param session table
local function chooseExitAlert(session)
    local alert = EXIT_ALERTS[Render.Read(session, "lobby", "lobby", "exitAlert")] or EXIT_ALERTS.solo
    if not Flow.RequestTransition(MACHINE, alert) then
        Util.DebugWarn(NativeLib.RESOURCE, "The lobby couldn't open its leave alert, so it stays on the menu.", nil, "exitAlert")
    end
end

--- Handles a stepper or a tab the player turned, which both channels send alike.
---@param session table
---@param event table The UI event.
---@param element table? What the event's datastore is: { kind, id }.
---@return boolean handled
local function handleTurn(session, event, element)
    if event.event == STEPPER_CHANGED then
        if element then
            handleStepper(session, element, event.datastore)
        end

        return true
    end

    if event.event == TAB_PAGE_INCREMENT or event.event == TAB_PAGE_DECREMENT then
        handleTab(session, event)
        return true
    end

    return false
end

--- Handles the player picking a main page row. The players page and the invite
--- players page share their list.
---@param session table
---@param row string The row's id.
local function handleRowSelected(session, row)
    if row == "players" or row == "invitePlayers" then
        session.playerPage = row
        Render.All(session)
    end

    emit(session, "select", { row = row })
end

--- Handles the player picking a starting inventory item or a weapon.
---@param session table
---@param datastore integer The event's datastore.
local function handleItemSelected(session, datastore)
    local element = Render.Find(datastore)
    if not element or (element.kind ~= "item" and element.kind ~= "weapon") then return end

    emit(session, "select", {
        [element.kind] = element.id,
        slot = element.kind == "weapon" and session.slot or nil,
    })
end

--- Handles a hold or pick of a prompt on the main page, by its hash.
---@param session table
---@param event table The UI event.
local function handleSelected(session, event)
    local hash = event.hash

    -- Happens when the player readies up, joins the team shown or picks show
    -- stable
    if hash == READY_UP then
        emit(session, "ready", {})
    elseif hash == JOIN_TEAM then
        emit(session, "joinTeam", { team = getShownTeam(session) })
    elseif hash == SHOW_STABLE then
        emit(session, "showStable", {})

    -- Happens when the player holds back or picks Quit: the alert opens
    elseif hash == CHOOSE_ALERT then
        chooseExitAlert(session)

    -- Happens when the player answered the leave alert
    elseif hash == EXIT_LOBBY or hash == EXIT_WITH_POSSE then
        emit(session, "exit", { posse = hash == EXIT_WITH_POSSE })
        appSession:Close("exit")

    -- Happens when the player picked a weapon loadout slot, which opens its
    -- weapons
    elseif hash == SLOT then
        handleSlot(session, event.intParam, true)

    -- Happens when the player held to buy a purchase, or to buy as many as fit
    elseif hash == BUY or hash == BUY_MAX then
        local purchase = getPromptTarget(session, event.datastore, "purchase")
        if purchase ~= nil then
            emit(session, "buy", { purchase = purchase, max = hash == BUY_MAX })
        end

    -- Happens when the player used Invite All on the invite players page
    elseif hash == INVITE_ALL then
        emit(session, "inviteAll", { index = Render.GetTab(session, "invitePlayers") })

    -- Happens when the player asked for the profile of the player focused on
    -- the invite players page
    elseif hash == VIEW_PROFILE and session.playerPage == "invitePlayers" then
        local invitee = getPromptTarget(session, event.datastore, "invitee")
        if invitee ~= nil then
            emit(session, "profile", { invitee = invitee })
        end

    -- Happens when the player used a player option on the player chosen
    elseif ACTION_EVENTS[hash] then
        emit(session, "action", { action = ACTION_EVENTS[hash], player = session.selected })

    -- Happens when the player picked a main page row
    elseif BY_HASH[hash] and BY_HASH[hash].kind == "row" then
        handleRowSelected(session, BY_HASH[hash].id)

    -- Happens when the player picked a starting inventory item or a weapon
    else
        handleItemSelected(session, event.datastore)
    end
end

--- Handles one UI event from the main channel.
---@param event table event, intParam, hash, datastore, as NativeLib.UiEvents gives
--- it.
function Lobby.HandleEvent(event)
    local session = Lobby.session
    if not session then return end

    traceUiEvent(Render.CHANNEL, event)
    local element = Render.Find(event.datastore)
    if handleTurn(session, event, element) then return end

    if event.event == ITEM_FOCUSED then
        if event.hash == SLOT then
            handleSlot(session, event.intParam, false)
            return
        end

        element = BY_HASH[event.hash] or element
        if element then
            handleFocus(session, element)
        end
    elseif event.event == ITEM_SELECTED then
        handleSelected(session, event)
    end
end

--- Turns a stable row's panel between its stats and its info.
---@param session table
local function turnStableView(session)
    local records = session.elements.page
    records.stable = records.stable or {}
    records.stable.view = Render.Read(session, "page", "stable", "view") == "info" and "stats" or "info"
    Render.All(session)
    emit(session, "view", { page = "stable", view = records.stable.view })
end

--- Handles one UI event from the player menu channel, where the list rows and the
--- game options send.
---@param event table event, intParam, hash, datastore, as NativeLib.UiEvents gives
--- it.
function Lobby.HandleMenuEvent(event)
    local session = Lobby.session
    if not session then return end

    traceUiEvent(Render.MENU_CHANNEL, event)
    local element = Render.Find(event.datastore)
    if handleTurn(session, event, element) then return end

    if event.event == ITEM_FOCUSED then
        if element then
            handleFocus(session, element)
        end

    -- Happens when the player turned a stable row's panel between its stats and
    -- its info
    elseif event.event == ITEM_SELECTED and event.hash == HORSE_INFO then
        turnStableView(session)

    -- Happens when the player asked for an invite's profile, or to delete it
    elseif event.hash == INVITE_PROFILE or event.hash == INVITE_DELETE then
        local invite = getPromptTarget(session, event.datastore, "invite")
        if invite ~= nil then
            emit(session, event.hash == INVITE_PROFILE and "profile" or "delete", {
                invite = invite,
            })
        end
    elseif event.event == ITEM_SELECTED and element then
        session.focus = element
        if element.kind == "player" then
            session.selected = element.id
            Render.All(session)
        end

        emit(session, "select", { [element.kind] = element.id })
    end
end

-- The lobby's app session: its UI events and the interrupts, every frame while it
-- is open; the player menu channel is cleared on launch with the lobby's own
App.AddChannel(APP, Render.MENU_CHANNEL)
appSession = AppSession.Create({
    name = "lobbies_menu",
    app = APP,
    channel = Render.CHANNEL,
    onEvent = Lobby.HandleEvent,
    onFrame = function()
        UiEvents.Drain(Render.MENU_CHANNEL, Lobby.HandleMenuEvent)
    end,
    onFinish = finish,
})

--- Asks for the dictionaries of every image a definition shows, and waits for them.
---@param definition table
local function loadImages(definition)
    local dicts = {}
    Bind.RequestImages(definition, dicts)
    Bind.WaitForDicts(dicts, LOAD_WAIT_MS)
end

--- Opens the lobby. Only a thread can wait for the app.
---@param owner string The resource that opens it.
---@param definition table The lobby's keys, rows, prompts, timers, options,
--- actions, teams, players, outfits and interrupts.
---@return boolean ok
---@return string? reason Why it didn't open.
function Lobby.Open(owner, definition)
    if type(definition) ~= "table" then return false, "noDefinition" end
    if Lobby.session or Lobby.opening then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(definition.interrupts)
    if reason then return false, reason end
    if App.IsRunning(APP) then return false, "busy" end

    local session = createSession(owner, definition)
    if not Consumers.Check(session.owner, "open", {}) then return false, "canceled" end

    Lobby.opening = true
    local ok, problem = pcall(function()
        loadImages(definition)
        Render.Begin()
        Render.All(session)
    end)

    if not ok then
        Lobby.opening = false
        Util.Error("The lobby couldn't be written:", { tostring(problem) })
        return false, "error"
    end

    local launched = App.Launch(APP, ENTRY)
    if not launched then
        Lobby.opening = false
        Render.Finish()
        return false, "busy"
    end

    -- Move the app from its loading state to the menu, as the game's script does
    -- once the app runs
    Util.WaitFor(function()
        return Flow.CanRequestTransition(MACHINE)
    end, TRANSITION_WAIT_MS)
    Flow.RequestTransition(MACHINE, `TO_LOBBY`)
    Lobby.opening = false

    -- The game's own labels can be read now that the app loaded its text blocks
    Lobby.session = session
    Render.All(session)
    appSession:Begin(enabled)
    Util.Trace("The lobby opened:", { { "Owner", session.owner or "the server" } })
    emit(session, "open", {})
    TriggerEvent(NativeLobby.NAME .. ":opened", session.owner)
    return true
end

--- Changes keys of one of the open lobby's elements. A nil key stays as it is; the
--- unset marker gives it back to its default.
---@param kind string The element's kind.
---@param id any The element's id; "lobby" for the lobby itself.
---@param patch table The keys to change.
---@return boolean ok False while the lobby is shut, or for an unknown element.
function Lobby.Update(kind, id, patch)
    local session = Lobby.session
    if not session or type(patch) ~= "table" or not Elements.KINDS[kind] then return false end

    local records = session.elements[kind]
    if Elements.LISTS[kind] then
        if not records[id] then return false end
    elseif not Elements.IsFixed(kind, id) then
        return false
    end

    records[id] = records[id] or {}
    applyPatch(records[id], patch)
    Render.All(session)
    return true
end

--- Gets the keys a resource set on one of the open lobby's elements.
---@param kind string
---@param id any
---@return table? keys A copy, with the element's id; nil while the lobby is shut
--- or for an unknown element.
function Lobby.Get(kind, id)
    local session = Lobby.session
    if not session or not Elements.KINDS[kind] then return nil end

    local record = session.elements[kind][id]
    if not record and not Elements.IsFixed(kind, id) then return nil end

    local keys = Util.Copy(record or {})
    keys.id = id
    return keys
end

--- Replaces one of the open lobby's lists: its teams, players or outfits.
---@param kind string "team", "player" or "outfit".
---@param list table[] The items, each with an id.
---@return boolean ok
function Lobby.SetList(kind, list)
    local session = Lobby.session
    if not session or not Elements.LISTS[kind] then return false end

    readList(session, kind, list)
    if kind == "player" and session.selected ~= nil and not session.elements.player[session.selected] then
        session.selected = nil
    end

    loadImages(list)
    Render.All(session)
    return true
end

--- Gets one of the open lobby's lists, as the resource gave it, with every change
--- made since.
---@param kind string "team", "player" or "outfit".
---@return table[]? list Nil while the lobby is shut.
function Lobby.GetList(kind)
    local session = Lobby.session
    if not session or not Elements.LISTS[kind] then return nil end

    local list = {}
    for _, id in ipairs(session.lists[kind]) do
        list[#list + 1] = Lobby.Get(kind, id)
    end

    return list
end

--- Adds an item to one of the open lobby's lists, or changes it when its id is
--- there already.
---@param kind string "team", "player" or "outfit".
---@param item table The item, with an id.
---@return boolean ok
function Lobby.AddItem(kind, item)
    local session = Lobby.session
    if not session or not Elements.LISTS[kind] or type(item) ~= "table" or item.id == nil then
        return false
    end

    local records = session.elements[kind]
    if not records[item.id] then
        records[item.id] = {}
        table.insert(session.lists[kind], item.id)
    end

    applyPatch(records[item.id], item)
    loadImages(item)
    Render.All(session)
    return true
end

--- Removes an item from one of the open lobby's lists.
---@param kind string "team", "player" or "outfit".
---@param id any The item's id.
---@return boolean ok False when it isn't there.
function Lobby.RemoveItem(kind, id)
    local session = Lobby.session
    if not session or not Elements.LISTS[kind] or not session.elements[kind][id] then
        return false
    end

    session.elements[kind][id] = nil
    for index, listed in ipairs(session.lists[kind]) do
        if listed == id then
            table.remove(session.lists[kind], index)
            break
        end
    end

    if kind == "player" and session.selected == id then
        session.selected = nil
    end

    Render.All(session)
    return true
end

--- Closes the lobby.
---@param reason string? Why: "script" by default.
function Lobby.Close(reason)
    appSession:Close(reason)
end

--- Checks whether the lobby is open.
---@return boolean
function Lobby.IsOpen()
    return Lobby.session ~= nil
end

--- Closes the lobby at once, as when the resource stops. The app closes even when
--- this copy of the resource didn't open it, such as one left running by a copy
--- that stopped.
function Lobby.CloseNow()
    appSession:CloseNow()
end
