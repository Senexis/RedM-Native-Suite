-- Writes the weapon locker's datastore (weapon_locker) through NativeLib.Bind,
-- which writes only what changed: the header and footer, the filter tabs, the
-- weapon rows with their four prompts, the empty tab's line and the focused
-- weapon's stat bars. The row containers are made once and kept: when the rows a
-- tab shows change, the list is cleared and the containers inserted again, as the
-- UI keeps the row it was given for each index

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Bind <const> = NativeLib.Bind
local Weapons <const> = NativeLocker.Weapons

---@class Render
---@field byHandle table<integer, integer> The row index each row container is, by
--- its unsigned handle.
---@field shown string? The rows the list holds now, as one key, to know when to
--- rebuild it.
local Render = {
    byHandle = {},
    shown = nil,
}
NativeLocker.Render = Render

-- The datastore's containers and the list
local ROOT <const> = "weapon_locker"
local PAGE <const> = ROOT .. ".weapons_page"
local LIST <const> = PAGE .. ".weapon_list"
local ENTRIES <const> = PAGE .. ".entries"

-- The row template the list's dynamic item creator knows
local TEMPLATE <const> = "pm_dynamic_text_and_end_image"

-- The channel the rows' prompts send on, and the hash each prompt sends
Render.CHANNEL = "WEAPON_LOCKER_MENU"
Render.PROMPTS = {
    sidearm = "WEAPON_LOCKER_UI_EVENT_EQUIP_SIDEARM",
    offhand = "WEAPON_LOCKER_UI_EVENT_EQUIP_OFFHAND",
    shoulder = "WEAPON_LOCKER_UI_EVENT_EQUIP_SHOULDER",
    back = "WEAPON_LOCKER_UI_EVENT_EQUIP_BACK",
    store = "WEAPON_LOCKER_UI_EVENT_STORE_IN_LOCKER",
    stow = "WEAPON_LOCKER_UI_EVENT_STOW_ON_HORSE",
}

-- What a row's plain select sends: nothing listens, as the game's rows have no
-- select prompt
local ROW_SELECT <const> = "WEAPON_LOCKER_UI_EVENT_WEAPON"

-- The game's texts, by key or by hash for those known only by hash, with the key
-- of the resource's own text read when the game has none
local GAME_TEXTS <const> = {
    title = { "WL_HEADER", "title" },
    tabs = {
        all = { "WL_FILTER_ALL", "tabs.all" },
        locker = { "WL_FILTER_LOCKER", "tabs.locker" },
        horse = { "WL_FILTER_HORSE", "tabs.horse" },
        equipped = { "WL_FILTER_EQUIPPED", "tabs.equipped" },
    },
    counts = {
        locker = { "WL_NUMBER_STORED_IN_WL", "counts.locker" },
        horse = { "WL_NUMBER_STOWED_ON_HORSE", "counts.horse" },
        equipped = { "WL_NUMBER_EQUIPPED", "counts.equipped" },
    },
    prompts = {
        sidearm = { 1588146127, "prompts.sidearm" },
        offhand = { -327947319, "prompts.offhand" },
        shoulder = { 108789798, "prompts.shoulder" },
        back = { 297513196, "prompts.back" },
        store = { "WL_STORE_IN_LOCKER", "prompts.store" },
        stow = { "WL_STOW_ON_HORSE", "prompts.stow" },
    },
    slots = {
        sidearm = { 258571561, "slots.sidearm" },
        offhand = { -2078679563, "slots.offhand" },
        shoulder = { -1522249011, "slots.shoulder" },
        back = { 1282885388, "slots.back" },
    },
    empty = {
        locker = { -2012945523, "empty.locker" },
        horse = { -1705332461, "empty.horse" },
    },
    equippedTo = { "WL_TICKER_EQUIPPED_TO", "equippedTo" },
}
Render.TEXTS = GAME_TEXTS

-- The icon at the end of a row, by where the weapon is
local PLACE_ICONS <const> = {
    equipped = "MENU_ICON_HOLSTER",
    horse = "MENU_ICON_ON_HORSE",
    locker = "MENU_ICON_WEAPON_LOCKER",
}

-- The stat bars' fields, by stat
local STAT_FIELDS <const> = {
    damage = "WeaponPowerNew",
    range = "WeaponRangeNew",
    accuracy = "WeaponAccuracyNew",
    fireRate = "WeaponFireRateNew",
    reload = "WeaponReloadNew",
}

Bind.MarkList(LIST)

--- Writes one field of a container.
---@param base string The container's path.
---@param field string The field's name.
---@param kind string The field's kind.
---@param value any The value.
local function set(base, field, kind, value)
    Bind.Set(base .. "." .. field, kind, value)
end

--- Gets one of the locker's texts as a string: the game's, else the resource's own,
--- with the game's ~1~ placeholders or the resource's {name} ones filled.
---@param text table { game key or hash, own key }.
---@param values table? { name = value } for the resource's text.
---@param ... any The game text's numbered values, in order.
---@return string text
function Render.GetText(text, values, ...)
    local game = Text.GetGameString(text[1])
    if game then
        if select("#", ...) > 0 then
            game = Text.FillNumbered((game:gsub("~(%d)p~", "~%1~")), ...)
        end

        return game
    end

    return Text.Translate(text[2], values)
end

--- Gets the label a hash field takes for one of the locker's texts: the game's key
--- when it has the text, else a key made for the resource's own.
---@param text table { game key or hash, own key }.
---@return string|integer label
local function getLabel(text)
    if Text.GetGameString(text[1]) then return text[1] end
    return Bind.GetLabel(Text.Translate(text[2]))
end

--- Gets a row container's path.
---@param index integer The row, from 1.
---@return string path
local function getEntry(index)
    return ("%s.Entry_%d"):format(ENTRIES, index)
end

--- Makes the containers that stay for the locker's whole life, and clears the list,
--- when the locker opens. The tree outlives a restart, so the list is cleared even
--- the first time.
function Render.Begin()
    Bind.GetContainer(ROOT)
    set(ROOT, "footer_color", "hash", "COLOR_WHITE")
    Bind.ClearList(LIST)
    Render.shown = nil
end

--- Writes the header.
---@param title any The locker's title, or nil for the game's.
function Render.Header(title)
    local text = title ~= nil and Text.ToString(title) or Render.GetText(GAME_TEXTS.title)
    set(ROOT, "header_text", "raw", text)
end

--- Writes the footer: a refused move's reason, else what the focused weapon's tab
--- says. The footer stays white: it shows color tags as text and ignores
--- footer_color.
---@param session table The open locker.
---@param record table? The focused weapon.
function Render.Footer(session, record)
    local reason = session.reason
    if reason and GetGameTimer() < reason.untilMs then
        set(ROOT, "footer_text", "raw", reason.text)
        return
    end

    session.reason = nil
    local text = ""
    if record and record.footer ~= nil then
        text = Text.ToString(record.footer)
    elseif record and GAME_TEXTS.counts[session.tab] then
        local count = #session.rows
        text = Render.GetText(GAME_TEXTS.counts[session.tab], { count = count }, count)
    end

    -- The game draws the footer's divider whatever the text
    if record and text == "" then
        Util.DebugWarn(NativeLib.RESOURCE, "A weapon on a tab with no count of the game's has no footer, so the divider shows over nothing:", {
            { "Weapon", record.weapon },
            { "Tab", session.tab },
        }, "footer:" .. tostring(session.tab) .. ":" .. tostring(record.id))
    end

    set(ROOT, "footer_text", "raw", text)
end

--- Writes the filter tabs.
---@param session table The open locker.
---@param force boolean? Writes the index even when it looks unchanged, as the UI
--- writes it too.
function Render.Tabs(session, force)
    local index = 0
    for tabIndex, tab in ipairs(Weapons.TABS) do
        if tab == session.tab then
            index = tabIndex - 1
        end
    end

    set(PAGE, "tabCount", "int", #Weapons.TABS)
    set(PAGE, "tabName", "raw", Render.GetText(GAME_TEXTS.tabs[session.tab]))
    if force or Bind.fields[PAGE .. ".tabIndex"] ~= index then
        Bind.ForceSet(PAGE .. ".tabIndex", "int", index)
    end
end

--- Reads the tab the player moved to, as the UI writes the index back itself.
---@return string tab
function Render.ReadTab()
    local index = Bind.ReadInt(PAGE .. ".tabIndex")
    Bind.fields[PAGE .. ".tabIndex"] = index
    return Weapons.TABS[(index or 0) % #Weapons.TABS + 1]
end

--- Writes one of a row's prompts.
---@param path string The row's path.
---@param name string The prompt: "toggle", "option", "dleft" or "dright".
---@param text table The prompt's text.
---@param hash string The hash it sends.
---@param visible boolean
---@param enabled boolean
local function writePrompt(path, name, text, hash, visible, enabled)
    local base = "dynamic_list_item_prompt_" .. name
    set(path, base .. "_label", "hash", getLabel(text))
    set(path, base .. "_visible", "bool", visible)
    set(path, base .. "_enabled", "bool", visible and enabled)
    set(path, base .. "_hash", "hash", hash)
end

--- Writes one row.
---@param session table The open locker.
---@param index integer The row, from 1.
---@param record table The weapon it shows.
local function writeRow(session, index, record)
    local path = getEntry(index)
    local prompts = Weapons.GetPrompts(session.rules, session.records, record)
    local busy = session.pending == true

    set(path, "dynamic_list_item_enabled", "bool", true)
    set(path, "dynamic_list_item_visible", "bool", true)
    set(path, "dynamic_list_item_main_color", "hash", record.color or "COLOR_WHITE")
    set(path, "dynamic_list_item_link", "hash", 0)
    set(path, "dynamic_list_item_event_channel_hash", "hash", Render.CHANNEL)
    set(path, "dynamic_list_item_select_hash", "hash", ROW_SELECT)
    set(path, "dynamic_list_item_prompt_text", "hash", "IB_SELECT")
    set(path, "dynamic_list_item_prompt_enabled", "bool", false)
    set(path, "dynamic_list_item_prompt_visible", "bool", false)
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(record.label))

    local mark = Weapons.GetMark(session.records, record)
    set(path, "dynamic_list_item_status_icon_texture_dic", "hash", mark and "MENU_TEXTURES" or 0)
    set(path, "dynamic_list_item_status_icon_texture", "hash", mark and mark:upper() or 0)
    set(path, "dynamic_list_item_status_icon_visible", "bool", mark ~= nil)

    set(path, "dynamic_list_item_end_img_texture_dic", "hash", "MENU_TEXTURES")
    set(path, "dynamic_list_item_end_img_texture", "hash", record.placeIcon or PLACE_ICONS[record.place])
    set(path, "dynamic_list_item_end_img_visible", "bool", true)

    set(path, "stat_damage", "int", record.stats.damage)
    set(path, "stat_range", "int", record.stats.range)
    set(path, "stat_accuracy", "int", record.stats.accuracy)
    set(path, "stat_firerate", "int", record.stats.fireRate)
    set(path, "stat_reload", "int", record.stats.reload)

    local first = prompts.equip[1]
    local second = prompts.equip[2]
    writePrompt(path, "toggle", GAME_TEXTS.prompts[first.slot], Render.PROMPTS[first.slot], first.visible, first.enabled and not busy)
    writePrompt(path, "option", GAME_TEXTS.prompts[second.slot], Render.PROMPTS[second.slot], second.visible, second.enabled and not busy)
    writePrompt(path, "dleft", GAME_TEXTS.prompts.store, Render.PROMPTS.store, prompts.storeVisible, prompts.store and not busy)
    writePrompt(path, "dright", GAME_TEXTS.prompts.stow, Render.PROMPTS.stow, prompts.stowVisible, prompts.stow and not busy)
end

--- Gets the key of the rows a tab shows, to know when the list must be built again.
---@param session table
---@return string key
local function getRowsKey(session)
    local parts = { session.tab }
    for _, record in ipairs(session.rows) do
        parts[#parts + 1] = Util.GetValueKey(record.id)
    end

    return table.concat(parts, "|")
end

--- Writes the focused weapon's stat bars, or empties them.
---@param record table?
local function writeStats(record)
    for stat, field in pairs(STAT_FIELDS) do
        set(PAGE, field, "int", record and record.stats[stat] or 0)
    end
end

--- Gets the focused weapon.
---@param session table
---@return table? record
function Render.GetFocused(session)
    return session.focus and session.rows[session.focus] or nil
end

--- Writes the focused weapon's bars and the footer.
---@param session table
function Render.Focus(session)
    local record = Render.GetFocused(session)
    writeStats(record)
    Render.Footer(session, record)
end

--- Writes everything: the tabs, the rows (building the list again when the tab's
--- rows changed), the empty tab's line, and the focused weapon's bars and footer.
---@param session table The open locker.
function Render.All(session)
    session.rows = Weapons.GetRows(session.records, session.tab)
    local rows = session.rows

    Render.Tabs(session)
    for index, record in ipairs(rows) do
        writeRow(session, index, record)
    end

    local key = getRowsKey(session)
    if key ~= Render.shown then
        Bind.ClearList(LIST)
        Render.byHandle = {}
        for index = 1, #rows do
            local path = getEntry(index)
            Bind.Insert(LIST, path, TEMPLATE)
            Render.byHandle[Util.ToUnsigned(Bind.GetContainer(path))] = index
        end

        Render.shown = key
    end

    if session.focus then
        session.focus = #rows > 0 and math.min(session.focus, #rows) or nil
    elseif #rows > 0 then
        session.focus = 1
    end

    local empty = GAME_TEXTS.empty[session.tab]
    set(PAGE, "weapon_list_hint_visible", "bool", #rows == 0 and empty ~= nil)
    set(PAGE, "weapon_list_hint_label", "hash", #rows == 0 and empty and getLabel(empty) or 0)
    set(PAGE, "weapon_stat_visible", "bool", #rows > 0)
    Render.Focus(session)
end

--- Gets the row a UI event's datastore is.
---@param datastore integer The event's datastore.
---@return integer? index
function Render.FindRow(datastore)
    return Render.byHandle[Util.ToUnsigned(datastore)]
end

--- Empties the list when the locker closes, so nothing of it shows next time.
function Render.Finish()
    Bind.ClearList(LIST)
    Render.byHandle = {}
    Render.shown = nil
end
