-- How the player died, in Red Dead Online's words: the line under the killer on
-- the death screen, picked from the weapon that killed them as the game picks it.
-- A weapon's line names the weapon ("Shot ~1~" with the weapon's death screen
-- text); when the game has no text for the weapon, the line says it without one
-- ("Beaten to death"). A death the rules don't name gets one of the game's twelve
-- random lines. Women get the _F lines where the game has them

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text

-- The guns and bows that shoot, as the game's script lists them
local GUNS <const> = {
    "WEAPON_BOW",
    "WEAPON_BOW_IMPROVED",
    "WEAPON_PISTOL_MAUSER",
    "WEAPON_PISTOL_SEMIAUTO",
    "WEAPON_PISTOL_VOLCANIC",
    "WEAPON_REPEATER_CARBINE",
    "WEAPON_REPEATER_EVANS",
    "WEAPON_REPEATER_HENRY",
    "WEAPON_REPEATER_WINCHESTER",
    "WEAPON_REVOLVER_CATTLEMAN",
    "WEAPON_REVOLVER_CATTLEMAN_MEXICAN",
    "WEAPON_REVOLVER_DOUBLEACTION",
    "WEAPON_REVOLVER_DOUBLEACTION_GAMBLER",
    "WEAPON_REVOLVER_LEMAT",
    "WEAPON_REVOLVER_NAVY",
    "WEAPON_REVOLVER_NAVY_CROSSOVER",
    "WEAPON_REVOLVER_SCHOFIELD",
    "WEAPON_RIFLE_BOLTACTION",
    "WEAPON_RIFLE_ELEPHANT",
    "WEAPON_RIFLE_SPRINGFIELD",
    "WEAPON_RIFLE_VARMINT",
    "WEAPON_SHOTGUN_DOUBLEBARREL",
    "WEAPON_SHOTGUN_DOUBLEBARREL_EXOTIC",
    "WEAPON_SHOTGUN_PUMP",
    "WEAPON_SHOTGUN_REPEATING",
    "WEAPON_SHOTGUN_SAWEDOFF",
    "WEAPON_SHOTGUN_SEMIAUTO",
    "WEAPON_SNIPERRIFLE_CARCANO",
    "WEAPON_SNIPERRIFLE_ROLLINGBLOCK",
    "WEAPON_SNIPERRIFLE_ROLLINGBLOCK_EXOTIC",
}

-- The kinds of death the game names, in the order they're checked: each one's
-- weapons, its line with the weapon in it (with) and its line without (without),
-- or its one line (line). The kinds without a weapon the game names (knives,
-- hatchets, drowning, bleeding, the lasso) use the closest weapons this list has
local KINDS <const> = {
    {
        weapons = GUNS,
        with = "DEATH_SCREEN_DEATH_CAUSE_SHOT",
        headshot = "DEATH_SCREEN_DEATH_CAUSE_HEAD_SHOT",
        without = "DEATH_SCREEN_DEATH_CAUSE_BEAT_DOWN_DEATH",
    },
    {
        weapons = {
            "WEAPON_COUGAR",
            "WEAPON_WOLF",
            "WEAPON_WOLF_MEDIUM",
            "WEAPON_WOLF_SMALL",
            "WEAPON_ALLIGATOR",
            "WEAPON_BEAR",
        },
        with = "DEATH_SCREEN_DEATH_CAUSE_MAULED",
        without = "DEATH_SCREEN_DEATH_CAUSE_MAULED_DEATH",
    },
    {
        weapons = {
            "WEAPON_FISHINGROD",
            "WEAPON_MOONSHINEJUG",
            "WEAPON_KIT_CAMERA",
            "WEAPON_KIT_CAMERA_ADVANCED",
            "WEAPON_KIT_BINOCULARS",
            "WEAPON_KIT_BINOCULARS_IMPROVED",
            "WEAPON_KIT_DETECTOR",
            "WEAPON_MELEE_TORCH",
            "WEAPON_MELEE_TORCH_CROWD",
            "WEAPON_MELEE_LANTERN",
            "WEAPON_MELEE_LANTERN_ELECTRIC",
            "WEAPON_MELEE_DAVY_LANTERN",
        },
        with = "DEATH_SCREEN_DEATH_CAUSE_CLUBBED",
        without = "DEATH_SCREEN_DEATH_CAUSE_CLUBBED_DEATH",
    },
    {
        weapons = {
            "WEAPON_ANIMAL",
            "WEAPON_BADGER",
            "WEAPON_BEAVER",
            "WEAPON_COYOTE",
            "WEAPON_FOX",
            "WEAPON_MUSKRAT",
            "WEAPON_RACCOON",
            "WEAPON_SNAKE",
        },
        with = "DEATH_SCREEN_DEATH_CAUSE_BITTEN",
        without = "DEATH_SCREEN_DEATH_CAUSE_BITTEN_DEATH",
    },
    {
        weapons = { "WEAPON_HORSE", "WEAPON_DEER" },
        with = "DEATH_SCREEN_DEATH_CAUSE_TRAMPLED",
        without = "DEATH_SCREEN_DEATH_CAUSE_TRAMPLED_DEATH",
    },
    {
        weapons = {
            "WEAPON_MELEE_KNIFE",
            "WEAPON_MELEE_KNIFE_JAWBONE",
            "WEAPON_MELEE_MACHETE",
            "WEAPON_THROWN_THROWING_KNIVES",
        },
        with = "DEATH_SCREEN_DEATH_CAUSE_STABBED",
        without = "DEATH_SCREEN_DEATH_CAUSE_STABBED_DEATH",
    },
    {
        weapons = {
            "WEAPON_MELEE_HATCHET",
            "WEAPON_MELEE_CLEAVER",
            "WEAPON_MELEE_HAMMER",
            "WEAPON_THROWN_TOMAHAWK",
        },
        with = "DEATH_SCREEN_DEATH_CAUSE_STRUCK",
        without = "DEATH_SCREEN_DEATH_CAUSE_STRUCK_DEATH",
    },
    {
        weapons = { "WEAPON_FIRE", "WEAPON_MOONSHINEJUG_MP", "WEAPON_THROWN_MOLOTOV" },
        line = "DEATH_SCREEN_DEATH_CAUSE_BURNED",
    },
    {
        weapons = { "WEAPON_THROWN_DYNAMITE", "WEAPON_EXPLOSION" },
        line = "DEATH_SCREEN_DEATH_CAUSE_BLEW_UP",
    },
    { weapons = { "WEAPON_POISON" }, line = "DEATH_SCREEN_DEATH_CAUSE_POISON" },
    {
        weapons = { "WEAPON_THROWN_POISONBOTTLE" },
        line = "DEATH_SCREEN_DEATH_CAUSE_TOXIC_MOONSHINE",
    },
    { weapons = { "WEAPON_UNARMED" }, line = "DEATH_SCREEN_DEATH_CAUSE_UNARMED" },
    {
        weapons = { "WEAPON_RUN_OVER_BY_CAR", "WEAPON_RAMMED_BY_CAR" },
        line = "DEATH_SCREEN_DEATH_CAUSE_HIT_CAR",
    },
    {
        weapons = { "WEAPON_DROWNING", "WEAPON_DROWNING_IN_VEHICLE" },
        line = "DEATH_SCREEN_DEATH_CAUSE_DROWING",
    },
    { weapons = { "WEAPON_BLEEDING" }, line = "DEATH_SCREEN_DEATH_CAUSE_BLED_OUT" },
    {
        weapons = { "WEAPON_LASSO", "WEAPON_LASSO_REINFORCED" },
        line = "DEATH_SCREEN_DEATH_CAUSE_FALL_LASSO",
    },
}

-- How many random lines the game has: DEATH_SCREEN_DEATH_RANDOM_1 to 12
local RANDOM_COUNT <const> = 12

-- The weapon that kills by falling, which has three lines of its own
local FALL <const> = Util.ToUnsigned(`WEAPON_FALL`)

---@class Causes
---@field byHash table<integer, table> Each weapon's kind and name, by the
--- weapon's hash, unsigned.
local Causes = { byHash = {} }
ExampleDeath.Causes = Causes

for _, kind in ipairs(KINDS) do
    for _, name in ipairs(kind.weapons) do
        Causes.byHash[Util.ToUnsigned(joaat(name))] = { kind = kind, name = name }
    end
end

--- Gets a game text, or nil when the game has none: it gives back nothing,
--- "NULL" or the key itself for a key it doesn't know.
---@param key string The text key.
---@return string? text
function Causes.GetText(key)
    local text = Text.GetGameString(key)
    if text == key then return nil end
    return text
end

--- Gets a game text, in the woman's version when she is one and the game has it.
---@param key string The text key.
---@param female boolean Whether the player is a woman.
---@return string? text Nil when the game has no such text.
function Causes.GetGendered(key, female)
    return female and Causes.GetText(key .. "_F") or Causes.GetText(key)
end

local getGendered = Causes.GetGendered

--- Gets one of the game's random lines.
---@param female boolean Whether the player is a woman.
---@return string text
function Causes.GetRandom(female)
    local key = ("DEATH_SCREEN_DEATH_RANDOM_%d"):format(math.random(1, RANDOM_COUNT))
    return getGendered(key, female) or ""
end

--- Gets the weapon's death screen text ("with a Cattleman Revolver"): the game's
--- DEATH_SCREEN_ text for the weapon's name, as the game's script builds it.
---@param hash integer The weapon's hash.
---@param name string The weapon's name in our lists.
---@return string? text Nil when the game has none.
local function getWeaponText(hash, name)
    local gameName = Citizen.InvokeNative(0x89CF5FF3D363311E, hash, Citizen.ResultAsString()) -- _GET_WEAPON_NAME
    if type(gameName) == "string" and gameName ~= "" then
        local text = Causes.GetText("DEATH_SCREEN_" .. gameName)
        if text then return text end
    end

    return Causes.GetText("DEATH_SCREEN_" .. name)
end

--- Gets the line for a fall: dragged when lassoed, fell by their own doing, or
--- fell with someone to blame.
---@param death table The death: lassoed, killedBySelf.
---@param female boolean Whether the player is a woman.
---@return string text
local function getFall(death, female)
    if death.lassoed then
        return getGendered("DEATH_SCREEN_DEATH_CAUSE_FALL_LASSO", female) or ""
    end

    if death.killedBySelf then
        return getGendered("DEATH_SCREEN_DEATH_CAUSE_FALL_SUICIDE", female) or ""
    end

    return getGendered("DEATH_SCREEN_DEATH_CAUSE_FALL_PVP", female) or ""
end

--- Gets how the player died, as the death screen says it.
---@param death table The death: weapon (the cause's hash), headshot, lassoed and
--- killedBySelf.
---@param female boolean Whether the player is a woman.
---@return string text
function Causes.GetLine(death, female)
    local weapon = Util.ToUnsigned(death.weapon)
    if weapon == FALL then return getFall(death, female) end

    local entry = Causes.byHash[weapon]
    if not entry then return Causes.GetRandom(female) end

    -- A kind with one line says it as it is
    local kind = entry.kind
    if kind.line then return getGendered(kind.line, female) or Causes.GetRandom(female) end

    -- Name the weapon when the game has a text for it, else say it without one
    local weaponText = getWeaponText(death.weapon, entry.name)
    if not weaponText then return getGendered(kind.without, female) or Causes.GetRandom(female) end

    local line = death.headshot and kind.headshot or kind.with
    local text = getGendered(line, female)
    if not text then return Causes.GetRandom(female) end
    return Text.FillNumbered(text, weaponText)
end
