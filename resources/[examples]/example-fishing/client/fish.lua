-- The fish the example catches, a few of Red Dead Online's: each one's lightest
-- and heaviest weight, in kilograms. Their names and descriptions are in
-- locales/en.lua. The game picks the weight when the fish bites; here a catch
-- picks one at random in the range

---@class Fish
local Fish = {}
ExampleFishing.Fish = Fish

-- Each fish's weight range, in kilograms
local WEIGHTS_KG <const> = {
    bluegill = { 0.1, 0.5 },
    bullheadCatfish = { 0.2, 1.5 },
    chainPickerel = { 0.3, 2.0 },
    largemouthBass = { 0.5, 4.5 },
    muskie = { 2.0, 15.0 },
    perch = { 0.1, 0.6 },
    steelheadTrout = { 1.0, 6.0 },
    sockeyeSalmon = { 1.5, 7.0 },
}

-- The fish's keys in a fixed order, for a random pick
local KEYS <const> = {}
for key in pairs(WEIGHTS_KG) do
    KEYS[#KEYS + 1] = key
end
table.sort(KEYS)

--- Checks whether a word is one of the fish.
---@param key any
---@return boolean
function Fish.IsFish(key)
    return WEIGHTS_KG[key] ~= nil
end

--- Gets the fish's keys, in order.
---@return string[] keys
function Fish.GetKeys()
    return KEYS
end

--- Picks a fish at random.
---@return string key
function Fish.PickRandom()
    return KEYS[math.random(#KEYS)]
end

--- Picks a catch's weight in the fish's range.
---@param key string The fish.
---@return number weightKg
function Fish.PickWeight(key)
    local range = WEIGHTS_KG[key]
    return range[1] + math.random() * (range[2] - range[1])
end
