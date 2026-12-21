-- The game's Red Dead Online player menu (the player_menu UI app), opened on
-- one of the launcher flow's entries (Pages.ENTRIES). The keys resources set are
-- kept while the menu is closed, written to the pages' containers (pages.lua)
-- when it opens, and the containers are removed when it closes. While it is
-- open, we turn the rows the player focuses or selects and the steppers they
-- turn into events for the resource that opened it, and move on the flow's
-- wrapper states, which wait for a script to pick their next screen

local Util <const> = NativeLib.Util
local Databinding <const> = NativeLib.Natives.Databinding
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local OwnedKeys <const> = NativeLib.OwnedKeys
local App <const> = NativeLib.App
local Flow <const> = NativeLib.Flow
local Details <const> = NativeLib.Details
local Interrupts <const> = NativeLib.Interrupts
local AppSession <const> = NativeLib.AppSession
local Consumers <const> = NativeLib.Consumers
local UiEvents <const> = NativeLib.UiEvents
local Pages <const> = NativePlayerMenu.Pages
local Config <const> = NativePlayerMenu.Config

-- The UI app, its state machine and the channel its rows send on
local APP <const> = "player_menu"
local MACHINE <const> = "player_menu"
local CHANNEL <const> = "PLAYER_MENU"

-- The text blocks with the screens' own labels that Red Dead Online loads as it
-- starts and RedM doesn't (the launcher flow loads only PMNU), and how long an
-- open waits for them
local TEXT_BLOCKS <const> = { "NMNU", "GFHI", "SHOP" }
local TEXT_BLOCK_WAIT_MS <const> = 1000

-- How long an open waits for the pictures' texture dictionaries
local IMAGE_WAIT_MS <const> = 2000

-- The UI events the menu answers
local ITEM_FOCUSED <const> = Util.GetHash("ITEM_FOCUSED")
local ITEM_SELECTED <const> = Util.GetHash("ITEM_SELECTED")
local ITEM_UNFOCUSED <const> = Util.GetHash("ITEM_UNFOCUSED")
local STEPPER_CHANGED <const> = Util.ToUnsigned(-1151569080)

-- The fields of a stepper's container the UI writes back as it turns
local STEPPER_INDEX <const> = "dynamic_list_item_option_stepper_current_index"

-- The fixed rows' items by the unsigned hash they send
local ITEMS <const> = {}
for name, item in pairs(Pages.ITEMS) do
    ITEMS[type(name) == "number" and Util.ToUnsigned(name) or Util.GetHash(name)] = item
end

local CAMP_LOCATION_WRAPPER <const> = Util.GetHash(Pages.CAMP_LOCATION_WRAPPER)
local PLAYER_OPTIONS_BACK <const> = Util.GetHash(Pages.PLAYER_OPTIONS_BACK)
local PLAYERS_ROOT <const> = Util.GetHash("PLAYER_MENU_PLAYERS_ROOT_SCRIPT_EVENT")
local POSSE_MEMBERS <const> = Util.GetHash("PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_MEMBERS")
local POSSE_INVITE <const> = Util.GetHash("PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_PLAYER_INVITE")
local MINIGAME_PLAYERS <const> = Util.GetHash(Pages.MINIGAME_PLAYERS)
local MINIGAME_CONTINUE <const> = Util.GetHash(Pages.MINIGAME_CONTINUE)

-- The stats / info toggle prompt's page by the unsigned hash it sends
local STABLE_VIEWS <const> = {}
for name, page in pairs(Pages.STABLE_VIEW_HASHES) do
    STABLE_VIEWS[Util.GetHash(name)] = page
end

-- Free Roam Missions: its page, the hashes its tab filter and difficulty prompt
-- send, the tab filter's event kinds, and the hold prompt a card shows unless it
-- names its own
local GFH_PAGE <const> = "gfhMissions"
local GFH_TAB <const> = Util.GetHash(Pages.GFH_TAB_HASH)
local GFH_DIFFICULTY <const> = Util.GetHash(Pages.GFH_DIFFICULTY_HASH)
local GFH_TAB_EVENTS <const> = {}
for _, kind in ipairs(Pages.GFH_TAB_EVENTS) do
    GFH_TAB_EVENTS[Util.ToUnsigned(kind)] = true
end
local LAUNCH_PROMPT <const> = Text.GetGameText("GFH_MISSION_MENU__LAUNCH_MISSION")

-- The invites page: its page, the hashes its rows' View and its tab filter send,
-- the tab filter's event kinds, the rows' template and their profile prompt
local INVITE_PAGE <const> = "invites"
local INVITE_VIEW <const> = Util.GetHash(Pages.INVITE_VIEW)
local INVITE_FILTER <const> = Util.GetHash(Pages.INVITE_FILTER)
local TAB_DECREMENT <const> = Util.ToUnsigned(Pages.TAB_DECREMENT)
local TAB_INCREMENT <const> = Util.ToUnsigned(Pages.TAB_INCREMENT)
local INVITE_TEMPLATE <const> = "pm_invite_item"
local PROFILE_PROMPT <const> = "IB_GAMERCARD"
-- The rank shield the root page's sub header shows the local player's rank in
local RANK_SHIELD <const> = { "GENERIC_TEXTURES_TU", "MP_RANK_SHIELD" }

-- The titled screens' names by the unsigned hash of their activity
local SCREENS <const> = {}
for name in pairs(Pages.SCREENS) do
    SCREENS[Util.GetHash(name)] = name
end

-- Team Infighting: the players list shows the posse's members, with Change Team
local INFIGHTING_SCREEN <const> = "pm_posse_versus_infighting"

-- The posse pages' wrappers by the unsigned hash they send
local WRAPPERS <const> = {}
for name, wrapper in pairs(Pages.WRAPPERS) do
    WRAPPERS[Util.GetHash(name)] = wrapper
end

-- The fixed rows' unsigned hashes by page and Visible key, and the pages that
-- build their screen again by the unsigned hash of the wrapper state they pass
local ROW_HASHES <const> = {}
for page, keys in pairs(Pages.ROW_HASHES) do
    ROW_HASHES[page] = {}
    for key, hash in pairs(keys) do
        ROW_HASHES[page][key] = Util.GetHash(hash)
    end
end

local REFRESH_WRAPPERS <const> = {}
for page, refresh in pairs(Pages.REFRESH) do
    REFRESH_WRAPPERS[Util.GetHash(refresh.wrapper)] = page
end

-- The key of each page's players list, by page
local PLAYER_LISTS <const> = {}
for _, page in ipairs(Pages.ORDER) do
    for key, definition in pairs(Pages.DEFINITIONS[page]) do
        if definition.playerList then
            PLAYER_LISTS[page] = key
        end
    end
end

-- The emote categories by the unsigned hash their rows send, and the items the
-- hashes an emote row sends name
local CATEGORIES <const> = {}
for key, definition in pairs(Pages.DEFINITIONS.emotes) do
    if definition.kind == "emotes" then
        CATEGORIES[Util.GetHash(definition.hash)] = key
    end
end

local EMOTE_ITEMS <const> = {}
for _, entry in ipairs(Pages.EMOTE_HASHES) do
    EMOTE_ITEMS[Util.ToUnsigned(entry.hash)] = entry.item
end

-- The list rows' templates and the end icon that ticks a row, as the game's
-- script writes them, and the emote rows' corner icon that marks a favorite
local ROW_TEMPLATE <const> = "pm_dynamic_text_and_end_image"
local EMOTE_TEMPLATE <const> = "pm_dynamic_text_and_end_image_and_corner_end_image"
local LINE_TEMPLATE <const> = "match_data_entry"
local PLAYER_TEMPLATE <const> = "pm_dynamic_player_entry"
local POSSE_TEMPLATE <const> = "pm_dynamic_posse_entry"
local PICTURE_TEMPLATE <const> = "pm_dynamic_small_image"
local MODE_TEMPLATE <const> = "pm_dynamic_text_item"
local POSITION_TEMPLATE <const> = "pm_dynamic_player_entry_and_text"
local CHECK <const> = { "hud_textures", "check" }
local FAVORITE <const> = "emote_favorite"

-- A posse row's icon: its dictionary, and its texture by the row's icon
local POSSE_ICON_DICT <const> = "overhead"
local POSSE_ICONS <const> = { leader = "overhead_leader", deputy = "overhead_deputy" }

-- The posse description panels and the lists of pictures in them
local POSSE_PANELS <const> = { Pages.POSSE_PANEL, Pages.DEFINITIONS.posse.details.path }

-- The hostility row's label
local HOSTILITY_LABEL <const> = "HOSTILITY_LINK"

for _, page in ipairs(Pages.ORDER) do
    for _, definition in pairs(Pages.DEFINITIONS[page]) do
        if definition.list then
            Bind.MarkList(definition.list)
        end
    end
end

Bind.MarkList(Pages.EMOTE_LIST)
Bind.MarkList(Pages.MATCH_LIST)
Bind.MarkList(Pages.PLAYER_LIST)
Bind.MarkList(Pages.POSSE_LIST)
Bind.MarkList(Pages.VERSUS_LIST)
Bind.MarkList(Pages.POSITION_LIST)
for _, panel in ipairs(POSSE_PANELS) do
    Bind.MarkList(panel .. ".posse_pedshot_collection")
end

---@class Menu
---@field keys table<string, NativeLibOwnedKeysInstance> Each page's keys.
---@field session table? The open menu: owner, page (the entry it opened on),
--- screen (the titled screen shown), activity (the app's activity read last) and
--- waiting (the pictures whose dictionaries still load, by page and key).
---@field byHandle table<integer, table> What a stepper or list row container is,
--- by its unsigned handle: { page, key }, with item and id for a list row.
---@field shownRows table<string, string> The rows each list holds now, as one key,
--- by the list's path.
---@field shownPaths table<string, string[]> The paths of the rows each list holds
--- now, by the list's path.
---@field emoteCategory string? The emote category the emote list shows.
---@field emoteFocused any The id of the focused emote.
---@field stableFocused table? The focused stable row: { page, key, item, id }.
---@field stableView string? The view the player turned the stats block to:
--- "stats" or "info"; nil follows the focused row's stats.view.
---@field headerPage string The page whose keys the shared header shows:
--- "campLocation" or "players".
---@field selectedPlayer any The id of the player the player options are for.
---@field listPage string The page whose players the players list shows:
--- "players" or "posse".
---@field posseFromList boolean Whether the posse options page was opened from
--- the posse list, which its Back returns to.
---@field rootFields table<string, integer> The root bool fields made, by name.
---@field gfhTab integer The Free Roam Missions tab shown, from 1.
---@field gfhFocused any The id of the focused Free Roam Missions card.
---@field focusedHash integer? The unsigned hash the row focused or selected last
--- sent.
---@field refreshing string? The page whose screen is being built again.
---@field inviteTab integer The invites tab shown, from 1.
---@field inviteFocused any The id of the focused invite.
---@field inviteDetails any The id of the invite the details screen shows.
---@field inviteAway boolean Whether the details screen is open over the list.
---@field inviteStale boolean Whether the invites changed while it was.
local Menu = {
    inviteTab = 1,
    inviteFocused = nil,
    inviteDetails = nil,
    inviteAway = false,
    inviteStale = false,
    gfhTab = 1,
    gfhFocused = nil,
    focusedHash = nil,
    refreshing = nil,
    listPage = "players",
    posseFromList = false,
    rootFields = {},
    keys = {},
    session = nil,
    byHandle = {},
    shownRows = {},
    shownPaths = {},
    emoteCategory = nil,
    emoteFocused = nil,
    stableFocused = nil,
    stableView = nil,
    headerPage = "campLocation",
    selectedPlayer = nil,
}
NativePlayerMenu.Menu = Menu

for _, page in ipairs(Pages.ORDER) do
    local names = table.concat(Pages.KEY_ORDER[page], ", ")
    Menu.keys[page] = OwnedKeys.New(Pages.DEFINITIONS[page], ("the %s page"):format(page), names)
end

--- Gets a key as it shows: the one a resource set, or its default.
---@param page string The page.
---@param key string The key.
---@return any value
function Menu.Get(page, key)
    local keys = Menu.keys[page]
    if not keys then return nil end
    return keys:Get(key)
end

-- ===================================================================
-- Writing
-- ===================================================================

--- Writes one field of a container.
---@param base string The container's path.
---@param field string The field's name.
---@param kind string The field's kind.
---@param value any The value.
local function set(base, field, kind, value)
    Bind.Set(base .. "." .. field, kind, value)
end

--- Gets the label key a text shows by, as a hash field takes it: 0 for no text.
---@param text any
---@return string|integer key
local function getLabel(text)
    if text == nil or text == "" then return 0 end
    return Bind.GetLabel(text)
end

--- Gets the label key a text shows by, as a string field takes it.
---@param text any
---@return string key
local function getLabelString(text)
    if text == nil or text == "" then return "" end

    local key = Bind.GetLabel(text)
    if type(key) ~= "string" then
        key = Bind.GetLabel(Text.ToString(text))
    end

    return key
end

--- Gets the hash of the label key a hash array holds a text by.
---@param text any
---@return integer hash
local function getLabelHash(text)
    local key = Bind.GetLabel(text)
    if type(key) == "string" then return joaat(key) end
    return key
end

--- Gets a row of a list key by its id.
---@param page string
---@param key string The list key.
---@param id any
---@return table? row
local function findById(page, key, id)
    for _, row in ipairs(Menu.Get(page, key) or {}) do
        if row.id == id then return row end
    end
end

--- Remembers what a container is, so a UI event about it can be told apart.
---@param path string The container's path.
---@param what table
local function remember(path, what)
    Menu.byHandle[Util.ToUnsigned(Bind.GetContainer(path))] = what
end

--- Fills a stepper's array of label hashes, when its values changed.
---@param path string The stepper's container.
---@param values table The values' texts.
local function writeArray(path, values)
    Bind.SetArray(path .. ".dynamic_list_item_option_stepper_items", "label", values)
end

--- Writes the fields every dynamic list item has: shown, enabled, its channel and
--- the hash it sends when focused or selected, and its Select prompt.
---@param path string The item's container.
---@param enabled boolean
---@param visible boolean
---@param hash string|integer The hash it sends.
local function writeItemBase(path, enabled, visible, hash)
    set(path, "dynamic_list_item_enabled", "bool", enabled)
    set(path, "dynamic_list_item_visible", "bool", visible)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_link", "hash", 0)
    set(path, "dynamic_list_item_event_channel_hash", "hash", CHANNEL)
    set(path, "dynamic_list_item_select_hash", "hash", hash)
    set(path, "dynamic_list_item_focus_hash", "hash", hash)
    set(path, "dynamic_list_item_prompt_text", "hash", "IB_SELECT")
    set(path, "dynamic_list_item_prompt_enabled", "bool", enabled)
    set(path, "dynamic_list_item_prompt_visible", "bool", enabled)
end

--- Writes a stepper: its label, values, the shown one and its arrows. No value
--- hides it.
---@param page string
---@param key string
---@param definition table The key's definition.
---@param stepper table? The key's value.
local function writeStepper(page, key, definition, stepper)
    local path = definition.path
    stepper = stepper or { values = {}, visible = false }
    local values = stepper.values or {}
    local count = #values
    local index = math.max(1, math.min(stepper.index or 1, math.max(count, 1)))
    local enabled = stepper.enabled ~= false
    local label = stepper.label or Text.GetGameText(definition.label)

    writeItemBase(path, enabled, stepper.visible ~= false, definition.focus or 0)
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(label))
    writeArray(path, values)
    set(path, "dynamic_list_item_option_stepper_visible", "bool", count > 0)
    set(path, "dynamic_list_item_option_stepper_text_enabled", "bool", enabled)
    set(path, "dynamic_list_item_option_stepper_current_hash", "hash", count > 0 and getLabelHash(values[index]) or 0)
    set(path, "dynamic_list_item_option_stepper_max_index", "int", math.max(count - 1, 0))
    Bind.ForceSet(path .. "." .. STEPPER_INDEX, "int", index - 1)
    set(path, "dynamic_list_item_left_chevron_enabled", "bool", enabled and count > 1)
    set(path, "dynamic_list_item_right_chevron_enabled", "bool", enabled and count > 1)
    set(path, "dynamic_list_item_option_stepper_index_change_ui_event_hash", "hash", definition.change)
    remember(path, { page = page, key = key })
end

--- Writes a picture's fields: only once its dictionary has loaded, empty until
--- then.
---@param page string
---@param key string
---@param definition table
---@param value any
local function writeImage(page, key, definition, value)
    local dict, texture = Bind.ReadImage(value)
    local ready = dict ~= nil and Bind.IsDictReady(dict)
    if dict and not ready and not Bind.DoesDictExist(dict) then
        Util.Warn(("Texture dictionary '%s' does not exist, so the %s page's %s stays blank."):format(dict, page, key))
    end

    local waiting = Menu.session.waiting
    waiting[page .. "." .. key] = (dict and not ready and Bind.DoesDictExist(dict)) and dict or nil
    Bind.Set(definition.dict, "hash", ready and dict or 0)
    Bind.Set(definition.texture, "hash", ready and texture or 0)
    if definition.visible then
        Bind.Set(definition.visible, "bool", ready)
    end
end

--- Writes the hostility row (a two field row): its label, and the hostility in its
--- color.
local function writeHostility()
    local path = Pages.DEFINITIONS.options.hostility.path
    local hostility = Menu.Get("options", "hostility")
    writeItemBase(path, true, true, "PLAYER_MENU_HOSTILITY_FOCUS_EVENT")
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(Text.GetGameText(HOSTILITY_LABEL)))
    set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", hostility ~= nil and Text.ToString(hostility) or "")
    set(path, "dynamic_list_item_secondary_text_visible", "bool", hostility ~= nil)
    set(path, "dynamic_list_item_secondary_color", "hash", Menu.Get("options", "hostilityColor"))
end

--- Writes the Change Appearance row's container: enabled, its new mark and its
--- sale mark.
local function writeAppearance()
    local path = Pages.DEFINITIONS.options.changeAppearanceEnabled.path
    set(path, "dynamic_list_item_enabled", "bool", Menu.Get("options", "changeAppearanceEnabled"))
    set(path, "dynamic_list_item_main_img_visible", "bool", Menu.Get("options", "changeAppearanceNew"))
    set(path, "uiItemSale", "bool", Menu.Get("options", "changeAppearanceSale"))
end

--- Writes a list row's text and its tick (the end icon).
---@param path string The row's container.
---@param row table
---@param hash string|integer The hash it sends.
local function writeRow(path, row, hash)
    local enabled = row.enabled ~= false
    writeItemBase(path, enabled, true, hash)
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(row.label))
    set(path, "dynamic_list_item_end_img_texture_dic", "hash", CHECK[1])
    set(path, "dynamic_list_item_end_img_texture", "hash", CHECK[2])
    set(path, "dynamic_list_item_end_img_visible", "bool", (row.checked or row.equipped) == true)
end

--- Fills a list, building it again only when its rows' ids changed.
---@param list string The list.
---@param rowPath string The rows' containers, with %d for the index.
---@param entries table The rows.
---@param template string The rows' template.
---@param writeEntry fun(path: string, entry: any, index: integer) Writes one row.
---@param about (fun(entry: any): table)? What a row is, for its events.
local function fillList(list, rowPath, entries, template, writeEntry, about)
    for index, entry in ipairs(entries) do
        writeEntry(rowPath:format(index - 1), entry, index)
    end

    local parts = { template }
    for index, entry in ipairs(entries) do
        parts[index + 1] = Util.GetValueKey(type(entry) == "table" and entry.id or index)
    end

    local key = table.concat(parts, "|")
    if key == Menu.shownRows[list] then return end

    -- An emptied list drops its rows one by one: ClearList leaves the bound
    -- ItemCount, and the screen's empty text with it, stale
    local previous = Menu.shownPaths[list]
    if #entries == 0 and previous and #previous > 0 then
        for _, oldPath in ipairs(previous) do
            Bind.Unlist(list, oldPath)
        end
    else
        Bind.ClearList(list)
    end

    local paths = {}
    Menu.shownPaths[list] = paths
    for index, entry in ipairs(entries) do
        local path = rowPath:format(index - 1)
        paths[index] = path
        Bind.Insert(list, path, template)
        if about then
            remember(path, about(entry))
        end
    end

    Menu.shownRows[list] = key
end

--- Writes a list of rows: the camp locations, the walk styles or the tricks.
---@param page string
---@param key string
---@param definition table
---@param value table?
local function writeRows(page, key, definition, value)
    fillList(definition.list, definition.row, value or {}, definition.template or ROW_TEMPLATE, function(path, row, index)
        writeRow(path, row, definition.hash)
        if definition.prompt then
            set(path, "dynamic_list_item_prompt_text", "hash", definition.prompt)
        end
        if definition.field then
            set(path, definition.field, "int", index - 1)
        end
    end, function(row)
        return { page = page, key = key, item = definition.item, id = row.id }
    end)
end

--- Gets the path of a field of the emote page's container.
---@param field string
---@return string path
local function emoteField(field)
    return Pages.EMOTE_CONTAINER .. "." .. field
end

--- Writes one emote row: equipped (the tick and the Equip prompt), favorite (the
--- corner icon and the Favor prompt) and the Show All prompt.
---@param path string The row's container.
---@param row table
local function writeEmote(path, row)
    local showingEquipped = Menu.Get("emotes", "showingEquipped")
    local enabled = row.enabled ~= false
    writeRow(path, row, Pages.EMOTE_HASHES[1].hash)
    set(path, "dynamic_list_item_prompt_text", "hash", row.equipped and "IB_EMOTE_UNEQUIP" or "IB_EMOTE_EQUIP")
    set(path, "dynamic_list_item_corner_end_img_texture_dic", "hash", Pages.EMOTE_DICT)
    set(path, "dynamic_list_item_corner_end_img_texture", "hash", FAVORITE)
    set(path, "dynamic_list_item_corner_end_img_visible", "bool", row.favorite == true)
    set(path, "dynamic_list_item_prompt_option_text", "hash", row.favorite and "IB_EMOTE_UNFAVOR" or "IB_EMOTE_FAVOR")
    set(path, "dynamic_list_item_prompt_option_enabled", "bool", enabled and row.equipped == true)
    set(path, "dynamic_list_item_prompt_option_visible", "bool", enabled)
    set(path, "dynamic_list_item_prompt_option_select_hash", "hash", Pages.EMOTE_HASHES[2].hash)
    set(path, "dynamic_list_item_prompt_toggle_text", "hash", showingEquipped and "IB_EMOTE_SHOW_ALL" or "IB_EMOTE_SHOW_EQUIPPED")
    set(path, "dynamic_list_item_prompt_toggle_enabled", "bool", true)
    set(path, "dynamic_list_item_prompt_toggle_select_hash", "hash", Pages.EMOTE_HASHES[3].hash)
end

--- Writes the emote details panel: the focused emote's picture and description.
---@param row table? The focused emote; nil hides the panel.
local function writeEmoteDetails(row)
    local _, texture = Bind.ReadImage(row and row.image)
    local description = row and row.description
    Bind.Set(emoteField("emote_specific_texture"), "hash", texture or 0)
    Bind.Set(emoteField("emote_specific_description"), "label", getLabel(description))
    Bind.Set(emoteField("emote_specific_visible"), "bool", texture ~= nil or description ~= nil)
end

--- Writes the emote list: the emotes of the category the player picked, and its
--- name in the sub header. Another category's emotes wait until it's picked.
---@param _ string?
---@param key string The category.
local function writeEmotes(_, key)
    local category = Menu.emoteCategory
    if not category or category ~= key then return end

    local definition = Pages.DEFINITIONS.emotes[category]
    Bind.Set(emoteField("specific_type_display_name"), "raw", definition.label)
    fillList(Pages.EMOTE_LIST, Pages.EMOTE_ROW, Menu.Get("emotes", category) or {}, EMOTE_TEMPLATE, writeEmote, function(row)
        return { page = "emotes", key = category, id = row.id, emote = true }
    end)
    writeEmoteDetails(Menu.emoteFocused ~= nil and findById("emotes", category, Menu.emoteFocused) or nil)
end

--- Writes Quick Join's lines.
---@param _ string
---@param _ string
---@param _ table
---@param value table?
local function writeLines(_, _, _, value)
    fillList(Pages.MATCH_LIST, Pages.MATCH_ROW, value or {}, LINE_TEMPLATE, function(path, line)
        set(path, "label", "raw", Text.ToString(line))
    end)
end

--- Gets a player of the players list as it shows by their id.
---@param id any
---@return table? player
local function findPlayer(id)
    return findById(Menu.listPage, PLAYER_LISTS[Menu.listPage], id)
end

--- Gets a text as raw text, or "" for none.
---@param text any
---@return string
local function toRaw(text)
    return text ~= nil and Text.ToString(text) or ""
end

--- Writes a posse description panel: the leader, reputation, type, hostility in
--- its color and the members' pictures. No panel hides it.
---@param path string The panel's container.
---@param panel table?
local function writePanel(path, panel)
    local shown = panel or {}
    set(path, "dynamic_list_item_visible", "bool", panel ~= nil)
    set(path, "posse_leader_name_rawtext", "raw", toRaw(shown.leader))
    set(path, "posse_reputation_rawtext", "raw", toRaw(shown.reputation))
    set(path, "posse_type_rawtext", "raw", toRaw(shown.type))
    set(path, "posse_privacy_rawtext", "raw", toRaw(shown.hostility))
    set(path, "posse_hostility_level_secondary_color", "hash", shown.hostilityColor or "COLOR_WHITE")
    fillList(path .. ".posse_pedshot_collection", path .. ".Posse_Member_Pedshot_%d", shown.pictures or {}, PICTURE_TEMPLATE, function(row, picture)
        local dict, texture = Bind.ReadImage(picture)
        set(row, "dynamic_list_item_enabled", "bool", true)
        set(row, "dynamic_list_item_visible", "bool", true)
        set(row, "dynamic_list_item_main_img_texture_dic", "hash", dict)
        set(row, "dynamic_list_item_main_img_texture", "hash", texture)
    end)
end

--- Writes the posse member panel: the focused member's position, reputation and
--- hostility in its color. No member hides it.
---@param member table?
local function writeMemberPanel(member)
    local path = Pages.MEMBER_PANEL
    local shown = member or {}
    set(path, "dynamic_list_item_visible", "bool", member ~= nil)
    set(path, "posse_position_rawtext", "raw", toRaw(shown.position))
    set(path, "posse_reputation_rawtext", "raw", toRaw(shown.reputation))
    set(path, "posse_hostility_rawtext", "raw", toRaw(shown.hostility))
    set(path, "posse_hostility_level_secondary_color", "hash", shown.hostilityColor or "COLOR_WHITE")
end

--- Writes the posse list: a row's name, its members, its icon and its tick; a
--- row opens the posse's options.
---@param page string
---@param key string
---@param _ table
---@param value table?
local function writePosses(page, key, _, value)
    fillList(Pages.POSSE_LIST, Pages.POSSE_ROW, value or {}, POSSE_TEMPLATE, function(path, posse)
        local enabled = posse.enabled ~= false
        writeItemBase(path, enabled, true, Pages.POSSE_HASH)
        set(path, "dynamic_list_item_link", "hash", enabled and Pages.POSSE_LINK or 0)
        set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(posse.name))
        set(path, "dynamic_list_item_main_img_texture_dic", "hash", POSSE_ICON_DICT)
        set(path, "dynamic_list_item_main_img_texture", "hash", POSSE_ICONS[posse.icon] or 0)
        set(path, "dynamic_list_item_main_img_visible", "bool", posse.icon ~= nil)
        set(path, "dynamic_list_item_tertiary_color", "hash", "COLOR_BLUE")
        set(path, "dynamic_list_item_end_img_texture_dic", "hash", CHECK[1])
        set(path, "dynamic_list_item_end_img_texture", "hash", CHECK[2])
        set(path, "dynamic_list_item_end_img_visible", "bool", posse.checked == true)
        set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", toRaw(posse.members))
        set(path, "dynamic_list_item_secondary_text_visible", "bool", posse.members ~= nil and posse.checked ~= true)
    end, function(posse)
        return { page = page, key = key, item = "posse", id = posse.id }
    end)
end

--- Writes Posse Versus' modes: an enabled mode sends its select hash, and an
--- infighting one opens Team Infighting by its link.
---@param page string
---@param key string
---@param _ table
---@param value table?
local function writeModes(page, key, _, value)
    fillList(Pages.VERSUS_LIST, Pages.VERSUS_ROW, value or {}, MODE_TEMPLATE, function(path, mode, index)
        local enabled = mode.enabled ~= false
        writeItemBase(path, enabled, true, Pages.VERSUS_FOCUS)
        set(path, "dynamic_list_item_link", "hash", enabled and mode.infighting and Pages.VERSUS_INFIGHTING_LINK or 0)
        set(path, "dynamic_list_item_select_hash", "hash", enabled and Pages.VERSUS_SELECT or Pages.VERSUS_FOCUS)
        set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(mode.label))
        set(path, "posse_versus_content_type", "int", index - 1)
    end, function(mode)
        return { page = page, key = key, item = "mode", id = mode.id }
    end)
end

--- Writes member positions: each member's name in its color and position.
---@param page string
---@param key string
---@param _ table
---@param value table?
local function writePositions(page, key, _, value)
    fillList(Pages.POSITION_LIST, Pages.POSITION_ROW, value or {}, POSITION_TEMPLATE, function(path, member)
        local enabled = member.enabled ~= false
        set(path, "dynamic_list_item_enabled", "bool", enabled)
        set(path, "dynamic_list_item_visible", "bool", true)
        set(path, "dynamic_list_item_main_color", "hash", member.color or "COLOR_WHITE")
        set(path, "dynamic_list_item_event_channel_hash", "hash", CHANNEL)
        set(path, "dynamic_list_item_select_hash", "hash", Pages.POSITION_HASH)
        set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(member.name))
        set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", toRaw(member.position))
        set(path, "dynamic_list_item_secondary_color", "hash", "COLOR_WHITE")
        set(path, "dynamic_list_item_secondary_text_visible", "bool", member.position ~= nil)
        set(path, "dynamic_list_item_secondary_text_enabled", "bool", enabled)
        set(path, "dynamic_list_item_main_img_visible", "bool", false)
        set(path, "dynamic_list_item_status_icon_visible", "bool", false)
        set(path, "dynamic_list_item_deco_visible", "bool", false)
    end, function(member)
        return { page = page, key = key, item = "position", id = member.id }
    end)
end

--- Gets a card's mission as the int field takes it: a name's hash, or the number.
---@param mission string|integer?
---@return integer
local function getMissionHash(mission)
    if type(mission) == "string" then return Util.ToSigned(Util.GetHash(mission)) end
    return mission or 0
end

--- Gets the Free Roam Missions difficulty as it shows: its value and index, or
--- nil when it has no values or is hidden.
---@return any value
---@return integer? index
local function getDifficulty()
    local stepper = Menu.Get(GFH_PAGE, "difficulty")
    local values = type(stepper) == "table" and stepper.values or {}
    if #values == 0 or stepper.visible == false then return nil end

    local index = math.max(1, math.min(stepper.index or 1, #values))
    return values[index], index
end

--- Writes the Free Roam Missions page's focused card: its descriptions (the
--- second one the difficulty unless the card has a note) and its Capitale cost.
local function writeGfhPanel()
    local base = Pages.GFH .. "."
    local card = Menu.gfhFocused ~= nil and findById(GFH_PAGE, "missions", Menu.gfhFocused) or nil
    local shown = card or {}
    local description = toRaw(shown.description)
    local note = shown.note
    if note == nil and card then
        note = getDifficulty()
    end

    note = toRaw(note)
    Bind.Set(base .. "item_description", "raw", description)
    Bind.Set(base .. "item_desc_visible", "bool", description ~= "")
    Bind.Set(base .. "item_description2", "raw", note)
    Bind.Set(base .. "item_desc_visible2", "bool", note ~= "")
    Bind.Set(base .. "currency_price_visible", "bool", shown.cost ~= nil)
    Bind.Set(base .. "currency_price", "int", math.floor((shown.cost or 0) + 0.5))
    Bind.Set(base .. "capitali_value_enabled", "bool", shown.affordable ~= false)
end

--- Gets the Free Roam Missions cards of the tab shown: all of them without tabs.
---@param cards table
---@return table shown
local function getTabCards(cards)
    local tabs = Menu.Get(GFH_PAGE, "tabs") or {}
    if #tabs == 0 then return cards end

    local shown = {}
    for _, card in ipairs(cards) do
        if (card.tab or 1) == Menu.gfhTab then
            shown[#shown + 1] = card
        end
    end

    return shown
end

--- Writes a list of mission cards: each card's title, subtitle, picture and
--- marks, and its own fields.
---@param page string
---@param key string
---@param definition table
---@param value table?
local function writeCards(page, key, definition, value)
    local fields = definition.fields
    value = value or {}
    if page == GFH_PAGE then
        value = getTabCards(value)
    end

    fillList(definition.list, definition.row, value, definition.template, function(path, card, index)
        local dict, texture = Bind.ReadImage(card.image)
        writeItemBase(path, card.enabled ~= false, true, definition.focus or definition.hash)
        set(path, "dynamic_list_item_select_hash", "hash", definition.hash)
        if definition.link then
            set(path, "dynamic_list_item_link", "hash", card.enabled ~= false and definition.link or 0)
        end
        if definition.channel then
            set(path, "dynamic_list_item_event_channel_hash", "hash", definition.channel)
        end
        set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(card.title))
        set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", toRaw(card.subtitle))
        set(path, "dynamic_list_item_main_img_texture_dic", "hash", dict or 0)
        set(path, "dynamic_list_item_main_img_texture", "hash", texture or 0)
        set(path, "dynamic_list_item_overlay_tick_visible", "bool", card.done == true)
        set(path, "dynamic_list_item_overlay_time_visible", "bool", card.timed == true)
        if fields.name then
            set(path, fields.name, "raw", Text.ToString(card.title))
        end
        if fields.location then
            set(path, fields.location, "hash", card.location or 0)
        end
        if fields.slot then
            set(path, fields.slot, "int", index - 1)
        end
        if fields.mission then
            set(path, fields.mission, "int", getMissionHash(card.mission))
        end
        if fields.prompt then
            set(path, fields.prompt, "raw", Text.ToString(card.prompt or definition.holdPrompt or LAUNCH_PROMPT))
        end
    end, function(card)
        return { page = page, key = key, item = definition.item, id = card.id }
    end)

    if page == GFH_PAGE then
        writeGfhPanel()
    end
end

--- Writes the Free Roam Missions tab filter: how many tabs, the one shown and its
--- name; no tabs hides it. The cards follow the tab shown.
---@param _ string
---@param _ string
---@param _ table
---@param value table?
local function writeTabs(_, _, _, value)
    local tabs = value or {}
    local base = Pages.GFH .. "."
    Menu.gfhTab = math.max(1, math.min(Menu.gfhTab, #tabs))
    Bind.Set(base .. "filterCount", "int", #tabs)
    Bind.ForceSet(base .. "filterIndex", "int", Menu.gfhTab - 1)
    Bind.Set(base .. "filterLabel", "label", getLabel(tabs[Menu.gfhTab]))

    local definition = Pages.DEFINITIONS[GFH_PAGE].missions
    writeCards(GFH_PAGE, "missions", definition, Menu.Get(GFH_PAGE, "missions"))
end

--- Writes the Free Roam Missions difficulty prompt (its left / right prompt):
--- shown with values, and its text.
---@param _ string
---@param _ string
---@param definition table
---@param value table?
local function writeDifficulty(_, _, definition, value)
    local stepper = value or {}
    local count = #(stepper.values or {})
    local base = Pages.GFH .. ".dynamic_list_item_prompt_dpad_left_right_"
    Bind.Set(base .. "enabled", "bool", count > 0 and stepper.enabled ~= false)
    Bind.Set(base .. "visible", "bool", count > 0 and stepper.visible ~= false)
    Bind.Set(base .. "text", "label", getLabel(stepper.label or Text.GetGameText(definition.label)))
    writeGfhPanel()
end

--- Checks whether an invite shows on a tab.
---@param invite table
---@param tab integer
---@return boolean
local function isOnInviteTab(invite, tab)
    if invite.tab == nil then return true end
    if type(invite.tab) ~= "table" then return invite.tab == tab end

    for _, entry in ipairs(invite.tab) do
        if entry == tab then return true end
    end

    return false
end

--- Gets the invites of the tab shown: all of them without tabs.
---@return table shown
local function getTabInvites()
    local invites = Menu.Get(INVITE_PAGE, "invites") or {}
    local tabs = Menu.Get(INVITE_PAGE, "tabs") or {}
    if #tabs == 0 then return invites end

    local shown = {}
    for _, invite in ipairs(invites) do
        if isOnInviteTab(invite, Menu.inviteTab) then
            shown[#shown + 1] = invite
        end
    end

    return shown
end

--- Writes the details card of the focused invite: its title (the invite's when
--- the card has none), picture, description, player count and sender.
local function writeInviteDetails()
    local base = Pages.INVITE_DETAILS .. "."
    local invite = Menu.inviteFocused ~= nil and findById(INVITE_PAGE, "invites", Menu.inviteFocused) or nil
    local details = invite and invite.details or {}
    local dict, texture = Bind.ReadImage(details.image)
    Bind.Set(base .. "title", "raw", toRaw(details.title or (invite and invite.title)))
    Bind.Set(base .. "txd", "hash", dict or 0)
    Bind.Set(base .. "texture", "hash", texture or 0)
    Bind.Set(base .. "description", "raw", toRaw(details.description))
    Bind.Set(base .. "playerCount", "raw", toRaw(details.players))
    Bind.Set(base .. "associatedGamertag", "raw", toRaw(details.from))
    Bind.Set(Pages.INVITES .. ".isLastFocusedInviteFromPlayer", "bool", invite ~= nil and invite.profile == true)
end

--- Writes one invite row: its title, subtitle and tinted picture, the details
--- view (View opens the details screen) and the profile prompt.
---@param path string The row's container.
---@param invite table
local function writeInvite(path, invite)
    local dict, texture, tint = Bind.ReadImage(invite.image)
    set(path, "dynamic_list_item_enabled", "bool", invite.enabled ~= false)
    set(path, "dynamic_list_item_visible", "bool", true)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_secondary_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_tertiary_color", "hash", tint or "COLOR_WHITE")
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(invite.title))
    set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", toRaw(invite.subtitle))
    set(path, "dynamic_list_item_main_img_texture_dic", "hash", dict or 0)
    set(path, "dynamic_list_item_main_img_texture", "hash", texture or 0)
    set(path, "inviteSupportsDetailsView", "bool", invite.details ~= nil)
    set(path, "dynamic_list_item_prompt_r3_text", "label", PROFILE_PROMPT)
    set(path, "dynamic_list_item_prompt_r3_visible", "bool", invite.profile == true)
end

--- Writes the invites: the count on the root page's Invites row, the rows of the
--- tab shown and the focused invite's details. When the invite the details
--- screen shows is gone, the screen goes back to the list.
---@param page string
---@param key string
---@param _ table
---@param value table?
local function writeInvites(page, key, _, value)
    Bind.Set(Pages.INVITES .. ".invite_count", "raw", tostring(#(value or {})))
    -- Rows built under the details screen lose their prompts, so the list waits
    -- for the focus to come back to it
    Menu.inviteStale = Menu.inviteAway
    if not Menu.inviteAway then
        fillList(Pages.INVITE_LIST, Pages.INVITE_ROW, getTabInvites(), INVITE_TEMPLATE, writeInvite, function(invite)
            return { page = page, key = key, item = "invite", id = invite.id }
        end)
    end
    writeInviteDetails()

    if Menu.inviteDetails ~= nil and not findById(INVITE_PAGE, "invites", Menu.inviteDetails) then
        Menu.inviteDetails = nil
        Flow.RequestTransition(MACHINE, Pages.INVITE_DETAILS_BACK)
    end
end

--- Writes the invites tab filter: how many tabs, the one shown and its name. The
--- invites follow the tab shown.
---@param _ string
---@param _ string
---@param _ table
---@param value table?
local function writeInviteTabs(_, _, _, value)
    local tabs = value or {}
    local base = Pages.INVITES .. "."
    Menu.inviteTab = math.max(1, math.min(Menu.inviteTab, #tabs))
    Bind.Set(base .. "filterCount", "int", #tabs)
    Bind.ForceSet(base .. "filterIndex", "int", Menu.inviteTab - 1)
    Bind.Set(base .. "filter", "label", getLabel(tabs[Menu.inviteTab]))
    writeInvites(INVITE_PAGE, "invites", nil, Menu.Get(INVITE_PAGE, "invites"))
end

--- Writes the telegram mission details page: the focused mission's title,
--- picture and text.
---@param details table?
local function writeCloudDetails(details)
    local base = Pages.CLOUD_DROP .. ".cloud_drop_mission_details_"
    local shown = details or {}
    local dict, texture = Bind.ReadImage(shown.image)
    Bind.Set(base .. "sub_header", "label", getLabel(shown.title))
    Bind.Set(base .. "texture_dictionary", "hash", dict or 0)
    Bind.Set(base .. "texture", "hash", texture or 0)
    Bind.Set(base .. "descirption_0", "raw", toRaw(shown.text))
end

--- Writes a horse list or a vehicle list: each row's name, icon, subtitle and
--- tick.
---@param page string
---@param key string
---@param definition table
---@param value table?
local function writeStable(page, key, definition, value)
    fillList(definition.list, definition.row, value or {}, definition.template, function(path, entry)
        local enabled = entry.enabled ~= false
        local dict, texture = Bind.ReadImage(entry.icon or definition.icon)
        writeItemBase(path, enabled, true, definition.hash)
        set(path, "dynamic_list_item_link", "hash", enabled and definition.link or 0)
        set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(entry.name))
        set(path, "dynamic_list_item_main_img_texture_dic", "hash", dict)
        set(path, "dynamic_list_item_main_img_texture", "hash", texture)
        set(path, "dynamic_list_item_main_img_visible", "bool", true)
        set(path, "dynamic_list_item_end_img_texture_dic", "hash", "menu_textures")
        set(path, "dynamic_list_item_end_img_texture", "hash", "menu_icon_tick")
        set(path, "dynamic_list_item_end_img_visible", "bool", entry.checked == true)
        set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", toRaw(entry.subtitle))
        set(path, "dynamic_list_item_secondary_text_visible", "bool", entry.subtitle ~= nil)
    end, function(entry)
        return { page = page, key = key, item = definition.item, id = entry.id }
    end)
end

--- Gets a whole number from 0 to 10, as a stat bar shows it.
---@param value any
---@return integer
local function toBar(value)
    return math.floor(math.max(0, math.min(tonumber(value) or 0, 10)) + 0.5)
end

--- Writes one of the horse's rings: the meter and its core, each overpowered or
--- not, and the item preview on both. No ring empties it.
---@param name string "health" or "stamina".
---@param ring table?
local function writeRing(name, ring)
    local path = ("%s.horseRpgStats.%s"):format(Pages.STABLE, name)
    local core = ("%s.%sCore"):format(path, name)
    local shown = type(ring) == "table" and ring or {}
    local preview = type(shown.preview) == "table" and shown.preview or nil
    local value = math.max(0, math.min(tonumber(shown.value) or 0, 1))
    local state = math.type(shown.overpowerState) == "integer" and shown.overpowerState or 0
    for _, base in ipairs({ path, core }) do
        Bind.Set(base .. ".overpowered", "bool", shown.overpowered == true)
        Bind.Set(base .. ".overpowerAboutToExpire", "bool", shown.expiring == true)
        Bind.Set(base .. ".overpoweredState", "int", state)
        Bind.Set(base .. ".itemPreview.active", "bool", preview ~= nil)
    end

    Bind.Set(path .. ".normalizedValue", "float", value)
    Bind.Set(path .. ".unlockedMaxAsState", "int", math.type(shown.max) == "integer" and shown.max or 0)
    Bind.Set(path .. ".isMeterDepleted", "bool", value <= 0)
    Bind.Set(path .. ".itemPreview.value", "float", preview and math.max(0, math.min(tonumber(preview.value) or 0, 1)) or 0)
    Bind.Set(path .. ".itemPreview.overpowered", "bool", preview ~= nil and preview.overpowered == true)
    Bind.Set(core .. ".status.state", "int", math.type(shown.core) == "integer" and shown.core or 0)
    Bind.Set(core .. ".itemPreview.status.state", "int", preview and math.type(preview.core) == "integer" and preview.core or 0)
end

-- The horse stat bars: each one's field stem in the stats block and its key in
-- a horse's stats
local HORSE_BARS <const> = {
    { field = "HorseSpeed", key = "speed" },
    { field = "HorseSpeedEquipment", key = "speedEquipment" },
    { field = "HorseSpeedCapacity", key = "speedCapacity" },
    { field = "HorseAcc", key = "acceleration" },
    { field = "HorseAccEquipment", key = "accelerationEquipment" },
    { field = "HorseAccCapacity", key = "accelerationCapacity" },
}

-- The stats block's text lines: the field and the key in a horse's or a
-- vehicle's stats
local STAT_LINES <const> = {
    { field = "HorseHandling", key = "handling" },
    { field = "HorseType", key = "type" },
    { field = "HorseBreed", key = "breed" },
    { field = "HorseCoat", key = "coat" },
    { field = "HorseGender", key = "gender" },
    { field = "VehicleMaxSpeed", key = "maxSpeed" },
    { field = "VehicleAcceleration", key = "acceleration" },
    { field = "VehicleSteering", key = "steering" },
    { field = "VehicleDescription", key = "description" },
}

--- Gets the view the stats block shows: the one the player turned to, else the
--- stats' own.
---@param stats table
---@return string view "stats" or "info".
local function getStableView(stats)
    return Menu.stableView or (stats.view == "info" and "info" or "stats")
end

--- Writes the bonding ring's icon: a level from 0 to 4; none leaves the ring empty.
---@param bonding any
local function writeBonding(bonding)
    local icon = 0
    if math.type(bonding) == "integer" then
        icon = Pages.BONDING_ICON:format(math.max(0, math.min(bonding, Pages.BONDING_MAX)))
    end

    Bind.Set(Pages.STABLE .. ".horseRpgStats.bonding.bondingRankTexture", "hash", icon)
end

--- Writes the stats block: the focused horse's or vehicle's bars, text lines and
--- rings, and whether it shows the stats or the info view.
---@param stats table?
---@param horse boolean Whether a horse is focused.
local function writeStableStats(stats, horse)
    local scene = Pages.STABLE .. ".Scene."
    local shown = type(stats) == "table" and stats or {}
    local view = getStableView(shown)
    Bind.Set(scene .. "stats_block_visible", "bool", stats ~= nil and view == "stats")
    Bind.Set(scene .. "info_block_visible", "bool", stats ~= nil and view == "info")
    for _, line in ipairs(STAT_LINES) do
        local text = (line.field:find("^Horse") ~= nil) == horse and shown[line.key] or nil
        Bind.Set(scene .. line.field, "label", getLabel(text))
    end

    if not horse then return end

    for _, bar in ipairs(HORSE_BARS) do
        Bind.Set(scene .. bar.field .. "Value", "int", toBar(shown[bar.key]))
        Bind.Set(scene .. bar.field .. "MinValue", "int", 0)
        Bind.Set(scene .. bar.field .. "MaxValue", "int", 10)
    end

    writeRing("health", shown.health)
    writeRing("stamina", shown.stamina)
    writeBonding(shown.bonding)
end

--- Writes the stats block for the focused stable row; none focused leaves it.
local function writeFocusedStats()
    local focused = Menu.stableFocused
    if not focused then return end

    writeStableStats((findById(focused.page, focused.key, focused.id) or {}).stats, focused.item == "horse")
end

--- Writes the Form a Posse fee: dollars, or a text; none hides it.
---@param _ string
---@param _ string
---@param _ table
---@param value any
local function writeFee(_, _, _, value)
    local base = "posse_create_data.posse_create_cost_"
    local isMoney = type(value) == "number"
    Bind.Set(base .. "visible", "bool", value ~= nil)
    Bind.Set(base .. "value", "int", isMoney and Format.ToCents(value) or 0)
    Bind.Set(base .. "value_visible", "bool", isMoney)
    Bind.Set(base .. "text", "raw", (value ~= nil and not isMoney) and getLabelString(value) or "")
    Bind.Set(base .. "text_visible", "bool", value ~= nil and not isMoney)
end

--- Writes the posse's name: the settings page's Name row and the hierarchy
--- page's title.
---@param _ string
---@param _ string
---@param _ table
---@param value any
local function writePosseName(_, _, _, value)
    Bind.Set("posse_settings_data.posse_posse_name_raw_text", "raw", toRaw(value))
    Bind.Set("player_menu_data.posse_title_name", "raw", toRaw(value))
end

--- Writes a player's name, color and rank badge to a player row or the player
--- options page's sub header.
---@param path string The row's or the sub header's container.
---@param player table?
local function writePlayerName(path, player)
    local rank = player and player.rank
    local dict, texture = Bind.ReadImage(player and player.icon)
    set(path, "dynamic_list_item_main_color", "hash", player and player.color or "COLOR_WHITE")
    set(path, "dynamic_list_item_raw_text_entry", "raw", player and Text.ToString(player.name) or "")
    set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", rank and Text.ToString(rank) or "")
    set(path, "dynamic_list_item_secondary_text_visible", "bool", rank ~= nil)
    set(path, "dynamic_list_item_end_img_texture_dic", "hash", dict or 0)
    set(path, "dynamic_list_item_end_img_texture", "hash", texture or 0)
    set(path, "dynamic_list_item_end_img_visible", "bool", dict ~= nil)
end

--- Writes the root page's sub header for the local player, as player_menu
--- func_841 does: the name in the posse ally color, the status icon and the rank
--- in its shield.
local function writeRootHeader()
    local path = Pages.PLAYER_HEADER
    local rank = Menu.Get("main", "rank")
    set(path, "dynamic_list_item_enabled", "bool", true)
    set(path, "dynamic_list_item_visible", "bool", true)
    set(path, "dynamic_list_item_status_icon_texture_dic", "hash", "OVERHEAD")
    set(path, "dynamic_list_item_status_icon_texture", "hash", Pages.STATUS_ICONS[Menu.Get("main", "status")])
    set(path, "dynamic_list_item_status_icon_visible", "bool", true)
    writePlayerName(path, {
        name = GetPlayerName(PlayerId()),
        color = "COLOR_POSSE_ALLY",
        rank = rank,
        icon = rank ~= nil and RANK_SHIELD or nil,
    })
end

--- Writes the player options page's sub header: the player picked on the
--- players list. The root page keeps the local player's.
local function writePlayerHeader()
    if Menu.session and Menu.session.screen == "pm_mp" then
        writeRootHeader()
        return
    end

    local path = Pages.PLAYER_HEADER
    set(path, "dynamic_list_item_enabled", "bool", true)
    set(path, "dynamic_list_item_visible", "bool", true)
    set(path, "dynamic_list_item_status_icon_visible", "bool", false)
    writePlayerName(path, findPlayer(Menu.selectedPlayer))
end

--- Writes the players list (the players page's players, or the posse's
--- members); a row opens the player's options.
---@param page string
---@param key string
---@param definition table
---@param value table?
local function writePlayers(page, key, definition, value)
    fillList(Pages.PLAYER_LIST, Pages.PLAYER_ROW, value or {}, PLAYER_TEMPLATE, function(path, player, index)
        local enabled = player.enabled ~= false
        writeItemBase(path, enabled, true, Pages.PLAYER_HASH)
        set(path, "dynamic_list_item_link", "hash", enabled and Pages.PLAYER_LINK or 0)
        set(path, "dynamic_list_item_entry_player_index", "int", index - 1)
        -- The row's bottom line (BOTTOM_SPLIT_IMAGE), head shot slot and status
        -- icon show unless hidden; a row here has none of them
        set(path, "dynamic_list_item_extra_img_one_visible", "bool", false)
        set(path, "dynamic_list_item_main_img_visible", "bool", false)
        set(path, "dynamic_list_item_status_icon_visible", "bool", false)
        writePlayerName(path, player)
    end, function(player)
        return { page = page, key = key, item = definition.item, id = player.id }
    end)
    writePlayerHeader()
end

--- Writes the players list's left / right prompt: its text, and the channel and
--- hash it sends.
---@param _ string
---@param _ string
---@param definition table
---@param value any
local function writeFilterPrompt(_, _, definition, value)
    Bind.Set(definition.path, "raw", Text.ToString(value))
    Bind.Set(Pages.PLAYERS_PAGES .. ".dynamic_list_item_event_channel_hash", "int", Util.ToSigned(Util.GetHash(CHANNEL)))
    Bind.Set(Pages.PLAYERS_PAGES .. ".dynamic_list_item_select_dpad_left_right_select_hash", "int", Util.ToSigned(Pages.FILTER_HASH))
end

--- Writes the player options page's voice chat row: its channel, shown only with
--- one.
---@param _ string
---@param _ string
---@param definition table
---@param value any
local function writeVoiceChat(_, _, definition, value)
    local text = Text.ToString(value)
    set(definition.path, "dynamic_list_item_enabled", "bool", text ~= "")
    set(definition.path, "dynamic_list_item_visible", "bool", text ~= "")
    set(definition.path, "dynamic_list_item_secondary_raw_text_entry", "raw", text)
end

--- Writes a bool field at the datastore's root, as the game's script does: added
--- from the root once, written in place after.
---@param name string The field's name.
---@param value boolean
local function writeRootBool(name, value)
    local handle = Menu.rootFields[name]
    if handle and Bind.IsValid(handle) then
        Databinding.WriteDataBool(handle, value)
        return
    end

    Menu.rootFields[name] = Databinding.AddDataBoolFromPath("", name, value)
end

--- Writes a game text key as the game does, a var string of its label. A var string
--- resolves its label when it is made, giving "" while the label's text isn't
--- loaded, so the key stays in the session's pendingLabels until its field reads
--- text.
---@param page string
---@param key string
---@param path string The field's dotted path.
---@param value any The key's value.
local function writeGameKey(page, key, path, value)
    local name = page .. "." .. key
    local pending = Menu.session.pendingLabels
    local label = Text.GetGameTextKey(value)
    if type(label) ~= "string" then
        pending[name] = nil
        Bind.Set(path, "raw", Text.ToString(value))
        return
    end

    if Bind.fieldKinds[path] == nil then
        Bind.Set(path, "raw", "")
    end
    if Util.IsTrue(DoesTextLabelExist(label)) then
        Bind.WriteVarString(path, label)
    else
        Bind.Set(path, "raw", "")
    end
    pending[name] = { label = label, path = path }
end

-- The writer of each kind that isn't a plain field
local WRITERS <const> = {
    stepper = writeStepper,
    image = writeImage,
    hostility = writeHostility,
    appearance = writeAppearance,
    rows = writeRows,
    emotes = writeEmotes,
    lines = writeLines,
    players = writePlayers,
    dpadPrompt = writeFilterPrompt,
    voiceChat = writeVoiceChat,
    posses = writePosses,
    versus = writeModes,
    positions = writePositions,
    posseFee = writeFee,
    posseName = writePosseName,
    posseDetails = function(_, _, definition, value)
        writePanel(definition.path, value)
    end,
    setting = function() end,
    cards = writeCards,
    tabs = writeTabs,
    invites = writeInvites,
    inviteTabs = writeInviteTabs,
    difficulty = writeDifficulty,
    stable = function(page, key, definition, value)
        writeStable(page, key, definition, value)
        local focused = Menu.stableFocused
        if focused and focused.page == page and focused.key == key then
            writeFocusedStats()
        end
    end,
    hashName = function(_, _, definition, value)
        Bind.Set(definition.path, "hash", Text.ToString(value))
    end,
    cloudTitle = function(_, _, _, value)
        Bind.Set(Pages.CLOUD_DROP .. ".cloud_drop_mission_main_sub_header_rawtext", "raw", toRaw(value))
        Bind.Set(Pages.CLOUD_DROP .. ".cloud_drop_mission_main_sub_header", "label", 0)
    end,
    rootHeader = function()
        if Menu.session.screen == "pm_mp" then
            writeRootHeader()
        end
    end,
    logTab = function(_, _, definition, value)
        Bind.Set(definition.path, "int", Pages.LOG_TABS[value])
    end,
    playlistTitle = function(page, key, definition, value)
        Bind.Set(Pages.CLOUD_DROP .. ".cloud_drop_mission_playlists_subheader", "label", 0)
        writeGameKey(page, key, definition.path, value)
    end,
    emoteFilter = function()
        writeEmotes(nil, Menu.emoteCategory)
    end,
    details = function(_, _, definition, value)
        local text = Text.ToString(value)
        Bind.Set(definition.path, "raw", text)
        Bind.Set(Pages.DEFINITIONS.options.text.path .. "_visibility", "bool", text ~= "")
    end,
    price = function(_, _, definition, value)
        Details.WritePrice(Bind.CreateWriter(definition.path), value)
    end,
}

--- Builds a page's screen again when the row the focus is on was just hidden, as
--- a hidden row keeps the focus. Pages without a refresh link keep it there.
---@param page string
---@param key string
local function refocus(page, key)
    local hash = ROW_HASHES[page] and ROW_HASHES[page][key]
    if not hash or hash ~= Menu.focusedHash or Menu.Get(page, key) ~= false then return end

    Menu.focusedHash = nil
    local refresh = Pages.REFRESH[page]
    Util.Trace("The focused player menu row was hidden:", {
        { "Page", page },
        { "Key", key },
        { "Refresh", refresh and refresh.link or "none" },
    })
    if not refresh then return end

    Menu.refreshing = page
    Flow.RequestTransition(MACHINE, refresh.link)
end

--- Gets the header of the screen shown: the main page's headers entry for the
--- screen or else its page, else the game's header for it, else the main header.
---@return any header
local function getHeader()
    local name = Menu.session and Menu.session.screen
    local screen = Pages.SCREENS[name] or {}
    local headers = Menu.Get("main", "headers") or {}
    local own = headers[name]
    if own == nil and screen.page then
        own = headers[screen.page]
    end

    if own == false or (own == nil and not screen.header) then return Menu.Get("main", "header") end

    return own or Text.GetGameText(screen.header)
end

--- Writes one key to its field, as it shows, and the keys it rewrites. The
--- fields are only there while the menu is open.
---@param page string
---@param key string
local function write(page, key)
    if not Menu.session then return end

    local definition = Pages.DEFINITIONS[page][key]
    for _, other in ipairs(definition.rewrites or {}) do
        write(other[1], other[2])
    end

    if definition.header and Menu.headerPage ~= page then return end
    if definition.playerList and Menu.listPage ~= page then return end

    local value = Menu.Get(page, key)
    local writer = WRITERS[definition.kind]
    if writer then
        writer(page, key, definition, value)
    elseif definition.kind == "raw" then
        Bind.Set(definition.path, "raw", Text.ToString(value))
    elseif definition.kind == "label" then
        Bind.Set(definition.path, "label", getLabel(value))
    elseif definition.kind == "labelString" then
        Bind.Set(definition.path, "raw", getLabelString(value))
    elseif definition.kind == "gameKey" then
        writeGameKey(page, key, definition.path, value)
    elseif definition.kind == "header" then
        writeGameKey(page, key, definition.path, getHeader())
    elseif definition.kind == "none" then
        return
    elseif definition.kind == "color" then
        Bind.Set(definition.path, "hash", value)
    elseif definition.kind == "cents" then
        Bind.Set(definition.path, "int", Format.ToCents(value))
    elseif not definition.path:find(".", 1, true) then
        writeRootBool(definition.path, value)
    else
        Bind.Set(definition.path, definition.kind, value)
    end

    refocus(page, key)
end

--- Writes every key of every page, as they show.
local function writeAll()
    for _, page in ipairs(Pages.ORDER) do
        for _, key in ipairs(Pages.KEY_ORDER[page]) do
            write(page, key)
        end
    end
end

--- Removes the pages' containers and forgets what was written to them.
local function removeContainers()
    for _, container in ipairs(Pages.CONTAINERS) do
        Bind.Remove(container)
    end

    for _, handle in pairs(Menu.rootFields) do
        if Bind.IsValid(handle) then
            Databinding.RemoveDataEntry(handle)
        end
    end

    Menu.rootFields = {}
    Menu.byHandle = {}
    Menu.shownRows = {}
    Menu.shownPaths = {}
    Menu.emoteCategory = nil
    Menu.emoteFocused = nil
    Menu.stableFocused = nil
    Menu.stableView = nil
    Menu.headerPage = "campLocation"
    Menu.selectedPlayer = nil
    Menu.listPage = "players"
    Menu.posseFromList = false
    Menu.gfhTab = 1
    Menu.gfhFocused = nil
    Menu.inviteTab = 1
    Menu.inviteFocused = nil
    Menu.inviteDetails = nil
    Menu.inviteAway = false
    Menu.inviteStale = false
    Menu.focusedHash = nil
    Menu.refreshing = nil
end

--- Sets one key of a page, checking it, and writes it at once when the menu is
--- open.
---@param page string The page.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Menu.Set(page, key, value, resource)
    local keys = Menu.keys[page]
    if not keys then
        return false, ("%q isn't a page: the pages are %s"):format(tostring(page), table.concat(Pages.ORDER, ", "))
    end

    local ok, problem = keys:Set(key, value, resource)
    if not ok then return false, problem end

    write(page, key)
    Util.Trace("A player menu key was set:", {
        { "Page", page },
        { "Key", key },
        { "Resource", resource },
    })
    return true
end

--- Gives back every key a resource set.
---@param resource string The resource.
function Menu.Forget(resource)
    for _, page in ipairs(Pages.ORDER) do
        for _, key in ipairs(Menu.keys[page]:Forget(resource)) do
            write(page, key)
        end
    end
end

-- ===================================================================
-- Events
-- ===================================================================

--- Shows a page's keys in the header the camp location page and the players
--- list share.
---@param page string "campLocation" or "players".
local function showHeader(page)
    Menu.headerPage = page
    for _, key in ipairs(Pages.KEY_ORDER[page]) do
        if Pages.DEFINITIONS[page][key].header then
            write(page, key)
        end
    end
end

--- Shows a page's players in the list the players page and the posse members
--- page share, and its keys in the header.
---@param page string "players" or "posse".
local function showList(page)
    Menu.listPage = page
    Menu.shownRows[Pages.PLAYER_LIST] = nil
    write(page, PLAYER_LISTS[page])
    showHeader(page)
end

--- Sends an event to the resource that opened the menu.
---@param owner string The resource.
---@param name string The event.
---@param event table? The event's fields.
local function send(owner, name, event)
    Consumers.Call(owner, { call = "event", name = name, event = event or {} })
end

--- Answers a posse page's wrapper: moves the flow on with its link and tells the
--- owner.
---@param owner string
---@param name string "focus" or "select".
---@param wrapper table As Pages.WRAPPERS holds it.
---@param hash integer
local function answerWrapper(owner, name, wrapper, hash)
    local event = { page = wrapper.page, item = wrapper.item, hash = hash }
    local link = wrapper.link
    if wrapper.page == "posses" and wrapper.links then
        local posses = Menu.Get("posses", "posses") or {}
        local landing = Menu.Get("posses", "landing") or (#posses > 0 and "list" or "empty")
        link = wrapper.links[landing]
        event.landing = landing
        Menu.posseFromList = false
    elseif wrapper.item == "quitPrompt" then
        local alert = Menu.Get("main", "quitAlert") or "solo"
        link = wrapper.links[alert]
        event.alert = alert
    elseif wrapper.links then
        link = wrapper.links[Menu.posseFromList and "list" or "main"]
    end

    if wrapper.page == "playerOptions" then
        event.player = Menu.selectedPlayer
        Menu.posseFromList = false
    end

    Flow.RequestTransition(MACHINE, link)
    send(owner, name, event)
end

--- Answers a stepper the player turned: keeps the index it shows and tells the
--- owner.
---@param owner string
---@param what table { page, key }.
---@param datastore integer The stepper's container.
local function changeStepper(owner, what, datastore)
    local keys = Menu.keys[what.page]
    local stepper = keys:Get(what.key)
    if type(stepper) ~= "table" then return end

    local count = #(stepper.values or {})
    if count == 0 then return end

    local index = Databinding.ReadDataIntFromParent(datastore, STEPPER_INDEX) % count + 1
    local turned = {}
    for name, value in pairs(stepper) do
        turned[name] = value
    end

    turned.index = index
    keys.values[what.key] = turned
    send(owner, "change", {
        page = what.page,
        key = what.key,
        index = index,
        value = stepper.values[index],
    })
end

--- Turns the Free Roam Missions difficulty a step, keeps the index it shows and
--- tells the owner.
---@param owner string
---@param step integer -1 for the previous value, else the next.
local function turnDifficulty(owner, step)
    local keys = Menu.keys[GFH_PAGE]
    local value, index = getDifficulty()
    if value == nil then return end

    local stepper = keys:Get("difficulty")
    local count = #stepper.values
    index = (index - 1 + (step < 0 and -1 or 1)) % count + 1
    local turned = {}
    for name, entry in pairs(stepper) do
        turned[name] = entry
    end

    turned.index = index
    keys.values.difficulty = turned
    writeGfhPanel()
    send(owner, "change", {
        page = GFH_PAGE,
        key = "difficulty",
        index = index,
        value = stepper.values[index],
        id = Menu.gfhFocused,
    })
end

--- Answers the Free Roam Missions tab filter: shows the tab the UI wrote back and
--- tells the owner.
---@param owner string
local function turnTab(owner)
    local tabs = Menu.Get(GFH_PAGE, "tabs") or {}
    if #tabs == 0 then return end

    local written = Bind.ReadInt(Pages.GFH .. ".filterIndex")
    if math.type(written) == "integer" and written >= 0 and written < #tabs then
        Menu.gfhTab = written + 1
    end

    Menu.gfhFocused = nil
    writeTabs(GFH_PAGE, "tabs", nil, tabs)
    send(owner, "change", {
        page = GFH_PAGE,
        key = "tabs",
        index = Menu.gfhTab,
        value = tabs[Menu.gfhTab],
    })
end

--- Answers the invites tab filter: shows the next or previous tab and tells the
--- owner. The screen writes no tab index back.
---@param owner string
---@param step integer -1 for the previous tab, else the next.
local function turnInviteTab(owner, step)
    local tabs = Menu.Get(INVITE_PAGE, "tabs") or {}
    if #tabs == 0 then return end

    Menu.inviteTab = (Menu.inviteTab - 1 + (step < 0 and -1 or 1)) % #tabs + 1
    Menu.inviteFocused = nil
    writeInviteTabs(INVITE_PAGE, "tabs", nil, tabs)
    send(owner, "change", {
        page = INVITE_PAGE,
        key = "tabs",
        index = Menu.inviteTab,
        value = tabs[Menu.inviteTab],
    })
end

--- Answers the stats / info toggle prompt: turns the stats block to the other
--- view and tells the owner.
---@param owner string
---@param page string "horses" or "vehicles".
---@param hash integer
local function turnStableView(owner, page, hash)
    local focused = Menu.stableFocused
    local entry = focused and findById(focused.page, focused.key, focused.id)
    local stats = entry and type(entry.stats) == "table" and entry.stats or {}
    Menu.stableView = getStableView(stats) == "info" and "stats" or "info"
    writeFocusedStats()
    send(owner, "select", {
        page = page,
        item = "view",
        view = Menu.stableView,
        id = focused and focused.id,
        hash = hash,
    })
end

--- Answers a page's own entry: a screen built again, the camp location, the player
--- options' back, a stable's view or a wrapper row.
---@param session table
---@param name string "focus" or "select".
---@param event table As NativeLib.UiEvents reads it.
---@return boolean handled
local function handleWrapperEvent(session, name, event)
    local hash = event.hash

    -- A screen built again passes its wrapper state: moved on without telling
    -- the owner, as the page didn't open again
    local refreshed = REFRESH_WRAPPERS[hash]
    if name == "select" and refreshed and refreshed == Menu.refreshing then
        Menu.refreshing = nil
        Flow.RequestTransition(MACHINE, WRAPPERS[hash].link)
        return true
    end

    if hash == CAMP_LOCATION_WRAPPER then
        if Config.campLocationNext then
            Flow.RequestTransition(MACHINE, Pages.CAMP_LOCATION_NEXT)
        end

        showHeader("campLocation")
        send(session.owner, name, { page = "camp", item = "setLocation", hash = hash })
        return true
    end

    if hash == PLAYER_OPTIONS_BACK then
        Flow.RequestTransition(MACHINE, Pages.CAMP_LOCATION_NEXT)
        send(session.owner, name, {
            page = "playerOptions",
            item = "back",
            player = Menu.selectedPlayer,
            hash = hash,
        })
        return true
    end

    local stablePage = STABLE_VIEWS[hash]
    if stablePage and name == "select" then
        turnStableView(session.owner, stablePage, hash)
        return true
    end

    local wrapper = WRAPPERS[hash]
    if wrapper then
        answerWrapper(session.owner, name, wrapper, hash)
        return true
    end

    return false
end

--- Shows the list a selected entry opens: the players, or the posse's members.
---@param name string "focus" or "select".
---@param hash integer The entry's hash.
local function showSelectedList(name, hash)
    if name ~= "select" then return end

    if hash == MINIGAME_CONTINUE then
        Flow.RequestTransition(MACHINE, Pages.MINIGAME_CONTINUE_LINK)
    end

    if hash == PLAYERS_ROOT or hash == POSSE_INVITE or hash == MINIGAME_PLAYERS then
        showList("players")
    elseif hash == POSSE_MEMBERS then
        showList("posse")
        writeMemberPanel(nil)
    end
end

--- Writes the panel of a row the player focused or selected, by what the row is.
---@param name string "focus" or "select".
---@param what table The row: page, key, item, id and so on.
---@param hash integer The hash the row sent.
local function writeRowPanel(name, what, hash)
    if what.page == INVITE_PAGE then
        local viewing = name == "select" and hash == INVITE_VIEW
        Menu.inviteFocused = what.id
        Menu.inviteDetails = viewing and what.id or nil
        Menu.inviteAway = viewing
        writeInviteDetails()

        -- Back on the list: the rows changed while the details screen showed
        if not viewing and Menu.inviteStale then
            Menu.inviteStale = false
            writeInvites(INVITE_PAGE, "invites", nil, Menu.Get(INVITE_PAGE, "invites"))
        end
    elseif what.page == GFH_PAGE and name == "focus" then
        Menu.gfhFocused = what.id
        writeGfhPanel()
    elseif what.emote and name == "focus" then
        Menu.emoteFocused = what.id
        writeEmoteDetails(findById("emotes", what.key, what.id))
    elseif what.item == "member" and name == "focus" then
        writeMemberPanel(findPlayer(what.id))
    elseif what.item == "posse" and name == "focus" then
        writePanel(Pages.POSSE_PANEL, (findById("posses", "posses", what.id) or {}).details)
    elseif what.item == "posse" then
        Menu.posseFromList = true
    elseif (what.item == "horse" or what.item == "vehicle") and name == "focus" then
        Menu.stableFocused = {
            page = what.page,
            key = what.key,
            item = what.item,
            id = what.id,
        }
        writeFocusedStats()
    elseif what.item == "position" then
        Menu.positionFocused = what.id
    elseif what.item == "playlist" and name == "focus" then
        local playlist = findById(what.page, what.key, what.id) or {}
        Bind.Set(Pages.CLOUD_DROP .. ".telegram_playlist_desc", "raw", toRaw(playlist.description))
    elseif what.item == "mission" and name == "focus" then
        writeCloudDetails((findById(what.page, what.key, what.id) or {}).details)
    elseif (what.item == "player" or what.item == "member") and name == "select" then
        Menu.selectedPlayer = what.id
        writePlayerHeader()
        writePanel(Pages.POSSE_PANEL, (findPlayer(what.id) or {}).posse)
    end
end

--- Tells the owner about an entry that opens a list, an emote category.
---@param session table
---@param name string "focus" or "select".
---@param event table As NativeLib.UiEvents reads it.
---@param category string The emote category.
local function answerCategory(session, name, event, category)
    if name == "select" then
        Menu.emoteCategory = category
        Menu.emoteFocused = nil
        writeEmotes(nil, category)
    end

    send(session.owner, name, { page = "emotes", item = category, hash = event.hash })
end

--- Tells the owner about a row of a list, after its panel is written.
---@param session table
---@param name string "focus" or "select".
---@param event table As NativeLib.UiEvents reads it.
---@param what table The row.
local function answerRow(session, name, event, what)
    writeRowPanel(name, what, event.hash)
    local item = what.item
    if what.page == INVITE_PAGE and name == "select" and event.hash == INVITE_VIEW then
        item = "view"
    end

    send(session.owner, name, {
        page = what.page,
        item = item or EMOTE_ITEMS[event.hash] or "emote",
        category = what.emote and what.key or nil,
        id = what.id,
        hash = event.hash,
    })
end

--- Tells the owner about a page's own entry, by the hash of its row.
---@param session table
---@param name string "focus" or "select".
---@param event table As NativeLib.UiEvents reads it.
---@param what table? The row the event's container holds.
local function answerItem(session, name, event, what)
    local item = ITEMS[event.hash]
    if what and what.key then
        item = { page = what.page, item = what.key }
    end

    local page = item and item.page
    if item and item.shared and session.page:find("^minigame") then
        page = "minigame"
    end

    local id = nil
    if page == GFH_PAGE then
        id = Menu.gfhFocused
    elseif item and (item.item == "promote" or item.item == "demote") then
        id = Menu.positionFocused
    elseif page == INVITE_PAGE then
        id = Menu.inviteFocused
        -- Decline leaves the details screen by its own link
        if item.item == "delete" then
            Menu.inviteDetails = nil
        end
    end

    send(session.owner, name, {
        page = page,
        item = item and item.item,
        player = page == "playerOptions" and Menu.selectedPlayer or nil,
        id = id,
        hash = event.hash,
    })
end

--- Answers a row the player focused or selected.
---@param session table
---@param event table As NativeLib.UiEvents reads it.
---@param what table? The row the event's container holds.
local function handleRowEvent(session, event, what)
    if event.event == ITEM_UNFOCUSED and event.hash == Menu.focusedHash then
        Menu.focusedHash = nil
    end

    if event.event ~= ITEM_FOCUSED and event.event ~= ITEM_SELECTED then return end

    Menu.focusedHash = event.hash
    local name = event.event == ITEM_FOCUSED and "focus" or "select"
    if handleWrapperEvent(session, name, event) then return end

    showSelectedList(name, event.hash)

    local category = CATEGORIES[event.hash]
    if category then
        answerCategory(session, name, event, category)
    elseif what and what.id ~= nil then
        answerRow(session, name, event, what)
    else
        answerItem(session, name, event, what)
    end
end

--- Answers one of the menu's events: a row focused or selected, a stepper turned.
---@param event table As NativeLib.UiEvents reads it.
local function handle(event)
    local session = Menu.session
    Util.Trace("The player menu sent an event:", {
        { "Event", Util.ToHex(event.event) },
        { "Hash", Util.ToHex(event.hash) },
        { "Datastore", event.datastore },
    })
    if not session then return end

    if event.hash == GFH_DIFFICULTY then
        turnDifficulty(session.owner, event.intParam or 1)
        return
    end

    if event.hash == GFH_TAB and GFH_TAB_EVENTS[event.event] then
        turnTab(session.owner)
        return
    end

    if event.hash == INVITE_FILTER and (event.event == TAB_DECREMENT or event.event == TAB_INCREMENT) then
        turnInviteTab(session.owner, event.event == TAB_DECREMENT and -1 or 1)
        return
    end

    local what = Menu.byHandle[Util.ToUnsigned(event.datastore)]
    if event.event == STEPPER_CHANGED then
        if what and what.key then
            changeStepper(session.owner, what, event.datastore)
        end

        return
    end

    handleRowEvent(session, event, what)
end

-- ===================================================================
-- Opening & Closing
-- ===================================================================

--- Writes again the game text keys whose fields still read "", once their labels
--- are loaded, bypassing the unchanged-value check.
---@param session table The menu's session.
local function retryGameKeys(session)
    local names = {}
    for name in pairs(session.pendingLabels) do
        names[#names + 1] = name
    end

    for _, name in ipairs(names) do
        local entry = session.pendingLabels[name]
        if Bind.ReadRaw(entry.path) ~= "" then
            session.pendingLabels[name] = nil
        elseif Util.IsTrue(DoesTextLabelExist(entry.label)) then
            Util.Trace("A player menu game text read empty and is written again:", {
                { "Key", name },
                { "Label", entry.label },
            })
            Bind.ForceSet(entry.path, "raw", "")
            local page, key = name:match("^(%w+)%.(%w+)$")
            write(page, key)
        end
    end
end

--- Writes Team Infighting's Change Team prompt on the players list's D-pad
--- prompt, as player_menu func_1093 does.
local function writeTeamPrompt()
    local enabled = Menu.Get("posse", "changeTeamEnabled")
    Bind.Set(Pages.PLAYERS_PAGES .. ".dynamic_list_item_prompt_dpad_left_right_text", "raw", Text.ToString(Menu.Get("posse", "changeTeam")))
    Bind.Set(Pages.PLAYERS_PAGES .. ".dynamic_list_item_prompt_dpad_left_right_enabled", "bool", enabled)
    Bind.Set(Pages.PLAYERS_PAGES .. ".dynamic_list_item_prompt_dpad_left_right_visible", "bool", enabled)
    Bind.Set(Pages.PLAYERS_PAGES .. ".dynamic_list_item_event_channel_hash", "int", Util.ToSigned(Util.GetHash(CHANNEL)))
    Bind.Set(Pages.PLAYERS_PAGES .. ".dynamic_list_item_select_dpad_left_right_select_hash", "int", Util.ToSigned(Util.GetHash(Pages.SWAP_TEAM_HASH)))
end

--- Follows the screen shown from the app's activity, as the game's script does,
--- and writes the header when it moved to another titled screen.
---@param session table The menu's session.
local function followScreen(session)
    local activity = App.GetCurrentActivity(APP)
    if activity == session.activity then return end

    session.activity = activity
    local screen = SCREENS[activity]
    if not screen or screen == session.screen then return end

    local previous = session.screen
    session.screen = screen
    Util.Trace("The player menu shows another screen:", { { "Screen", screen } })
    write("main", "header")
    if screen == "pm_mp" then
        writeRootHeader()
    elseif screen == INFIGHTING_SCREEN then
        showList("posse")
        writeTeamPrompt()
    end

    -- The players list's own D-pad prompt again, after Team Infighting's
    if previous == INFIGHTING_SCREEN and screen ~= INFIGHTING_SCREEN then
        for _, key in ipairs({ "filterPrompt", "filterPromptEnabled", "filterPromptVisible" }) do
            write("players", key)
        end
    end
end

--- Runs a frame of the open menu: follows the screen shown, writes the pictures
--- whose dictionaries loaded and the game texts that read empty.
---@return string? reason Never closes it.
local function runFrame()
    UiEvents.Drain(Pages.GFH_CHANNEL, handle)
    local session = Menu.session
    if not session then return nil end

    followScreen(session)

    for name, dict in pairs(session.waiting) do
        if Bind.IsDictReady(dict) then
            local page, key = name:match("^(%w+)%.(%w+)$")
            write(page, key)
        end
    end

    retryGameKeys(session)
    return nil
end

-- The Free Roam Missions page's channel is cleared on launch with the menu's own
App.AddChannel(APP, Pages.GFH_CHANNEL)
local appSession = AppSession.Create({
    name = "player menu",
    app = APP,
    channel = CHANNEL,
    onEvent = handle,
    onFrame = runFrame,
    onFinish = function(reason, interrupt)
        local session = Menu.session
        Menu.session = nil
        removeContainers()
        for _, block in ipairs(session.textBlocks) do
            TextBlockDelete(block)
        end
        Util.Trace("The player menu closed:", {
            { "Owner", session.owner },
            { "Reason", reason },
            { "Interrupt", interrupt or "none" },
        })
        send(session.owner, "closed", { reason = reason, interrupt = interrupt })
    end,
})

--- Checks whether any row of an emotes key has a picture.
---@param rows table[]? The key's rows.
---@return boolean
local function hasRowImage(rows)
    for _, row in ipairs(rows or {}) do
        if row.image then return true end
    end

    return false
end

--- Adds the dictionary of the pictures a key shows, when it shows any.
---@param dicts table<string, boolean>
---@param page string
---@param key string
---@param definition table The key's definition.
local function addKeyDict(dicts, page, key, definition)
    if definition.kind == "image" then
        local dict = Bind.ReadImage(Menu.Get(page, key))
        if dict then
            dicts[dict] = true
        end
    elseif definition.kind == "emotes" and hasRowImage(Menu.Get(page, key)) then
        dicts[Pages.EMOTE_DICT] = true
    elseif definition.kind == "invites" then
        for _, invite in ipairs(Menu.Get(page, key) or {}) do
            for _, image in ipairs({
                invite.image or false,
                invite.details and invite.details.image or false,
            }) do
                local dict = Bind.ReadImage(image)
                if dict then
                    dicts[dict] = true
                end
            end
        end
    end
end

--- Gets the dictionaries of the pictures the pages show.
---@return table<string, boolean> dicts
local function getImageDicts()
    local dicts = {}
    for _, page in ipairs(Pages.ORDER) do
        for key, definition in pairs(Pages.DEFINITIONS[page]) do
            addKeyDict(dicts, page, key, definition)
        end
    end

    return dicts
end

--- Opens the menu with the keys as they are. Only a thread can call it: it waits
--- for the pictures and for the game to launch the app.
---@param owner string The resource that opens it.
---@param options table? page (where it opens: a page of Pages.ENTRIES),
--- interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "page", "disabled", "busy" or
--- an interrupt's reason.
function Menu.Open(owner, options)
    options = type(options) == "table" and options or {}
    local entry = Pages.ENTRIES[options.page or "main"]
    if not entry then return false, "page" end
    if Menu.session then return false, "open" end
    if Interrupts.IsDisabled() then return false, "disabled" end

    local reason, enabled = Interrupts.CheckOpen(options.interrupts)
    if reason then return false, reason end
    if App.IsRunning(APP) or not App.CanLaunch(APP, entry) then return false, "busy" end

    -- Only the blocks this open loads are deleted when it closes
    local textBlocks = {}
    for _, block in ipairs(TEXT_BLOCKS) do
        if not Text.AreBlocksLoaded({ block }) then
            textBlocks[#textBlocks + 1] = block
        end
    end

    Text.LoadBlocks(TEXT_BLOCKS, TEXT_BLOCK_WAIT_MS)
    Bind.WaitForDicts(getImageDicts(), IMAGE_WAIT_MS)
    if Menu.session then return false, "open" end

    Menu.session = {
        owner = owner,
        page = options.page or "main",
        screen = Pages.LANDINGS[options.page or "main"],
        activity = App.GetCurrentActivity(APP),
        waiting = {},
        pendingLabels = {},
        textBlocks = textBlocks,
    }
    for _, definition in pairs(Pages.DEFINITIONS[options.page or "main"] or {}) do
        if definition.header then
            Menu.headerPage = options.page
        end
    end

    writeAll()
    if Menu.session.screen == "pm_mp" then
        writeRootHeader()
    end
    if not App.Launch(APP, entry) then
        Menu.session = nil
        removeContainers()
        return false, "busy"
    end

    appSession:Begin(enabled)
    Util.Trace("The player menu opened:", { { "Owner", owner }, { "Entry", entry } })
    send(owner, "opened", { page = options.page or "main" })
    return true
end

--- Closes the menu, with its close animation.
---@param reason string? Why: "script" by default.
---@return boolean closing False when it isn't open.
function Menu.Close(reason)
    return appSession:Close(reason)
end

--- Moves the open menu to a screen no row links: Member Positions from the posse
--- settings, the vehicle specialty pages from the vehicle stables.
---@param name string "positions" or "vehicleSpecialty".
---@return boolean ok
---@return string? reason "closed", "screen" (not a screen Show knows) or "from"
--- (the menu isn't on the screen that links it).
function Menu.Show(name)
    local session = Menu.session
    if not session then return false, "closed" end

    local shown = Pages.SHOWN[name]
    if not shown then return false, "screen" end
    if SCREENS[App.GetCurrentActivity(APP)] ~= shown.from then return false, "from" end

    if name == "positions" then
        showHeader("posse")
    end
    Flow.RequestTransition(MACHINE, shown.link)
    return true
end

--- Checks whether the menu is open.
---@return boolean open
---@return string? owner The resource that opened it.
function Menu.IsOpen()
    local session = Menu.session
    if not session then return false end
    return true, session.owner
end

--- Closes the menu at once, as when the resource stops and no frame follows. The
--- app closes even when this copy of the resource didn't open it.
function Menu.CloseNow()
    appSession:CloseNow()
end

--- Takes everything back when this resource stops: closes the menu and forgets
--- every key.
function Menu.Release()
    Menu.CloseNow()
    for _, page in ipairs(Pages.ORDER) do
        Menu.keys[page]:Clear()
    end
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    writeAll()
end)
