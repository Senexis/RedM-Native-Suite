-- The game's fast travel menu (the FAST_TRAVEL_MENU app): a side menu headed "Fast
-- Travel" with a region filter, the destinations with their fares, the focused
-- one's description, a red bounty line and a footer. Its fields live under the
-- FastTravel datastore, written before the app launches; while it is open, one
-- loop drains its UI events (focus, select, the region filter and Back) and closes
-- it on the suite's interrupts. One menu is open at a time, owned by the resource
-- that opened it

local Util <const> = NativeLib.Util
local App <const> = NativeLib.App
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local UiEvents <const> = NativeLib.UiEvents
local Interrupts <const> = NativeLib.Interrupts
local AppSession <const> = NativeLib.AppSession
local Consumers <const> = NativeLib.Consumers

---@class FastTravelSession
---@field owner string The resource that opened the menu.
---@field header any The header's text.
---@field bounty any The red line under the description; nil for none.
---@field destinations table[] The destinations, in the order given.
---@field regions table[] The region filter's entries; empty for no filter.
---@field region integer The filter's entry in use.
---@field visible integer[] The destinations the filter shows, by their index.
---@field focus integer? The focused destination's index.
---@field refusal any Why the focused destination's pick was refused, until the
--- focus moves.
---@field closeReason string? Why it closes, when something closed it before the
--- app launched.
---@field selected table? The destination picked, once the player picked one.

---@class Menu
---@field session FastTravelSession? The open menu.
---@field byHandle table<integer, integer> The destination each row container
--- shows, by its unsigned handle.
---@field lastOwner string? The resource that owned the last menu, for events after
--- it closed.
local Menu = {
    session = nil,
    byHandle = {},
}
NativeFastTravel.Menu = Menu

-- The UI app and its event channel
local APP <const> = "FAST_TRAVEL_MENU"
local CHANNEL <const> = `FAST_TRAVEL_MENU`

-- The datastore, its list and the row template the list's creator knows
local ROOT <const> = "FastTravel"
local LIST <const> = ROOT .. ".locationList"
local TEMPLATE <const> = "ft_dynamic_text_and_price"
local ROW_PREFIX <const> = ROOT .. ".Fast_Travel_Location_"

-- The hash our rows send when focused and picked, and the prompt they show (the
-- game's "Travel")
local ROW_HASH <const> = `FAST_TRAVEL_UI_EVENT_LOCATION`
local PROMPT_TEXT <const> = `IB_TRAVEL`

-- The UI events and the hashes the menu's own controls send, unsigned as
-- NativeLib.UiEvents reads them
local UI <const> = {
    ITEM_FOCUSED = Util.ToUnsigned(`ITEM_FOCUSED`),
    ITEM_SELECTED = Util.ToUnsigned(`ITEM_SELECTED`),
    TAB_INCREMENT = Util.ToUnsigned(`TAB_PAGE_INCREMENT`),
    TAB_DECREMENT = Util.ToUnsigned(`TAB_PAGE_DECREMENT`),
    EXIT = Util.ToUnsigned(`FAST_TRAVEL_UI_EVENT_EXIT`),
    FILTER = Util.ToUnsigned(`FAST_TRAVEL_UI_EVENT_FILTER`),
    ROW = Util.ToUnsigned(ROW_HASH),
}

-- The game's regions, in the order its filter cycles them, with the game's names
Menu.GAME_REGIONS = {
    { id = "all", label = Text.GetGameText("CAMP_LOCATION_CATEGORY_ALL"), all = true },
    { id = "ambarino", label = Text.GetGameText("TITHE_AMBARINO") },
    { id = "lemoyne", label = Text.GetGameText("TITHE_LEMOYNE") },
    { id = "west_elizabeth", label = Text.GetGameText("TITHE_WEST_ELIZABETH") },
    { id = "new_hanover", label = Text.GetGameText("TITHE_NEW_HANOVER") },
    { id = "new_austin", label = Text.GetGameText("TITHE_NEW_AUSTIN") },
}

-- The text blocks that may hold the region filter's "All" (the camp menus' and the
-- player menu's), and how long an open waits for them
local TEXT_BLOCKS <const> = { "CAMP", "PMNU" }
local TEXT_BLOCK_WAIT_MS <const> = 1000

-- The game's keys for "All", in the order tried when the first has no text, and
-- the English word when none has
local ALL_KEYS <const> = {
    "CAMP_LOCATION_CATEGORY_ALL",
    "FILTER_ALL",
    "WL_FILTER_ALL",
    "MP_LOBBY_PLAYERS_ALL",
}
local ALL_FALLBACK <const> = "All"

-- The header the game's menu has, and its footer texts
local HEADER <const> = Text.GetGameText("NFT_BLIP")
local FOOTER_TRAVEL <const> = "NFT_FOOTER"

--- Gets the region filter's "All": the first of the game's keys it has text for.
---@return string text
local function getAllText()
    for _, key in ipairs(ALL_KEYS) do
        local text = Text.GetGameString(key, nil)
        if text then return text end
    end

    return ALL_FALLBACK
end

--- Gets the line above the list: the region's name, or "All" from another of the
--- game's keys when the region's own has no text.
---@param region table? The region.
---@return string text
local function getSubHeader(region)
    if not region then return "" end

    local text = Text.ToString(region.label)
    if region.all and (text == "" or text == "NULL") then return getAllText() end

    return text
end

-- The keys a menu and a destination take
local MENU_KEYS <const> = {
    header = true,
    destinations = true,
    regions = true,
    region = true,
    bounty = true,
    interrupts = true,
}
local UPDATE_KEYS <const> = { header = true, destinations = true, bounty = true }
local DESTINATION_KEYS <const> = {
    id = true,
    label = true,
    description = true,
    price = true,
    region = true,
    position = true,
    heading = true,
    disabled = true,
    footer = true,
    color = true,
    prompt = true,
    visible = true,
    dollars = true,
    cents = true,
    data = true,
}

Bind.MarkList(LIST)

-- ===================================================================
-- Reading what resources give
-- ===================================================================

-- The open menu's app session, made below
local appSession

--- Warns in debug mode about keys a table has that the menu doesn't take.
---@param owner string The resource that gave it.
---@param value table The table.
---@param known table<string, boolean> The keys it takes.
---@param what string What the table is, for the warning.
local function warnUnknownKeys(owner, value, known, what)
    for key in pairs(value) do
        if not known[key] then
            Util.DebugWarn(owner, ("A fast travel %s's key isn't one it takes, so it does nothing:"):format(what), {
                { "Key", tostring(key) },
            })
        end
    end
end

--- Reads a position: a table with x, y and z, as api.lua sends a vector3.
---@param value any
---@return table? position { x, y, z }, nil when it isn't one.
local function readPosition(value)
    if type(value) ~= "table" then return nil end

    local x = tonumber(value.x or value[1])
    local y = tonumber(value.y or value[2])
    local z = tonumber(value.z or value[3])
    if not x or not y or not z then return nil end
    return { x = x + 0.0, y = y + 0.0, z = z + 0.0 }
end

--- Checks what a destination needs: to be a table, with an id no earlier one has
--- and a label. Warns about what is wrong.
---@param owner string The resource that gave it.
---@param value any The destination.
---@param ids table<any, boolean> The ids read so far.
---@return boolean ok
local function checkDestination(owner, value, ids)
    if type(value) ~= "table" then
        Util.Warn("A fast travel destination must be a table, so it is left out:", {
            { "Resource", owner },
            { "Destination", tostring(value) },
        })
        return false
    end

    local id = value.id
    if (type(id) ~= "string" and math.type(id) ~= "integer") or ids[id] then
        Util.Warn("A fast travel destination needs an id of its own (a string or an integer), so it is left out:", {
            { "Resource", owner },
            { "Id", tostring(id) },
        })
        return false
    end

    if not Text.IsText(value.label) then
        Util.Warn("A fast travel destination needs a label, so it is left out:", {
            { "Resource", owner },
            { "Id", tostring(id) },
        })
        return false
    end

    return true
end

--- Reads a destination's price in dollars, which is free when it is wrong.
---@param owner string The resource that gave it.
---@param value table The destination.
---@return number? price Nil when it has none or it is wrong.
local function readPrice(owner, value)
    local price = value.price
    if price == nil or (type(price) == "number" and price >= 0 and price == price) then
        return price
    end

    Util.Warn("A fast travel destination's price must be a number of dollars, 0 or more, so it is free:", {
        { "Resource", owner },
        { "Id", tostring(value.id) },
        { "Price", tostring(price) },
    })
    return nil
end

--- Reads a destination's position, warning when it has one that isn't a vector3.
---@param owner string The resource that gave it.
---@param value table The destination.
---@return table? position
local function readDestinationPosition(owner, value)
    local position = readPosition(value.position)
    if value.position ~= nil and not position then
        Util.Warn("A fast travel destination's position must be a vector3, so events leave it out:", {
            { "Resource", owner },
            { "Id", tostring(value.id) },
        })
    end

    return position
end

--- Reads one destination, warning about what is wrong with it.
---@param owner string The resource that gave it.
---@param value any The destination.
---@param ids table<any, boolean> The ids read so far, to warn about a repeated
--- one.
---@return table? destination Nil when it can't show.
local function readDestination(owner, value, ids)
    if not checkDestination(owner, value, ids) then return nil end

    local id = value.id
    warnUnknownKeys(owner, value, DESTINATION_KEYS, "destination")
    ids[id] = true

    local price = readPrice(owner, value)
    local position = readDestinationPosition(owner, value)

    return {
        id = id,
        label = value.label,
        description = Text.IsText(value.description) and value.description or nil,
        price = price or 0,
        region = value.region,
        position = position,
        heading = tonumber(value.heading),
        disabled = value.disabled ~= nil and value.disabled ~= false and value.disabled or nil,
        footer = Text.IsText(value.footer) and value.footer or nil,
        color = type(value.color) == "string" and value.color or nil,
        prompt = Text.IsText(value.prompt) and value.prompt or nil,
        visible = value.visible ~= false,
        dollars = math.tointeger(value.dollars),
        cents = math.tointeger(value.cents),
        data = value.data,
    }
end

--- Reads a list of destinations.
---@param owner string The resource that gave them.
---@param list any The destinations.
---@return table[] destinations The ones that can show.
local function readDestinations(owner, list)
    local destinations = {}
    local ids = {}
    if type(list) ~= "table" then return destinations end

    for _, value in ipairs(list) do
        destinations[#destinations + 1] = readDestination(owner, value, ids)
    end

    return destinations
end

--- Reads the region filter's entries: the game's regions, none, or a resource's
--- own.
---@param owner string The resource that gave them.
---@param value any True or nil for the game's regions, false for none, or a list
--- of { id, label, all }.
---@return table[] regions
local function readRegions(owner, value)
    if value == nil or value == true then return Menu.GAME_REGIONS end
    if value == false then return {} end

    local regions = {}
    if type(value) ~= "table" then return regions end

    for _, region in ipairs(value) do
        if type(region) == "table" and region.id ~= nil and Text.IsText(region.label) then
            regions[#regions + 1] = {
                id = region.id,
                label = region.label,
                all = region.all == true,
            }
        else
            Util.Warn("A fast travel region needs an id and a label, so it is left out:", {
                { "Resource", owner },
                { "Region", tostring(type(region) == "table" and region.id or region) },
            })
        end
    end

    return regions
end

-- ===================================================================
-- What a destination shows
-- ===================================================================

--- Checks whether a destination can be picked: the resource didn't disable it.
---@param destination table
---@return boolean
function Menu.CanPick(destination)
    return not destination.disabled
end

--- Gets the footer under the menu for a destination: its own, why it can't be
--- picked, or "Travel to <label>.", as the game writes it.
---@param destination table
---@return string footer
local function getFooter(destination)
    local session = Menu.session
    -- The footer shows color codes as text, so the reason is plain
    if session and session.refusal ~= nil and session.focus and session.destinations[session.focus] == destination then
        return Text.ToString(session.refusal)
    end

    if destination.footer then return Text.ToString(destination.footer) end
    if Text.IsText(destination.disabled) then return Text.ToString(destination.disabled) end
    return Text.FillNumbered(Text.GetGameString(FOOTER_TRAVEL, "~1~"), destination.label)
end

--- Gets what events say about a destination.
---@param destination table
---@return table event destination (the id), price, region, data.
function Menu.Describe(destination)
    return {
        destination = destination.id,
        price = destination.price,
        region = destination.region,
        data = Util.Copy(destination.data),
    }
end

-- ===================================================================
-- Fields
-- ===================================================================

--- Gets a destination's row container.
---@param index integer The destination's index.
---@return string path
local function getRowPath(index)
    return ROW_PREFIX .. (index - 1)
end

--- Writes a destination's row, as the game writes its dynamic text and price rows.
---@param index integer The destination's index.
---@param destination table
local function writeRow(index, destination)
    local path = getRowPath(index)
    local cents = Format.ToCents(destination.price)

    -- The price shows the dollars of the first field and the cents of the second
    local dollarsField = destination.dollars and destination.dollars * 100 or cents
    local centsField = destination.cents or cents
    Menu.byHandle[Util.ToUnsigned(Bind.GetContainer(path))] = index

    Bind.Set(path .. ".dynamic_list_item_enabled", "bool", Menu.CanPick(destination))
    Bind.Set(path .. ".dynamic_list_item_visible", "bool", destination.visible)
    Bind.Set(path .. ".dynamic_list_item_main_color", "hash", destination.color or "COLOR_WHITE")
    Bind.Set(path .. ".dynamic_list_item_link", "hash", 0)
    Bind.Set(path .. ".dynamic_list_item_event_channel_hash", "hash", CHANNEL)
    Bind.Set(path .. ".dynamic_list_item_focus_hash", "hash", ROW_HASH)
    Bind.Set(path .. ".dynamic_list_item_select_hash", "hash", ROW_HASH)
    Bind.Set(path .. ".dynamic_list_item_prompt_text", "hash", destination.prompt and Bind.GetLabel(destination.prompt) or PROMPT_TEXT)
    Bind.Set(path .. ".dynamic_list_item_raw_text_entry", "raw", Text.ToString(destination.label))
    Bind.Set(path .. ".dynamic_list_item_extra_int_field_one_value", "int", dollarsField)
    Bind.Set(path .. ".dynamic_list_item_extra_int_field_two_value", "int", centsField)
    Bind.Set(path .. ".locationArrayIndex", "int", index - 1)
end

--- Gets the destinations the region filter shows, by their index.
---@param session FastTravelSession
---@return integer[] visible
local function getVisible(session)
    local region = session.regions[session.region]
    local visible = {}
    for index, destination in ipairs(session.destinations) do
        if not region or region.all or destination.region == region.id then
            visible[#visible + 1] = index
        end
    end

    return visible
end

--- Writes the focused destination's footer and description, or clears them.
function Menu.WriteFocus()
    local session = Menu.session
    if not session then return end

    local destination = session.focus and session.destinations[session.focus]
    Bind.Set(ROOT .. ".footer", "raw", destination and getFooter(destination) or "")
    Bind.Set(ROOT .. ".description", "raw", destination and Text.ToString(destination.description) or "")
end

--- Writes the whole menu: the header, the filter, the bounty, the rows the filter
--- shows and the focused destination. Unchanged fields write nothing.
function Menu.Render()
    local session = Menu.session
    if not session then return end

    local region = session.regions[session.region]
    Bind.Set(ROOT .. ".header", "raw", Text.ToString(session.header))
    Bind.Set(ROOT .. ".subHeader", "raw", getSubHeader(region))
    Bind.Set(ROOT .. ".bounty", "raw", Text.ToString(session.bounty))

    session.visible = getVisible(session)
    Bind.ClearList(LIST)
    for position, index in ipairs(session.visible) do
        writeRow(index, session.destinations[index])
        Bind.Insert(LIST, getRowPath(index), TEMPLATE, position - 1)
    end

    if not session.focus or not Util.Contains(session.visible, session.focus) then
        session.focus = session.visible[1]
    end

    Menu.WriteFocus()
end

-- ===================================================================
-- Events
-- ===================================================================

--- Tells the menu's owner and every resource listening to all about an event.
---@param name string The event's name.
---@param event table The event.
local function emit(name, event)
    local session = Menu.session
    Consumers.Emit(session and session.owner or Menu.lastOwner, name, event, true)
end

--- Checks whether a region of the filter has anything to show: it is the one with
--- every destination, or a destination is in it.
---@param session table
---@param entry table The region.
---@return boolean
local function hasDestinations(session, entry)
    if entry.all then return true end

    for _, destination in ipairs(session.destinations) do
        if destination.region == entry.id then return true end
    end

    return false
end

--- Moves the region filter one entry on or back, skipping regions with no
--- destination.
---@param step integer 1 or -1.
local function stepRegion(step)
    local session = Menu.session
    local count = #session.regions
    if count < 2 then return end

    local region = session.region
    for _ = 1, count do
        region = Util.Wrap(region + step, count)
        if hasDestinations(session, session.regions[region]) then
            break
        end
    end

    if region == session.region then return end

    session.region = region
    session.focus = nil
    session.refusal = nil
    Menu.Render()
    emit("region", { region = session.regions[region].id })
end

--- Handles the player focusing a destination.
---@param index integer? The destination's index.
local function onFocused(index)
    local session = Menu.session
    if not index or index == session.focus then return end

    session.focus = index
    session.refusal = nil
    Menu.WriteFocus()
    emit("focus", Menu.Describe(session.destinations[index]))
end

--- Handles the player picking a destination: asks the "before" listeners, then
--- closes the menu and tells everyone. The move follows once the menu closed.
---@param index integer? The destination's index.
local function onSelected(index)
    local session = Menu.session
    local destination = index and session.destinations[index]
    if not destination or not Menu.CanPick(destination) or appSession:GetCloseReason() then
        return
    end

    session.focus = index
    session.refusal = nil
    local event = Menu.Describe(destination)
    if not Consumers.Check(session.owner, "select", event, {
        { "Destination", tostring(destination.id) },
    }) then
        Menu.WriteFocus()
        return
    end

    session.selected = destination
    appSession:Close("select")
    emit("select", event)
end

--- Handles one of the menu's UI events.
---@param event table The UI event.
local function handleEvent(event)
    if not Menu.session then return end

    if event.event == UI.ITEM_FOCUSED and event.hash == UI.ROW then
        onFocused(Menu.byHandle[Util.ToUnsigned(event.datastore)])
    elseif event.event == UI.ITEM_SELECTED and event.hash == UI.EXIT then
        Menu.Close("back")
    elseif event.event == UI.ITEM_SELECTED and event.hash == UI.ROW then
        onSelected(Menu.byHandle[Util.ToUnsigned(event.datastore)])
    elseif event.hash == UI.FILTER and (event.event == UI.TAB_INCREMENT or event.event == UI.TAB_DECREMENT) then
        stepRegion(event.event == UI.TAB_INCREMENT and 1 or -1)
    end
end

-- ===================================================================
-- The session
-- ===================================================================

--- Ends the session once the menu closed, and tells everyone, with the destination
--- the player picked. Moving the player is the resource's.
---@param reason string Why it closed.
local function finish(reason)
    local session = Menu.session
    if not session then return end

    Menu.session = nil
    Menu.lastOwner = session.owner

    -- Events left after the menu closed belong to this menu, not the next one
    UiEvents.Clear(CHANNEL)

    local selected = session.selected
    local event = { reason = reason }
    if selected then
        event.destination = selected.id
    end

    Util.Trace("The fast travel menu closed:", { { "Reason", reason }, { "Owner", session.owner } })
    Consumers.Emit(session.owner, "close", event, true)
end

-- The menu's UI events and the interrupts, every frame while it is open
appSession = AppSession.Create({
    name = "fast travel",
    app = APP,
    channel = CHANNEL,
    onEvent = handleEvent,
    onFinish = finish,
})

--- Finds the place of a region in the filter, the first when none has that id.
---@param regions table[]
---@param id any The region's id.
---@return integer index
local function findRegionIndex(regions, id)
    local found = 1
    for index, entry in ipairs(regions) do
        if entry.id == id then
            found = index
        end
    end

    return found
end

--- Opens the menu for a resource. Call it from a thread: the launch waits for the
--- game.
---@param owner string The resource opening it.
---@param options table header, destinations, regions, region, bounty,
--- interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "empty", "busy"
--- or an interrupt's reason.
function Menu.Open(owner, options)
    -- Load first: the checks below must hold after the wait
    Text.LoadBlocks(TEXT_BLOCKS, TEXT_BLOCK_WAIT_MS)
    if Menu.session or App.IsRunning(APP) then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    warnUnknownKeys(owner, options, MENU_KEYS, "menu")
    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end

    local destinations = readDestinations(owner, options.destinations)
    if #destinations == 0 then return false, "empty" end

    local regions = readRegions(owner, options.regions)
    local region = findRegionIndex(regions, options.region)

    Menu.session = {
        owner = owner,
        header = Text.IsText(options.header) and options.header or HEADER,
        bounty = Text.IsText(options.bounty) and options.bounty or nil,
        destinations = destinations,
        regions = regions,
        region = region,
        visible = {},
    }

    Menu.Render()
    if not App.Launch(APP, nil, function()
        return Menu.session ~= nil and Menu.session.owner == owner
    end) then
        Menu.session = nil
        return false, "busy"
    end

    if not Menu.session then return false, "busy" end

    appSession:Begin(enabled)
    if Menu.session.closeReason then
        appSession:Close(Menu.session.closeReason)
    end

    Util.Trace("The fast travel menu opened:", {
        { "Owner", owner },
        { "Destinations", #destinations },
    })
    Consumers.Emit(owner, "open", {}, true)
    return true
end

--- Merges keys into the open menu and writes what changed. A new destinations list
--- replaces the old one; the focus stays on its destination when it is still there.
---@param patch table header, destinations, bounty; false clears bounty.
---@return boolean ok
function Menu.Update(patch)
    local session = Menu.session
    if not session then return false end

    warnUnknownKeys(session.owner, patch, UPDATE_KEYS, "menu update")
    if Text.IsText(patch.header) then
        session.header = patch.header
    end

    if patch.bounty == false then
        session.bounty = nil
    elseif Text.IsText(patch.bounty) then
        session.bounty = patch.bounty
    end

    if patch.destinations ~= nil then
        local focused = session.focus and session.destinations[session.focus].id
        session.destinations = readDestinations(session.owner, patch.destinations)
        session.focus = nil
        for index, destination in ipairs(session.destinations) do
            if destination.id == focused then
                session.focus = index
            end
        end
    end

    Menu.Render()
    return true
end

--- Shows why a pick was refused in the footer until the focus moves.
---@param text any The reason: a text.
function Menu.Refuse(text)
    local session = Menu.session
    if not session or not Text.IsText(text) then return end

    session.refusal = text
    Menu.WriteFocus()
end

--- Closes the open menu.
---@param reason string? Why: "script" by default.
function Menu.Close(reason)
    local session = Menu.session
    if not session or appSession:Close(reason) then return end

    session.closeReason = session.closeReason or reason or "script"
end

--- Closes the menu at once and removes its fields, as when the resource stops.
function Menu.Stop()
    appSession:CloseNow()
    Menu.session = nil
    Bind.Remove(ROOT)
    Menu.byHandle = {}
end
