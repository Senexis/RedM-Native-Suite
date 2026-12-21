-- Writes the rewards app's datastore (season_rewards_data) and the pause menu's
-- Progress tile (mpProgress) from the properties resources set, through
-- NativeLib.Bind, which writes only what changed. Each field the game's UI reads
-- comes from one property. The page's fifteen reward containers are made once and
-- kept: a page change clears both lists and inserts the same containers again,
-- written for the new ranks. A row's prompt reads its fields only when the row is
-- inserted, so a list whose prompts changed is inserted again too

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local State <const> = NativeRewards.State
local Texts <const> = NativeRewards.Texts

---@class Render
---@field slots table[] The reward containers: path, track, index, column, vipSlot,
--- and inserted, the prompt fields its row went in with.
---@field byHandle table<integer, table> The reward containers, by their unsigned
--- handle.
local Render = {
    slots = {},
    byHandle = {},
}
NativeRewards.Render = Render

-- The datastore's containers and lists, and the row template each list's entries
-- use
local ROOT <const> = "season_rewards_data"
local PROGRESS <const> = ROOT .. ".progressPage"
local LISTS <const> = {
    free = { path = PROGRESS .. ".rank_list", template = "rank_entry" },
    vip = { path = PROGRESS .. ".vip_list", template = "vip_entry" },
}
local TILE <const> = "mpProgress"

-- The UI event channel the rewards' prompts send on, and the hashes they send
local CHANNEL <const> = "ui_event_channel_rewards"
Render.PROMPTS = {
    buyVip = { free = "SR_UI_EVENT_SCREEN_VIP_PURCHASE", vip = "SR_UI_EVENT_SCREEN_VIP_PURCHASE" },
    claim = { free = "SR_UI_EVENT_RANK_ITEM", vip = "SR_UI_EVENT_VIP_ITEM" },
    skip = { free = "SR_UI_EVENT_RANK_ITEM_RANK_SKIP", vip = "SR_UI_EVENT_VIP_ITEM_RANK_SKIP" },
}

-- The link a VIP reward's buyVip prompt follows to the purchase page
local PURCHASE_LINK <const> = "to_vip_pass_purchase"

-- The VIP pages, in the order of the game's infoScreenPage values (0-2)
Render.PAGES = { "purchase", "welcome", "info" }

-- The ranks the ruler above the rewards shows: the one before the page's first,
-- and its five
local RULER_SLOTS <const> = State.COLUMNS + 1

for _, list in pairs(LISTS) do
    Bind.MarkList(list.path)
end

-- The focused reward's large picture behind the season page
Render.image = NativeLib.LargeImage.New(PROGRESS)

--- Writes one field of a container.
---@param base string The container's path.
---@param field string The field's name.
---@param kind string The field's kind.
---@param value any The value.
local function set(base, field, kind, value)
    Bind.Set(base .. "." .. field, kind, value)
end

--- Makes the containers and lists that stay for the app's whole life, the first
--- time.
local function build()
    if Render.built then return end
    Render.built = true

    Bind.GetContainer(ROOT)
    Bind.GetContainer(PROGRESS)
    Render.slots = {}
    Render.byHandle = {}

    for track, list in pairs(LISTS) do
        Bind.ClearList(list.path)

        local count = track == "free" and State.COLUMNS or State.COLUMNS * State.VIP_SLOTS
        for index = 1, count do
            local path = ("%s.%s_item_%d"):format(PROGRESS, track, index)
            local slot = {
                path = path,
                track = track,
                index = index,
                column = (index - 1) % State.COLUMNS + 1,
                vipSlot = (index - 1) // State.COLUMNS + 1,
            }

            Render.slots[#Render.slots + 1] = slot
            Render.byHandle[Util.ToUnsigned(Bind.GetContainer(path))] = slot
            set(path, "dynamic_list_item_event_channel_hash", "hash", CHANNEL)
        end
    end
end

--- Gets the reward container a UI event's datastore is.
---@param datastore integer The event's datastore.
---@return table? slot
function Render.FindSlot(datastore)
    return Render.byHandle[Util.ToUnsigned(datastore)]
end

--- Gets the rank a reward container shows on the page now.
---@param slot table The container.
---@return integer rank
function Render.GetRank(slot)
    return (State.page - 1) * State.COLUMNS + slot.column
end

--- Gets the reward a container shows on the page now.
---@param slot table The container.
---@return table? reward
---@return integer rank
function Render.GetReward(slot)
    local rank = Render.GetRank(slot)
    return State.GetReward(rank, slot.track, slot.vipSlot), rank
end

--- Describes a reward container for the trace: its rank, track and slot.
---@param slot table? The container.
---@return string
local function describe(slot)
    if not slot then return "none" end
    local text = ("rank %d %s"):format(Render.GetRank(slot), slot.track)
    return slot.track == "vip" and ("%s %d"):format(text, slot.vipSlot) or text
end

--- Gets a reward's prompt fields: the event's hash, the text, whether it shows,
--- whether it can be used and the VIP link.
---@param slot table The container.
---@param reward table The reward it shows.
---@return table prompt hash, text, visible, enabled, link, and key (the five as
--- one string).
local function getPrompt(slot, reward)
    local prompt = reward.prompt
    local fields = {
        hash = prompt and Render.PROMPTS[prompt][slot.track] or 0,
        text = Texts.GetPrompt(State.pass, reward),
        visible = prompt ~= false,
        link = slot.track == "vip" and prompt == "buyVip" and PURCHASE_LINK or 0,
    }
    fields.enabled = fields.visible and reward.promptEnabled
    fields.key = ("%s|%s|%s|%s|%s"):format(fields.hash, fields.text, fields.visible, fields.enabled, fields.link)
    return fields
end

--- Writes a reward container's prompt. A reward other than the focused one shows
--- none, so the page's one Accept hold prompt is the focused reward's; its enabled
--- state stays, as the game reads it only when the row goes in.
---@param slot table The container.
---@param shown boolean Whether its prompt shows: it is focused, or nothing is.
---@return string key The reward's own prompt fields as one string.
local function writePrompt(slot, shown)
    local prompt = getPrompt(slot, (Render.GetReward(slot)))
    local path = slot.path
    set(path, "dynamic_list_item_select_hash", "hash", shown and prompt.hash or 0)
    set(path, "dynamic_list_item_raw_text_entry", "raw", shown and prompt.text or "")
    set(path, "dynamic_list_item_prompt_visible", "bool", shown and prompt.visible)
    set(path, "dynamic_list_item_prompt_enabled", "bool", prompt.enabled)
    if slot.track == "vip" then
        set(path, "dynamic_list_item_link", "hash", shown and prompt.link or 0)
    end

    return prompt.key
end

--- Checks whether a reward container's prompt shows with a focus.
---@param slot table The container.
---@param focus table? The focused container.
---@return boolean
local function isShown(slot, focus)
    return focus == nil or focus == slot
end

--- Writes every reward's prompt for a focus: the focused reward's shows, and every
--- reward's while nothing is focused.
---@param focus table? The focused container.
local function writePrompts(focus)
    if not Render.filled then return end

    for _, slot in ipairs(Render.slots) do
        writePrompt(slot, isShown(slot, focus))
    end

    if focus then
        local prompt = getPrompt(focus, (Render.GetReward(focus)))
        Util.Trace("The focused reward's prompt:", {
            { "Reward", describe(focus) },
            { "Prompt", ("'%s' %s"):format(prompt.text, prompt.hash) },
            {
                "Shown",
                ("%s, enabled %s, link %s"):format(prompt.visible, prompt.enabled, prompt.link),
            },
        })
    end
end

--- Writes one reward container.
---@param slot table The container.
---@param shown boolean Whether its prompt shows.
---@return string prompt Its own prompt fields as one key.
local function writeSlot(slot, shown)
    local reward, number = Render.GetReward(slot)
    local rank = State.GetRank(number)
    local value, max = Util.GetProgress(rank)
    local icon = reward.icon or {}
    local path = slot.path

    set(path, "xpMax", "int", max)
    set(path, "xpValue", "int", value)
    set(path, "locked", "bool", reward.locked)
    set(path, "owned", "bool", reward.owned)
    set(path, "dynamic_list_item_enabled", "bool", reward.enabled)
    set(path, "textureTxd", "raw", icon[1] or "")
    set(path, "textureName", "raw", icon[2] or "")
    return writePrompt(slot, shown)
end

--- Writes the focused reward's prompt and details: its name, description, tooltip,
--- price line, its rank's line and the large picture. A refusal the session holds
--- shows as the tooltip.
---@param slot table? The focused reward's container; nil clears the details.
function Render.Focus(slot)
    writePrompts(slot)
    local pass = State.pass
    local warning = State.session and State.session.warning
    local reward, number
    if slot then
        reward, number = Render.GetReward(slot)
    end

    local tooltip = reward and reward.tooltip or pass.tooltip
    set(ROOT, "tooltipRawText", "raw", warning and Text.ToErrorText(warning) or Text.ToString(tooltip))

    if not reward then
        set(PROGRESS, "label", "label", 0)
        set(PROGRESS, "description", "label", 0)
        set(PROGRESS, "retailPrice", "raw", "")
        set(PROGRESS, "retailPriceColor", "raw", "COLOR_WHITE")
        set(PROGRESS, "retailPriceLockVisible", "bool", false)
        set(PROGRESS, "rank_xp_visible", "bool", false)
        Render.image:Show(nil)
        return
    end

    local rank = State.GetRank(number)
    set(PROGRESS, "label", "label", Bind.GetLabel(reward.label))
    set(PROGRESS, "description", "label", Bind.GetLabel(reward.description))
    set(PROGRESS, "retailPrice", "raw", Text.ToString(reward.priceText))
    set(PROGRESS, "retailPriceColor", "raw", reward.priceColor)
    set(PROGRESS, "retailPriceLockVisible", "bool", reward.priceLock)
    set(PROGRESS, "rank_xp_text", "raw", Text.ToString(rank.progressText))
    set(PROGRESS, "rank_xp_visible", "bool", rank.progressVisible)
    set(PROGRESS, "rank_xp_enabled", "bool", rank.progressEnabled)
    Render.image:Show(reward.image or nil)
end

--- Writes the page-wide fields: the title, the tab, the ruler and the total line.
local function writePage()
    local pass = State.pass
    local values = Texts.GetValues(pass)
    local first = (State.page - 1) * State.COLUMNS + 1

    set(ROOT, "season_vip_pass_owned", "bool", pass.vip)
    set(PROGRESS, "are_textures_loading", "bool", false)
    set(PROGRESS, "tabCount", "int", State.GetPageCount(pass))
    set(PROGRESS, "titleName", "raw", Text.ToString(pass.title or pass.name))
    set(PROGRESS, "pass_more_info_label", "label", Bind.GetLabel(Texts.Pick(pass.moreInfo, "page.moreInfo", values)))

    local tab = pass.tabs and pass.tabs[State.page]
    set(
        PROGRESS,
        "tabName",
        "raw",
        Texts.Pick(tab, "page.tab", {
            first = first,
            last = first + State.COLUMNS - 1,
        })
    )

    for index = 0, RULER_SLOTS - 1 do
        local number = first - 1 + index
        local rank = State.GetRank(number)
        local text = Text.ToString(pass.rulerStartText)
        local enabled = pass.rulerStartEnabled
        if rank then
            text = rank.rulerText and Text.ToString(rank.rulerText) or tostring(number)
            enabled = rank.rulerEnabled
        end

        set(PROGRESS, ("rank_slot_%d"):format(index), "raw", text)
        set(PROGRESS, ("rank_slot_%d_enabled"):format(index), "bool", enabled)
    end

    set(PROGRESS, "rank_total_xp_text", "raw", Text.ToString(pass.totalText))
    set(PROGRESS, "rank_total_xp_visible", "bool", pass.totalVisible)
    set(PROGRESS, "rank_total_xp_enabled", "bool", pass.totalEnabled)
end

--- Fills one list with the page's rewards again, noting each row's prompt fields.
--- Rows go in with their own prompts, then the focus hides the others' in place.
---@param track string "free" or "vip".
local function fillList(track)
    local list = LISTS[track]
    local rows = {}
    Bind.ClearList(list.path)
    for _, slot in ipairs(Render.slots) do
        if slot.track == track then
            slot.inserted = writeSlot(slot, true)
            Bind.Insert(list.path, slot.path, list.template, slot.index - 1)
            local prompt = getPrompt(slot, (Render.GetReward(slot)))
            rows[#rows + 1] = {
                describe(slot),
                ("'%s' %s, enabled %s"):format(prompt.text, prompt.hash, prompt.enabled),
            }
        end
    end

    Util.Trace(("The %s list's rows went in:"):format(track), rows)
    local session = State.session
    writePrompts(session and session.focus or nil)
end

--- Fills both lists with the page's rewards again, as after a page change. The UI
--- keeps what it was given for a row, so the rows go in again rather than being
--- written in place.
function Render.FillLists()
    build()
    for track in pairs(LISTS) do
        fillList(track)
    end
end

--- Writes every reward container, and inserts a list again when one of its rows'
--- prompt fields changed since the row went in. A focused free reward keeps its
--- column, which the free list's focus reads from startRank.
local function writeSlots()
    local session = State.session
    local focus = session and session.focus
    local stale = {}
    for _, slot in ipairs(Render.slots) do
        if writeSlot(slot, isShown(slot, focus)) ~= slot.inserted then
            stale[slot.track] = true
        end
    end

    for track in pairs(stale) do
        if track == "free" and focus and focus.track == "free" then
            Bind.ForceSet(PROGRESS .. ".startRank", "int", focus.column - 1)
        end

        fillList(track)
    end
end

--- Moves the page to a page and a column, as the tab and the focus.
---@param page integer The page, from 1.
---@param column integer? The column to focus, 1-5.
function Render.SetPage(page, column)
    State.page = Util.Clamp(page, 1, State.GetPageCount(State.pass))
    Bind.ForceSet(PROGRESS .. ".tabIndex", "int", State.page - 1)
    Bind.ForceSet(PROGRESS .. ".startRank", "int", Util.Clamp(column or 1, 1, State.COLUMNS) - 1)
    Render.FillLists()
    writePage()
end

--- Reads the page the UI's tab moved to.
---@return integer page From 1.
function Render.ReadPage()
    return Bind.ReadInt(PROGRESS .. ".tabIndex") + 1
end

--- Writes one of the VIP pages: buying the VIP track, the welcome, or the pass's
--- info. A refusal the session holds shows in red under the purchase page's text.
---@param page integer 0 purchase, 1 welcome, 2 info, as the game's infoScreenPage
--- reads.
function Render.InfoPage(page)
    local pass = State.pass
    local name = Render.PAGES[page + 1]
    local background = pass[name .. "Image"]
    local title, body, text = Texts.GetPage(pass, name)
    local purchase = page == 0
    local session = State.session
    local warning = purchase and session and session.warning

    set(ROOT, "infoScreenPage", "int", page)
    set(ROOT, "infoScreenBgTextureDict", "raw", background[1])
    set(ROOT, "infoScreenBgTexture", "raw", background[2])
    set(ROOT, "infoScreenBgGradientTextureDict", "raw", pass.gradientImage[1])
    set(ROOT, "infoScreenBgGradientTexture", "raw", pass.gradientImage[2])
    set(ROOT, "infoScreenLogoTextureDict", "raw", pass.logoImage[1])
    set(ROOT, "infoScreenLogoTexture", "raw", pass.logoImage[2])
    set(ROOT, "infoScreenTitle", "label", Bind.GetLabel(title))
    set(ROOT, "infoScreenBody1", "raw", body)
    set(ROOT, "infoScreenBody2", "raw", warning and Text.ToErrorText(warning) or text)
    set(ROOT, "infoScreenBuyPromptText", "raw", purchase and Texts.Pick(pass.buyText, "prompts.buy", Texts.GetValues(pass)) or "")
    set(ROOT, "infoScreenBuyPromptEnabled", "bool", purchase and pass.buyEnabled)
end

--- Adds an image's texture dictionary to a set.
---@param dicts table<string, true> The dictionaries.
---@param image table? { dictionary, texture }; nil adds nothing.
local function addDictionary(dicts, image)
    if image then
        dicts[image[1]] = true
    end
end

--- Asks for every texture dictionary the page shows: the rewards' icons and the VIP
--- pages.
---@return table<string, true> dicts
function Render.RequestImages()
    local pass = State.pass
    local dicts = {}
    if not pass then return dicts end

    for _, rank in ipairs(pass.ranks) do
        for _, reward in ipairs({ rank.free, rank.vip[1], rank.vip[2] }) do
            addDictionary(dicts, reward.icon)
        end
    end

    for _, name in ipairs({
        "purchaseImage",
        "welcomeImage",
        "infoImage",
        "gradientImage",
        "logoImage",
    }) do
        addDictionary(dicts, pass[name])
    end

    for dict in pairs(dicts) do
        Bind.IsDictReady(dict)
    end

    return dicts
end

--- Writes everything the season page shows, when a pass is set.
function Render.All()
    State.dirty = false
    local pass = State.pass
    if not pass then return end

    build()
    if not Render.filled then
        Render.filled = true
        Render.SetPage(State.page)
    else
        writeSlots()
        writePage()
    end

    local session = State.session
    Render.Focus(session and session.focus or nil)
    if session and session.infoPage then
        Render.InfoPage(session.infoPage)
    end
end

--- Forgets the containers, as when the app's datastore is gone.
function Render.Reset()
    Render.built = false
    Render.filled = false
    Bind.ForgetAll()
end

--- Writes the pause menu's Progress tile from its keys.
function Render.Tile()
    State.tileDirty = false
    local tile = State.tile
    local overlay = tile.overlay or { "", "" }

    set(TILE, "progressRewardsTileTextureDictionary", "raw", tile.image[1])
    set(TILE, "progressRewardsTileTexture", "raw", tile.image[2])
    set(TILE, "progressRewardsTileOverlayTextureDictionary", "raw", overlay[1])
    set(TILE, "progressRewardsTileOverlayTexture", "raw", overlay[2])
    set(TILE, "progressRewardsTileOverlayVisible", "bool", tile.overlayVisible)
    set(TILE, "progressRewardsTileHasVip", "bool", tile.vip)
    set(TILE, "progressRewardsTilePromptEnabled", "bool", tile.enabled)
    set(TILE, "progressRewardsRankText", "raw", Text.ToString(tile.text))
    set(TILE, "progressRewardsRankTextColor", "raw", tile.color)
    local tooltip = Text.ToString(tile.tooltip)
    if tooltip == "" and not State.tileOwner then
        tooltip = Texts.Get("tile.none")
    end

    set(TILE, "toolTip", "raw", tooltip)
end
