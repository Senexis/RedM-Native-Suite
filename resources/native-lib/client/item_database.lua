-- The game's item database (ITEMDATABASE): what the game knows about an item by
-- its name, read once and kept. native-shop fills an item's keys from it (its
-- itemDatabase key) and draws its catalog pictures; native-satchel fills a satchel
-- item the same way

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local DataView <const> = NativeLib.DataView
local LabelTypes <const> = NativeLib.Enums.LabelTypes
local TextureTypes <const> = NativeLib.Enums.TextureTypes

---@class NativeLibItemDatabase
---@field cache table<integer, table|false> The game's data of each item looked up,
--- by hash; false when the game has none.
---@field dicts table<string, boolean> The image dictionaries asked for, by name,
--- which a UI waits for before it opens.
local ItemDatabase = {
    cache = {},
    dicts = {},
}
NativeLib.ItemDatabase = ItemDatabase

local ALT_NAME <const> = LabelTypes.LABEL_TYPE_ALT_NAME
local ALT_DESC <const> = LabelTypes.LABEL_TYPE_ALT_DESC
local BRAND <const> = LabelTypes.LABEL_TYPE_BRAND
local CATALOGUE_DESC <const> = LabelTypes.LABEL_TYPE_CATALOGUEDESC

-- The texture dictionary of the catalog's pictures. An item's catalog dictionary
-- is the texture of its entry in this dictionary, and in it each page layout has
-- a picture named after the layout
local ITEM_TEXTURES <const> = Util.ToUnsigned(`ITEM_TEXTURES`)

-- The most lines the Read overlay has for an item's text
local READ_LINES <const> = 22

-- The effects detail of each effect type: { key, level }, with a fixed level for
-- the overpowered and gold ones
local EFFECTS <const> = {}
for _, effect in ipairs({
    { "HEALTH", "health", "healthCore" },
    { "STAMINA", "stamina", "staminaCore" },
    { "DEADEYE", "deadeye", "deadeyeCore" },
    { "HORSE_HEALTH", "healthHorse", "healthCoreHorse" },
    { "HORSE_STAMINA", "staminaHorse", "staminaCoreHorse" },
}) do
    EFFECTS[Util.GetHash("EFFECT_" .. effect[1])] = { effect[2] }
    EFFECTS[Util.GetHash("EFFECT_" .. effect[1] .. "_OVERPOWERED")] = { effect[2], 11 }
    EFFECTS[Util.GetHash("EFFECT_" .. effect[1] .. "_CORE")] = { effect[3] }
    EFFECTS[Util.GetHash("EFFECT_" .. effect[1] .. "_CORE_GOLD")] = { effect[3], 12 }
end

local DURATIONS <const> = {}
for category = 1, 4 do
    DURATIONS[Util.GetHash("EFFECT_DURATION_CATEGORY_" .. category)] = category
end

-- Weapon base stat effects, summed as the game's shop does (SET_WEAPON_STAT_BARS)
local WEAPON <const> = {
    [0xF01DB3AC] = "power",
    [0x624213C0] = "range",
    [0x3AA14E2E] = "accuracy",
    [0x91548886] = "fireRate",
    [0x7988865E] = "reload",
}

-- Clothing warmth tags, level 1 to 4, checked the way the game's shop does
-- (GET_CLOTHING_ITEM_WARMTH_RATING takes the first one the item has)
local WARMTH <const> = { 0x8C776615, 0xCF0F873A, 0xC8ED2D2B, 0x9BDDBF61 }

-- The acquire costs and currencies a price is read from, as the game's shop reads
-- a buy price (GET_ITEM_BUY_PRICE)
local COST_SHOP_DEFAULT <const> = `COST_SHOP_DEFAULT`
local COST_GOLD <const> = `COST_GOLD`
local COST_FREE <const> = `COST_FREE`
local CASH <const> = Util.ToUnsigned(`CURRENCY_CASH`)
local GOLD_BAR <const> = Util.ToUnsigned(`CURRENCY_GOLD_BAR`)
local MAX_COST_ITEMS <const> = 15

--- Reads the C string a struct points to, through the launch parameter.
---@param pointer integer? The pointer from the struct.
---@return string? text Nil for a null pointer or an empty string.
local function readString(pointer)
    if not pointer or pointer == 0 then return nil end

    Citizen.InvokeNative(0xDFFC15AA63D04AAB, pointer) -- _SET_LAUNCH_PARAM_STRING
    local text = Citizen.InvokeNative(0xC59AB6A04333C502, Citizen.ResultAsString()) -- _GET_LAUNCH_PARAM_STRING
    if type(text) ~= "string" or text == "" then return nil end

    return text
end

--- Gets one of the item's localizations as text: every value, in order. Values
--- without text read as "".
---@param hash integer The item's hash.
---@param kind integer A LABEL_TYPE_... hash.
---@param limit integer The most values to read.
---@return string[] values The values, empty when the item has none.
local function getLocalizations(hash, kind, limit)
    local valueCount = ItemdatabaseLocalizationGetNumValues(hash, kind)
    local values = {}
    if type(valueCount) ~= "number" then return values end

    for valueIndex = 0, math.min(valueCount, limit) - 1 do
        values[#values + 1] = Text.GetGameString(ItemdatabaseLocalizationGetValue(hash, kind, valueIndex)) or ""
    end

    return values
end

--- Gets the first value of one of the item's localizations.
---@param hash integer The item's hash.
---@param kind integer A LABEL_TYPE_... hash.
---@return string? value Nil when it has no text.
local function getLocalization(hash, kind)
    local value = getLocalizations(hash, kind, 1)[1]
    if value == "" then return nil end

    return value
end

--- Checks whether the item has a property tag, asked as the game's shop asks.
---@param hash integer The item's hash.
---@param tag integer The tag's hash.
---@return boolean
local function hasTag(hash, tag)
    return Util.IsTrue(ItemdatabaseDoesItemHaveTag(hash, tag, `TAG_ITEM_PROPERTY`))
end

--- Gets the item's category (CI_CATEGORY_...), unsigned.
---@param hash integer The item's hash.
---@return integer? category Nil when the game gives none.
local function getCategory(hash)
    local buffer = DataView.ArrayBuffer(64)
    local filled = Citizen.InvokeNative(0xFE90ABBCBFDC13B2, hash, buffer:Buffer()) -- ITEMDATABASE_FILLOUT_ITEM_INFO
    if not filled then return nil end

    local category = Util.ToUnsigned(buffer:GetInt32(8))
    if category == 0 then return nil end

    return category
end

--- Reads the item's effects and weapon stats (clamped to 0-100) into info.effects
--- and info.weaponStats, each left unset when empty.
---@param hash integer The item's hash.
---@param info table The item's data being read.
local function readEffects(hash, info)
    local ids = DataView.ArrayBuffer(256)
    ids:SetInt32(8, 20)
    local filled = Citizen.InvokeNative(0x9379BE60DC55BBE6, hash, ids:Buffer()) -- _ITEMDATABASE_FILLOUT_ITEM_EFFECT_IDS
    if not filled then return end

    local count = math.min(ids:GetInt32(0) or 0, 20)
    local effects = {}
    local weapon = {}
    for effectIndex = 0, count - 1 do
        local effectInfo = DataView.ArrayBuffer(256)
        if Citizen.InvokeNative(0xCF2D360D27FD1ABF, ids:GetInt32(16 + 8 * effectIndex), effectInfo:Buffer()) then -- ITEMDATABASE_FILLOUT_ITEM_EFFECT_ID_INFO
            local kind = Util.ToUnsigned(effectInfo:GetInt32(8))
            local value = effectInfo:GetInt32(16)
            local effectDetail = EFFECTS[kind]
            if effectDetail then
                local duration = DURATIONS[Util.ToUnsigned(effectInfo:GetInt32(48))]
                local level = effectDetail[2] or value
                effects[effectDetail[1]] = duration and {
                    level = level,
                    duration = duration,
                } or level
            elseif WEAPON[kind] then
                weapon[WEAPON[kind]] = (weapon[WEAPON[kind]] or 0) + value
            end
        end
    end

    if next(effects) then
        info.effects = effects
    end

    if next(weapon) then
        for statName, statValue in pairs(weapon) do
            weapon[statName] = Util.Clamp(statValue, 0, 100)
        end

        info.weaponStats = weapon
    end
end

--- Reads up to 20 of the item's tags: capacity first, then a tag and its type per
--- 16 bytes. The count comes back through the pointer.
---@param hash integer The item's hash.
---@return table[] tags { tag, type } pairs, both unsigned hashes.
local function readTags(hash)
    local buffer = DataView.ArrayBuffer(8 * 41)
    buffer:SetInt32(0, 20)
    local ok, count = Citizen.InvokeNative(0x5A11D6EEA17165B0, hash, buffer:Buffer(), Citizen.PointerValueIntInitialized(0), 20, Citizen.ReturnResultAnyway()) -- _ITEMDATABASE_FILLOUT_TAG_DATA
    local tags = {}
    if not ok or ok == 0 or type(count) ~= "number" then return tags end

    for tagIndex = 0, math.min(count, 20) - 1 do
        tags[#tags + 1] = {
            Util.ToUnsigned(buffer:GetInt32(8 + 16 * tagIndex)),
            Util.ToUnsigned(buffer:GetInt32(16 + 16 * tagIndex)),
        }
    end

    return tags
end

--- Reads the item's tags into info.tags and its first warmth tag's level into
--- info.warmth. Asking for a tag alone can find nothing, so the list is checked.
---@param hash integer The item's hash.
---@param info table The item's data being read.
local function readWarmth(hash, info)
    info.tags = readTags(hash)
    local has = {}
    for _, tagPair in ipairs(info.tags) do
        has[tagPair[1]] = true
    end

    for level, tag in ipairs(WARMTH) do
        if hasTag(hash, tag) or has[tag] then
            info.warmth = level
            return
        end
    end
end

--- Gets how many entries one of the item's acquire costs has.
---@param hash integer The item's hash.
---@param cost integer A COST_... hash.
---@return integer count 0 when the item has no such cost.
local function getCostCount(hash, cost)
    return Citizen.InvokeNative(0xDEE7B3C76ED664BE, hash, cost, Citizen.ResultAsInteger()) or 0 -- _ITEMDATABASE_GET_ACQUIRE_COSTS_COUNT_FROM_COST_TYPE
end

--- Reads the item's buy price into info.price as the game's shop does: the first
--- cash or gold entry of the default cost, else the gold cost, else free.
---@param hash integer The item's hash.
---@param info table The item's data being read.
local function readPrice(hash, info)
    local cost
    if getCostCount(hash, COST_SHOP_DEFAULT) > 0 then
        cost = COST_SHOP_DEFAULT
    elseif getCostCount(hash, COST_GOLD) > 0 then
        cost = COST_GOLD
    elseif getCostCount(hash, COST_FREE) > 0 then
        info.price = { cash = 0 }
        return
    else
        return
    end

    -- Cash comes in cents, gold in hundredths of a bar, rounded down to whole bars
    for costIndex = 0, math.min(getCostCount(hash, cost), MAX_COST_ITEMS) - 1 do
        local entry = DataView.ArrayBuffer(16)
        if Citizen.InvokeNative(0xAD73B614DF26CF8A, hash, cost, costIndex, entry:Buffer()) then -- _ITEMDATABASE_FILLOUT_ITEM
            local currency = Util.ToUnsigned(entry:GetInt32(0))
            local amount = entry:GetInt32(8)
            if currency == CASH then
                info.price = { cash = amount / 100 }
                return
            elseif currency == GOLD_BAR then
                info.price = { gold = amount // 100 }
                return
            end
        end
    end
end

--- Reads the item's UI data labels: { key, type } for each of the (at most 8)
--- labels from offset 152, 16 bytes each, both unsigned hashes.
---@param buffer DataView The filled UI data.
---@return table[] labels The labels with a key.
local function readLabels(buffer)
    local labels = {}
    for labelIndex = 0, math.min(buffer:GetInt32(144) or 0, 8) - 1 do
        local key = Util.ToUnsigned(buffer:GetInt32(152 + 16 * labelIndex))
        local kind = Util.ToUnsigned(buffer:GetInt32(160 + 16 * labelIndex))
        if key ~= 0 then
            labels[#labels + 1] = { key, kind }
        end
    end

    return labels
end

--- Gets the text of the item's first UI data label of a type, as the game's shop
--- finds it (FIND_INVENTORY_ITEM_LABEL_UI_DATA).
---@param labels table[] The labels, as readLabels gives them.
---@param kind integer A LABEL_TYPE_... hash.
---@return string? text Nil when the item has no such label.
local function getLabelText(labels, kind)
    for _, label in ipairs(labels) do
        if label[2] == kind then return Text.GetGameString(label[1]) end
    end

    return nil
end

--- Reads the item's Read overlay lines and catalog description into
--- info.readLines, info.readLineKeys and info.catalogDescription.
---@param hash integer The item's hash.
---@param labels table[] The item's UI data labels, as readLabels gives them.
---@param info table The item's data being read.
local function readCatalogDescription(hash, labels, info)
    -- The catalog description falls back to the Read overlay's lines (one value
    -- each)
    info.readLines = getLocalizations(hash, CATALOGUE_DESC, READ_LINES)
    while info.readLines[#info.readLines] == "" do
        info.readLines[#info.readLines] = nil
    end

    -- The Read overlay takes the lines' own text keys, as the game writes them
    info.readLineKeys = {}
    for valueIndex = 1, #info.readLines do
        info.readLineKeys[valueIndex] = ItemdatabaseLocalizationGetValue(hash, CATALOGUE_DESC, valueIndex - 1)
    end

    info.catalogDescription = getLabelText(labels, CATALOGUE_DESC)
    if not info.catalogDescription and #info.readLines > 0 then
        info.catalogDescription = table.concat(info.readLines, " ")
    end
end

--- Reads the item's textures from its filled UI data into info.textures,
--- info.image and info.catalogDict.
---@param buffer DataView The filled UI data.
---@param info table The item's data being read.
local function readTextures(buffer, info)
    -- Textures are { texture, dictionary, type } from offset 24, 24 bytes each. The
    -- image is the inventory icon, else the first texture, but never the entry in
    -- ITEM_TEXTURES, which names the catalog's dictionary
    for textureIndex = 0, 4 do
        local offset = 24 + textureIndex * 24
        local texture = readString(buffer:GetInt64(offset))
        if texture then
            local dict = readString(buffer:GetInt64(offset + 8))
            local kind = Util.ToUnsigned(buffer:GetInt32(offset + 16))
            table.insert(info.textures, { dict = dict, texture = texture, type = kind })
            if dict and Util.GetHash(dict) == ITEM_TEXTURES then
                info.catalogDict = info.catalogDict or texture
            elseif dict and (kind == TextureTypes.INVENTORY or not info.image) then
                info.image = { dict, texture }
            end
        end
    end
end

--- Reads an item's data from the item database. Starts loading the image's
--- dictionary.
---@param hash integer The item's hash.
---@return table? info Nil when the game has no such item.
local function readItem(hash)
    if not Util.IsTrue(ItemdatabaseIsKeyValid(hash, 0)) then return nil end

    -- Fill the UI data, with room for 5 textures (offset 16) and 8 labels (offset 144)
    -- as the game asks
    local buffer = DataView.ArrayBuffer(2048)
    buffer:SetInt32(16, 5)
    buffer:SetInt32(144, 8)
    local filled = Citizen.InvokeNative(0xB86F7CC2DC67AC60, hash, buffer:Buffer()) -- _ITEMDATABASE_FILLOUT_UI_DATA
    if not filled then return nil end

    local labels = readLabels(buffer)
    local altName = getLabelText(labels, ALT_NAME) or getLocalization(hash, ALT_NAME)

    -- The label falls back to the alternative name, then the item's own key. The
    -- description is the inventory description, then the UI data's, then the item
    -- database's. Items tagged CI_TAG_ROLE_ALT_NAME show the alternative name
    local labelKey = buffer:GetInt32(0)
    local uiDescriptionKey = buffer:GetInt32(8)
    local descriptionKeys = { InventoryGetInventoryItemDescriptionHash(hash), uiDescriptionKey }
    local info = {
        label = Text.GetGameString(labelKey) or altName or Text.GetGameString(hash),
        description = Text.GetGameString(descriptionKeys[1]) or Text.GetGameString(descriptionKeys[2]) or getLocalization(hash, CATALOGUE_DESC),
        descriptionKeys = descriptionKeys,
        altName = altName,
        altDescription = getLabelText(labels, ALT_DESC) or getLocalization(hash, ALT_DESC),
        brand = getLabelText(labels, BRAND),
        labels = labels,
        category = getCategory(hash),
        header = hasTag(hash, `CI_TAG_ITEM_HEADER`) or nil,
        textures = {},
    }

    if altName and hasTag(hash, `CI_TAG_ROLE_ALT_NAME`) then
        info.label = altName
    end

    readCatalogDescription(hash, labels, info)
    readTextures(buffer, info)

    -- An icon from an unloaded dictionary shows white, so a UI waits for these
    -- (ItemDatabase.dicts) before it opens
    if info.image then
        local dict = info.image[1]
        if not ItemDatabase.dicts[dict] and Util.IsTrue(DoesStreamedTxdExist(dict)) then
            ItemDatabase.dicts[dict] = true
            RequestStreamedTxd(dict, false)
        end
    end

    readEffects(hash, info)
    readWarmth(hash, info)
    readPrice(hash, info)
    return info
end

--- Looks up the game's data for an item name or hash, read once and kept. The
--- table is shared: copy it before changing it.
---@param item string|integer The item's name or hash.
---@return table|false info The item's data (see guide), or false for no such item.
function ItemDatabase.Lookup(item)
    local hash = type(item) == "string" and joaat(item) or item
    local info = ItemDatabase.cache[hash]
    if info == nil then
        info = readItem(hash) or false
        ItemDatabase.cache[hash] = info
    end

    return info
end

--- Checks whether an item has a tag, of any type.
---@param info table The item's data, as ItemDatabase.Lookup gives it.
---@param tag string|integer The tag's name or hash.
---@return boolean
function ItemDatabase.HasTag(info, tag)
    if not info or not info.tags then return false end

    local wanted = Util.ToUnsigned(type(tag) == "string" and joaat(tag) or tag)
    for _, tagPair in ipairs(info.tags) do
        if tagPair[1] == wanted then return true end
    end

    return false
end
