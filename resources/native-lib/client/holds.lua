-- Holds: a piece of the game's UI that the game has once but several resources
-- show, one at a time (the InfoBox info card: native-shop's cards and
-- native-fishing's fish card). A resource takes the piece's hold before it puts
-- its own on screen and gives it back after; the others step back while another
-- resource holds it. The newest taker wins: taking never waits. The client events
-- reach every resource at once, so the watchers run before Take returns. A
-- starting resource asks the others what they hold; a stopping one gives its
-- holds back

local Util <const> = NativeLib.Util

-- The events: one hold changed (name, resource, held), and a starting resource
-- asking every resource to say what it holds
local CHANGED_EVENT <const> = "native-lib:holdChanged"
local QUERY_EVENT <const> = "native-lib:holdsQuery"

---@class NativeLibHolds
---@field mine table<string, table<string, boolean>> The keys this resource holds
--- each piece by, by piece: a piece is held while any key holds it.
---@field others table<string, table<string, boolean>> The other resources that
--- hold each piece, by piece.
---@field watchers table<string, table<function, boolean>> The handlers watching
--- each piece, by piece.
local Holds = {
    mine = {},
    others = {},
    watchers = {},
}
NativeLib.Holds = Holds

--- Tells every resource whether this one holds a piece.
---@param name string The piece.
---@param held boolean
local function send(name, held)
    TriggerEvent(CHANGED_EVENT, name, NativeLib.RESOURCE, held)
end

--- Checks whether this resource holds a piece by any key.
---@param name string The piece.
---@return boolean
local function holdsMine(name)
    return Holds.mine[name] ~= nil and next(Holds.mine[name]) ~= nil
end

--- Gets a resource, other than this one, that holds a piece.
---@param name string The piece, such as "InfoBox".
---@return string? resource Nil while no other resource holds it.
function Holds.GetHolder(name)
    local holders = Holds.others[name]
    if not holders then return nil end

    return (next(holders))
end

--- Takes a piece's hold, telling every resource that watches it. Call it before
--- putting the piece on screen: the others step back before it returns.
---@param name string The piece, such as "InfoBox".
---@param key string? What in this resource holds it, so two of its UIs can hold
--- the same piece; "default" by default.
function Holds.Take(name, key)
    local wasHeld = holdsMine(name)
    Holds.mine[name] = Holds.mine[name] or {}
    Holds.mine[name][key or "default"] = true
    if not wasHeld then
        send(name, true)
    end
end

--- Gives a piece's hold back, telling every resource that watches it once no key
--- of this resource holds it.
---@param name string The piece.
---@param key string? As given to Holds.Take.
function Holds.Give(name, key)
    if not holdsMine(name) then return end

    Holds.mine[name][key or "default"] = nil
    if not holdsMine(name) then
        Holds.mine[name] = nil
        send(name, false)
    end
end

--- Watches a piece: the handler runs whenever another resource takes or gives it.
---@param name string The piece.
---@param handler fun(holder: string?) Gets the holder.
---@return fun() off Stops watching.
function Holds.Watch(name, handler)
    Holds.watchers[name] = Holds.watchers[name] or {}
    Holds.watchers[name][handler] = true
    return function()
        if Holds.watchers[name] then
            Holds.watchers[name][handler] = nil
        end
    end
end

--- Notes that another resource took or gave a piece, and tells the watchers.
---@param name string The piece.
---@param resource string The resource.
---@param held boolean
local function onChanged(name, resource, held)
    if type(name) ~= "string" or type(resource) ~= "string" then return end
    if resource == NativeLib.RESOURCE then return end

    local holders = Holds.others[name] or {}
    if (holders[resource] == true) == (held == true) then return end

    holders[resource] = held == true or nil
    Holds.others[name] = next(holders) and holders or nil
    Util.Trace(held and "Another resource took a UI hold:" or "Another resource gave a UI hold back:", {
        { "Piece", name },
        { "Resource", resource },
    })

    local holder = Holds.GetHolder(name)
    for handler in pairs(Holds.watchers[name] or {}) do
        Util.CallSafely("A hold's watcher failed:", "Piece", name, handler, holder)
    end
end

AddEventHandler(CHANGED_EVENT, onChanged)

-- Answers a starting resource with what this one holds
AddEventHandler(QUERY_EVENT, function(asker)
    if asker == NativeLib.RESOURCE then return end

    for name in pairs(Holds.mine) do
        if holdsMine(name) then
            send(name, true)
        end
    end
end)

-- A resource that stops gives back what it held
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then return end

    for name, holders in pairs(Holds.others) do
        if holders[resource] then
            onChanged(name, resource, false)
        end
    end
end)

-- This resource may start after another took a hold
TriggerEvent(QUERY_EVENT, NativeLib.RESOURCE)
