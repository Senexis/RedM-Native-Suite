-- The detail containers the game's shop UI and its catalog's item panel share: the
-- RPG effect icons (`menu_item_effects_container`) and the price footer
-- (`shop_footer_price`). native-shop's details and native-catalog's panel write
-- them the same way

local Text <const> = NativeLib.Text

---@class NativeLibDetails
local Details = {}
NativeLib.Details = Details

-- The effect keys, in the order the containers list them
local EFFECT_KEYS <const> = {
    "health",
    "stamina",
    "deadeye",
    "healthCore",
    "staminaCore",
    "deadeyeCore",
    "healthHorse",
    "staminaHorse",
    "healthCoreHorse",
    "staminaCoreHorse",
}

-- The game's hash of each RPG effect duration category, 1..4; 0 is none
local DURATION <const> = { [1] = 0xB65F115D, [2] = 0xEC9E7DDB, [3] = 0x22E96A70, [4] = 0xC912B6C4 }

-- The rank badge's texture in menu_textures, the UI file's own
local RANK_TEXTURE <const> = "STAMP_LOCKED_RANK"

--- Writes RPG effects (`menu_item_effects_container`) into their container. An
--- effect is a level or { level, duration }.
---@param effectWriter table The writer on the effects container.
---@param value table? The level of each effect, by effect key; nil empties them.
function Details.WriteEffects(effectWriter, value)
    local levels = type(value) == "table" and value or {}
    for _, effectKey in ipairs(EFFECT_KEYS) do
        local effectValue = levels[effectKey]
        local level = 0
        local duration = nil
        if type(effectValue) == "number" then
            level = effectValue
        elseif type(effectValue) == "table" then
            level = effectValue.level or 0
            duration = effectValue.duration
        end

        effectWriter:WriteInt(effectKey, level)
        effectWriter:WriteHash(effectKey .. "DurationCategory", DURATION[duration] or 0)
    end
end

--- Reads a price's rank: a number, or { level, texture }.
---@param value any The rank.
---@return number? level Nil for no rank.
---@return string? texture A texture of menu_textures, the only dictionary the
--- badge loads; nil for the UI file's own.
function Details.ReadRank(value)
    if type(value) == "table" then
        local texture = type(value.texture) == "string" and value.texture or nil
        return type(value.level) == "number" and value.level or nil, texture
    end

    return type(value) == "number" and value or nil, nil
end

--- Writes a price footer (`shop_footer_price`) into its container. purchasePrice is
--- an int in cents for cash, whole bars for gold.
---@param priceWriter table The writer on the footer's container.
---@param value table? The price detail; nil hides the footer.
function Details.WritePrice(priceWriter, value)
    local settings = type(value) == "table" and value or {}
    local rank, rankTexture = Details.ReadRank(settings.rank)
    local gold = settings.gold ~= nil and settings.cash == nil
    local amount = gold and settings.gold or settings.cash

    --- Converts an amount to the int the price fields take.
    ---@param rawAmount number? The amount in dollars or gold bars.
    ---@return integer
    local function convertAmount(rawAmount)
        if rawAmount == nil then return 0 end
        return gold and math.floor(rawAmount + 0.5) or math.floor(rawAmount * 100 + 0.5)
    end

    priceWriter:WriteBool("visible", value ~= nil)
    priceWriter:WriteBool("isGoldPrice", gold)
    priceWriter:WriteInt("purchasePrice", convertAmount(amount))
    priceWriter:WriteInt("purchaseModifiedPrice", convertAmount(settings.was))

    -- A gold old price shows with modifiedPriceGold alone; with
    -- modifiedPriceVisible too, a stray struck "$0.15" shows
    priceWriter:WriteBool("modifiedPriceVisible", settings.was ~= nil and not gold)
    priceWriter:WriteBool("modifiedPriceGold", settings.was ~= nil and gold)

    priceWriter:WriteInt("tokenPrice", settings.tokens or 0)
    priceWriter:WriteBool("isAffordable", settings.affordable ~= false)
    priceWriter:WriteInt("canBuy", settings.dim == true and 0 or 1)
    priceWriter:WriteBool("locked", settings.locked == true)
    priceWriter:WriteBool("itemPriceRankLocked", rank ~= nil)
    priceWriter:WriteInt("itemPriceRank", rank and math.floor(rank) or 0)

    -- The footer's badge (shop_rank) reads the two fields above; its texture
    -- binds rankTexture, and rank and rankLocked are its own names for them
    priceWriter:WriteBool("rankLocked", rank ~= nil)
    priceWriter:WriteRaw("rank", rank and tostring(math.floor(rank)) or "")
    priceWriter:WriteHash("rankTexture", rankTexture or RANK_TEXTURE)

    -- The game's price label (IB_PRICE) unless one is set; label = "" leaves it
    -- empty
    local label = settings.label
    if label == nil then
        label = Text.GetGameText("IB_PRICE")
    end

    priceWriter:WriteRaw("purchaseLabel", label ~= nil and Text.ToString(label) or "")
    priceWriter:WriteHash("rightPriceText", 0)
    priceWriter:WriteBool("rightPriceTextVisible", settings.text ~= nil)
    priceWriter:WriteRaw("rightPriceRawText", settings.text ~= nil and Text.ToString(settings.text) or "")
end
