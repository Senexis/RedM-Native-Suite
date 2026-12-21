-- The open map. The game's pause map is the map UI app; the player opens it from
-- the pause menu, and the game's scripts open it too. While it is closed a watch
-- notices it running; while it is open, one loop drains the map's UI events and
-- does what the game's own map script does with them: a hovered blip's card is
-- written once its picture loaded and its panel opens, moving to another blip
-- shows that blip's card, moving off every blip clears the card and closes the
-- panel, and the zone under the cursor sets the cursor tag and the footer

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local App <const> = NativeLib.App
local Bind <const> = NativeLib.Bind
local UiEvents <const> = NativeLib.UiEvents
local Interrupts <const> = NativeLib.Interrupts
local Watches <const> = NativeLib.Watches
local Consumers <const> = NativeLib.Consumers
local UiEventTypes <const> = NativeLib.Enums.UiEventTypes
local Store <const> = NativeMap.Store
local Districts <const> = NativeMap.Districts
local Towns <const> = NativeMap.Towns
local Render <const> = NativeMap.Render
local Config <const> = NativeMap.Config
local CardTypes <const> = NativeMap.CardTypes

---@class MapSession
local MapSession = {}
NativeMap.MapSession = MapSession

-- The UI app, the channel it sends its events on, and the pause menu a job's
-- prompt closes
local APP <const> = "map"
local CHANNEL <const> = "MAP_MENU"
local PAUSE_MENU <const> = "pause_menu"
App.AddChannel(APP, CHANNEL)

-- The card panel's transitions on the map app
local SHOW_INFO <const> = "SHOW_INFO"
local HIDE_INFO <const> = "HIDE_INFO"

-- The event kinds the map sends, and what its events are about (their hash field)
local FOCUSED <const> = UiEventTypes.ITEM_FOCUSED
local UNFOCUSED <const> = UiEventTypes.ITEM_UNFOCUSED
local SELECTED <const> = UiEventTypes.ITEM_SELECTED
local ABOUT <const> = {
    blip = Util.ToUnsigned(`BLIP`),
    zone = Util.ToUnsigned(`ZONE`),
    town = Util.ToUnsigned(`TOWN`),
    district = Util.ToUnsigned(`DISTRICT`),
    card = Util.ToUnsigned(`CARD`),
}

-- The game's footer over a town ("~1~, ~2~"), and the same shape for a district
-- and its state
local TOWN_FOOTER <const> = "MAP_CARD_TOWN_FOOTER"
local FOOTER_SHAPE <const> = "~1~, ~2~"

-- The radius NativeMap.Open centers the map with when it is given coordinates but
-- no radius
local OPEN_RADIUS_M <const> = 100.0

---@class MapState
---@field opened boolean Whether NativeMap.Open opened it, so the interrupts and a
--- disable close it.
---@field centered boolean Whether Open centered it, so the center is cleared again
--- as it closes.
---@field watch table? The interrupts watched while it is open, when Open opened
--- it.
---@field zone integer? The zone under the cursor, as an unsigned hash.
---@field town integer? The town under the cursor.
---@field district integer? The district under the cursor.
---@field zonesDirty boolean Whether the tag and footer are written again at the
--- end of the frame.
---@field heardZones string The zone, town and district the last "zone" event
--- sent.
---@field wroteTag boolean Whether a tag of ours shows, so leaving its zone hides
--- it.
---@field wroteFooter boolean Whether a footer of ours shows, so leaving its zone
--- empties it.
---@field blip integer? The blip under the cursor.
---@field unfocused boolean Whether the map said the cursor left a blip this frame,
--- so the card is cleared at the end of the frame unless another blip took focus.
---@field written integer? The blip whose card is in the list.
---@field waitingSince integer? When the hovered card began waiting for its
--- picture.
---@field selectWhenWritten boolean Whether the hovered blip was selected before
--- its card was written.
---@field shown boolean Whether the card's panel is open.
---@field hideAgain boolean Whether the game refused to close the panel, so it is
--- asked again.
---@field closeReason string? Why the map closes, once something closed it.
---@field launchedAt integer? When Open launched a map that doesn't run yet, so it
--- isn't taken as closed.

-- The open map, or nil while it is closed
local session = nil

--- Gets the time in ms.
---@return integer
local function now()
    return GetGameTimer()
end

--- Clears the point Open centered the map on.
local function clearPausemapCoords()
    Citizen.InvokeNative(0x7C9F4CDF402CA82A) -- _CLEAR_PAUSEMAP_COORDS
end

-- ===================================================================
-- Events to resources
-- ===================================================================

--- Tells a card's owner (and those listening to every resource's cards) about it.
---@param name string The event: "hover", "select" or "prompt".
---@param record MapCard The card.
---@param details table? More fields for the event.
local function emitCard(name, record, details)
    local event = { blip = record.blip, resource = record.resource }
    for key, value in pairs(details or {}) do
        event[key] = value
    end

    Consumers.Emit(record.resource, name, event)
end

-- ===================================================================
-- Zones
-- ===================================================================

--- Gets a field of the newest zone entry under the cursor: the town's first, then
--- the district's, then the zone's.
---@param field string "tag" or "footer".
---@return any value
local function getZoneField(field)
    for _, hash in ipairs({
        session.town or false,
        session.district or false,
        session.zone or false,
    }) do
        local entry = hash and Store.GetZone(hash)
        if entry and entry[field] ~= nil and entry[field] ~= false then return entry[field] end
    end

    return nil
end

--- Gets the footer the game's script writes for where the cursor is: "Town,
--- District" over one of its towns, otherwise "District, State".
---@return string? footer Nil when the cursor is over no district the game names.
function MapSession.GetGameFooter()
    if not session then return nil end

    local district = Districts:GetKey(session.district) and session.district or session.zone
    local districtKey = Districts:GetKey(district)
    if not districtKey then return nil end

    local townKey = Towns:GetKey(session.town) or Towns:GetKey(session.zone)
    if townKey then
        local shape = Text.GetGameString(TOWN_FOOTER, FOOTER_SHAPE)
        return Text.FillNumbered(shape, Text.GetGameText(townKey), Text.GetGameText(districtKey))
    end

    return Text.FillNumbered(FOOTER_SHAPE, Text.GetGameText(districtKey), Text.GetGameText(Districts:GetState(district)))
end

--- Tells every resource the zone, town and district under the cursor when one of
--- them changed.
local function emitZones()
    local heard = ("%s/%s/%s"):format(session.zone, session.town, session.district)
    if heard == session.heardZones then return end

    session.heardZones = heard
    Consumers.Emit(nil, "zone", {
        zone = session.zone,
        town = session.town,
        district = session.district,
        townName = Towns:GetName(session.town),
        districtName = Districts:GetName(session.district),
    })
end

--- Writes the cursor tag and the footer for the zone under the cursor. A tag or
--- footer of ours that no longer applies is emptied; one we never wrote is left to
--- the game.
local function writeZones()
    session.zonesDirty = false
    emitZones()

    local tag = getZoneField("tag")
    if tag ~= nil or session.wroteTag then
        Render.WriteTag(tag)
        session.wroteTag = tag ~= nil
    end

    local footer = getZoneField("footer")
    if footer == nil then
        footer = MapSession.GetGameFooter()
    end

    if footer ~= nil or session.wroteFooter then
        Render.WriteFooter(footer)
        session.wroteFooter = footer ~= nil
    end
end

-- ===================================================================
-- Cards
-- ===================================================================

--- Opens the card's panel; only a selection sends "select" to the card's owner.
--- The map opens the panel itself as the cursor rests on a blip, so a refused
--- transition means the panel is already open.
---@param selected boolean Whether the player selected the blip.
local function show(selected)
    session.selectWhenWritten = false
    local record = Store.FindCard(session.written)
    if not record then return end

    if not App.RequestTransition(APP, SHOW_INFO) then
        Util.Trace("The card's panel was already open.", { { "Blip", record.blip } })
    end

    session.shown = true
    if selected then
        emitCard("select", record)
    end
end

--- Closes the card's panel, asking again next frame when the game refuses, as its
--- script does.
local function hide()
    session.hideAgain = not App.RequestTransition(APP, HIDE_INFO)
    session.shown = false
end

--- Takes the card out of the list and closes its panel, when one of ours is there.
local function clearCard()
    session.waitingSince = nil
    session.selectWhenWritten = false
    if not session.written then return end

    session.written = nil
    Render.ClearCard()
    hide()
end

--- Writes the hovered blip's card.
---@param record MapCard The card.
---@param withImage boolean Whether its picture's dictionary loaded.
local function writeCard(record, withImage)
    session.waitingSince = nil
    Render.WriteCard(record.definition, withImage)
    session.written = record.blip
    Util.Trace("Wrote a blip's card.", {
        { "Resource", record.resource },
        { "Blip", record.blip },
        { "Picture", tostring(withImage) },
    })

    show(session.selectWhenWritten)
end

--- Writes the hovered blip's card at once when its picture is ready (or has none),
--- or begins waiting for the picture's dictionary.
---@param record MapCard The card.
local function prepareCard(record)
    local dict = Render.GetDict(record.definition)
    if not dict then
        writeCard(record, false)
        return
    end

    if not Bind.DoesDictExist(dict) then
        Util.DebugWarn(NativeLib.RESOURCE, "A card's picture is in a texture dictionary that doesn't exist, so the card shows without it.", {
            { "Resource", record.resource },
            { "Blip", record.blip },
            { "Dictionary", dict },
        }, "dict:" .. dict)
        writeCard(record, false)
        return
    end

    if Bind.IsDictReady(dict) then
        writeCard(record, true)
        return
    end

    session.waitingSince = session.waitingSince or now()
end

--- Writes the hovered card once its picture loaded, or without it once
--- Config.imageWaitMs passed.
local function checkPicture()
    local record = Store.FindCard(session.blip)
    if not record then
        session.waitingSince = nil
        return
    end

    local dict = Render.GetDict(record.definition)
    if not dict or Bind.IsDictReady(dict) then
        writeCard(record, dict ~= nil)
        return
    end

    if now() - session.waitingSince >= Config.imageWaitMs then
        Util.DebugWarn(NativeLib.RESOURCE, "A card's picture didn't load in time, so the card shows without it.", {
            { "Resource", record.resource },
            { "Blip", record.blip },
            { "Dictionary", dict },
        }, "late:" .. dict)
        writeCard(record, false)
    end
end

--- Tells the owner of the hovered blip's card that the cursor left it.
local function emitUnhovered()
    local record = Store.FindCard(session.blip)
    if record then
        emitCard("hover", record, { hovered = false })
    end
end

--- Handles the cursor moving onto a blip, from no blip or straight from another.
--- Our card for the old blip goes; the new blip's card takes its place in the
--- open panel, or the game's own card shows for a blip without one of ours.
---@param blip integer
local function onBlipFocused(blip)
    session.unfocused = false
    if blip == session.blip then return end

    if session.blip then
        emitUnhovered()
    end

    session.blip = blip
    session.selectWhenWritten = false
    session.waitingSince = nil
    local record = Store.FindCard(blip)
    if not record then
        if session.written then
            session.written = nil
            Render.ClearCard()
        end

        return
    end

    emitCard("hover", record, { hovered = true })
    prepareCard(record)
end

--- Handles the map saying the cursor left a blip. The map can say so after it
--- focused the next blip, so the card is cleared at the frame's end only when no
--- blip took focus.
---@param blip integer The blip it left, or 0 when the map doesn't say.
local function onBlipUnfocused(blip)
    if blip ~= 0 and blip ~= session.blip then return end

    session.unfocused = true
end

--- Clears the card once the cursor left every blip this frame.
local function settleUnfocus()
    session.unfocused = false
    emitUnhovered()
    session.blip = nil
    clearCard()
    session.zonesDirty = true
end

--- Handles the player selecting a blip: its card's panel opens, or opens as soon as
--- the card is written.
---@param blip integer
local function onBlipSelected(blip)
    if blip ~= session.blip or not Store.FindCard(blip) then return end

    if session.written == blip then
        show(true)
    else
        session.selectWhenWritten = true
    end
end

--- Handles the player using the job card's prompt.
local function onPrompt()
    local record = session.shown and Store.FindCard(session.written)
    if not record then return end

    local card = Render.Resolve(record.definition)
    local prompt = card.prompt
    if not CardTypes:GetPrompt(CardTypes[card.type or "mission"]) or not prompt or prompt.enabled == false then
        return
    end

    emitCard("prompt", record)

    if prompt.close ~= false then
        session.closeReason = "prompt"
        App.Close(PAUSE_MENU)
        if App.IsRunning(APP) then
            App.Close(APP)
        end
    end
end

-- ===================================================================
-- The map's events
-- ===================================================================

--- Reads a zone hash from an event's int: unsigned, or nil for none.
---@param value integer
---@return integer?
local function readZone(value)
    if value == 0 then return nil end
    return Util.ToUnsigned(value)
end

--- Handles one of the map's UI events.
---@param event table The event, as NativeLib.UiEvents reads it.
local function handleEvent(event)
    Util.Trace("The map sent an event:", {
        { "Event", UiEventTypes:ToString(event.event) },
        { "About", Util.ToHex(event.hash) },
        { "Int", event.intParam },
    })

    local about = event.hash
    if about == ABOUT.town or about == ABOUT.district then
        if event.event == FOCUSED then
            session[about == ABOUT.town and "town" or "district"] = readZone(event.intParam)
            session.zonesDirty = true
        end
    elseif about == ABOUT.zone then
        if event.event == FOCUSED then
            session.zone = readZone(event.intParam)
        elseif event.event == UNFOCUSED then
            session.zone = nil
            session.town = nil
            session.district = nil
        end

        session.zonesDirty = true
    elseif about == ABOUT.blip then
        if event.event == FOCUSED then
            onBlipFocused(event.intParam)
        elseif event.event == UNFOCUSED then
            onBlipUnfocused(event.intParam)
        elseif event.event == SELECTED then
            onBlipSelected(event.intParam)
        end
    elseif about == ABOUT.card and event.event == SELECTED then
        onPrompt()
    end
end

-- ===================================================================
-- The session
-- ===================================================================

--- Ends the session after the map closed, and tells everyone.
local function finish()
    if not session then return end

    local reason = session.closeReason or "back"
    if session.centered then
        clearPausemapCoords()
    end

    Render.Reset()
    session = nil

    -- Events left after the map closed belong to this map, not the next one
    UiEvents.Drain(CHANNEL, function() end)

    Util.Trace("The map closed.", { { "Reason", reason } })
    Consumers.Emit(nil, "close", { reason = reason })
    Watches.Start()
end

--- Runs every frame while the map is open.
local function tick()
    if not App.IsRunning(APP) then
        -- A map Open just launched can take a few frames to run
        if session.launchedAt and now() - session.launchedAt < NativeLib.GetLaunchWaitMs() then
            return
        end

        finish()
        return
    end

    session.launchedAt = nil

    UiEvents.Drain(CHANNEL, handleEvent)
    if not session then return end

    if session.unfocused then
        settleUnfocus()
    end

    if session.hideAgain then
        hide()
    end

    if session.waitingSince then
        checkPicture()
    end

    if session.zonesDirty then
        writeZones()
    end

    if session.watch and not session.closeReason and Interrupts.Check(session.watch) then
        MapSession.Close("interrupt")
    end
end

local startLoop = Util.CreateLoop("map", function()
    return session ~= nil
end, tick, 0)

--- Begins the session on the map that runs now.
---@param opened table? What Open set: { enabled, centered }, nil when the player
--- opened it.
local function begin(opened)
    session = {
        opened = opened ~= nil,
        centered = opened ~= nil and opened.centered,
        watch = opened and Interrupts.Watch(opened.enabled) or nil,
        zonesDirty = true,
        heardZones = "nil/nil/nil",
        wroteTag = false,
        unfocused = false,
        wroteFooter = false,
        selectWhenWritten = false,
        shown = false,
        hideAgain = false,
    }

    Render.Reset()
    startLoop()
    Util.Trace("The map opened.", { { "From", opened and "NativeMap.Open" or "the game" } })
    Consumers.Emit(nil, "open", {})
end

-- While the map is closed, notice it opening: the game's footer always needs it,
-- as native-map writes it in place of the game's map script
Watches.Add("map", function()
    return session == nil
end, function()
    if App.IsRunning(APP) then
        begin(nil)
    end
end)

Watches.Start()

--- Hears that a card or a zone changed: the hovered card is written again (or
--- cleared), and the tag and footer follow at the end of the frame.
---@param blip integer? The blip whose card changed; nil when a zone did.
function MapSession.OnStoreChanged(blip)
    if not session then
        Watches.Start()
        return
    end

    if blip == nil then
        session.zonesDirty = true
        return
    end

    if blip ~= session.blip then return end

    local record = Store.FindCard(blip)
    if record then
        prepareCard(record)
    else
        clearCard()
    end
end

--- Starts the watch when a resource began listening for the map opening or closing.
function MapSession.OnListening()
    Watches.Start()
end

--- Reads coordinates: a vector3 or a table with x, y and z.
---@param value any
---@return number? x
---@return number? y
---@return number? z
local function readCoords(value)
    if value == nil then return nil end

    local ok, x, y, z = pcall(function()
        return tonumber(value.x), tonumber(value.y), tonumber(value.z)
    end)
    if not ok or not x or not y then return nil end
    return x, y, z or 0.0
end

--- Opens the map, centered on a point when it is given one. Call it from a thread.
---@param options table? coords (a vector3), radius (in m), interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "coords", "busy"
--- or an interrupt's reason.
function MapSession.Open(options)
    options = type(options) == "table" and options or {}
    if session or App.IsRunning(APP) then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end

    local x, y, z = readCoords(options.coords)
    if options.coords ~= nil and not x then return false, "coords" end

    if x then
        SetPausemapCoordsWithRadius(x, y, z, (tonumber(options.radius) or OPEN_RADIUS_M) + 0.0)
    end

    if not App.Launch(APP) then
        if x then
            clearPausemapCoords()
        end

        return false, "busy"
    end

    -- The watch may have begun the session while the launch waited
    if session then
        session.opened = true
        session.centered = x ~= nil
        session.watch = Interrupts.Watch(enabled)
    else
        begin({ enabled = enabled, centered = x ~= nil })
    end

    if not App.IsRunning(APP) then
        session.launchedAt = now()
    end

    return true
end

--- Closes the map, and the pause menu it was opened from.
---@param reason string? Why: "script" by default.
function MapSession.Close(reason)
    if session then
        session.closeReason = session.closeReason or reason or "script"
    end

    if App.IsRunning(APP) or (session and session.launchedAt) then
        App.Close(APP)
    end

    if App.IsRunning(PAUSE_MENU) then
        App.Close(PAUSE_MENU)
    end
end

--- Checks whether the map is open, however it was opened.
---@return boolean
function MapSession.IsOpen()
    return session ~= nil or App.IsRunning(APP)
end

--- Gets what the open map shows, for the state command.
---@return MapState? state
function MapSession.GetState()
    return session
end

--- Clears what this resource wrote, as when it stops. The map stays open: it is the
--- game's.
function MapSession.Stop()
    if session and session.centered then
        clearPausemapCoords()
    end

    Render.Reset()
    session = nil
end

-- Close the map NativeMap.Open opened when any resource turns the suite's UIs off
Interrupts.OnDisable = function()
    if session and session.opened then
        MapSession.Close("disabled")
    end
end
