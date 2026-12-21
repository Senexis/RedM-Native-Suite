-- Native Map API, loaded in any resource with:
--     client_script "@native-map/client/api.lua"
-- It defines the global NativeMap in that resource. Cards and zones are copied
-- into native-map and belong to this resource; event handlers stay here, and
-- native-map calls our dispatcher when one of our events happens. When native-map
-- restarts, we give it everything again

if NativeMap and NativeMap.__api then return end

-- The resource we talk to
local CORE <const> = "native-map"

-- The events
local EVENTS <const> = {
    open = true,
    close = true,
    hover = true,
    select = true,
    prompt = true,
    zone = true,
}

NativeMap = { __api = true }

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

        error(("[NativeMap] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeMap",
    namespace = NativeMap,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local printWarning <const> = helpers.PrintWarning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local copy <const> = NativeLib.Util.Copy
local registerWithCore <const> = helpers.Register

--- The value that clears a key in a patch:
--- `NativeMap.UpdateCard(blip, { image = NativeMap.unset })`. A nil in a patch
--- leaves the key as it is.
NativeMap.unset = { __nativeMapUnset = true }

-- What we gave native-map, to give it again after it restarts
local cards = {}
local zones = {}

-- Our event listeners
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    listening = "phase",
    unknownMessage = "The map has no event by this name. Not listening.",
})

--- Marks a text the game already has, by its text key, for any text of a card or
--- zone.
---@param key string|integer The game's text key, or its hash.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeMap.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Handles
-- ===================================================================

---@class MapCard
---@field blip integer The card's blip.
local Card = {}

---@class MapZone
---@field zone string|integer The zone's name or hash.
local Zone = {}

local CardMetatable <const> = { __index = createDynamicIndex(Card) }
local ZoneMetatable <const> = { __index = createDynamicIndex(Zone) }

--- Merges a patch into a kept definition: NativeMap.unset clears a key, any other
--- value is copied in.
---@param target table The kept definition.
---@param patch table Key -> new value.
local function mergeInto(target, patch)
    for key, value in pairs(patch) do
        if value == NativeMap.unset then
            target[key] = nil
        else
            target[key] = copy(value)
        end
    end
end

-- ===================================================================
-- Cards
-- ===================================================================

--- Sets a blip's card: the panel that opens beside the map when the player selects
--- the blip. It replaces the card the blip had, and goes when this resource stops
--- or the blip is removed.
---@param blip integer The blip's handle.
---@param card table type, title, subtitle, description, image, town, prompt
--- and stickers (see Cards).
---@return MapCard|false card The card's handle; false when it was refused.
function NativeMap.SetCard(blip, card)
    if blip == nil then
        printWarning("NativeMap.SetCard needs a blip's handle. Ignoring the card.")
        return false
    end

    if type(card) ~= "table" then
        printWarning("NativeMap.SetCard needs a card table. Ignoring it.", {
            { "Blip", tostring(blip) },
        })
        return false
    end

    cards[blip] = copy(card)
    if not isRunning() or getCore():SetCard(blip, card) ~= true then return false end
    return NativeMap.GetCardHandle(blip)
end

--- Gets the handle of one of this resource's cards.
---@param blip integer The blip's handle.
---@return MapCard? card Nil when this resource has no card on the blip.
function NativeMap.GetCardHandle(blip)
    if not cards[blip] then return nil end
    return setmetatable({ blip = blip }, CardMetatable)
end

--- Changes keys of one of this resource's cards; NativeMap.unset clears one. A card
--- that shows is written again at once.
---@param blip integer The blip's handle.
---@param patch table The keys to change.
---@return boolean ok False when this resource has no card on the blip.
function NativeMap.UpdateCard(blip, patch)
    local card = cards[blip]
    if not card or type(patch) ~= "table" then return false end

    mergeInto(card, patch)

    return isRunning() and getCore():UpdateCard(blip, patch) == true
end

--- Removes one of this resource's cards.
---@param blip integer The blip's handle.
---@return boolean ok False when this resource has no card on the blip.
function NativeMap.RemoveCard(blip)
    if not cards[blip] then return false end

    cards[blip] = nil
    return isRunning() and getCore():RemoveCard(blip) == true
end

--- Gets a copy of one of this resource's cards.
---@param blip integer The blip's handle.
---@return table? card
function NativeMap.GetCard(blip)
    return copy(cards[blip])
end

--- Removes every card of this resource.
function NativeMap.ClearCards()
    cards = {}
    if isRunning() then
        getCore():ClearCards()
    end
end

-- ===================================================================
-- Zones
-- ===================================================================

--- Sets what the map shows while the cursor is over a town, a district or a state:
--- a tag under the cursor and the footer under the side panel. A town's entry wins
--- over its district's, and a district's over its state's.
---@param zone string|integer The zone's name, such as "VALENTINE", or its hash.
---@param definition table tag and footer, each a text.
---@return MapZone|false zone The zone entry's handle; false when it was refused.
function NativeMap.SetZone(zone, definition)
    if type(definition) ~= "table" then
        printWarning("NativeMap.SetZone needs a table. Ignoring it.", {
            { "Zone", tostring(zone) },
        })
        return false
    end

    zones[zone] = copy(definition)
    if not isRunning() or getCore():SetZone(zone, definition) ~= true then return false end
    return NativeMap.GetZoneHandle(zone)
end

--- Changes keys of this resource's entry for a zone; NativeMap.unset clears one.
---@param zone string|integer The zone's name or hash.
---@param patch table The keys to change.
---@return boolean ok False when this resource has no entry there.
function NativeMap.UpdateZone(zone, patch)
    local definition = zones[zone]
    if not definition or type(patch) ~= "table" then return false end

    mergeInto(definition, patch)

    return isRunning() and getCore():SetZone(zone, definition) == true
end

--- Gets the handle of this resource's entry for a zone.
---@param zone string|integer The zone's name or hash.
---@return MapZone? zone Nil when this resource has no entry there.
function NativeMap.GetZoneHandle(zone)
    if zones[zone] == nil then return nil end
    return setmetatable({ zone = zone }, ZoneMetatable)
end

--- Removes this resource's entry for a zone.
---@param zone string|integer The zone's name or hash.
---@return boolean ok False when this resource has no entry there.
function NativeMap.RemoveZone(zone)
    if zones[zone] == nil then return false end

    zones[zone] = nil
    return isRunning() and getCore():RemoveZone(zone) == true
end

--- Removes every zone entry of this resource.
function NativeMap.ClearZones()
    zones = {}
    if isRunning() then
        getCore():ClearZones()
    end
end

-- ===================================================================
-- Card and Zone Handles
-- ===================================================================

--- Sets one key of the card, or several with a table. Same as card:Set<Key>(value)
--- and card:Update(table); nil or NativeMap.unset clears a key.
---@param key string|table The card key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the card was removed.
function Card:Set(key, value)
    if type(key) == "table" then return NativeMap.UpdateCard(self.blip, key) end
    if value == nil then
        value = NativeMap.unset
    end

    return NativeMap.UpdateCard(self.blip, { [key] = value })
end

--- Sets several keys at once, as card:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function Card:Update(patch)
    return NativeMap.UpdateCard(self.blip, patch)
end

--- Gets one key of the card as this resource set it. Same as card:Get<Key>().
---@param key string? The card key; nil gives a copy of the whole card.
---@return any value
function Card:Get(key)
    local card = cards[self.blip]
    if not card then return nil end
    if key == nil then return copy(card) end
    return copy(card[key])
end

--- Removes the card.
---@return boolean ok False when it was already removed.
function Card:Remove()
    return NativeMap.RemoveCard(self.blip)
end

--- Sets one key of the zone entry, or several with a table; nil clears a key.
--- Same as zone:Set<Key>(value).
---@param key string|table tag or footer, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok False when the entry was removed.
function Zone:Set(key, value)
    if type(key) == "table" then return NativeMap.UpdateZone(self.zone, key) end
    if value == nil then
        value = NativeMap.unset
    end

    return NativeMap.UpdateZone(self.zone, { [key] = value })
end

--- Sets several keys at once, as zone:Set(table) does.
---@param patch table Key -> new value.
---@return boolean ok
function Zone:Update(patch)
    return NativeMap.UpdateZone(self.zone, patch)
end

--- Gets one key of the zone entry as this resource set it. Same as
--- zone:Get<Key>().
---@param key string? tag or footer; nil gives a copy of the whole entry.
---@return any value
function Zone:Get(key)
    local definition = zones[self.zone]
    if definition == nil then return nil end
    if key == nil then return copy(definition) end
    return copy(definition[key])
end

--- Removes the zone entry.
---@return boolean ok False when it was already removed.
function Zone:Remove()
    return NativeMap.RemoveZone(self.zone)
end

-- ===================================================================
-- Opening
-- ===================================================================

--- Opens the pause map, centered on a point when given one. Call it from a
--- thread.
---@param options table? coords (a vector3), radius (in m; 100) and interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "stopped", "open", "disabled",
--- "coords", "busy" or an interrupt's reason.
function NativeMap.Open(options)
    if not isRunning() then return false, "stopped" end
    return getCore():Open(options)
end

--- Closes the map, and the pause menu it was opened from.
function NativeMap.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether the map is open, however it was opened.
---@return boolean open
function NativeMap.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Turns native-map's debug printing on or off, as the native_map_debug convar
--- does.
---@param on boolean True turns debug warnings on.
function NativeMap.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to a map event: "open", "close", "hover", "select", "prompt" or "zone".
--- The card events are about this resource's cards, unless allResources is set.
---@param name string The event's name.
---@param handler fun(event: table) Gets the event.
---@param options table? { allResources = boolean }: true hears every
--- resource's cards, not only this resource's.
---@return fun() off Stops listening.
function NativeMap.AddEventHandler(name, handler, options)
    options = type(options) == "table" and options or {}
    local off = listeners.Add(name, handler, "after", options.allResources == true)
    return off
end

--- Runs what native-map asks of this resource. An event about this resource's own
--- card reaches both its own listeners and those listening to every resource's
--- cards.
---@param message table { call = "event", name, event, all }.
local function dispatch(message)
    if message.call ~= "event" then return end

    listeners.RunAfter(message.name, function()
        return copy(message.event or {})
    end, message.all)
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-map and gives it everything this resource set, as after it
--- restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, function()
        local core = getCore()
        for blip, card in pairs(cards) do
            core:SetCard(blip, card)
        end

        for zone, definition in pairs(zones) do
            core:SetZone(zone, definition)
        end

        listeners.ResendListening()
    end)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE then
        register()
    end
end)

register()
