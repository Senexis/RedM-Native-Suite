-- The datastore the wheels read that the game's own script writes: the horse item
-- wheel's info panel and the fishing wheel's equipped tackle and put away prompt

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Bind <const> = NativeLib.Bind

---@class Panels
---@field horses table<integer, table> What resources told about each horse, by
--- entity: name, coat, handling, owned, speed, acceleration, bonding.
---@field horsePanel boolean? False leaves the horse item wheel's info panel to
--- another resource; nil fills it.
---@field putAway boolean? Whether the fishing wheel shows its put away prompt; nil
--- shows it, as the game does.
local Panels = {
    horses = {},
    horsePanel = nil,
    putAway = nil,
}
NativeQuickSelect.Panels = Panels

local HORSE <const> = "quick_select.target_horse_info"
local FISHING <const> = "Fishing"

-- The horse attributes the panel shows: speed, acceleration, and the bonding level
local SPEED_ATTRIBUTE <const> = 5
local ACCELERATION_ATTRIBUTE <const> = 6
local BONDING_ATTRIBUTE <const> = 7

-- The panel's bars run from 0 to this
local STAT_MAX <const> = 10

-- How far above the stat the capacity bar shows by default
local CAPACITY_STEP <const> = 2

-- The highest bonding level
local BONDING_MAX <const> = 4

-- The horse models the game shows no panel for
local NO_PANEL_MODELS <const> = {
    [Util.GetHash("A_C_HORSEMULE_01")] = true,
    [Util.GetHash("A_C_HORSEMULEPAINTED_01")] = true,
    [Util.GetHash("A_C_DONKEY_01")] = true,
}

--- Keeps a number within the panel's bars.
---@param value integer
---@return integer
local function clampStat(value)
    return math.max(0, math.min(STAT_MAX, value))
end

-- The three bars of each stat, by the start of their field names
local BARS <const> = { "", "Equipment", "Capacity" }

--- Writes one of the panel's stats: its value, equipment and capacity bars, each
--- from 0 to 10.
---@param name string The stat's name in the datastore: "horseSpeed" or "horseAcc".
---@param values integer[] The stat, the stat with the horse's equipment, and the
--- most it can reach.
local function writeStat(name, values)
    for index, bar in ipairs(BARS) do
        local field = ("%s.%s%s"):format(HORSE, name, bar)
        Bind.Set(field .. "Value", "int", values[index])
        Bind.Set(field .. "MinValue", "int", 0)
        Bind.Set(field .. "MaxValue", "int", STAT_MAX)
    end
end

--- Writes one horse attribute's bars: the ones a resource set, else as the game's
--- script reads them: the base rank plus one, then with the bonus rank, then two
--- above the base.
---@param name string The stat's name in the datastore.
---@param horse integer The horse.
---@param attribute integer The attribute.
---@param bars integer[]? The value, equipment and capacity bars a resource set.
local function writeAttribute(name, horse, attribute, bars)
    if bars then
        writeStat(name, { clampStat(bars[1]), clampStat(bars[2]), clampStat(bars[3]) })
        return
    end

    local value = (GetAttributeBaseRank(horse, attribute) or 0) + 1
    local equipment = clampStat(value + (GetAttributeBonusRank(horse, attribute) or 0))
    writeStat(name, { value, equipment, clampStat(value + CAPACITY_STEP) })
end

--- Gets the text key or text a horse's coat or handling shows: a game text's key,
--- as the game's script writes it, or a resource's own words.
---@param value any
---@return string
local function toKeyText(value)
    local key = Text.GetGameTextKey(value)
    if type(key) == "string" then return key end
    return Text.ToString(value)
end

--- Fills the horse item wheel's info panel for the closest horse, or hides it when
--- there is none.
function Panels.FillHorse()
    if Panels.horsePanel == false then return end

    local horse = Citizen.InvokeNative(0x0501D52D24EA8934, true, Citizen.ResultAsInteger()) -- _HUD_CHECK_CLOSEST_HORSE
    local visible = horse ~= nil and horse ~= 0 and Util.IsTrue(DoesEntityExist(horse)) and not NO_PANEL_MODELS[Util.ToUnsigned(GetEntityModel(horse))]
    Bind.Set(HORSE .. ".visible", "bool", visible)
    if not visible then
        Bind.Set(HORSE .. ".horseName", "raw", "")
        Bind.Set(HORSE .. ".horseCoat", "raw", "")
        Bind.Set(HORSE .. ".horseHandling", "raw", "")
        Bind.Set(HORSE .. ".bondingRankTexture", "hash", 0)
        writeStat("horseSpeed", { 0, 0, 0 })
        writeStat("horseAcc", { 0, 0, 0 })
        return
    end

    local info = Panels.horses[horse] or {}
    local bonding = math.max(0, math.min(BONDING_MAX, info.bonding or GetAttributeRank(horse, BONDING_ATTRIBUTE) or 0))
    local icon = ("BLIP_HORSE_%s_BONDING_%d"):format(info.owned and "OWNED" or "TEMP", bonding)
    Bind.Set(HORSE .. ".horseName", "raw", Text.ToString(info.name))
    Bind.Set(HORSE .. ".horseCoat", "raw", toKeyText(info.coat))
    Bind.Set(HORSE .. ".horseHandling", "raw", toKeyText(info.handling))
    Bind.Set(HORSE .. ".bondingRankTexture", "hash", joaat(icon))
    writeAttribute("horseSpeed", horse, SPEED_ATTRIBUTE, info.speed)
    writeAttribute("horseAcc", horse, ACCELERATION_ATTRIBUTE, info.acceleration)
end

--- Reads a stat's three bars a resource gave: { value, equipment, capacity }, each
--- a whole number.
---@param bars any
---@return integer[]? bars Nil for anything else.
local function readBars(bars)
    if type(bars) ~= "table" then return nil end

    local read = {}
    for index = 1, 3 do
        read[index] = math.tointeger(bars[index])
        if not read[index] then return nil end
    end

    return read
end

--- Keeps what a resource tells about a horse for its panel, or forgets it.
---@param horse integer The horse's entity.
---@param info table? name, coat, handling (game text keys or texts), owned, speed
--- and acceleration ({ value, equipment, capacity }, 0-10) and bonding (0-4); nil
--- forgets the horse.
---@return boolean ok False when the horse isn't an entity.
function Panels.SetHorseInfo(horse, info)
    if math.type(horse) ~= "integer" or horse == 0 then return false end

    if type(info) ~= "table" then
        Panels.horses[horse] = nil
        return true
    end

    Panels.horses[horse] = {
        name = info.name,
        coat = info.coat,
        handling = info.handling,
        owned = info.owned == true,
        speed = readBars(info.speed),
        acceleration = readBars(info.acceleration),
        bonding = math.tointeger(info.bonding),
    }

    -- Forget horses that are gone, so the list doesn't grow
    for entity in pairs(Panels.horses) do
        if not Util.IsTrue(DoesEntityExist(entity)) then
            Panels.horses[entity] = nil
        end
    end

    return true
end

--- Shows or hides the fishing wheel's put away prompt: as a resource set it, else
--- shown, as the game does.
function Panels.WritePutAway()
    Bind.Set(FISHING .. ".put_away_fishingrod_visible", "bool", Panels.putAway ~= false)
end

--- Sets whether native-quickselect fills the horse item wheel's info panel.
---@param on boolean? False leaves the panel to another resource; nil fills it.
function Panels.SetHorsePanel(on)
    if on ~= nil then
        on = on == true
    end

    Panels.horsePanel = on
end

--- Sets whether the fishing wheel shows its put away prompt.
---@param on boolean? Nil shows it, as the game does.
function Panels.SetPutAway(on)
    if on ~= nil then
        on = on == true
    end

    Panels.putAway = on
    Panels.WritePutAway()
end

-- The values that mark the fishing wheel's bait or lure slot, by the tackle's kind
local TACKLE <const> = {
    bait = `FISHING_TYPE_BOBBER`,
    lure = `FISHING_TYPE_LURE`,
}

--- Marks the fishing wheel's bait slot (a bobber) or lure slot as the one on the
--- line.
---@param kind string? "bait" or "lure"; nil marks neither.
---@return boolean ok False for another kind.
function Panels.SetTackle(kind)
    if kind ~= nil and not TACKLE[kind] then return false end

    Bind.Set(FISHING .. ".LureTexture", "hash", kind and TACKLE[kind] or 0)
    return true
end
