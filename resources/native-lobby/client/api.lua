-- Native Lobby API, loaded in any resource with:
--     client_script "@native-lobby/client/api.lua"
-- It defines the global NativeLobby in that resource. The lobby is the game's
-- pre-match lobbies menu, and everything on it is a handle with a setter for each
-- property the game's UI shows: the lobby itself (NativeLobby.SetTitle), the main
-- page's rows (NativeLobby.GetRow("players")), the prompts, timers, teams,
-- players, options, outfits and the side pages with their rows. Each thing the
-- player does is an event with the handles it was about; native-lobby decides
-- nothing, so who is ready, which team a player is on and what an option does are
-- the resource's own, as example-lobby shows. Call Open from a thread: it waits
-- for the game's app

if NativeLobby and NativeLobby.__api then return end

-- The resource we talk to
local CORE <const> = "native-lobby"

-- The events, and those that have a before phase
local EVENTS <const> = {
    open = true,
    close = true,
    focus = true,
    select = true,
    action = true,
    ready = true,
    joinTeam = true,
    showStable = true,
    team = true,
    position = true,
    option = true,
    exit = true,
    tab = true,
    view = true,
    buy = true,
    inviteAll = true,
    profile = true,
    delete = true,
}
local CANCELABLE <const> = { open = true }

-- The kinds whose handles are a list's items, and the keys their events carry
local LIST_KINDS <const> = {
    team = true,
    player = true,
    outfit = true,
    horse = true,
    item = true,
    weapon = true,
    purchase = true,
    mission = true,
    invite = true,
    invitee = true,
}
local EVENT_KINDS <const> = {
    "row",
    "team",
    "player",
    "option",
    "action",
    "outfit",
    "page",
    "slot",
    "horse",
    "item",
    "weapon",
    "purchase",
    "mission",
    "invite",
    "invitee",
}

NativeLobby = { __api = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeLobby] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeLobby",
    namespace = NativeLobby,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local lowerFirstLetter <const> = ApiHelpers.LowerFirstLetter
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch: `row:Update({ tooltip =
--- NativeLobby.unset })` gives the tooltip back to the game's. A nil in a patch
--- leaves the key as it is; handle:Set(key, nil) clears it too.
NativeLobby.unset = { __nativeLobbyUnset = true }

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    cancelable = CANCELABLE,
    listening = "phase",
    unknownMessage = "NativeLobby.AddEventHandler needs a known event and a handler function. Not listening.",
    handlerMessage = "NativeLobby.AddEventHandler needs a known event and a handler function. Not listening.",
    beforeMessage = "Only open has a before phase. Not listening.",
})

--- Marks a text the game already has, by its text key, for any text the lobby
--- shows.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text.
function NativeLobby.GetGameText(key)
    return { __nativeGameText = key }
end

--- Opens the lobby. Call it from a thread: it waits for the game's app.
---@param definition table The lobby's own keys at the top level, plus `rows`,
--- `prompts`, `timers`, `options`, `actions`, `pages` and `slots` (keys by
--- element id), the lists `teams`, `players`, `outfits`, `horses`, `items`,
--- `weapons`, `purchases`, `missions`, `invites` and `invitees` (items with an
--- id) and `interrupts`.
---@return boolean ok
---@return string? reason Why it didn't open: "notRunning", "noDefinition",
--- "open", "disabled", "canceled" (a before handler of open), "busy", "error",
--- or the name of an interrupt that stops the player opening a menu now.
function NativeLobby.Open(definition)
    if not isRunning() then return false, "notRunning" end
    return getCore():Open(definition)
end

--- Closes the lobby this resource opened.
function NativeLobby.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether a lobby is open, whoever opened it.
---@return boolean
function NativeLobby.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

-- ===================================================================
-- Handles
-- ===================================================================

local Handle = {}
local HandleMetatable = { __index = createDynamicIndex(Handle) }

-- The handles made, by kind, then id
local handles = {}

--- Sets one key of the element, or several from a table, and the lobby shows it
--- at once. Same as handle:Set<Key>(value), such as row:SetVisible(true).
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; nil gives the key back to its default.
---@return boolean ok False when this resource's lobby isn't open, or the
--- element isn't in it.
function Handle:Set(key, value)
    if type(key) == "table" then return self:Update(key) end
    return self:Update({ [key] = value == nil and NativeLobby.unset or value })
end

--- Changes several keys of the element at once. NativeLobby.unset clears one.
---@param patch table Key -> new value.
---@return boolean ok False when this resource's lobby isn't open, or the
--- element isn't in it.
function Handle:Update(patch)
    if not isRunning() or type(patch) ~= "table" then return false end
    return getCore():Update(self.kind, self.id, patch) == true
end

--- Gets one key of the element as this resource set it. Same as
--- handle:Get<Key>().
---@param key string The key.
---@return any value Nil when it was never set or the lobby isn't open.
function Handle:Get(key)
    if not isRunning() then return nil end

    local keys = getCore():Get(self.kind, self.id)
    return keys and keys[key]
end

--- Removes the element from its list: a team, a player, an outfit or a side
--- page's row.
---@return boolean ok False for a fixed element, or when it isn't there.
function Handle:Remove()
    if not LIST_KINDS[self.kind] or not isRunning() then return false end
    return getCore():RemoveItem(self.kind, self.id) == true
end

--- Gets the handle of one of the lobby's elements.
---@param kind string
---@param id any
---@return table handle
local function getHandle(kind, id)
    handles[kind] = handles[kind] or {}
    handles[kind][id] = handles[kind][id] or setmetatable({
        __nativeLobbyHandle = true,
        kind = kind,
        id = id,
    }, HandleMetatable)
    return handles[kind][id]
end

--- Gets a main page row's handle.
---@param id string The row's id, such as "teams", "players" or "quit".
---@return table row
function NativeLobby.GetRow(id)
    return getHandle("row", id)
end

--- Gets a prompt's handle: "readyUp", "joinTeam" or "showStable". Keys: text,
--- visible, enabled (not on showStable).
---@param id string
---@return table prompt
function NativeLobby.GetPrompt(id)
    return getHandle("prompt", id)
end

--- Gets a timer's handle: "start" (the game start timer) or "teamsLock". Keys:
--- time, visible, enabled; text on start.
---@param id string
---@return table timer
function NativeLobby.GetTimer(id)
    return getHandle("timer", id)
end

--- Gets a game option's handle. Keys: label, values, index, tooltip, visible,
--- enabled.
---@param id string The option's id, such as "targetWins" or "weather".
---@return table option
function NativeLobby.GetOption(id)
    return getHandle("option", id)
end

--- Gets a player option's handle.
---@param id string The option's id, such as "invite", "kick" or "mute".
---@return table action
function NativeLobby.GetAction(id)
    return getHandle("action", id)
end

--- Gets a team's handle. Keys: label, count.
---@param id any The team's id.
---@return table team
function NativeLobby.GetTeam(id)
    return getHandle("team", id)
end

--- Gets a player's handle. Keys: name, color, rank, icon, team, visible, enabled.
---@param id any The player's id.
---@return table player
function NativeLobby.GetPlayer(id)
    return getHandle("player", id)
end

--- Gets an outfit's handle. Keys: label, icon, tooltip, visible, enabled.
---@param id any The outfit's id.
---@return table outfit
function NativeLobby.GetOutfit(id)
    return getHandle("outfit", id)
end

--- Gets a side page's handle. Keys: tabs and tab, and more on some pages.
---@param id string The page's id, such as "stable" or "invitePlayers".
---@return table page
function NativeLobby.GetPage(id)
    return getHandle("page", id)
end

--- Gets a weapon loadout slot's handle. Keys: text, enabled, tooltip.
---@param id string The slot's id, such as "shortArmLeft" or "melee".
---@return table slot
function NativeLobby.GetSlot(id)
    return getHandle("slot", id)
end

--- Gets a horse's handle, a row of the stable page.
---@param id any The horse's id.
---@return table horse
function NativeLobby.GetHorse(id)
    return getHandle("horse", id)
end

--- Gets a starting inventory item's handle.
---@param id any The item's id.
---@return table item
function NativeLobby.GetItem(id)
    return getHandle("item", id)
end

--- Gets a weapon's handle, a row of a weapon loadout slot's page. Keys: label,
--- slot, chosen, visible, enabled, tooltip.
---@param id any The weapon's id.
---@return table weapon
function NativeLobby.GetWeapon(id)
    return getHandle("weapon", id)
end

--- Gets a purchase's handle, a row of the purchases page. Keys: label, tab,
--- visible, enabled, sale, description, price, affordable, buyMax, effects.
---@param id any The purchase's id.
---@return table purchase
function NativeLobby.GetPurchase(id)
    return getHandle("purchase", id)
end

--- Gets a mission's handle, a row of the nominate page. Keys: title, text, color,
--- image, tab, chosen, visible, enabled, tooltip.
---@param id any The mission's id.
---@return table mission
function NativeLobby.GetMission(id)
    return getHandle("mission", id)
end

--- Gets an invite's handle, a row of the invites page. Keys: title, text, image,
--- tab, profile, visible, enabled, tooltip.
---@param id any The invite's id.
---@return table invite
function NativeLobby.GetInvite(id)
    return getHandle("invite", id)
end

--- Gets an invitee's handle, a row of the invite players page. Keys: name, color,
--- rank, icon, tab, visible, enabled.
---@param id any The invitee's id.
---@return table invitee
function NativeLobby.GetInvitee(id)
    return getHandle("invitee", id)
end

-- ===================================================================
-- The Lobby's Own Keys
-- ===================================================================

--- Sets one of the lobby's own keys, or several from a table. Same as
--- NativeLobby.Set<Key>(value), such as NativeLobby.SetTitle("Shootout").
---@param key string|table The key, or a table of key -> new value.
---@param value any Its new value; nil gives the key back to its default.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.Set(key, value)
    return getHandle("lobby", "lobby"):Set(key, value)
end

--- Changes several of the lobby's own keys at once.
---@param patch table Key -> new value.
---@return boolean ok
function NativeLobby.Update(patch)
    return getHandle("lobby", "lobby"):Update(patch)
end

--- Gets one of the lobby's own keys as this resource set it. Same as
--- NativeLobby.Get<Key>().
---@param key string The key.
---@return any value
function NativeLobby.Get(key)
    return getHandle("lobby", "lobby"):Get(key)
end

setmetatable(NativeLobby, {
    __index = function(_, key)
        if type(key) ~= "string" then return nil end

        local name = key:match("^Set(%u.*)$")
        if name then
            return function(value)
                return NativeLobby.Set(lowerFirstLetter(name), value)
            end
        end

        name = key:match("^Get(%u.*)$")
        if name then
            return function()
                return NativeLobby.Get(lowerFirstLetter(name))
            end
        end
    end,
})

-- ===================================================================
-- Lists
-- ===================================================================

--- Replaces one of the lobby's lists.
---@param kind string "team", "player" or "outfit".
---@param list table[] The items, each a table with an id and its keys.
---@return boolean ok
local function setList(kind, list)
    if not isRunning() then return false end
    return getCore():SetList(kind, list) == true
end

--- Gets one of the lobby's lists as it is now.
---@param kind string
---@return table[]? list
local function getList(kind)
    if not isRunning() then return nil end
    return getCore():GetList(kind)
end

--- Adds an item at the end of one of the lobby's lists, or changes it when its id
--- is there.
---@param kind string
---@param item table
---@return boolean ok
local function addItem(kind, item)
    if not isRunning() then return false end
    return getCore():AddItem(kind, item) == true
end

--- Removes an item from one of the lobby's lists.
---@param kind string
---@param id any
---@return boolean ok
local function removeItem(kind, id)
    if not isRunning() then return false end
    return getCore():RemoveItem(kind, id) == true
end

--- Replaces the teams: the teams stepper's values and the players page's tabs, in
--- order.
---@param list table[] Each team is a table with an id and its keys (label, count).
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetTeams(list)
    return setList("team", list)
end

--- Gets the teams as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetTeams()
    return getList("team")
end

--- Adds a team at the end of the teams, or changes it when its id is there.
---@param team table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddTeam(team)
    return addItem("team", team)
end

--- Removes a team from the teams.
---@param id any The team's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemoveTeam(id)
    return removeItem("team", id)
end

--- Replaces the players: the players page's rows, in order.
---@param list table[] The players, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetPlayers(list)
    return setList("player", list)
end

--- Gets the players as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetPlayers()
    return getList("player")
end

--- Adds a player at the end of the players, or changes it when its id is there.
---@param player table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddPlayer(player)
    return addItem("player", player)
end

--- Removes a player from the players.
---@param id any The player's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemovePlayer(id)
    return removeItem("player", id)
end

--- Replaces the outfits: the outfits page's rows, in order.
---@param list table[] The outfits, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetOutfits(list)
    return setList("outfit", list)
end

--- Gets the outfits as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetOutfits()
    return getList("outfit")
end

--- Adds an outfit at the end of the outfits, or changes it when its id is there.
---@param outfit table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddOutfit(outfit)
    return addItem("outfit", outfit)
end

--- Removes an outfit from the outfits.
---@param id any The outfit's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemoveOutfit(id)
    return removeItem("outfit", id)
end

--- Replaces the horses: the stable page's rows, in order.
---@param list table[] The horses, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetHorses(list)
    return setList("horse", list)
end

--- Gets the horses as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetHorses()
    return getList("horse")
end

--- Adds a horse at the end of the horses, or changes it when its id is there.
---@param horse table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddHorse(horse)
    return addItem("horse", horse)
end

--- Removes a horse from the horses.
---@param id any The horse's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemoveHorse(id)
    return removeItem("horse", id)
end

--- Replaces the items: the starting inventory page's rows, in order.
---@param list table[] The items, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetItems(list)
    return setList("item", list)
end

--- Gets the items as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetItems()
    return getList("item")
end

--- Adds an item at the end of the items, or changes it when its id is there.
---@param item table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddItem(item)
    return addItem("item", item)
end

--- Removes an item from the items.
---@param id any The item's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemoveItem(id)
    return removeItem("item", id)
end

--- Replaces the weapons: the weapon loadout's weapons; a slot's page shows the
--- weapons whose slot it is, in order.
---@param list table[] The weapons, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetWeapons(list)
    return setList("weapon", list)
end

--- Gets the weapons as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetWeapons()
    return getList("weapon")
end

--- Adds a weapon at the end of the weapons, or changes it when its id is there.
---@param weapon table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddWeapon(weapon)
    return addItem("weapon", weapon)
end

--- Removes a weapon from the weapons.
---@param id any The weapon's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemoveWeapon(id)
    return removeItem("weapon", id)
end

--- Replaces the purchases: the purchases page's rows, in order.
---@param list table[] The purchases, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetPurchases(list)
    return setList("purchase", list)
end

--- Gets the purchases as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetPurchases()
    return getList("purchase")
end

--- Adds a purchase at the end of the purchases, or changes it when its id is
--- there.
---@param purchase table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddPurchase(purchase)
    return addItem("purchase", purchase)
end

--- Removes a purchase from the purchases.
---@param id any The purchase's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemovePurchase(id)
    return removeItem("purchase", id)
end

--- Replaces the missions: the nominate page's rows, in order.
---@param list table[] The missions, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetMissions(list)
    return setList("mission", list)
end

--- Gets the missions as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetMissions()
    return getList("mission")
end

--- Adds a mission at the end of the missions, or changes it when its id is there.
---@param mission table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddMission(mission)
    return addItem("mission", mission)
end

--- Removes a mission from the missions.
---@param id any The mission's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemoveMission(id)
    return removeItem("mission", id)
end

--- Replaces the invites: the invites page's rows, in order.
---@param list table[] The invites, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetInvites(list)
    return setList("invite", list)
end

--- Gets the invites as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetInvites()
    return getList("invite")
end

--- Adds an invite at the end of the invites, or changes it when its id is there.
---@param invite table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddInvite(invite)
    return addItem("invite", invite)
end

--- Removes an invite from the invites.
---@param id any The invite's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemoveInvite(id)
    return removeItem("invite", id)
end

--- Replaces the invitees: the invite players page's rows, in order.
---@param list table[] The invitees, each a table with an id and its keys.
---@return boolean ok False when this resource's lobby isn't open.
function NativeLobby.SetInvitees(list)
    return setList("invitee", list)
end

--- Gets the invitees as they are now.
---@return table[]? list Nil when this resource's lobby isn't open.
function NativeLobby.GetInvitees()
    return getList("invitee")
end

--- Adds an invitee at the end of the invitees, or changes it when its id is
--- there.
---@param invitee table A table with an id and its keys.
---@return boolean ok
function NativeLobby.AddInvitee(invitee)
    return addItem("invitee", invitee)
end

--- Removes an invitee from the invitees.
---@param id any The invitee's id.
---@return boolean ok False when it isn't there.
function NativeLobby.RemoveInvitee(id)
    return removeItem("invitee", id)
end

--- Turns native-lobby's debug mode on or off.
---@param on boolean
function NativeLobby.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to one of the lobby's events; the handler gets the event's table, with
--- the elements it is about as handles (as plain ids with allResources). A before
--- handler (open only) cancels by
--- calling event.Cancel() or returning false, and must answer at once.
---@param name string The event's name.
---@param handler function Gets the event.
---@param options table? before and allResources (see Events).
---@return function? remove Stops listening; nil when nothing was added.
function NativeLobby.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local phase = options.before == true and "before" or "after"
    local off, added = listeners.Add(name, handler, phase, options.allResources == true)
    if not added then return nil end
    return off
end

--- Gets an event for handlers: the elements of this resource's lobby become
--- their handles.
---@param event table? The event.
---@param scope string "own" or "all".
---@return table event
local function completeEvent(event, scope)
    local complete = {}
    for key, value in pairs(event or {}) do
        complete[key] = value
    end

    if scope == "own" then
        for _, kind in ipairs(EVENT_KINDS) do
            if complete[kind] ~= nil then
                complete[kind] = getHandle(kind, complete[kind])
            end
        end
    end

    return complete
end

--- Runs what native-lobby asks of this resource.
---@param message table { call = "event" | "before", name, event, all }.
---@return any result False from "before" when a handler canceled the event.
local function dispatch(message)
    -- Whose things the event is about: our own become handles for the handlers
    local scope = message.all and "all" or "own"

    -- Happens after an event, for our listeners
    if message.call == "event" then
        listeners.RunAfter(message.name, function()
            return completeEvent(message.event, scope)
        end, message.all)

    -- Happens before a cancelable event; the handlers run at once and may cancel it
    elseif message.call == "before" then
        return listeners.RunBefore(message.name, message.event or {}, message.all)
    end

    return nil
end

--- Registers with native-lobby and tells it what we listen to, as after it
--- restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, listeners.ResendListening)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE then
        register()
    end
end)

register()
