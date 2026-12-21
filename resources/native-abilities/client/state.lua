-- What the app shows: every card and slot with the properties resources set
-- through their handles, and the open session (which page, slot, category and
-- card). Every property is set on its own; none is worked out from another, and
-- nothing here decides what a player may do

local Util <const> = NativeLib.Util
local Records <const> = NativeLib.Records
local Cards <const> = NativeAbilities.Cards

---@class State
---@field cards table[] The cards, in browsing order.
---@field byId table<string, table> The cards, by id.
---@field slots table[] The four loadout slots.
---@field session table? The open session, nil while closed.
---@field dirty boolean Whether something changed since the pages were last
--- written.
local State = {
    cards = {},
    byId = {},
    slots = {},
    session = nil,
    dirty = false,
}
NativeAbilities.State = State

--- Checks that a value is a text the suite takes: a string, a number or a text
--- table.
---@param value any
---@return boolean
local function isText(value)
    local kind = type(value)
    return kind == "string" or kind == "number" or kind == "table"
end

--- Checks that a value is a text, or false to clear it.
---@param value any
---@return boolean
local function isTextOrFalse(value)
    return value == false or isText(value)
end

--- Checks that a value is a boolean.
---@param value any
---@return boolean
local function isBoolean(value)
    return type(value) == "boolean"
end

--- Checks that a value is a number.
---@param value any
---@return boolean
local function isNumber(value)
    return type(value) == "number"
end

--- Checks that a value is a rank to show: a number, a text, or false for none.
---@param value any
---@return boolean
local function isRank(value)
    return value == false or isText(value)
end

--- Checks that a value is a price: { cash = dollars } or { gold = bars }, or false
--- for free.
---@param value any
---@return boolean
local function isPrice(value)
    if value == false then return true end
    if type(value) ~= "table" then return false end
    if value.cash ~= nil and type(value.cash) ~= "number" then return false end
    if value.gold ~= nil and type(value.gold) ~= "number" then return false end
    return not (value.cash and value.gold)
end

--- Checks that a value is an image: { dictionary, texture }.
---@param value any
---@return boolean
local function isImage(value)
    return type(value) == "table" and type(value[1]) == "string" and type(value[2]) == "string"
end

--- Checks that a value is a color's name, such as "COLOR_RED", or false.
---@param value any
---@return boolean
local function isColorOrFalse(value)
    return value == false or (type(value) == "string" and value ~= "")
end

-- The keys of a card, each with its check and what a wrong value should be
local CARD_KEYS <const> = {
    category = {
        check = function(value)
            return Cards.GetCategory(value) ~= nil
        end,
        want = "a category id",
    },
    label = { check = isText, want = "a text" },
    image = { check = isImage, want = "{ dictionary, texture }" },
    color = { check = isColorOrFalse, want = "a color's name or false" },
    rank = { check = isRank, want = "a number, a text or false" },
    locked = { check = isBoolean, want = "a boolean" },
    owned = { check = isBoolean, want = "a boolean" },
    tier = { check = isNumber, want = "a tier number" },
    progress = { check = isNumber, want = "a number" },
    progressMin = { check = isNumber, want = "a number" },
    progressMax = { check = isNumber, want = "a number" },
    progressText = { check = isTextOrFalse, want = "a text or false" },
    footer = { check = isTextOrFalse, want = "a text or false" },
    -- A field the game's rules would otherwise work out; nil gives it back to them
    notOwned = { check = isBoolean, want = "a boolean", clearable = true },
    inactive = { check = isBoolean, want = "a boolean", clearable = true },
    equipped = { check = isBoolean, want = "a boolean", clearable = true },
    equippable = { check = isBoolean, want = "a boolean", clearable = true },
    buyable = { check = isBoolean, want = "a boolean", clearable = true },
    buyAffordable = { check = isBoolean, want = "a boolean", clearable = true },
    buyText = { check = isText, want = "a text", clearable = true },
    upgradePossible = { check = isBoolean, want = "a boolean", clearable = true },
    upgradeVisible = { check = isBoolean, want = "a boolean", clearable = true },
    upgradeEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    upgradeText = { check = isText, want = "a text", clearable = true },
    upgradeable = { check = isBoolean, want = "a boolean", clearable = true },
    upgradeAffordable = { check = isBoolean, want = "a boolean", clearable = true },
    affordable = { check = isBoolean, want = "a boolean", clearable = true },
    glint = { check = isBoolean, want = "a boolean", clearable = true },
    pulseBuy = { check = isBoolean, want = "a boolean", clearable = true },
    pulseSelect = { check = isBoolean, want = "a boolean", clearable = true },
    purchaseText = { check = isText, want = "a text", clearable = true },
    infoVisible = { check = isBoolean, want = "a boolean", clearable = true },
}

-- The keys of a card's tier
local TIER_KEYS <const> = {
    price = { check = isPrice, want = "{ cash = number }, { gold = number } or false" },
    description = { check = isText, want = "a text" },
    ready = { check = isBoolean, want = "a boolean" },
    affordable = { check = isBoolean, want = "a boolean" },
    -- Nil gives the line back to the game's rules (Free, XP Required)
    note = { check = isTextOrFalse, want = "a text or false", clearable = true },
}

-- The keys of a loadout slot
local SLOT_KEYS <const> = {
    title = { check = isText, want = "a text" },
    rank = { check = isRank, want = "a number, a text or false" },
    locked = { check = isBoolean, want = "a boolean" },
    card = {
        check = function(value)
            return value == false or (type(value) == "string" and State.byId[value] ~= nil)
        end,
        want = "a card id or false",
    },
    footer = { check = isTextOrFalse, want = "a text or false" },
    -- A field the game's rules would otherwise work out; nil gives it back to them
    selectableVisible = { check = isBoolean, want = "a boolean", clearable = true },
    selectableEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    removableVisible = { check = isBoolean, want = "a boolean", clearable = true },
    removableEnabled = { check = isBoolean, want = "a boolean", clearable = true },
    active = { check = isBoolean, want = "a boolean", clearable = true },
    highlight = { check = isNumber, want = "a number from 0 to 100", clearable = true },
}

--- Marks the pages to be written again on the next frame.
local function changed()
    State.dirty = true
end

--- Gets the first container index no card uses.
---@return integer? index Nil when every container is taken.
local function getFreeIndex()
    local used = {}
    for _, card in ipairs(State.cards) do
        used[card.index] = true
    end

    for index = 0, Cards.MAX_CARDS - 1 do
        if not used[index] then return index end
    end
end

--- Creates a card's tier from a definition's tier.
---@param definition table? price, description.
---@return table tier
local function createTier(definition)
    definition = definition or {}
    return {
        price = Util.Copy(definition.price) or false,
        description = Util.Copy(definition.description) or "",
        ready = definition.ready == true,
        affordable = definition.affordable ~= false,
        note = Util.Copy(definition.note),
    }
end

--- Checks a card definition and says what is wrong with it.
---@param definition table The card.
---@return string? problem Nil when it is fine.
local function checkDefinition(definition)
    if type(definition) ~= "table" then return "a card is a table" end
    if type(definition.id) ~= "string" or definition.id == "" then return "it has no id" end
    if not Cards.GetCategory(definition.category) then
        return "its category isn't one of the game's"
    end
    if not isImage(definition.image) then return "its image isn't { dictionary, texture }" end

    local tiers = definition.tiers
    if type(tiers) ~= "table" or #tiers < 1 or #tiers > Cards.MAX_TIERS then
        return ("it needs 1 to %d tiers"):format(Cards.MAX_TIERS)
    end

    for number, tier in ipairs(tiers) do
        for key, value in pairs(tier) do
            local rule = TIER_KEYS[key]
            if not rule then
                return ("tier %d: %q isn't a tier key"):format(number, tostring(key))
            end
            if not rule.check(value) then
                return ("tier %d: %s should be %s"):format(number, key, rule.want)
            end
        end
    end

    for key, value in pairs(definition) do
        local rule = CARD_KEYS[key]
        if rule and not rule.check(value) then return ("%s should be %s"):format(key, rule.want) end
    end
end

--- Adds a card, or replaces the one with its id, from a definition: id, category,
--- label, image, tiers and any other card key.
---@param definition table The card.
---@return boolean ok
---@return string? problem What was wrong, when nothing was added.
function State.AddCard(definition)
    local problem = checkDefinition(definition)
    if problem then return false, problem end

    local existing = State.byId[definition.id]
    local index = existing and existing.index or getFreeIndex()
    if not index then return false, ("the game shows at most %d cards"):format(Cards.MAX_CARDS) end

    local tiers = {}
    for number, tier in ipairs(definition.tiers) do
        tiers[number] = createTier(tier)
    end

    local card = {
        id = definition.id,
        index = index,
        category = definition.category,
        label = Util.Copy(definition.label) or definition.id,
        image = Util.Copy(definition.image),
        color = definition.color or false,
        rank = Util.Copy(definition.rank) or false,
        locked = definition.locked == true,
        owned = definition.owned == true,
        tier = 1,
        progress = definition.progress or 0,
        progressMin = definition.progressMin or 0,
        progressMax = definition.progressMax or 0,
        progressText = Util.Copy(definition.progressText) or false,
        footer = Util.Copy(definition.footer) or false,
        tiers = tiers,
    }
    card.tier = Util.Clamp(math.floor(definition.tier or 1), 1, #tiers)

    Records.Put(State.cards, card, existing)
    State.byId[card.id] = card
    changed()
    return true
end

--- Removes a card, out of its slot too.
---@param id string The card's id.
---@return boolean removed
function State.RemoveCard(id)
    local card = State.byId[id]
    if not card then return false end

    Records.Remove(State.cards, card)
    State.byId[id] = nil
    for _, slot in ipairs(State.slots) do
        if slot.card == id then
            slot.card = false
        end
    end

    changed()
    return true
end

--- Sets one key of a value after checking it against its rule.
---@param target table The card, tier or slot.
---@param rules table The keys and their rules.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
local function setKey(target, rules, key, value)
    local ok, problem = Records.Set(target, rules, key, value)
    if ok then
        changed()
    end

    return ok, problem
end

--- Sets one key of a card.
---@param id string The card's id.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetCardKey(id, key, value)
    local card = State.byId[id]
    if not card then return false, "the card doesn't exist" end

    if key == "tier" then
        if math.type(value) ~= "integer" or value < 1 or value > #card.tiers then
            return false, ("tier should be a tier number from 1 to %d"):format(#card.tiers)
        end
    end

    return setKey(card, CARD_KEYS, key, value)
end

--- Gets one key of a card.
---@param id string The card's id.
---@param key string The key.
---@return any value
function State.GetCardKey(id, key)
    local card = State.byId[id]
    if not card or key == "tiers" then return nil end
    return Util.Copy(card[key])
end

--- Sets one key of a card's tier.
---@param id string The card's id.
---@param number integer The tier's number.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetTierKey(id, number, key, value)
    local card = State.byId[id]
    local tier = card and card.tiers[number]
    if not tier then return false, "the card or tier doesn't exist" end
    return setKey(tier, TIER_KEYS, key, value)
end

--- Gets one key of a card's tier.
---@param id string The card's id.
---@param number integer The tier's number.
---@param key string The key.
---@return any value
function State.GetTierKey(id, number, key)
    local card = State.byId[id]
    local tier = card and card.tiers[number]
    return tier and Util.Copy(tier[key])
end

--- Sets one key of a loadout slot.
---@param number integer The slot's number, 1-4.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetSlotKey(number, key, value)
    local slot = State.slots[number]
    if not slot then return false, "the slot doesn't exist" end

    -- A card sits in one slot at a time: putting it in this one takes it out of the
    -- other
    if key == "card" and value then
        for _, other in ipairs(State.slots) do
            if other ~= slot and other.card == value then
                other.card = false
            end
        end
    end

    local ok, problem = setKey(slot, SLOT_KEYS, key, value)
    if ok and key == "card" then
        NativeAbilities.Events.OnSlotCardSet(number, value)
    end

    return ok, problem
end

--- Gets one key of a loadout slot.
---@param number integer The slot's number.
---@param key string The key.
---@return any value
function State.GetSlotKey(number, key)
    local slot = State.slots[number]
    return slot and Util.Copy(slot[key])
end

--- Puts every card and slot back on the defaults: the game's cards, nothing owned,
--- no slot locked and every slot empty.
function State.Reset()
    State.cards = {}
    State.byId = {}
    for _, definition in ipairs(Cards.defaults) do
        State.AddCard(definition)
    end

    State.slots = {}
    for number, definition in ipairs(Cards.slots) do
        State.slots[number] = {
            title = Util.Copy(definition.title),
            rank = definition.rank,
            kind = definition.kind,
            locked = false,
            card = false,
            footer = false,
        }
    end

    changed()
end

--- Starts a session.
---@param remote string? The name to show for another player's loadout, which is
--- only looked at.
---@return table session
function State.Start(remote)
    State.session = {
        remote = remote,
        slot = 1,
        category = 1,
        upgradeCard = nil,
        focus = nil,
        warning = nil,
        equipping = nil,
        serials = {},
    }

    return State.session
end

--- Ends the session.
function State.Stop()
    State.session = nil
end

--- Gets a card by its id.
---@param id string|false|nil The card's id.
---@return table? card
function State.GetCard(id)
    return id and State.byId[id] or nil
end

--- Gets a card by the hash the UI reads back.
---@param hash integer The card's hash, as ability_card_ability_hash holds it.
---@return table? card
function State.GetCardByHash(hash)
    local unsigned = Util.ToUnsigned(hash)
    for _, card in ipairs(State.cards) do
        if Util.ToUnsigned(joaat(card.id)) == unsigned then return card end
    end
end

--- Finds the slot a card is in.
---@param id string The card's id.
---@return integer? slot
function State.FindSlot(id)
    for number, slot in ipairs(State.slots) do
        if slot.card == id then return number end
    end
end

--- Gets the kind of slot a card fits: the kind of its category.
---@param card table The card.
---@return string? kind "active" or "passive".
function State.GetCardKind(card)
    local category = Cards.GetCategory(card.category)
    return category and category.slot
end

--- Gets the tier a card's upgrade page offers next: the one after its tier.
---@param card table The card.
---@return integer? tier Nil when the card isn't owned or is at its last tier.
function State.GetNextTier(card)
    if not card.owned or card.tier >= #card.tiers then return nil end
    return card.tier + 1
end

--- Gets the category shown in the browser now.
---@return table category
function State.GetCategory()
    return Cards.categories[State.session.category]
end

--- Sets the browser's category to the one a slot opens on: the category of the
--- card in it, else the first category of the slot's kind.
---@param number integer The slot's number.
function State.SetCategoryForSlot(number)
    local session = State.session
    local slot = State.slots[number]
    local card = State.GetCard(slot.card)

    for index, category in ipairs(Cards.categories) do
        if card and category.id == card.category then
            session.category = index
            return
        end
    end

    for index, category in ipairs(Cards.categories) do
        if category.slot == slot.kind then
            session.category = index
            return
        end
    end
end

--- Moves the browser to the next or previous category of the same kind.
---@param step integer 1 or -1.
---@return boolean moved
function State.StepCategory(step)
    local session = State.session
    local categories = Cards.categories
    local kind = categories[session.category].slot
    local count = #categories

    local index = session.category
    for _ = 1, count do
        index = (index - 1 + step) % count + 1
        if categories[index].slot == kind then
            if index == session.category then return false end
            session.category = index
            return true
        end
    end

    return false
end

State.Reset()
