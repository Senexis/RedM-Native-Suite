-- Writes the role progression app's datastore (role_progression_data) from the
-- roles and the properties resources set on them, through NativeLib.Bind, which
-- writes only what changed: the role cards, and the role's page with its five
-- ranks, its kit and the focused item's details. The containers are made once and
-- kept: a list changes by clearing it and inserting the same containers again,
-- written for what it shows now

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local State <const> = NativeRoles.State
local Styles <const> = NativeRoles.Styles
local Texts <const> = NativeRoles.Texts

---@class Render
---@field cards table[] The role cards' containers, by position.
---@field ranks table[] The rank containers, by column.
---@field kits table[] The kit item containers, by position.
---@field byHandle table<integer, table> Every container, by its unsigned handle.
---@field kit table[] The kit items the tab shows.
---@field built boolean? Whether the containers that stay are made.
---@field cardKey string? The role ids the card list was filled with.
---@field pageKey string? The role, tab and kit items the page was filled with.
local Render = {
    cards = {},
    ranks = {},
    kits = {},
    byHandle = {},
    kit = {},
}
NativeRoles.Render = Render

-- The datastore's containers and lists, and the alias each list's entries use
local ROOT <const> = "role_progression_data"
local SELECT <const> = ROOT .. ".roleSelectPage"
local PAGE <const> = ROOT .. ".currentRolePage"
local CARDS <const> = { path = SELECT .. ".RoleCardList", alias = "role_card_entry" }
local RANKS <const> = { path = PAGE .. ".rank_reward_list", alias = "rank_reward_entry" }
local KITS <const> = { path = PAGE .. ".rank_kit_list", alias = "rank_kit_entry" }

-- The UI event channel the app's prompts send on, and the hashes they send
local CHANNEL <const> = "ui_event_channel_role_progression"
Render.EVENTS = {
    card = "RP_UI_EVENT_ROLE_CARD",
    unlock = "RP_UI_EVENT_ROLE_CARD_UNLOCK_ROLE",
    rank = "RP_UI_EVENT_RANK_ITEM",
    kit = "RP_UI_EVENT_KIT_INVENTORY_ITEM",
    tokens = "RP_UI_EVENT_SELECT_UNLOCK_INVENTORY_ITEM_VIA_TOKEN",
}

-- The ranks the ruler above the ranks shows: the one before the tab's first, and
-- its five
local RULER_SLOTS <const> = State.TAB_SIZE + 1

for _, list in ipairs({ CARDS, RANKS, KITS }) do
    Bind.MarkList(list.path)
end

-- The focused item's large picture behind the role's page
Render.image = NativeLib.LargeImage.New(PAGE)

--- Writes one field of a container.
---@param base string The container's path.
---@param field string The field's name.
---@param kind string The field's kind.
---@param value any The value.
local function set(base, field, kind, value)
    Bind.Set(base .. "." .. field, kind, value)
end

--- Writes a picture's two fields: its dictionary and texture, as hashes, as the
--- game's script writes them.
---@param base string The container's path.
---@param dictField string The dictionary's field.
---@param nameField string The texture's field.
---@param image table? { dictionary, texture }; nil clears both.
local function setImage(base, dictField, nameField, image)
    set(base, dictField, "hash", image and image[1] or 0)
    set(base, nameField, "hash", image and image[2] or 0)
end

--- Gets a field's value: the entry's own key, else what the game's rules work out.
---@param entry table The role, rank or kit item.
---@param key string The key.
---@param default any What the rules work out.
---@return any value
local function pick(entry, key, default)
    if entry[key] ~= nil then return entry[key] end
    return default
end

--- Gets one of a role's pictures: its own, else its style's.
---@param role table The role.
---@param name string "image" or "badge".
---@return table? image { dictionary, texture }
function Render.GetImage(role, name)
    if role[name] then return role[name] end

    local style = Styles.Get(role.style or nil)
    return style and style[name] or nil
end

--- Makes a container the first time, and keeps it by its handle.
---@param pool table[] The containers of its kind.
---@param index integer Its position in the pool.
---@param path string Its path.
---@param slot table What it is: kind and its position.
---@return table slot
local function getSlot(pool, index, path, slot)
    if pool[index] then return pool[index] end

    slot.path = path
    pool[index] = slot
    Render.byHandle[Util.ToUnsigned(Bind.GetContainer(path))] = slot
    set(path, "dynamic_list_item_event_channel_hash", "hash", CHANNEL)
    return slot
end

--- Makes the containers that stay for the app's whole life, the first time.
local function build()
    if Render.built then return end
    Render.built = true

    Bind.GetContainer(ROOT)
    Bind.GetContainer(SELECT)
    Bind.GetContainer(PAGE)
    Render.cards = {}
    Render.ranks = {}
    Render.kits = {}
    Render.byHandle = {}
    for column = 1, State.TAB_SIZE do
        getSlot(Render.ranks, column, ("%s.rank_item_%d"):format(PAGE, column), {
            kind = "rank",
            column = column,
        })
    end
end

--- Gets the container a UI event's datastore is.
---@param datastore integer The event's datastore.
---@return table? slot kind ("card", "rank" or "kit") and its position.
function Render.FindSlot(datastore)
    return Render.byHandle[Util.ToUnsigned(datastore)]
end

--- Gets the role a card shows.
---@param slot table The card's container.
---@return table? role
function Render.GetCardRole(slot)
    return State.roles and State.roles[slot.index] or nil
end

--- Gets the role the role's page shows.
---@return table? role
function Render.GetPageRole()
    local session = State.session
    return State.Get(session and session.role)
end

--- Gets what a rank or kit container shows on the role's page now.
---@param slot table The container.
---@return table? entry The rank or the kit item.
---@return integer rank The rank's number, or the item's rank.
function Render.GetEntry(slot)
    local role = Render.GetPageRole()
    if slot.kind == "kit" then
        local item = Render.kit[slot.index]
        return item, item and item.rank or 0
    end

    local rank = State.GetFirstRank(State.session.tab) + slot.column - 1
    return role and role.ranks[rank], rank
end

--- Checks whether a rank shows a reward: it has a name or an icon.
---@param rank table? The rank.
---@return boolean
local function hasReward(rank)
    return rank ~= nil and (rank.label ~= false or rank.icon ~= false)
end

-- ===================================================================
-- The role cards
-- ===================================================================

--- Gets the text a card's unlock prompt shows: its own, else made from its price
--- ("" without one).
---@param role table The role.
---@return string text
local function getUnlockText(role)
    if role.unlockText then return Text.ToString(role.unlockText) end

    local price = role.unlockPrice
    if not price then return "" end
    if price.gold then
        return Texts.Fill(Text.GetGameText("RP_PROMPT_UNLOCK_ROLE"), NativeLib.Format.Number(price.gold, price.gold % 1 == 0 and 0 or 2))
    end
    if Texts.IsFree(price) then return Texts.Get("prompts.unlockFree") end
    return Texts.Get("prompts.unlock", { price = Texts.GetPrice(price) })
end

--- Gets a role's tooltip: its own, else its style's, else the game's.
---@param role table The role.
---@return any text
local function getTooltip(role)
    return Texts.GetRoleText(role, "tooltip") or Text.GetGameText("RP_RS_TRADER_TOOLTIP")
end

--- Writes one role card.
---@param slot table The card's container.
---@param role table The role.
local function writeCard(slot, role)
    local path = slot.path
    local value, max = Util.GetProgress(role)
    local locked = role.locked

    setImage(path, "textureTxd", "textureName", Render.GetImage(role, "image"))
    setImage(path, "levelTextureTxd", "levelTextureName", Render.GetImage(role, "badge"))
    set(path, "label", "label", Bind.GetLabel(Texts.GetName(role)))
    set(path, "description", "label", Bind.GetLabel(Texts.GetRoleText(role, "description")))
    set(path, "level", "raw", Text.ToString(pick(role, "levelText", tostring(role.rank))))
    set(path, "levelName", "label", Bind.GetLabel(Texts.GetTier(role, State.GetTab(role.rank))))
    set(path, "levelXPText", "raw", Texts.GetCardProgress(role))
    set(path, "levelXPValue", "int", value)
    set(path, "levelXPMax", "int", max)
    set(path, "locked", "bool", locked)
    set(path, "new", "bool", role.new)
    set(path, "toolTipText", "hash", Bind.GetLabel(locked and Render.GetLockedHint(role) or getTooltip(role)))

    local canUnlock = locked and role.unlockPrice ~= false
    local unlockVisible = pick(role, "unlockVisible", canUnlock)
    set(path, "prompt_option_held_visible", "bool", unlockVisible)
    set(path, "prompt_option_held_enabled", "bool", pick(role, "unlockEnabled", canUnlock))
    set(path, "prompt_option_held_raw_text", "raw", unlockVisible and getUnlockText(role) or "")
    set(path, "prompt_option_held_ui_event", "hash", Render.EVENTS.unlock)
    set(path, "role_submenu_visible", "bool", pick(role, "submenuVisible", false))
    set(path, "role_submenu_enabled", "bool", pick(role, "submenuEnabled", false))
    set(path, "dynamic_list_item_enabled", "bool", pick(role, "enabled", true))
    set(path, "dynamic_list_item_select_hash", "hash", Render.EVENTS.card)
end

--- Gets the tooltip of a locked role's card: its own, else the resource's.
---@param role table The role.
---@return any text
function Render.GetLockedHint(role)
    if role.lockedTooltip then return role.lockedTooltip end
    return Texts.Get("card.locked", { name = Texts.GetName(role) })
end

--- Writes the role cards: inserted again when the roles changed, else written in
--- place.
function Render.Cards()
    build()
    local ids = {}
    for index, role in ipairs(State.roles) do
        ids[index] = role.id
    end

    local key = table.concat(ids, "\0")
    local refill = key ~= Render.cardKey
    Render.cardKey = key
    if refill then
        Bind.ClearList(CARDS.path)
    end

    for index, role in ipairs(State.roles) do
        local slot = getSlot(Render.cards, index, ("%s.role_card_%d"):format(SELECT, index), {
            kind = "card",
            index = index,
        })
        writeCard(slot, role)
        if refill then
            Bind.Insert(CARDS.path, slot.path, CARDS.alias, index - 1)
        end
    end
end

--- Writes the tooltip of the focused card. A refusal the session holds shows
--- instead, in red.
---@param slot table? The card's container.
function Render.FocusCard(slot)
    local role = slot and Render.GetCardRole(slot)
    local session = State.session
    local warning = session and session.warning
    if not role then
        set(ROOT, "tooltip_raw_text", "raw", warning and Text.ToErrorText(warning) or "")
        set(ROOT, "tooltip_lock_visible", "bool", false)
        return
    end

    local tooltip = role.locked and Render.GetLockedHint(role) or getTooltip(role)
    set(ROOT, "tooltip_raw_text", "raw", warning and Text.ToErrorText(warning) or Text.ToString(tooltip))
    set(ROOT, "tooltip_lock_visible", "bool", pick(role, "lockVisible", role.locked) and not warning)
end

-- ===================================================================
-- The role's page
-- ===================================================================

--- Writes one rank container: its meter, its reward's icon, and whether it is
--- complete and given. A rank with no reward shows neither the lock nor the tick.
---@param slot table The rank's container.
local function writeRank(slot)
    local rank = Render.GetEntry(slot)
    local value, max = Util.GetProgress(rank)
    local path = slot.path
    local reward = hasReward(rank)

    set(path, "xpMax", "int", max)
    set(path, "xpValue", "int", value)
    setImage(path, "textureTxd", "textureName", rank.icon or nil)
    -- The tile draws its lock while not unlocked
    set(path, "unlocked", "bool", pick(rank, "unlocked", not reward or rank.status == "complete"))
    set(path, "owned", "bool", reward and rank.given)
    set(path, "dynamic_list_item_enabled", "bool", pick(rank, "enabled", true))
    set(path, "dynamic_list_item_select_hash", "hash", Render.EVENTS.rank)
    set(path, "dynamic_list_item_prompt_visible", "bool", pick(rank, "promptVisible", false))
    set(path, "dynamic_list_item_prompt_enabled", "bool", pick(rank, "promptEnabled", false))
end

--- Gets the text of a kit item's accept prompt: claim when free, else buy with its
--- price.
---@param item table The item.
---@return string text
local function getTakeText(item)
    if item.takeText then return Text.ToString(item.takeText) end
    if not item.price or Texts.IsFree(item.price) then return Texts.Get("prompts.claim") end
    return Texts.Get("prompts.buy", { price = Texts.GetPrice(item.price) })
end

--- Writes one kit item container: its icon, its token badge and its two prompts.
---@param slot table The item's container.
local function writeKit(slot)
    local item = Render.GetEntry(slot)
    local path = slot.path
    local owned = item.owned
    local unlocked = item.unlocked
    local byPrice = item.price ~= false
    local byTokens = item.tokens ~= false
    local open = unlocked and not owned
    local tokenPromptText = byTokens and Texts.Fill(Text.GetGameText("RP_INPUT_UNLOCK"), item.tokens) or ""

    setImage(path, "textureTxd", "textureName", item.icon or nil)
    set(path, "unlocked", "bool", unlocked)
    set(path, "owned", "bool", owned)
    set(path, "item_token_count", "raw", Text.ToString(pick(item, "tokenText", byTokens and tostring(item.tokens) or "")))
    -- A locked item shows only its lock, which the token badge would cover
    set(path, "item_token_visible", "bool", pick(item, "tokenVisible", byTokens and open))
    set(path, "item_token_enabled", "bool", pick(item, "tokenEnabled", byTokens and open))
    set(path, "dynamic_list_item_enabled", "bool", pick(item, "enabled", true))
    set(path, "dynamic_list_item_select_hash", "hash", Render.EVENTS.kit)
    set(path, "dynamic_list_item_prompt_text", "label", Bind.GetLabel(getTakeText(item)))
    set(path, "dynamic_list_item_prompt_visible", "bool", pick(item, "takeVisible", open and byPrice))
    set(path, "dynamic_list_item_prompt_enabled", "bool", pick(item, "takeEnabled", open and byPrice))
    set(path, "dynamic_list_item_prompt_option_raw_text", "raw", Text.ToString(pick(item, "tokenPromptText", tokenPromptText)))
    set(path, "dynamic_list_item_prompt_option_visible", "bool", pick(item, "tokenPromptVisible", open and byTokens))
    set(path, "dynamic_list_item_prompt_option_enabled", "bool", pick(item, "tokenPromptEnabled", open and byTokens))
    set(path, "dynamic_list_item_prompt_option_select_hash", "hash", Render.EVENTS.tokens)
end

--- Writes the page-wide fields: the title, the tab, the ruler, the kit's heading
--- and the total line.
local function writePage()
    local role = Render.GetPageRole()
    local tab = State.session.tab
    local rank = role.rank
    local name = Texts.GetName(role)

    local title = pick(role, "title", Texts.Get("page.title", { name = name, rank = rank }))
    set(PAGE, "roleName", "raw", Text.ToString(title))
    set(PAGE, "roleGoogleName", "raw", name)
    set(PAGE, "tabCount", "int", State.GetTabCount(role))
    set(PAGE, "tabName", "raw", Text.ToString(pick(role, "tabText", Texts.GetTier(role, tab))))
    set(PAGE, "rank_kit_label", "label", Bind.GetLabel(Texts.GetKit(role, tab)))
    set(PAGE, "are_textures_loading", "bool", false)

    local first = State.GetFirstRank(tab)
    for index = 0, RULER_SLOTS - 1 do
        local slotRank = first - 1 + index
        set(PAGE, ("rank_slot_%d"):format(index), "raw", tostring(slotRank))
        set(PAGE, ("rank_slot_%d_enabled"):format(index), "bool", slotRank <= rank)
    end

    set(PAGE, "rank_total_xp_text", "raw", role.totalText and Text.ToString(role.totalText) or "")
    set(PAGE, "rank_total_xp_visible", "bool", pick(role, "totalVisible", role.totalText ~= false))
    set(PAGE, "rank_total_xp_enabled", "bool", pick(role, "totalEnabled", false))
end

--- Fills both lists of the role's page again, for the tab it shows. The UI keeps
--- what it was given for a row, so the rows go in again rather than being written
--- in place.
local function fillPage()
    local role = Render.GetPageRole()
    Render.kit = State.GetTabKit(role, State.session.tab)

    Bind.ClearList(RANKS.path)
    for _, slot in ipairs(Render.ranks) do
        writeRank(slot)
        Bind.Insert(RANKS.path, slot.path, RANKS.alias, slot.column - 1)
    end

    Bind.ClearList(KITS.path)
    for index = 1, #Render.kit do
        local slot = getSlot(Render.kits, index, ("%s.kit_item_%d"):format(PAGE, index), {
            kind = "kit",
            index = index,
        })
        writeKit(slot)
        Bind.Insert(KITS.path, slot.path, KITS.alias, index - 1)
    end
end

--- Gets the key of what the role's page lists: the role, the tab and the kit
--- items on it, so a change to any of them fills the lists again.
---@param role table The role.
---@param tab integer The tab.
---@return string key
local function getPageKey(role, tab)
    local parts = { role.id, tostring(tab) }
    for _, item in ipairs(State.GetTabKit(role, tab)) do
        parts[#parts + 1] = item.id
    end

    return table.concat(parts, "\0")
end

--- Writes the role's page in place, as after a property changed.
local function writeRolePage()
    for _, slot in ipairs(Render.ranks) do
        writeRank(slot)
    end

    for index = 1, #Render.kit do
        writeKit(Render.kits[index])
    end

    writePage()
end

--- Shows a role on the role's page, on a tab with a rank focused: by default the
--- tab of the next rank to reach.
---@param roleId string The role's id.
---@param tab integer? The tab, from 1.
---@param column integer? The rank to focus, 1-5.
function Render.ShowRole(roleId, tab, column)
    local session = State.session
    local role = State.Get(roleId)
    if not session or not role then return end

    build()
    if not tab then
        local nextRank = math.min(role.rank + 1, State.GetRankCount(role))
        tab = State.GetTab(nextRank)
        column = (nextRank - 1) % State.TAB_SIZE + 1
    end

    session.role = roleId
    session.tab = Util.Clamp(tab, 1, State.GetTabCount(role))
    session.focus = nil
    session.warning = nil
    Bind.ForceSet(PAGE .. ".tabIndex", "int", session.tab - 1)
    Bind.ForceSet(PAGE .. ".startRank", "int", Util.Clamp(column or 1, 1, State.TAB_SIZE) - 1)
    Render.pageKey = getPageKey(role, session.tab)
    fillPage()
    writePage()
    Render.Focus(nil)
end

--- Reads the tab the UI's tab bar moved to.
---@return integer tab From 1.
function Render.ReadTab()
    return Bind.ReadInt(PAGE .. ".tabIndex") + 1
end

--- Writes the line of a focused rank, or clears it.
---@param entry table? The rank.
---@param number integer? The rank's number.
local function writeRankLine(entry, number)
    if not entry then
        set(PAGE, "rank_xp_visible", "bool", false)
        return
    end

    set(PAGE, "rank_xp_text", "raw", Texts.GetRankLine(entry, number))
    set(PAGE, "rank_xp_visible", "bool", pick(entry, "lineVisible", true))
    set(PAGE, "rank_xp_enabled", "bool", pick(entry, "lineEnabled", entry.status ~= "locked"))
end

--- Gets the tooltip of a focused rank: its own, else the resource's for what it
--- shows (no reward, not reached, the role locked, given or not), and whether it
--- shows the lock.
---@param role table The role.
---@param entry table The rank.
---@param number integer The rank's number.
---@return string tooltip
---@return boolean lock
local function getRankTooltip(role, entry, number)
    local reached = entry.status == "complete"
    if entry.tooltip then return Text.ToString(entry.tooltip), hasReward(entry) and not reached end

    local name = Texts.GetName(role)
    if not hasReward(entry) then return Texts.Get("page.progress"), false end
    if role.locked then return Texts.Get("page.roleLocked", { name = name }), true end
    if not reached then return Texts.Get("page.locked", { name = name, rank = number }), true end
    return Texts.Get(entry.given and "page.given" or "page.notGiven"), false
end

--- Gets the tooltip of a focused kit item: owned, else its own, else the
--- resource's for what it shows (locked, the role locked, tokens only, free or its
--- price), and whether it shows the lock.
---@param role table The role.
---@param item table The item.
---@return string tooltip
---@return boolean lock
local function getItemTooltip(role, item)
    if item.owned then return Text.ToString(Text.GetGameText("RP_RP_ITEM_OWNED_TOOLTIP")), false end

    local lock = not item.unlocked
    if item.tooltip then return Text.ToString(item.tooltip), lock end

    local name = Texts.GetName(role)
    if lock and role.locked then return Texts.Get("page.roleLocked", { name = name }), true end
    if lock then return Texts.Get("page.locked", { name = name, rank = item.rank }), true end

    if not item.price then
        return Text.ToString(Text.GetGameText("RP_RP_UNLOCK_WITH_TOKEN")), false
    end
    if Texts.IsFree(item.price) then return Texts.Get("page.claimable"), false end
    return Texts.Get("page.buyable", { price = Texts.GetPrice(item.price) }), false
end

--- Drops the markup from a text for the role page's tooltip, which isn't rich
--- text: markup shows as text there, and the field's width leaves it out.
---@param text string
---@return string text
local function toPlainText(text)
    return (text:gsub("~[^~]*~", ""))
end

--- Writes the focused rank or kit item's details: its name, description, tooltip,
--- retail line, the rank's XP line and the large picture. A refusal the session
--- holds shows as the tooltip, uncolored, as the page's tooltip takes no color.
---@param slot table? The focused container; nil clears the details.
function Render.Focus(slot)
    local session = State.session
    if not session or not session.role then return end

    if not slot or slot.kind == "card" then
        set(PAGE, "label", "raw", "")
        set(PAGE, "description", "label", 0)
        set(PAGE, "retail_price", "raw", "")
        local warning = session.warning
        set(ROOT, "tooltip_raw_text", "raw", toPlainText(warning or Texts.Get("page.progress")))
        set(ROOT, "tooltip_lock_visible", "bool", false)
        writeRankLine(nil)
        Render.image:Show(nil)
        return
    end

    local role = Render.GetPageRole()
    local entry, rank = Render.GetEntry(slot)
    if not entry then return end

    local tooltip, lock
    if slot.kind == "kit" then
        tooltip, lock = getItemTooltip(role, entry)
    else
        tooltip, lock = getRankTooltip(role, entry, rank)
    end

    local warning = session.warning
    set(PAGE, "label", "raw", entry.label and Text.ToString(entry.label) or "")
    set(PAGE, "description", "label", entry.description and Bind.GetLabel(entry.description) or 0)
    set(PAGE, "retail_price", "raw", Text.ToString(pick(entry, "retailText", Texts.GetRetail(entry))))
    set(ROOT, "tooltip_raw_text", "raw", toPlainText(warning or tooltip))
    set(ROOT, "tooltip_lock_visible", "bool", pick(entry, "lockVisible", lock) and not warning)
    writeRankLine(role.ranks[rank], rank)
    Render.image:Show(entry.image or nil)
end

--- Adds an image's texture dictionary to a set.
---@param dicts table<string, true> The dictionaries.
---@param image table? { dictionary, texture }; nil adds nothing.
local function addDictionary(dicts, image)
    if image then
        dicts[image[1]] = true
    end
end

--- Asks for every texture dictionary the screens show: the cards' pictures and the
--- icons.
---@return table<string, true> dicts
function Render.RequestImages()
    local dicts = {}
    for _, role in ipairs(State.roles) do
        addDictionary(dicts, Render.GetImage(role, "image"))
        addDictionary(dicts, Render.GetImage(role, "badge"))

        for _, rank in ipairs(role.ranks) do
            addDictionary(dicts, rank.icon)
        end

        for _, item in ipairs(role.kit) do
            addDictionary(dicts, item.icon)
        end
    end

    for dict in pairs(dicts) do
        Bind.IsDictReady(dict)
    end

    return dicts
end

--- Writes everything the screens show: the cards, and the role's page while one
--- shows.
function Render.All()
    State.dirty = false
    Render.Cards()
    local session = State.session
    if not session then return end

    local role = Render.GetPageRole()
    if not role then
        if session.role then
            session.role = nil
            Render.image:Show(nil)
        end

        Render.FocusCard(session.focus)
        return
    end

    local key = getPageKey(role, session.tab)
    if Render.pageKey ~= key then
        Render.pageKey = key
        fillPage()
        writePage()
    else
        writeRolePage()
    end

    if session.focus and session.focus.kind == "card" then
        Render.FocusCard(session.focus)
    else
        Render.Focus(session.focus)
    end
end

--- Forgets the containers, as when the app's datastore is gone, or makes the lists
--- go in again after the roles changed.
---@param keep boolean? Keeps the containers and only fills the lists again.
function Render.Reset(keep)
    Render.cardKey = nil
    Render.pageKey = nil
    if keep then return end

    Render.built = false
    Bind.ForgetAll()
end
