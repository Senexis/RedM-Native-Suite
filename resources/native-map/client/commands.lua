-- /native_map: the map's own command, for integrators checking what it has
--   /native_map state
--       prints the cards and zones by resource, and what the open map shows

local Util <const> = NativeLib.Util
local Store <const> = NativeMap.Store
local MapSession <const> = NativeMap.MapSession
local Towns <const> = NativeMap.Towns
local Districts <const> = NativeMap.Districts

--- Counts what each resource set: cards and zone entries.
---@return table<string, table> counts Resource -> { cards, zones }.
local function countByResource()
    local counts = {}
    --- Gets a resource's counts, made on first use.
    ---@param resource string The resource.
    ---@return table counts { cards, zones }.
    local function get(resource)
        counts[resource] = counts[resource] or { cards = 0, zones = 0 }
        return counts[resource]
    end

    for _, record in pairs(Store.cards) do
        local count = get(record.resource)
        count.cards = count.cards + 1
    end

    for _, entries in pairs(Store.zones) do
        for _, entry in ipairs(entries) do
            local count = get(entry.resource)
            count.zones = count.zones + 1
        end
    end

    return counts
end

--- Describes a town or district: its name, else its hash, else none.
---@param names table The enum that names it, Towns or Districts.
---@param hash integer? The zone's hash.
---@return string text
local function describeZone(names, hash)
    local name = names:GetName(hash)
    if name then return name end

    return hash and Util.ToHex(hash) or "none"
end

--- Prints the cards and zones, and what the open map shows.
local function printState()
    local lines = {}
    local counts = countByResource()
    local resources = {}
    for resource in pairs(counts) do
        resources[#resources + 1] = resource
    end

    table.sort(resources)
    for _, resource in ipairs(resources) do
        local count = counts[resource]
        lines[#lines + 1] = { resource, ("%d cards, %d zones"):format(count.cards, count.zones) }
    end

    if #lines == 0 then
        lines[1] = { "Resources", "none has set a card or a zone" }
    end

    local session = MapSession.GetState()
    lines[#lines + 1] = { "Map open", tostring(MapSession.IsOpen()) }
    if session then
        lines[#lines + 1] = { "Blip hovered", tostring(session.blip) }
        lines[#lines + 1] = { "Card written", tostring(session.written) }
        lines[#lines + 1] = { "Panel open", tostring(session.shown) }
        lines[#lines + 1] = { "Zone", session.zone and Util.ToHex(session.zone) or "none" }
        lines[#lines + 1] = { "Town", describeZone(Towns, session.town) }
        lines[#lines + 1] = { "District", describeZone(Districts, session.district) }
    end

    Util.Log("The map's cards and zones:", lines)
end

RegisterCommand("native_map", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_map state")
end, false)
