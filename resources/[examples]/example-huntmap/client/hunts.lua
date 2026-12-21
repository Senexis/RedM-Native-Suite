-- What the map marks, as this example decides it. Red Dead Online's map marks a
-- legendary animal's two areas once the player has unlocked that animal: its
-- legendary_animal_map script reads one unlock per animal and sets each zone's
-- isVisible from it. Here the unlocks are a list the commands change, and a
-- treasure hunt marks a few areas at random instead. native-huntmap only shows
-- the areas: every choice is made here

local Text <const> = NativeLib.Text
local Feed <const> = NativeLib.Feed
local Config <const> = ExampleHuntMap.Config

-- The two zones each of the game's 14 legendary animals is drawn in, by animal,
-- as the game's script lays them out
local ANIMAL_ZONES <const> = {
    { 1, 7 },
    { 5, 23 },
    { 6, 10 },
    { 14, 24 },
    { 26, 28 },
    { 8, 22 },
    { 16, 20 },
    { 15, 18 },
    { 13, 21 },
    { 2, 19 },
    { 4, 9 },
    { 25, 27 },
    { 3, 17 },
    { 11, 12 },
}

---@class Hunts
---@field unlocked table<integer, boolean> The animals the player has unlocked, by
--- animal.
---@field treasure table<integer, boolean>? The zones the treasure hunt marks, by
--- zone; nil when no hunt runs.
local Hunts = {
    unlocked = {},
    treasure = nil,
}
ExampleHuntMap.Hunts = Hunts

Hunts.ANIMAL_COUNT = #ANIMAL_ZONES

--- Tells the player what a command did, at the top left.
---@param key string The notice's key in locales/en.lua.
---@param values table? The values for its placeholders.
local function notify(key, values)
    if not Config.notify then return end

    Feed.PostHelp(Text.Translate("notice." .. key, values), Config.notifyDurationMs)
end

--- Marks the zones as the example decides: a treasure hunt's areas while one runs,
--- otherwise both areas of every unlocked animal, as the game does.
function Hunts.Apply()
    local marked = {}
    if Hunts.treasure then
        marked = Hunts.treasure
    else
        for animal, zones in ipairs(ANIMAL_ZONES) do
            if Hunts.unlocked[animal] then
                marked[zones[1]] = true
                marked[zones[2]] = true
            end
        end
    end

    for index = 1, NativeHuntMap.ZONE_COUNT do
        NativeHuntMap.GetZone(index):SetVisible(marked[index] == true)
    end
end

--- Unlocks one animal, so the map marks its two areas.
---@param animal integer 1 to 14.
---@return boolean ok False for another number.
function Hunts.Unlock(animal)
    if not ANIMAL_ZONES[animal] then return false end

    Hunts.treasure = nil
    Hunts.unlocked[animal] = true
    Hunts.Apply()
    notify("animal", { animal = animal })
    return true
end

--- Unlocks every animal.
function Hunts.UnlockAll()
    Hunts.treasure = nil
    for animal = 1, #ANIMAL_ZONES do
        Hunts.unlocked[animal] = true
    end

    Hunts.Apply()
    notify("all")
end

--- Starts a treasure hunt: marks a few areas at random, each showing the same
--- drawing, so the map reads as a set of places to dig.
function Hunts.StartTreasure()
    local zones = {}
    for index = 1, NativeHuntMap.ZONE_COUNT do
        zones[index] = index
        NativeHuntMap.GetZone(index):SetAnimal(nil)
    end

    -- Pick the areas, then draw the first one's animal in all of them
    local count = math.min(Config.treasureAreas, #zones)
    Hunts.treasure = {}
    local drawing = nil
    for _ = 1, count do
        local zone = table.remove(zones, math.random(#zones))
        Hunts.treasure[zone] = true
        local handle = NativeHuntMap.GetZone(zone)
        drawing = drawing or handle:GetAnimal()
        handle:SetAnimal(drawing)
    end

    Hunts.Apply()
    notify("treasure", { count = count })
end

--- Draws one area with another area's drawing.
---@param zone integer The area that changes, 1 to 28.
---@param from integer The area whose drawing it takes, 1 to 28.
---@return boolean ok False for an area that isn't one.
function Hunts.Swap(zone, from)
    local handle = NativeHuntMap.GetZone(zone)
    local source = NativeHuntMap.GetZone(from)
    if not handle or not source then return false end

    -- Take the source's own drawing, not one a treasure hunt gave it
    source:SetAnimal(nil)
    handle:Update({ animal = source:GetAnimal(), visible = true })
    notify("swapped")
    return true
end

--- Clears the map: no unlocks, no hunt, and every area back to its own drawing.
function Hunts.Clear()
    Hunts.unlocked = {}
    Hunts.treasure = nil
    for index = 1, NativeHuntMap.ZONE_COUNT do
        NativeHuntMap.GetZone(index):Update({ visible = false, animal = NativeHuntMap.unset })
    end

    notify("cleared")
end
