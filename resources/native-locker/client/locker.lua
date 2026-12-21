-- Opening and closing the game's weapon locker app, and what happens while it is
-- open: one loop each frame reads its UI events (a weapon focused, a filter tab
-- turned, a prompt used), clears a refused move's reason once its time is up,
-- notices when the player backed out, and closes it on the suite's interrupts. A
-- move the player asks for is an event (or the server's move callback, when the
-- server opened the locker) with the game's plan for it: the locker moves nothing
-- itself. Whoever answers moves the weapons, with ApplyMoves or a weapon's place

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Bind <const> = NativeLib.Bind
local App <const> = NativeLib.App
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local Prompts <const> = NativeLib.Prompts
local Server <const> = NativeLib.Server
local AppSession <const> = NativeLib.AppSession
local Feed <const> = NativeLib.Feed
local Render <const> = NativeLocker.Render
local Config <const> = NativeLocker.Config
local Weapons <const> = NativeLocker.Weapons

---@class Locker
---@field session table? The open locker; nil while it is shut.
---@field opening boolean Whether an open is waiting for the app.
local Locker = {
    session = nil,
    opening = false,
}
NativeLocker.Locker = Locker

-- The UI app
local APP <const> = "weapon_locker"

-- The UI events the app sends, and what each prompt's hash asks for
local ITEM_FOCUSED <const> = Util.GetHash("ITEM_FOCUSED")
local ITEM_UNFOCUSED <const> = Util.GetHash("ITEM_UNFOCUSED")
local ITEM_SELECTED <const> = Util.GetHash("ITEM_SELECTED")
local TAB_PAGE_INCREMENT <const> = Util.GetHash("TAB_PAGE_INCREMENT")
local TAB_PAGE_DECREMENT <const> = Util.GetHash("TAB_PAGE_DECREMENT")
local ACTIONS <const> = {}
for name, hash in pairs(Render.PROMPTS) do
    if name == "store" or name == "stow" then
        ACTIONS[Util.GetHash(hash)] = { name }
    else
        ACTIONS[Util.GetHash(hash)] = { "equip", name }
    end
end

-- The texture dictionary the row icons and marks are in
local DICTS <const> = { menu_textures = true }

-- How long an open waits for the dictionary
local LOAD_WAIT_MS <const> = 2000

--- Plays one of the sounds Config.sounds names.
---@param name string The sound's key.
local function playSound(name)
    local sound = Config.sounds and Config.sounds[name]
    if sound then
        Prompts.PlaySound(sound[1], sound[2])
    end
end

--- Gets the rules a locker plays by: its own keys, else the game's (the off-hand
--- holster and the horse on).
---@param definition table
---@return table rules offhand, horse.
local function getRules(definition)
    return {
        offhand = definition.offhand ~= false,
        horse = definition.horse ~= false,
    }
end

--- Reads a resource's weapons into records, leaving out those the locker can't
--- show, with a debug warning.
---@param owner string The resource whose weapons they are.
---@param list any The weapons.
---@return table[] records
local function readRecords(owner, list)
    local records = {}
    local ids = {}
    for index, weapon in ipairs(type(list) == "table" and list or {}) do
        local record, problem = Weapons.Read(weapon, index)
        if record and ids[record.id] then
            record = nil
            problem = "an id another weapon has"
        end

        if record then
            ids[record.id] = true
            records[#records + 1] = record
        else
            Util.DebugWarn(NativeLib.RESOURCE, "The weapon locker leaves out a weapon it can't show:", {
                { "Resource", owner },
                {
                    "Weapon",
                    type(weapon) == "table" and tostring(weapon.weapon) or tostring(weapon),
                },
                { "Why", problem },
            })
        end
    end

    return records
end

--- Reads a resource's weapons into the locker's records, warning in debug mode
--- about those it can't show, then settles the equipped ones into slots of their
--- own and sorts them.
---@param owner string The resource whose weapons they are.
---@param list any The weapons.
---@param rules table
---@return table[] records
local function readWeapons(owner, list, rules)
    local records = readRecords(owner, list)
    for _, moved in ipairs(Weapons.Settle(rules, records)) do
        Util.DebugWarn(NativeLib.RESOURCE, "An equipped weapon had no free slot of its own, so the locker moved it:", {
            { "Resource", owner },
            { "Weapon", tostring(moved[1].id) },
            { "Asked for", tostring(moved[2] or "no slot") },
            { "Now", moved[1].place .. (moved[1].slot and (" (" .. moved[1].slot .. ")") or "") },
        })
    end

    Weapons.Sort(records)
    return records
end

--- Tells the listeners of an event of the open locker.
---@param session table
---@param name string
---@param event table
local function emit(session, name, event)
    Consumers.Emit(session.owner, name, event, true)
end

--- Ends the session after the app closed, and tells everyone.
---@param reason string Why it closed.
---@param interrupt string? Which interrupt closed it, for "interrupt".
local function finish(reason, interrupt)
    local session = Locker.session
    if not session then return end

    Locker.session = nil
    Render.Finish()
    Interrupts.ShowReason(interrupt or reason, Config.notifyDurationMs)
    emit(session, "close", { reason = reason })
    TriggerEvent(NativeLocker.NAME .. ":closed", reason)
    if session.server then
        TriggerServerEvent(NativeLocker.NAME .. ":closed", reason)
    end
end

--- Gets the record a UI event is about: its row, else the focused one.
---@param session table
---@param datastore integer
---@return table? record
local function getEventRecord(session, datastore)
    local index = Render.FindRow(datastore) or session.focus
    return index and session.rows[index] or nil
end

--- Shows why a move was refused in the footer, for a while.
---@param session table
---@param reason any The reason's text; nil shows nothing.
local function refuse(session, reason)
    playSound("refused")
    if reason == nil or reason == false or reason == "" then return end

    session.reason = {
        text = Text.ToString(reason),
        untilMs = GetGameTimer() + (Config.reasonMs or 4000),
    }
    Render.Focus(session)
end

--- Sends a row prompt's move, with the game's plan, as the "move" event or to the
--- server's move callback when the server opened the locker. Runs in a thread.
---@param session table
---@param record table
---@param action string "equip", "store" or "stow".
---@param slot string? The slot, for equip.
---@return boolean ok
---@return string? reason
function Locker.Move(session, record, action, slot)
    if session.pending then return false, "busy" end
    if not Weapons.CanMove(session.rules, session.records, record, action, slot) then
        return false, "notOffered"
    end

    local event = {
        weapon = record.id,
        action = action,
        slot = slot,
        moves = Weapons.PlanMove(session.rules, session.records, record, action, slot),
    }

    if session.server then
        session.pending = true
        Render.All(session)
        local ok, reason = Server.Request("move", Util.Copy(event))
        if Locker.session ~= session then return false, "closed" end

        session.pending = false
        Render.All(session)
        if not ok then
            refuse(session, reason)
            return false, "refused"
        end

        return true
    end

    emit(session, "move", event)
    return true
end

-- The action whose sound a move to each place plays
local ACTION_BY_PLACE <const> = { equipped = "equip", horse = "stow", locker = "store" }

--- Moves weapons as a plan says, as the game's locker moves them: each weapon to
--- its place, then the sound of the first one's move and, for an equip, the ticker.
--- The helper a move's answer calls; nothing calls it by default.
---@param moves table[] { id, place, slot? } for each weapon, as a move's plan.
---@return boolean ok False while the locker is shut or for a weapon it doesn't
--- have.
function Locker.ApplyMoves(moves)
    local session = Locker.session
    if not session or type(moves) ~= "table" or #moves == 0 then return false end

    for _, planned in ipairs(moves) do
        if type(planned) ~= "table" or not Weapons.Find(session.records, planned.id) or not Weapons.IsPlace(planned.place) then
            return false
        end
    end

    Weapons.Apply(session.records, moves)
    Render.All(session)

    local first = moves[1]
    local action = ACTION_BY_PLACE[first.place]
    playSound(action)

    local record = Weapons.Find(session.records, first.id)
    if action == "equip" and session.ticker and record and record.slot then
        local slotName = Render.GetText(Render.TEXTS.slots[record.slot])
        local name = Text.ToString(record.label)
        Feed.PostTicker(Render.GetText(Render.TEXTS.equippedTo, {
            weapon = name,
            slot = slotName,
        }, name, slotName))
    end

    return true
end

--- Shows why a move didn't happen in the footer, for a while, with the refused
--- sound.
---@param reason any The reason's text; nil plays only the sound.
---@return boolean ok False while the locker is shut.
function Locker.ShowReason(reason)
    local session = Locker.session
    if not session then return false end

    refuse(session, reason)
    return true
end

--- Handles a row the player focused.
---@param session table
---@param datastore integer The event's datastore.
local function handleFocused(session, datastore)
    local index = Render.FindRow(datastore)
    if not index or index == session.focus then return end

    session.focus = index
    Render.Focus(session)
    emit(session, "focus", { weapon = session.rows[index].id })
end

--- Handles the tab the player turned.
---@param session table
local function handleTab(session)
    local tab = Render.ReadTab()
    if tab == session.tab then return end

    session.tab = tab
    session.focus = nil
    Render.All(session)
    emit(session, "tab", { tab = tab })
end

--- Handles a weapon prompt the player picked: moves the weapon, in a thread.
---@param session table
---@param event table The UI event.
local function handleSelected(session, event)
    local action = ACTIONS[event.hash]
    local record = action and getEventRecord(session, event.datastore)
    if not record then return end

    CreateThread(function()
        local ok, failure = pcall(Locker.Move, session, record, action[1], action[2])
        if not ok then
            Util.Error("A weapon locker move failed:", {
                { "Weapon", tostring(record.id) },
                tostring(failure),
            })
        end
    end)
end

--- Handles one UI event from the app's channel.
---@param event table event, intParam, hash, datastore, as NativeLib.UiEvents gives
--- it.
function Locker.HandleEvent(event)
    local session = Locker.session
    if not session then return end

    if event.event == ITEM_FOCUSED then
        handleFocused(session, event.datastore)
    elseif event.event == ITEM_UNFOCUSED then
        Render.Focus(session)
    elseif event.event == TAB_PAGE_INCREMENT or event.event == TAB_PAGE_DECREMENT then
        handleTab(session)
    elseif event.event == ITEM_SELECTED then
        handleSelected(session, event)
    end
end

-- The locker's app session: its UI events, the row's reason and the interrupts,
-- every frame while it is open
local appSession = AppSession.Create({
    name = "weapon_locker",
    app = APP,
    channel = Render.CHANNEL,
    onEvent = Locker.HandleEvent,
    onFrame = function()
        local session = Locker.session
        if session.reason and GetGameTimer() >= session.reason.untilMs then
            Render.Focus(session)
        end
    end,
    onFinish = finish,
})

--- Opens the locker. Only a thread can wait for the app.
---@param owner string The resource that opens it; nil when the server did.
---@param definition table title, weapons, tab, offhand, horse,
--- ticker, interrupts.
---@return boolean ok
---@return string? reason Why it didn't open.
function Locker.Open(owner, definition)
    if type(definition) ~= "table" then return false, "noDefinition" end
    if Locker.session or Locker.opening then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(definition.interrupts)
    if reason then return false, reason end
    if App.IsRunning(APP) then return false, "busy" end

    local rules = getRules(definition)
    local tab = definition.tab
    if not Util.Contains(Weapons.TABS, tab) then
        tab = "all"
    end

    local session = {
        owner = owner,
        server = definition.server == true,
        title = definition.title,
        rules = rules,
        records = readWeapons(owner or NativeLib.RESOURCE, definition.weapons, rules),
        rows = {},
        tab = tab,
        ticker = definition.ticker ~= false,
    }

    if not Consumers.Check(session.owner, "open", { tab = tab }) then return false, "canceled" end

    Locker.opening = true
    local ok, problem = pcall(function()
        Bind.WaitForDicts(DICTS, LOAD_WAIT_MS)
        Render.Begin()
        Render.Header(session.title)
        Render.All(session)
        Render.Tabs(session, true)
    end)

    if not ok then
        Locker.opening = false
        Util.Error("The weapon locker couldn't be written:", { tostring(problem) })
        return false, "error"
    end

    local launched = App.Launch(APP)
    Locker.opening = false
    if not launched then
        Render.Finish()
        return false, "busy"
    end

    Locker.session = session

    appSession:Begin(enabled)
    emit(session, "open", { tab = tab })
    TriggerEvent(NativeLocker.NAME .. ":opened", session.owner)
    return true
end

--- Replaces the open locker's weapons, keeping the tab and the focused row where it
--- can.
---@param list table The weapons.
---@return boolean ok
function Locker.SetWeapons(list)
    local session = Locker.session
    if not session then return false end

    session.records = readWeapons(session.owner or NativeLib.RESOURCE, list, session.rules)
    Render.All(session)
    return true
end

--- Gets the locker's weapons in the order they were given.
---@param records table[]
---@return table[] ordered A sorted copy.
local function getRecordsInOrder(records)
    local ordered = {}
    for _, record in ipairs(records) do
        ordered[#ordered + 1] = record
    end

    table.sort(ordered, function(left, right)
        return left.order < right.order
    end)

    return ordered
end

--- Applies an update's keys to an exported weapon. A weapon moved out of the
--- equipped place without a slot of its own loses its slot.
---@param weapon table The exported weapon.
---@param patch table The keys to change; its id is kept.
local function applyPatch(weapon, patch)
    for key, value in pairs(patch) do
        if key ~= "id" then
            weapon[key] = value
        end
    end

    if patch.place ~= nil and patch.place ~= "equipped" and patch.slot == nil then
        weapon.slot = nil
    end
end

--- Changes one of the open locker's weapons: its label, place, slot, stats, mark
--- or color. A nil key stays as it is.
---@param id any The weapon's id.
---@param patch table
---@return boolean ok
function Locker.UpdateWeapon(id, patch)
    local session = Locker.session
    if not session or type(patch) ~= "table" then return false end

    local record = Weapons.Find(session.records, id)
    if not record then return false end

    -- Rebuild the weapon list in the order it was given, with the patch applied,
    -- so the weapons are read and settled again as SetWeapons reads them
    local ordered = {}
    for _, other in ipairs(getRecordsInOrder(session.records)) do
        local weapon = Weapons.Export(other)
        if other == record then
            applyPatch(weapon, patch)
        end

        ordered[#ordered + 1] = weapon
    end

    return Locker.SetWeapons(ordered)
end

--- Moves the open locker to a filter tab.
---@param tab string "all", "locker", "horse" or "equipped".
---@return boolean ok
function Locker.SetTab(tab)
    local session = Locker.session
    if not session or not Util.Contains(Weapons.TABS, tab) then return false end
    if tab == session.tab then return true end

    session.tab = tab
    session.focus = nil
    Render.All(session)
    Render.Tabs(session, true)
    emit(session, "tab", { tab = tab })
    return true
end

--- Gets the open locker's weapons, as resources get them back.
---@return table[]? weapons Nil while it is shut.
function Locker.GetWeapons()
    local session = Locker.session
    if not session then return nil end

    local weapons = {}
    for _, record in ipairs(session.records) do
        weapons[#weapons + 1] = Weapons.Export(record)
    end

    return weapons
end

--- Closes the locker.
---@param reason string? Why: "script" by default.
function Locker.Close(reason)
    appSession:Close(reason)
end

--- Checks whether the locker is open.
---@return boolean
function Locker.IsOpen()
    return Locker.session ~= nil
end

--- Closes the locker at once, as when the resource stops. The app closes even when
--- this copy of the resource didn't open it, such as one left running by a copy
--- that stopped.
function Locker.CloseNow()
    appSession:CloseNow()
end
