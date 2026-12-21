-- Writes the abilities app's datastore (ability_card_data) from the cards' and
-- slots' properties, through NativeLib.Bind, which writes only what changed. Each
-- property goes to the fields the game reads for it; prompts follow the properties
-- as the game's widgets do. Every card container is made once and kept: the browse
-- list is cleared and refilled with the same containers, each at its card's index,
-- as the game does

local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local State <const> = NativeAbilities.State
local Cards <const> = NativeAbilities.Cards

---@class Render
local Render = {}
NativeAbilities.Render = Render

-- The datastore's root container
local ROOT <const> = "ability_card_data"

-- The lists, and the row template each one's entries use
local LISTS <const> = {
    loadout = {
        path = ROOT .. ".ability_card_loadout_collection",
        template = "ability_loadout_card_focusable",
    },
    browse = { path = ROOT .. ".ability_card_browse_collection", template = "ability_card" },
    upgrade = {
        path = ROOT .. ".ability_card_upgrade_collection",
        template = "ability_upgrade_card_focusable_large",
    },
    icons = { path = ROOT .. ".ability_card_category_icons", template = "filter_image" },
}

-- The focus container of each page
local FOCUS <const> = {
    loadout = ROOT .. ".ability_card_loadout_focus_data",
    browse = ROOT .. ".ability_card_focus_data",
    upgrade = ROOT .. ".ability_card_upgrade_focus_data",
}

-- The tiers' numerals, as the upgrade page's titles show them
local NUMERALS <const> = { "I", "II", "III" }

-- What the cards are written for while the app is closed, as the HUD's card
-- indicators and the weapon wheel's loadout read them: the player's own loadout,
-- with the first slot selected
local CLOSED <const> = { slot = 1 }

for _, list in pairs(LISTS) do
    Bind.MarkList(list.path)
end

--- Gets a game text, with its numbered placeholders (~1~, ~2~, ...) filled.
---@param key string The game's text key.
---@param ... any The values, in placeholder order.
---@return string text
local function gameText(key, ...)
    return Text.FillNumbered(Text.ToString(Text.GetGameText(key)), ...)
end

Render.GetGameText = gameText

--- Gets the label key a text field takes: the game key of a game text, else a
--- key made for the text. The game's purchase, note and prompt fields read a
--- label key, not the text itself.
---@param text any The text; false or "" reads as none.
---@return string key "" for none.
local function getLabel(text)
    if text == false or text == nil or text == "" then return "" end

    local key = Text.GetGameTextKey(text)
    if type(key) == "string" then return key end
    return tostring(Bind.GetLabel(Text.ToString(text)))
end

--- Splits a price into what the card widgets read: whether it is cash, gold or
--- free, and its dollars, cents and gold strings.
---@param price table? { cash = dollars } or { gold = bars }.
---@return table display free, cash, gold, dollars, cents, goldValue
local function getPriceDisplay(price)
    local cash = type(price) == "table" and tonumber(price.cash) or 0
    local gold = type(price) == "table" and tonumber(price.gold) or 0
    local dollars, cents = Format.SplitMoneyTexts(cash)

    return {
        free = cash <= 0 and gold <= 0,
        cash = cash > 0,
        gold = gold > 0,
        dollars = dollars,
        cents = cents,
        -- The game keeps gold in hundredths of a bar, as its item database does
        goldValue = math.floor(gold * 100 + 0.5),
    }
end

--- Writes one field of a container.
---@param base string The container's path.
---@param field string The field's name.
---@param kind string The field's kind.
---@param value any The value.
local function set(base, field, kind, value)
    Bind.Set(base .. "." .. field, kind, value)
end

--- Gets a rank as the card widgets show it: its number and its text.
---@param rank any A number, a text or false.
---@return integer number 0 for a text or none.
---@return string text
local function getRankDisplay(rank)
    if rank == false or rank == nil then return 0, "" end
    if type(rank) == "number" then return math.floor(rank), tostring(math.floor(rank)) end
    return 0, Text.ToString(rank)
end

--- Gets the tier whose price and note a card shows: tier I while it isn't owned,
--- else the tier shown (on the upgrade page) or the next one.
---@param card table The card.
---@param tier integer? The tier an upgrade entry shows.
---@return integer? number
local function getPriceTier(card, tier)
    if not card.owned then return 1 end
    return tier or State.GetNextTier(card)
end

--- Writes an empty loadout slot's card fields.
---@param base string The container's path.
---@param slot table The slot.
local function writeEmptySlot(base, slot)
    local rankNumber, rankText = getRankDisplay(slot.rank)

    set(base, "ability_card_display", "bool", true)
    set(base, "ability_card_ability_hash", "hash", 0)
    set(base, "ability_card_is_deadeye", "bool", slot.kind == "active")
    set(base, "ability_card_texture_dictionary", "hash", Cards.back[1])
    set(base, "ability_card_texture", "hash", Cards.back[2])
    set(base, "ability_card_color", "hash", "COLOR_WHITE")
    set(base, "ability_card_title", "raw", "")
    set(base, "ability_card_description", "raw", "")
    set(base, "ability_card_owned", "bool", false)
    set(base, "ability_card_not_owned", "bool", true)
    set(base, "ability_card_locked", "bool", slot.locked)
    set(base, "ability_card_inactive", "bool", slot.locked)
    set(base, "ability_card_equipped", "bool", false)
    set(base, "ability_card_equippable", "bool", false)
    set(base, "ability_card_buyable", "bool", false)
    set(base, "ability_card_buy_affordable", "bool", false)
    set(base, "ability_card_upgrade_visible", "bool", false)
    set(base, "ability_card_upgrade_enabled", "bool", false)
    set(base, "ability_card_upgradeable", "bool", false)
    set(base, "ability_card_upgrade_affordable", "bool", false)
    set(base, "ability_card_glint_visible", "bool", false)
    set(base, "ability_card_tier", "int", 0)
    set(base, "ability_card_rank", "int", rankNumber)
    set(base, "ability_card_rank_text", "raw", rankText)
    set(base, "ability_card_current_xp", "int", 0)
    set(base, "ability_card_max_xp", "int", 0)
end

--- Checks whether the open session is a remote one, which only shows the cards.
---@return boolean
local function isRemote()
    return (State.session or CLOSED).remote ~= nil
end

--- Gets a state a card or a slot sets itself, else the one the game's rules give.
---@param record table The card or the slot.
---@param key string The key.
---@param default any The state the game's rules give.
---@return any value
local function pick(record, key, default)
    if record[key] ~= nil then return record[key] end
    return default
end

--- Writes what a card shows: its picture, color, title and description.
---@param base string The container's path.
---@param card table The card.
---@param tier integer? The tier an upgrade entry shows, 1-3.
local function writeCardFace(base, card, tier)
    local shownTier = tier or card.tier

    -- An upgrade entry shows its own tier; a tier the player hasn't reached shows the
    -- card back
    local showFace = card.owned and (tier == nil or tier <= card.tier)
    local image = showFace and card.image or Cards.back
    local color = card.color
    if not color then
        color = card.owned and Cards.colors[card.category] and Cards.colors[card.category][shownTier] or "COLOR_WHITE"
    end

    local tierEntry = card.tiers[shownTier] or card.tiers[1]

    set(base, "ability_card_display", "bool", true)
    set(base, "ability_card_ability_hash", "hash", card.id)
    set(base, "ability_card_is_deadeye", "bool", State.GetCardKind(card) == "active")
    set(base, "ability_card_texture_dictionary", "hash", image[1])
    set(base, "ability_card_texture", "hash", image[2])
    set(base, "ability_card_color", "hash", color)
    set(base, "ability_card_title", "raw", Text.ToString(card.label))
    set(base, "ability_card_description", "raw", Text.ToString(tierEntry.description))
end

--- Writes a card's ownership, lock and equip states.
---@param base string The container's path.
---@param card table The card.
local function writeCardStates(base, card)
    local session = State.session or CLOSED
    local remote = isRemote()
    local owned = card.owned
    local equipped = State.FindSlot(card.id) ~= nil
    local selected = State.slots[session.slot]
    local fitsSlot = selected ~= nil and State.GetCardKind(card) == selected.kind

    set(base, "ability_card_owned", "bool", owned)
    set(base, "ability_card_not_owned", "bool", pick(card, "notOwned", not owned and not remote))
    set(base, "ability_card_locked", "bool", card.locked)
    set(base, "ability_card_inactive", "bool", pick(card, "inactive", card.locked))
    set(base, "ability_card_equipped", "bool", pick(card, "equipped", equipped))
    set(base, "ability_card_equippable", "bool", pick(card, "equippable", owned and not equipped and fitsSlot and not remote))
end

--- Writes a card's buy and upgrade states and its price.
---@param base string The container's path.
---@param card table The card.
---@param tier integer? The tier an upgrade entry shows, 1-3.
local function writeCardPurchase(base, card, tier)
    local remote = isRemote()
    local owned = card.owned
    local nextTier = State.GetNextTier(card)
    local priceTier = getPriceTier(card, tier)
    local priceEntry = priceTier and card.tiers[priceTier]
    local price = getPriceDisplay(priceEntry and priceEntry.price)
    local affordable = not priceEntry or priceEntry.affordable ~= false
    local buyable = pick(card, "buyable", not owned and not card.locked and not remote)
    local upgradeable = pick(card, "upgradeable", not remote and owned and tier ~= nil and tier == nextTier)

    set(base, "ability_card_buyable", "bool", buyable)
    set(base, "ability_card_buyable_with_money", "bool", buyable and price.cash)
    set(base, "ability_card_buyable_with_gold", "bool", buyable and price.gold)
    set(base, "ability_card_buyable_text", "raw", card.buyText ~= nil and getLabel(card.buyText) or (price.free and "IB_REDEEM" or "IB_BUY"))
    set(base, "ability_card_buy_affordable", "bool", pick(card, "buyAffordable", buyable and affordable))

    set(base, "ability_card_upgrade_possible", "bool", pick(card, "upgradePossible", owned and nextTier ~= nil))
    set(base, "ability_card_upgrade_visible", "bool", pick(card, "upgradeVisible", owned and not remote))
    set(base, "ability_card_upgrade_enabled", "bool", pick(card, "upgradeEnabled", owned and not remote))
    set(base, "ability_card_upgrade_text", "raw", card.upgradeText ~= nil and getLabel(card.upgradeText) or "IB_UPGRADE")
    set(base, "ability_card_upgradeable", "bool", upgradeable)
    set(base, "ability_card_upgradeable_with_money", "bool", upgradeable and price.cash)
    set(base, "ability_card_upgradeable_with_gold", "bool", upgradeable and price.gold)
    set(base, "ability_card_upgrade_affordable", "bool", pick(card, "upgradeAffordable", upgradeable and tier ~= nil and card.tiers[tier].ready == true and affordable))

    set(base, "ability_card_use_money_price", "bool", not price.gold)
    set(base, "ability_card_use_gold_price", "bool", price.gold)
    set(base, "ability_card_is_affordable", "bool", pick(card, "affordable", affordable))
    set(base, "ability_card_price_dollar", "raw", price.dollars)
    set(base, "ability_card_price_cents", "raw", price.cents)
    set(base, "ability_card_price_gold", "int", price.goldValue)
end

--- Writes a card's tier, rank and progress, and its glint and pulses.
---@param base string The container's path.
---@param card table The card.
---@param tier integer? The tier an upgrade entry shows, 1-3.
local function writeCardProgress(base, card, tier)
    local remote = isRemote()
    local nextTier = State.GetNextTier(card)
    local ready = nextTier ~= nil and card.tiers[nextTier].ready
    local upgradeable = pick(card, "upgradeable", not remote and card.owned and tier ~= nil and tier == nextTier)
    local rankNumber, rankText = getRankDisplay(card.rank)

    set(base, "ability_card_tier", "int", (tier or card.tier) - 1)
    set(base, "ability_card_rank", "int", rankNumber)
    set(base, "ability_card_rank_text", "raw", rankText)
    set(base, "ability_card_current_xp", "int", math.floor(card.progress))
    set(base, "ability_card_min_xp", "int", math.floor(card.progressMin))
    set(base, "ability_card_max_xp", "int", math.floor(card.progressMax))

    set(base, "ability_card_glint_visible", "bool", pick(card, "glint", not remote and ready and (tier == nil or upgradeable)))
    set(base, "ability_card_pulse_buy", "bool", card.pulseBuy == true)
    set(base, "ability_card_pulse_select", "bool", card.pulseSelect == true)
end

--- Writes the card fields every card container shares, from the card's properties.
---@param base string The container's path.
---@param card table The card.
---@param tier integer? The tier an upgrade entry shows, 1-3.
local function writeCard(base, card, tier)
    writeCardFace(base, card, tier)
    writeCardStates(base, card)
    writeCardPurchase(base, card, tier)
    writeCardProgress(base, card, tier)
end

--- Gets the progress line a focused card shows: its own text, else "~1~/~2~ XP"
--- while it has a maximum.
---@param card table The card.
---@return string text
local function getProgressText(card)
    if card.progressText then return Text.ToString(card.progressText) end
    if card.progressMax <= card.progressMin then return "" end
    return gameText("NET_PLAYER_ABILITY_FOCUS_XP_INFO", math.floor(card.progress), math.floor(card.progressMax))
end

--- Gets the game's purchase type text of a focused card: Upgrade, or Price; a
--- free tier is a reward.
---@param card table The card.
---@param upgrade boolean Whether the card shows an upgrade's price.
---@param price table The price's display.
---@return string label
local function getPurchaseType(card, upgrade, price)
    if card.purchaseText ~= nil then return getLabel(card.purchaseText) end

    if price.free then
        return upgrade and "NET_PLAYER_ABILITY_PRICE_TYPE_UPGRADE_VOUCHER" or "SHOP_REWARD_PRICE"
    end

    return upgrade and "IB_UPGRADE" or "IB_PRICE"
end

--- Gets the game's line beside a focused card's price: Free for a free tier, XP
--- Required for an upgrade that isn't ready; the tier's note replaces it.
---@param entry table? The tier whose price shows.
---@param upgrade boolean Whether the card shows an upgrade's price.
---@param price table The price's display.
---@return string label "" for none.
local function getFocusNote(entry, upgrade, price)
    if entry and entry.note ~= nil then return getLabel(entry.note) end
    if price.free then return "IB_FREE" end
    if upgrade and not entry.ready then return "NET_PLAYER_ABILITY_ADDITIONAL_XP_REQUIRED" end

    return ""
end

--- Writes a page's focus container: the card fields and the focus card's own.
---@param page string "loadout", "browse" or "upgrade".
---@param card table? The focused card; nil clears it.
---@param tier integer? The tier focused on the upgrade page.
function Render.Focus(page, card, tier)
    local base = FOCUS[page]
    if not card then
        set(base, "ability_card_display", "bool", false)
        set(base, "ability_card_title", "raw", "")
        set(base, "ability_card_description", "raw", "")
        set(base, "ability_card_focus_info_visible", "bool", false)
        set(base, "ability_card_focus_secondary_text_visible", "bool", false)
        return
    end

    writeCard(base, card, tier)

    local remote = State.session.remote ~= nil
    local nextTier = State.GetNextTier(card)
    local priceTier = getPriceTier(card, tier)
    local entry = priceTier and card.tiers[priceTier]
    local price = getPriceDisplay(entry and entry.price)
    local upgrade = card.owned and priceTier ~= nil

    local purchaseType = getPurchaseType(card, upgrade, price)
    local note = getFocusNote(entry, upgrade, price)

    set(base, "ability_card_focus_purchase_type_text", "raw", purchaseType)
    set(base, "ability_card_focus_xp_text", "raw", getProgressText(card))
    set(base, "ability_card_focus_secondary_text_visible", "bool", note ~= "")
    set(base, "ability_card_focus_secondary_text", "raw", note)
    local infoVisible = not remote and not card.locked and (not card.owned or (priceTier ~= nil and priceTier == nextTier))
    if card.infoVisible ~= nil then
        infoVisible = card.infoVisible
    end

    set(base, "ability_card_focus_info_visible", "bool", infoVisible)

    -- The line and the cash price share a place: the line replaces the price. The
    -- upgrade page shows no line, so it keeps the price unless the tier is free
    local hidesPrice = price.free or (page ~= "upgrade" and note ~= "")
    set(base, "ability_card_use_money_price", "bool", not hidesPrice and not price.gold)
    set(base, "ability_card_use_gold_price", "bool", not hidesPrice and price.gold)
end

--- Writes the footer line, in the warning state when it says why something was
--- refused.
---@param text string? The text; nil clears it.
---@param warning boolean? Whether it is a warning.
function Render.Footer(text, warning)
    set(ROOT, "ability_card_footer_text", "raw", text or "")
    set(ROOT, "ability_card_footer_warning_state", "bool", warning == true)
end

--- Gets the footer text for a focused loadout slot: its own footer, else the
--- game's text for its state.
---@param number integer The slot's number.
---@return string text
function Render.GetSlotFooter(number)
    local session = State.session
    if session.remote then
        return gameText("NET_PLAYER_ABILITY_FOOTER_LOADOUT_REMOTE_PLAYER_MODE", session.remote)
    end

    local slot = State.slots[number]
    if slot.footer then return Text.ToString(slot.footer) end

    local active = slot.kind == "active"
    if slot.locked then
        local _, rankText = getRankDisplay(slot.rank)
        return active and gameText("NET_PLAYER_ABILITY_FOOTER_LOADOUT_SLOT_ACTIVE_LOCKED") or gameText("NET_PLAYER_ABILITY_FOOTER_LOADOUT_SLOT_PASSIVE_LOCKED", rankText)
    end

    if slot.card then
        return gameText(active and "NET_PLAYER_ABILITY_FOOTER_LOADOUT_SLOT_ACTIVE_EQUIPPED" or "NET_PLAYER_ABILITY_FOOTER_LOADOUT_SLOT_PASSIVE_EQUIPPED")
    end

    return gameText(active and "NET_PLAYER_ABILITY_FOOTER_LOADOUT_SLOT_ACTIVE_OPEN" or "NET_PLAYER_ABILITY_FOOTER_LOADOUT_SLOT_PASSIVE_OPEN")
end

--- Gets the footer text for a focused card: its own footer, else the game's text
--- for its state.
---@param card table The card.
---@return string text
function Render.GetCardFooter(card)
    local session = State.session
    if session.remote then
        return gameText("NET_PLAYER_ABILITY_FOOTER_LOADOUT_REMOTE_PLAYER_MODE", session.remote)
    end

    if card.footer then return Text.ToString(card.footer) end

    if not card.owned then
        if card.locked then
            local _, rankText = getRankDisplay(card.rank)
            return gameText("NET_PLAYER_ABILITY_FOOTER_ABILITY_CARD_BUY_LOCKED", rankText)
        end

        return gameText("NET_PLAYER_ABILITY_FOOTER_ABILITY_CARD_BUY_CASH")
    end

    local nextTier = State.GetNextTier(card)
    if nextTier and card.tiers[nextTier].ready then
        return gameText("NET_PLAYER_ABILITY_FOOTER_UPGRADE")
    end
    if State.FindSlot(card.id) then
        return gameText("NET_PLAYER_ABILITY_FOOTER_ABILITY_CARD_EQUIPPED")
    end
    return gameText("NET_PLAYER_ABILITY_FOOTER_ABILITY_CARD_UNEQUIPPED")
end

--- Gets the path of a loadout slot's container.
---@param slot integer The slot's number, 1-4.
---@return string path
local function getLoadoutPath(slot)
    return ("%s.Loadout_Ability_Card_Root_%d"):format(ROOT, slot - 1)
end

--- Gets the path of a card's container in the browser.
---@param index integer The card's container index, from 0.
---@return string path
local function getCardPath(index)
    return ("%s.Ability_Card_Root_%d"):format(ROOT, index)
end

--- Gets the path of an upgrade page entry.
---@param tier integer The tier, 1-3.
---@return string path
local function getUpgradePath(tier)
    return ("%s.Upgrade_Ability_Card_Root_%d"):format(ROOT, tier - 1)
end

--- Gets the Buy Upgrade prompt's state on every upgrade page entry, as last
--- written, to tell when it changed.
---@return string state
local function getUpgradePrompts()
    local states = {}
    for tier = 1, Cards.MAX_TIERS do
        local path = getUpgradePath(tier)
        states[tier] = ("%s/%s"):format(tostring(Bind.fields[path .. ".ability_card_upgradeable"]), tostring(Bind.fields[path .. ".ability_card_upgrade_affordable"]))
    end

    return table.concat(states, ",")
end

--- Makes the containers and lists that stay for the app's whole life, the first
--- time.
local function build()
    if Render.built then return end
    Render.built = true

    Bind.GetContainer(ROOT)
    for _, list in pairs(LISTS) do
        Bind.ClearList(list.path)
    end

    for slot = 1, #Cards.slots do
        local path = getLoadoutPath(slot)
        Bind.GetContainer(path)
        set(path, "ability_card_loadout_index", "int", slot - 1)
        Bind.Insert(LISTS.loadout.path, path, LISTS.loadout.template, slot - 1)
    end

    for tier = 1, Cards.MAX_TIERS do
        local path = getUpgradePath(tier)
        Bind.GetContainer(path)
        set(path, "ability_card_upgrade_tier_index", "int", tier - 1)
        set(path, "ability_card_upgrade_tier_title", "raw", gameText("MP_PLAYER_CARD_TIER_DISPLAY_CONTAINER", NUMERALS[tier]))
        Bind.Insert(LISTS.upgrade.path, path, LISTS.upgrade.template, tier - 1)
    end

    for index, category in ipairs(Cards.categories) do
        if category.icon then
            local path = ("%s.Ability_Card_Category_Filter_%d"):format(ROOT, index)
            Bind.GetContainer(path)
            set(path, "dynamic_list_item_main_img_texture_dic", "hash", "MENU_TEXTURES")
            set(path, "dynamic_list_item_main_img_texture", "hash", category.icon)
            Bind.Insert(LISTS.icons.path, path, LISTS.icons.template, index)
        end
    end

    for index = 0, Cards.MAX_CARDS - 1 do
        Bind.GetContainer(getCardPath(index))
    end
end

--- Writes the page-wide fields.
local function writeRoot()
    local session = State.session
    local category = State.GetCategory()

    set(ROOT, "hudAbilityCardsVisible", "bool", true)
    set(ROOT, "allowMenuAccess", "bool", true)
    set(ROOT, "ability_card_loadout_back_enabled", "bool", true)
    set(ROOT, "ability_card_browse_back_enabled", "bool", true)
    set(ROOT, "ability_card_loadout_back_pulse", "bool", false)
    set(ROOT, "ability_card_browse_back_pulse", "bool", false)
    set(ROOT, "ability_card_primary_title", "raw", Text.ToString(category.title))
    set(ROOT, "ability_card_filter_display", "bool", category.slot == "passive")
    set(ROOT, "ability_card_loadout_initial_index", "int", session.slot - 1)
end

--- Writes the loadout's four slots.
function Render.Loadout()
    local remote = State.session ~= nil and State.session.remote ~= nil

    for number, slot in ipairs(State.slots) do
        local path = getLoadoutPath(number)
        local card = State.GetCard(slot.card)
        local _, rankText = getRankDisplay(slot.rank)

        if card then
            writeCard(path, card)
        else
            writeEmptySlot(path, slot)
        end

        set(path, "ability_card_loadout_slot_title", "raw", Text.ToString(slot.title))
        set(path, "ability_card_loadout_selectable_visible", "bool", pick(slot, "selectableVisible", not slot.locked and not remote))
        set(path, "ability_card_loadout_selectable_enabled", "bool", pick(slot, "selectableEnabled", not slot.locked and not remote))
        set(path, "ability_card_loadout_removable_visible", "bool", pick(slot, "removableVisible", card ~= nil and not remote))
        set(path, "ability_card_loadout_removable_enabled", "bool", pick(slot, "removableEnabled", card ~= nil and not remote))
        set(path, "ability_card_loadout_unlocked", "bool", not slot.locked)
        set(path, "ability_card_loadout_rank_text", "raw", rankText)
        set(path, "ability_card_active", "bool", slot.active == true)
        set(path, "ability_card_highlight_opacity", "int", math.floor(tonumber(slot.highlight) or 0))
    end
end

--- Writes the browser: the category's icons and its cards. Each card keeps its own
--- container, but goes into the list at its place among the category's cards, as
--- the list's focus (ability_card_selection_initial_index) counts them from 0.
function Render.Browse()
    local session = State.session
    local category = State.GetCategory()

    for index, entry in ipairs(Cards.categories) do
        if entry.icon then
            set(("%s.Ability_Card_Category_Filter_%d"):format(ROOT, index), "dynamic_list_item_main_img_enabled", "bool", index == session.category or category.slot ~= "passive")
        end
    end

    Bind.ClearList(LISTS.browse.path)

    local focusIndex
    local position = 0
    local equipped = State.slots[session.slot].card
    for _, card in ipairs(State.cards) do
        if card.category == category.id then
            local path = getCardPath(card.index)
            writeCard(path, card)
            Bind.Insert(LISTS.browse.path, path, LISTS.browse.template, position)

            if focusIndex == nil or card.id == equipped then
                focusIndex = position
            end

            position = position + 1
        end
    end

    set(ROOT, "ability_card_selection_initial_index", "int", focusIndex or 0)
end

--- Writes the upgrade page's three tiers of the session's upgrade card.
function Render.Upgrades()
    local card = State.GetCard(State.session.upgradeCard)
    if not card then return end

    local before = getUpgradePrompts()
    for tier = 1, Cards.MAX_TIERS do
        local path = getUpgradePath(tier)
        if card.tiers[tier] then
            writeCard(path, card, tier)
        else
            set(path, "ability_card_display", "bool", false)
        end
    end

    -- The Buy Upgrade prompt reads its state only when its entry is inserted, so a
    -- changed prompt inserts the entries again, as the browser's are on each refresh
    if getUpgradePrompts() ~= before then
        Bind.ClearList(LISTS.upgrade.path)
        for tier = 1, Cards.MAX_TIERS do
            Bind.Insert(LISTS.upgrade.path, getUpgradePath(tier), LISTS.upgrade.template, tier - 1)
        end
    end
end

--- Writes what shows outside the app: the HUD's card indicators and the weapon
--- wheel's loadout, which read the loadout's containers, and the fields that show
--- them. The resource writes these when it starts and whenever a card or slot
--- changes while the app is closed, so they show before the app first opens.
function Render.Hud()
    build()
    set(ROOT, "hudAbilityCardsVisible", "bool", true)
    set(ROOT, "allowMenuAccess", "bool", true)
    Render.Loadout()
end

--- Writes everything the pages show.
function Render.All()
    build()
    writeRoot()
    Render.Loadout()
    Render.Browse()
    Render.Upgrades()
end

--- Hides the HUD's card indicators and empties the weapon wheel's loadout, then
--- removes the datastore, which doesn't exist until the resource writes it.
function Render.Clear()
    if Render.built then
        for slot = 1, #Cards.slots do
            local path = getLoadoutPath(slot)
            set(path, "ability_card_equipped", "bool", false)
            set(path, "ability_card_display", "bool", false)
        end

        set(ROOT, "hudAbilityCardsVisible", "bool", false)
        set(ROOT, "allowMenuAccess", "bool", false)
        for _, list in pairs(LISTS) do
            Bind.ClearList(list.path)
        end
    end

    Bind.Remove(ROOT)
    Render.built = false
end

--- Forgets the containers, as when the app's datastore is gone after a restart.
function Render.Reset()
    Render.built = false
    Bind.ForgetAll()
end
