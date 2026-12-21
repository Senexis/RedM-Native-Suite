-- What the map shows: the card of each blip and the entries of each zone, with the
-- resource that set them. A blip has one card, whoever set it last; a zone can
-- have an entry from every resource, and the newest one shows. A resource that
-- stops takes its cards and zones with it. Every change tells the open map
-- (MapSession.OnStoreChanged), which writes what it shows again

local Util <const> = NativeLib.Util
local Keys <const> = NativeLib.Keys
local Config <const> = NativeMap.Config
local CardTypes <const> = NativeMap.CardTypes
local Towns <const> = NativeMap.Towns

---@class MapCard
---@field resource string The resource that set it.
---@field blip integer The blip it belongs to.
---@field definition table What the resource gave, its keys checked.

---@class MapZone
---@field resource string The resource that set it.
---@field stamp integer When it was set, so the newest of a zone's entries shows.
---@field definition table What the resource gave, its keys checked.

---@class Store
---@field cards table<integer, MapCard> Every card, by blip.
---@field zones table<integer, MapZone[]> The entries of each zone, by the zone's
--- unsigned hash.
local Store = {
    cards = {},
    zones = {},
}
NativeMap.Store = Store

-- What each card key takes: a list of the kinds it may be
local CARD_KEYS <const> = {
    type = { "string" },
    title = { "text" },
    subtitle = { "text" },
    description = { "text" },
    image = { "image" },
    town = { "string" },
    prompt = { "table" },
    stickers = { "table" },
}

local PROMPT_KEYS <const> = {
    label = { "text" },
    enabled = { "boolean" },
    close = { "boolean" },
}

local ZONE_KEYS <const> = {
    tag = { "text" },
    footer = { "text" },
}

-- The most stickers a job card shows
local MAX_STICKERS <const> = 2

-- The stamps the job card's stickers can show
local STAMPS <const> = {
    STAMP_CASH = true,
    STAMP_X2_CASH = true,
    STAMP_X3_CASH = true,
    STAMP_XP = true,
    STAMP_X2_XP = true,
    STAMP_X3_XP = true,
    STAMP_25 = true,
    STAMP_50 = true,
    STAMP_GOLD = true,
    STAMP_LOCK = true,
    STAMP_LOCKED_RANK = true,
    STAMP_LOCKED_RANK_GOLD = true,
    STAMP_NEW = true,
    STAMP_UNLOCKED_RANK = true,
    STAMP_WISHLIST = true,
}

-- The stamps handed out to zone entries, so the newest shows
local lastStamp = 0

--- Copies a definition with the keys it should have, warning about wrong kinds and,
--- in the resource's debug mode, unknown keys (both left out).
---@param definition table The definition.
---@param keys table What each key takes.
---@param what string What it is, for the warnings: "A card", "A card's prompt" or
--- "A zone".
---@param resource string The resource that gave it.
---@param name string The card's or zone's name, for the warnings.
---@return table copy
local function checkKeys(definition, keys, what, resource, name)
    return Keys.Check(definition, keys, {
        owner = resource,
        what = what,
        details = { { "For", name } },
    })
end

--- Tells the open map what changed.
---@param blip integer? The blip whose card changed; nil when a zone did.
local function changed(blip)
    if NativeMap.MapSession and NativeMap.MapSession.OnStoreChanged then
        NativeMap.MapSession.OnStoreChanged(blip)
    end
end

-- ===================================================================
-- Cards
-- ===================================================================

--- Gives a blip map card info, or takes it away, so the map focuses it: the map
--- only focuses a blip (and sends its events) once the blip has map card info, a
--- card type and a number.
---@param blip integer
---@param on boolean
local function setCardInfo(blip, on)
    if not Util.IsTrue(DoesBlipExist(blip)) then return end
    Citizen.InvokeNative(0x02FF4CF43B7209D1, blip, on and Config.cardInfoType or 0, 0) -- _SET_BLIP_MAP_CARD_INFO
end

--- Sets or removes the card kept for a blip, with the blip's map card info.
---@param blip integer
---@param record MapCard?
local function keep(blip, record)
    local had = Store.cards[blip] ~= nil
    Store.cards[blip] = record
    if had ~= (record ~= nil) then
        setCardInfo(blip, record ~= nil)
    end
end

--- Checks a blip handle.
---@param blip any
---@return boolean
local function isBlip(blip)
    return math.type(blip) == "integer" and blip ~= 0
end

--- Checks a card's prompt and stickers, which only a job card shows.
---@param card table The checked copy.
---@param resource string
---@param name string The blip, for the warnings.
local function checkJobKeys(card, resource, name)
    local hasPrompt = CardTypes:GetPrompt(CardTypes[card.type or "mission"])
    if (card.prompt or card.stickers) and not hasPrompt then
        Util.DebugWarn(NativeLib.RESOURCE, 'Only a "playlist" card shows a prompt and stickers, so this card shows neither.', {
            { "Resource", resource },
            { "Blip", name },
            { "Type", card.type or "mission" },
        }, "jobKeys:" .. resource)
    end

    if card.prompt then
        card.prompt = checkKeys(card.prompt, PROMPT_KEYS, "A card's prompt", resource, name)
    end

    if card.stickers then
        local stickers = {}
        for _, stamp in ipairs(card.stickers) do
            if #stickers >= MAX_STICKERS then
                Util.Warn(("A card shows at most %d stickers. Ignoring the rest."):format(MAX_STICKERS), {
                    { "Resource", resource },
                    { "Blip", name },
                })
                break
            end

            if STAMPS[stamp] then
                stickers[#stickers + 1] = stamp
            else
                Util.Warn("A card's sticker isn't one of the game's stamps. Ignoring it.", {
                    { "Resource", resource },
                    { "Blip", name },
                    { "Sticker", tostring(stamp) },
                })
            end
        end

        card.stickers = stickers
    end
end

--- Checks a card definition.
---@param resource string
---@param blip integer
---@param definition any
---@return table? card The checked copy; nil when it can't be used.
local function checkCard(resource, blip, definition)
    local name = tostring(blip)
    if type(definition) ~= "table" then
        Util.Warn("A card needs a table. Ignoring it.", {
            { "Resource", resource },
            { "Blip", name },
        })
        return nil
    end

    local card = checkKeys(definition, CARD_KEYS, "A card", resource, name)
    if card.type and not CardTypes:HasName(card.type) then
        Util.Warn('A card\'s type is "mission", "town", "job", "player" or "playlist". Showing it as "mission".', {
            { "Resource", resource },
            { "Blip", name },
            { "Type", card.type },
        })
        card.type = nil
    end

    if card.town and not Towns:HasName(card.town) then
        Util.Warn("The game has no card for this town. Showing the card without it.", {
            { "Resource", resource },
            { "Blip", name },
            { "Town", card.town },
        })
        card.town = nil
    end

    checkJobKeys(card, resource, name)
    return card
end

--- Sets a blip's card, in place of the one it had.
---@param resource string The resource that sets it.
---@param blip any The blip's handle.
---@param definition any The card.
---@return boolean ok
function Store.SetCard(resource, blip, definition)
    if not isBlip(blip) then
        Util.Warn("A card needs a blip's handle. Ignoring it.", {
            { "Resource", resource },
            { "Blip", tostring(blip) },
        })
        return false
    end

    local card = checkCard(resource, blip, definition)
    if not card then return false end

    local old = Store.cards[blip]
    if old and old.resource ~= resource then
        Util.DebugWarn(NativeLib.RESOURCE, "Another resource had a card on this blip. Replacing it.", {
            { "Resource", resource },
            { "Blip", blip },
            { "Had it", old.resource },
        })
    end

    keep(blip, { resource = resource, blip = blip, definition = card })
    changed(blip)
    return true
end

--- Checks whether a value is the API's marker that clears a key.
---@param value any
---@return boolean
local function isUnset(value)
    return type(value) == "table" and value.__nativeMapUnset == true
end

--- Changes keys of a resource's card; NativeMap.unset (a table with
--- __nativeMapUnset) clears one.
---@param resource string
---@param blip any
---@param patch any The keys to change.
---@return boolean ok False when the resource has no card on this blip.
function Store.UpdateCard(resource, blip, patch)
    local record = Store.cards[blip]
    if not record or record.resource ~= resource or type(patch) ~= "table" then return false end

    local merged = Util.Copy(record.definition)
    for key, value in pairs(patch) do
        if isUnset(value) then
            merged[key] = nil
        else
            merged[key] = value
        end
    end

    local card = checkCard(resource, blip, merged)
    if not card then return false end

    record.definition = card
    changed(blip)
    return true
end

--- Removes a resource's card.
---@param resource string
---@param blip any
---@return boolean ok False when the resource has no card on this blip.
function Store.RemoveCard(resource, blip)
    local record = Store.cards[blip]
    if not record or record.resource ~= resource then return false end

    keep(blip, nil)
    changed(blip)
    return true
end

--- Gets a copy of a resource's card.
---@param resource string
---@param blip any
---@return table? card
function Store.GetCard(resource, blip)
    local record = Store.cards[blip]
    if not record or record.resource ~= resource then return nil end
    return Util.Copy(record.definition)
end

--- Gets the card of a blip, dropping it when the blip no longer exists.
---@param blip integer?
---@return MapCard? record
function Store.FindCard(blip)
    local record = blip and Store.cards[blip]
    if not record then return nil end

    if not Util.IsTrue(DoesBlipExist(blip)) then
        Util.Trace("A card's blip no longer exists, so the card goes:", {
            { "Resource", record.resource },
            { "Blip", blip },
        })
        Store.cards[blip] = nil
        return nil
    end

    return record
end

--- Removes every card of a resource.
---@param resource string
function Store.ClearCards(resource)
    for blip, record in pairs(Store.cards) do
        if record.resource == resource then
            keep(blip, nil)
            changed(blip)
        end
    end
end

-- ===================================================================
-- Zones
-- ===================================================================

--- Turns a zone's name or hash into its unsigned hash.
---@param zone any
---@return integer? hash Nil when it is neither.
local function getZoneHash(zone)
    if type(zone) == "string" and zone ~= "" then return Util.ToUnsigned(joaat(zone)) end
    if math.type(zone) == "integer" then return Util.ToUnsigned(zone) end
    return nil
end

--- Removes a resource's entries from a zone's list.
---@param entries MapZone[] The zone's entries.
---@param resource string
---@return boolean removed Whether the resource had an entry there.
local function removeEntries(entries, resource)
    local removed = false
    for index = #entries, 1, -1 do
        if entries[index].resource == resource then
            table.remove(entries, index)
            removed = true
        end
    end

    return removed
end

--- Sets a resource's entry for a zone, in place of the one it had.
---@param resource string
---@param zone any The zone's name or hash.
---@param definition any tag and footer.
---@return boolean ok
function Store.SetZone(resource, zone, definition)
    local hash = getZoneHash(zone)
    if not hash or type(definition) ~= "table" then
        Util.Warn("A zone needs its name or hash, and a table. Ignoring it.", {
            { "Resource", resource },
            { "Zone", tostring(zone) },
        })
        return false
    end

    local entries = Store.zones[hash] or {}
    removeEntries(entries, resource)

    lastStamp = lastStamp + 1
    entries[#entries + 1] = {
        resource = resource,
        stamp = lastStamp,
        definition = checkKeys(definition, ZONE_KEYS, "A zone", resource, tostring(zone)),
    }
    Store.zones[hash] = entries
    changed(nil)
    return true
end

--- Removes a resource's entry for a zone.
---@param resource string
---@param zone any The zone's name or hash.
---@return boolean ok False when the resource has no entry there.
function Store.RemoveZone(resource, zone)
    local hash = getZoneHash(zone)
    local entries = hash and Store.zones[hash]
    if not entries then return false end

    local removed = removeEntries(entries, resource)
    if #entries == 0 then
        Store.zones[hash] = nil
    end

    if removed then
        changed(nil)
    end

    return removed
end

--- Removes every zone entry of a resource.
---@param resource string
function Store.ClearZones(resource)
    local removed = false
    for hash, entries in pairs(Store.zones) do
        if removeEntries(entries, resource) then
            removed = true
        end

        if #entries == 0 then
            Store.zones[hash] = nil
        end
    end

    if removed then
        changed(nil)
    end
end

--- Gets the newest entry of a zone.
---@param hash integer? The zone's unsigned hash.
---@return table? definition
function Store.GetZone(hash)
    local entries = hash and Store.zones[hash]
    if not entries then return nil end

    local newest = nil
    for _, entry in ipairs(entries) do
        if not newest or entry.stamp > newest.stamp then
            newest = entry
        end
    end

    return newest and newest.definition
end

--- Takes the map card info off every blip with a card, as when native-map stops.
function Store.ReleaseBlips()
    for blip in pairs(Store.cards) do
        setCardInfo(blip, false)
    end
end

--- Removes everything a resource set, as when it stops.
---@param resource string
function Store.RemoveResource(resource)
    Store.ClearCards(resource)
    Store.ClearZones(resource)
end
