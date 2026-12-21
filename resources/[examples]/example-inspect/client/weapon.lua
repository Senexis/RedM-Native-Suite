-- The weapon in the player's hands, read the way Red Dead Online's inspection
-- reads it (generic_weapon_item): its name, its stats, how dirty it is and how
-- worn. The game fills the card from the weapon's inventory stats; RedM scripts
-- can't read those, so the stats here are the item database's base stats, the ones
-- the game's shops show, lowered as the weapon gets dirty. Nothing here changes
-- the weapon

local Text <const> = NativeLib.Text
local ItemDatabase <const> = NativeLib.ItemDatabase
local Config <const> = ExampleInspect.Config

-- The card's stats, and the item database's name for each
local STATS <const> = {
    damage = "power",
    range = "range",
    fireRate = "fireRate",
    reloadTime = "reload",
    accuracy = "accuracy",
}

-- The weapon the player holds when no gun is out
local UNARMED <const> = `WEAPON_UNARMED`

---@class Weapon
local Weapon = {}
ExampleInspect.Weapon = Weapon

--- Gets the weapon in the player's hands and its entity.
---@return integer? weapon The weapon's hash, or nil when no gun is out.
---@return integer? entity The weapon's entity.
function Weapon.GetHeld()
    local ped = PlayerPedId()
    local _, weapon = GetCurrentPedWeapon(ped, true, 0, false)
    if not weapon or weapon == 0 or weapon == UNARMED then return nil end

    local entity = GetCurrentPedWeaponEntityIndex(ped, 0)
    if not entity or entity == 0 then return nil end
    return weapon, entity
end

--- Reads how dirty and how worn a weapon is, from 0 (clean) to 1.
---@param entity integer The weapon's entity.
---@return number degradation How dirty it is now.
---@return number permanent How dirty it stays after cleaning.
function Weapon.ReadWear(entity)
    local degradation = GetWeaponDegradation(entity) or 0
    local permanent = GetWeaponPermanentDegradation(entity) or 0
    return degradation, permanent
end

--- Picks the card's tip as the game picks it: clean, can't be cleaned further, or
--- needs cleaning.
---@param degradation number How dirty the weapon is.
---@param permanent number How dirty it stays after cleaning.
---@return table tip
local function getTip(degradation, permanent)
    if degradation == 0 then return Text.GetText("tip.clean") end
    if permanent > 0 and degradation <= permanent then return Text.GetText("tip.worn") end
    return Text.GetText("tip.dirty")
end

--- Rounds a bar's value to a whole number from 0 to 100.
---@param value number
---@return integer
local function toBar(value)
    return math.max(0, math.min(100, math.floor(value + 0.5)))
end

--- Builds the card's keys for a weapon at a wear: the name, each stat's bars, the
--- condition bar and the tip.
---@param weapon integer The weapon's hash.
---@param degradation number How dirty it is, from 0 to 1.
---@param permanent number How dirty it stays after cleaning, from 0 to 1.
---@return table keys
function Weapon.BuildCard(weapon, degradation, permanent)
    -- Name the weapon, as worn when cleaning can't make it like new
    local info = ItemDatabase.Lookup(weapon) or {}
    local name = info.label or ""
    local keys = {
        title = permanent > 0 and Text.GetText("worn", { name = name }) or name,
        tip = getTip(degradation, permanent),
    }

    -- Each stat's perfect condition loses only the wear cleaning can't remove; its
    -- current value also loses the dirt that cleaning can remove
    local base = info.weaponStats or {}
    for stat, databaseName in pairs(STATS) do
        local value = base[databaseName] or 0
        keys[stat .. "PerfectCondition"] = toBar(value * (1 - Config.wearEffect * permanent))
        keys[stat] = toBar(value * (1 - Config.wearEffect * degradation))
        keys[stat .. "Max"] = toBar(Config.statMax)
    end

    -- The condition bar: how clean it is, out of how clean it can get
    keys.condition = toBar((1 - degradation) * 100)
    keys.conditionMax = toBar((1 - permanent) * 100)
    return keys
end
