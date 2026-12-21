-- Writes the lobby's datastores (lobby_data, lobby_main_menu_data,
-- lobby_player_data, lobby_game_options and the side pages' stores) through
-- NativeLib.Bind, which writes only what changed since the lobby opened (each
-- open writes everything). The list rows are
-- containers made once and kept: when the rows a list shows change, the list is
-- cleared and the containers inserted again, as the UI keeps the row it was given
-- for each index. A stepper's values are a hash array of label keys, cleared and
-- filled again when they change

local Util <const> = NativeLib.Util
local Databinding <const> = NativeLib.Natives.Databinding
local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Bind <const> = NativeLib.Bind
local Elements <const> = NativeLobby.Elements

---@class Render
---@field oneWay table<integer, table> Each one way stepper's turn of its array, by
--- its unsigned handle: { offset, count }.
---@field turned table<integer, integer> The index each one way stepper's UI shows,
--- from 0, by its unsigned handle; 0 when the lobby opens.
---@field byHandle table<integer, table> What each row or stepper container is, by
--- its unsigned handle: { kind, id }.
---@field shown table<string, string> The rows each list holds now, as one key.
local Render = {
    byHandle = {},
    oneWay = {},
    turned = {},
    shown = {},
}
NativeLobby.Render = Render

-- The datastore's containers and lists
local DATA <const> = "lobby_data"
local MENU <const> = "lobby_main_menu_data"
local PLAYERS <const> = "lobby_player_data"
local PLAYER_LIST <const> = PLAYERS .. ".lobby_player_collection"
local PLAYER_OPTIONS <const> = "lobby_player_options"
local SUB_HEADER <const> = PLAYER_OPTIONS .. ".lobby_player_sub_header"
local DETAILS <const> = "lobby_details_data"
local OPTIONS <const> = "lobby_game_options"
local OUTFITS <const> = "lobby_outfits_data"
local OUTFIT_LIST <const> = OUTFITS .. ".lobby_outfits_collection"
local STABLE <const> = "lobby_stable_data"
local STABLE_LIST <const> = STABLE .. ".lobby_stable_collection"
local HORSE_STATS <const> = STABLE .. ".horse_rpg_stats"
local INVENTORY <const> = "lobby_starting_inventory_data"
local INVENTORY_LIST <const> = INVENTORY .. ".inventory_collection"
local LOADOUT <const> = "weapon_loadout_types_data"
local WEAPON_LIST <const> = LOADOUT .. ".weapon_loadout_type_collection"
local PURCHASES <const> = "lobby_purchases_data"
local PURCHASE_LIST <const> = PURCHASES .. ".lobby_purchases_collection"
local MISSIONS <const> = "nominate_mission_data"
local MISSION_LIST <const> = MISSIONS .. ".nominate_mission_collection"
local INVITES <const> = "invite_data"
local INVITE_LIST <const> = INVITES .. ".invite_collection"

-- Every list the lobby fills, emptied when it opens and closes
local LISTS <const> = {
    PLAYER_LIST,
    OUTFIT_LIST,
    STABLE_LIST,
    INVENTORY_LIST,
    WEAPON_LIST,
    PURCHASE_LIST,
    MISSION_LIST,
    INVITE_LIST,
}

-- The row templates the lists' dynamic item creator knows
local PLAYER_TEMPLATE <const> = "pm_dynamic_player_entry"
local OUTFIT_TEMPLATE <const> = "pm_dynamic_text_and_end_image"
local HORSE_TEMPLATE <const> = "pm_lobby_stable_horse_entry"
local PURCHASE_TEMPLATE <const> = "lobby_purchases_list_item"
local MISSION_TEMPLATE <const> = "pm_dynamic_text_header_multiline"
local INVITE_TEMPLATE <const> = "pm_invite_item"

-- The channels the pages send on
Render.CHANNEL = "MAIN_LOBBY_HOST"
Render.MENU_CHANNEL = "PLAYER_MENU"

-- What a player row and an outfit row send when focused or selected, as the
-- game's rows do (names unknown)
Render.PLAYER_HASH = -443656498
Render.OUTFIT_HASH = 153098848

-- What the side pages' rows send when focused or selected: the game's names where
-- they are known, its hashes where they aren't
Render.HORSE_HASH = 1582020365
Render.HORSE_INFO_HASH = -2069910617
Render.ITEM_HASH = "NET_UGC_LOBBY_UI_EVENT_STARTING_INVENTORY_SELECT"
Render.WEAPON_HASH = "NET_UGC_LOBBY_UI_EVENT_SELECT_WEAPON_LOADOUT_WEAPON"
Render.PURCHASE_HASH = "NET_UGC_LOBBY_UI_EVENT_PURCHASES_SELECT_ITEM"
Render.PURCHASE_MAX_HASH = "NET_UGC_LOBBY_UI_EVENT_PURCHASES_REFILL_ITEM_TYPE"
Render.MISSION_FOCUS_HASH = 1733453449
Render.MISSION_HASH = -1023243955
Render.INVITE_HASH = "PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT"
Render.INVITEE_HASH = 2063464981

-- The label key of the stable rows' Info prompt (name unknown), and of the invite
-- rows' profile prompt
local INFO_PROMPT <const> = 2077063536
local PROFILE_PROMPT <const> = "IB_GAMERCARD"

-- The end icons that tick the row chosen: the stable's and weapon loadout's check,
-- and the starting inventory's tick
local CHECK <const> = { "hud_textures", "check" }
local TICK <const> = { "generic_textures", "tick" }

-- The page a player row opens
local PLAYER_LINK <const> = "TO_LOBBY_PLAYER_OPTIONS"

for _, list in ipairs(LISTS) do
    Bind.MarkList(list)
end

--- Writes one field of a container.
---@param base string The container's path.
---@param field string The field's name.
---@param kind string The field's kind.
---@param value any The value.
local function set(base, field, kind, value)
    Bind.Set(base .. "." .. field, kind, value)
end

--- Gets the label key a string field shows a text by, for the fields the UI reads
--- as a text key: the game's key, else one made for the text.
---@param text any
---@return string key
local function getLabelString(text)
    if text == nil or text == false then return "" end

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

--- Reads an image: { dict, texture } or "dict:texture".
---@param image any
---@return string? dict
---@return string? texture
local function readImage(image)
    if not image then return nil, nil end

    local dict, texture = Bind.ReadImage(image)
    return dict, texture
end

--- Remembers what a container is, so a UI event about it can be told apart.
---@param path string The container's path.
---@param kind string
---@param id any
local function remember(path, kind, id)
    Render.byHandle[Util.ToUnsigned(Bind.GetContainer(path))] = { kind = kind, id = id }
end

-- ===================================================================
-- Steppers
-- ===================================================================

--- Fills a stepper's array of values, when they changed. The arrays hold label
--- hashes: the option stepper counts and shows a hash array, and shows nothing
--- of a string array (the position row's widget, built for one, shows no value
--- and never wraps).
---@param path string The stepper's container.
---@param values table The values' texts.
local function writeArray(path, values)
    Bind.SetArray(path .. ".dynamic_list_item_option_stepper_items", "label", values)
end

--- Writes a stepper: its label, values, the shown one and its arrows. A one way
--- stepper's UI writes its index but never reads one, so its array is turned to
--- put the wanted value at the index the UI shows (0 when the lobby opens).
---@param path string The stepper's container.
---@param stepper table label, values, index (from 1), visible, enabled, channel,
--- change (the hash it sends when it turns), oneWay.
local function writeStepper(path, stepper)
    local values = type(stepper.values) == "table" and stepper.values or {}
    local count = #values
    local index = math.max(1, math.min(math.floor(tonumber(stepper.index) or 1), math.max(count, 1)))

    -- The index the UI shows, from 0, and the values in the order the array holds
    -- them
    local shown = index - 1
    local ordered = values
    if stepper.oneWay then
        local handle = Util.ToUnsigned(Bind.GetContainer(path))
        shown = count > 0 and (Render.turned[handle] or 0) % count or 0
        local offset = count > 0 and (index - 1 - shown) % count or 0
        ordered = {}
        for position = 1, count do
            ordered[position] = values[(position - 1 + offset) % count + 1]
        end

        Render.oneWay[handle] = { offset = offset, count = count }
    end

    set(path, "dynamic_list_item_enabled", "bool", stepper.enabled)
    set(path, "dynamic_list_item_visible", "bool", stepper.visible)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_event_channel_hash", "hash", stepper.channel)
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(stepper.label))
    writeArray(path, ordered)
    set(path, "dynamic_list_item_option_stepper_visible", "bool", count > 0)
    set(path, "dynamic_list_item_option_stepper_text_enabled", "bool", stepper.enabled)
    set(path, "dynamic_list_item_option_stepper_current_hash", "hash", count > 0 and getLabelHash(values[index]) or 0)
    set(path, "dynamic_list_item_option_stepper_max_index", "int", math.max(count - 1, 0))
    Bind.ForceSet(path .. ".dynamic_list_item_option_stepper_current_index", "int", shown)
    set(path, "dynamic_list_item_left_chevron_enabled", "bool", stepper.enabled and count > 1)
    set(path, "dynamic_list_item_right_chevron_enabled", "bool", stepper.enabled and count > 1)
    set(path, "dynamic_list_item_option_stepper_index_change_ui_event_hash", "hash", stepper.change or 0)
end

--- Reads the index the player turned a stepper to, as the UI writes it back; for a
--- one way stepper, the value its turned array holds there.
---@param datastore integer The stepper's container, from the UI event.
---@return integer index From 1.
function Render.ReadStepperIndex(datastore)
    local written = Databinding.ReadDataIntFromParent(datastore, "dynamic_list_item_option_stepper_current_index")
    local handle = Util.ToUnsigned(datastore)
    local oneWay = Render.oneWay[handle]
    if not oneWay or oneWay.count == 0 then return written + 1 end

    Render.turned[handle] = written % oneWay.count
    return (written + oneWay.offset) % oneWay.count + 1
end

-- ===================================================================
-- Lobby
-- ===================================================================

--- Reads a key of an element of the session.
---@param session table
---@param kind string
---@param id any
---@param key string
---@return any value
local function read(session, kind, id, key)
    local records = session.elements[kind]
    return Elements.Read(kind, id, records and records[id], key)
end

Render.Read = read

--- Creates a function that reads one element's keys, as they show now. It reads
--- nothing for a nil id, as when nothing is focused.
---@param session table
---@param kind string
---@param id any? The element's id.
---@return fun(key: string): any reader
local function createReader(session, kind, id)
    return function(key)
        if id == nil then return nil end
        return read(session, kind, id, key)
    end
end

--- Reads one of the lobby element's keys, as it shows now.
---@param session table
---@param key string
---@return any value
local function readLobby(session, key)
    return read(session, "lobby", "lobby", key)
end

--- Gets the team shown on the teams stepper and the players page, from 1; nil
--- without teams.
---@param session table
---@return integer? index
function Render.GetTeamIndex(session)
    local teams = session.lists.team
    if #teams == 0 then return nil end

    local wanted = readLobby(session, "shownTeam")
    for index, id in ipairs(teams) do
        if id == wanted then return index end
    end

    return 1
end

--- Shows the main page's area under the rows: the nominate tip and mission card
--- while the Nominate row is focused, else the details photo, as the game does.
---@param session table
local function writeNominateArea(session)
    local focus = session.focus
    local nominating = focus ~= nil and focus.kind == "row" and focus.id == "nominate"
    local tip = readLobby(session, "nominateTip")
    set(DATA, "nominate_tip_text_visible", "bool", nominating and tip ~= false and tip ~= nil)
    set(DATA, "nominate_mission_info_visible", "bool", nominating and type(readLobby(session, "mission")) == "table")
    set(DATA, "details_photo_visible", "bool", not nominating and readImage(readLobby(session, "photo")) ~= nil)
end

--- Writes the nominated mission's header, text and picture, and the queue and tip.
---@param session table
local function writeNomination(session)
    local queue = readLobby(session, "queue")
    set(DATA, "nominated_queue_visible", "bool", queue ~= false and queue ~= nil)
    set(DATA, "nominated_queue_text", "raw", queue and Text.ToString(queue) or "")

    writeNominateArea(session)

    local tip = readLobby(session, "nominateTip")
    set(DATA, "nominate_tip_text", "raw", tip and Text.ToString(tip) or "")

    local mission = readLobby(session, "mission")
    local hasMission = type(mission) == "table"
    local missionDict, missionTexture = readImage(hasMission and mission.image)
    set(DATA, "nominate_mission_header_text", "raw", hasMission and Text.ToString(mission.header) or "")
    set(DATA, "nominate_mission_info_text", "raw", hasMission and Text.ToString(mission.text) or "")
    set(DATA, "nominated_mission_info_txd", "int", missionDict and joaat(missionDict) or 0)
    set(DATA, "nominated_mission_info_txt", "int", missionTexture and joaat(missionTexture) or 0)
end

--- Writes the players page's team tabs: one per team, or one tab of every player.
---@param session table
local function writeTeamTabs(session)
    local teamIndex = Render.GetTeamIndex(session)
    local teamId = teamIndex and session.lists.team[teamIndex]
    set(DATA, "filterCount", "int", math.max(#session.lists.team, 1))
    Bind.ForceSet(DATA .. ".filterIndex", "int", (teamIndex or 1) - 1)
    if teamId ~= nil then
        set(DATA, "team_name", "raw", Text.ToString(read(session, "team", teamId, "label")))
        set(DATA, "team_member_count", "raw", Text.ToString(read(session, "team", teamId, "count")))
    else
        set(DATA, "team_name", "raw", Text.ToString(Text.GetGameText("MP_LOBBY_PLAYERS_ALL")))
        set(DATA, "team_member_count", "raw", "")
    end
end

--- Writes the timers.
---@param session table
local function writeTimers(session)
    for id, timer in pairs(Elements.TIMERS) do
        set(DATA, timer.field .. "_enabled", "bool", read(session, "timer", id, "enabled"))
        set(DATA, timer.field .. "_visible", "bool", read(session, "timer", id, "visible"))
        set(DATA, timer.field .. "_time", "raw", Text.ToString(read(session, "timer", id, "time")))
        if timer.text then
            set(DATA, timer.field .. "_text", "raw", getLabelString(read(session, "timer", id, "text")))
        end
    end
end

--- Writes the prompts.
---@param session table
local function writePrompts(session)
    for id, prompt in pairs(Elements.PROMPTS) do
        set(prompt.container, prompt.field .. "_text", "raw", Text.ToString(read(session, "prompt", id, "text")))
        set(prompt.container, prompt.field .. "_visible", "bool", read(session, "prompt", id, "visible"))
        if not prompt.noEnabled then
            set(prompt.container, prompt.field .. "_enabled", "bool", read(session, "prompt", id, "enabled"))
        end
    end
end

--- Writes the title, footer, timers, team tab, photo and the right-hand counters.
---@param session table
local function writeLobby(session)
    set(DATA, "lm_host_visibility", "bool", true)
    set(DATA, "main_title", "raw", Text.ToString(readLobby(session, "title")))
    set(DATA, "sub_title", "raw", Text.ToString(readLobby(session, "subtitle")))
    set(DATA, "main_footer", "raw", Text.ToString(Render.GetFooter(session)))
    set(DATA, "currency_visibility", "bool", readLobby(session, "currency"))
    set(DATA, "ammo_visibility", "bool", readLobby(session, "ammo"))
    set(DATA, "ammo_in_clip", "int", readLobby(session, "ammoClip"))
    set(DATA, "ammo_in_reserve", "int", readLobby(session, "ammoReserve"))
    writeNomination(session)

    local dict, texture = readImage(readLobby(session, "photo"))
    set(DATA, "details_photo_dictionary", "raw", dict or "")
    set(DATA, "details_photo_image", "raw", texture or "")

    writeTeamTabs(session)
    writeTimers(session)
    writePrompts(session)
    set(DETAILS, "job_description", "raw", Text.ToString(readLobby(session, "description")))
    set(DETAILS, "playercount_requirement", "raw", Text.ToString(readLobby(session, "playerCount")))
end

--- Writes a stepper row of the main page: the teams stepper shows the teams, on the
--- team shown.
---@param session table
---@param row table The row's entry of Elements.ROWS.
local function writeStepperRow(session, row)
    local path = MENU .. "." .. row.stepper
    local values = read(session, "row", row.id, "values")
    local index = read(session, "row", row.id, "index")
    if row.id == "teams" then
        values = {}
        for teamIndex, id in ipairs(session.lists.team) do
            values[teamIndex] = read(session, "team", id, "label")
        end

        index = Render.GetTeamIndex(session) or 1
    end

    writeStepper(path, {
        label = read(session, "row", row.id, "label"),
        values = values,
        index = index,
        visible = read(session, "row", row.id, "visible"),
        enabled = read(session, "row", row.id, "enabled"),
        channel = Render.CHANNEL,
        oneWay = row.oneWay,
    })
    remember(path, "row", row.id)
end

--- Writes the main page's rows and its two steppers.
---@param session table
local function writeRows(session)
    for _, row in ipairs(Elements.ROWS) do
        if row.stepper then
            writeStepperRow(session, row)
        else
            if row.visible then
                set(MENU, row.visible, "bool", read(session, "row", row.id, "visible"))
            end

            if row.enabled then
                set(MENU, row.enabled, "bool", read(session, "row", row.id, "enabled"))
            end
        end
    end

    set(MENU, "toggle_backfill_text", "raw", getLabelString(read(session, "row", "backfill", "label")))
    set(MENU, "toggle_backfill_prompt_enabled", "bool", read(session, "row", "backfill", "enabled"))
    set(MENU, "invites_icon_visible", "bool", read(session, "row", "invites", "badge") == true)

    local icon = read(session, "row", "nominate", "icon")
    local dict, texture = readImage(icon)
    set(MENU, "nominate_warning_icon_visible", "bool", dict ~= nil)
    set(MENU, "nominate_txd", "hash", dict or 0)
    set(MENU, "nominate_texture", "hash", texture or 0)
    set(MENU, "nominate_warning_icon_color", "hash", read(session, "row", "nominate", "iconColor") or "COLOR_WHITE")
end

-- ===================================================================
-- Lists
-- ===================================================================

--- Gets the players the players page shows: the shown team's, or every player
--- without teams. Hidden players are left out.
---@param session table
---@return any[] ids
function Render.GetShownPlayers(session)
    local teamIndex = Render.GetTeamIndex(session)
    local teamId = teamIndex and session.lists.team[teamIndex]
    local shown = {}
    for _, id in ipairs(session.lists.player) do
        local onTeam = teamId == nil or read(session, "player", id, "team") == teamId
        if onTeam and read(session, "player", id, "visible") then
            shown[#shown + 1] = id
        end
    end

    return shown
end

--- Writes the fields a list row has in common.
---@param path string The row's container.
---@param enabled boolean
---@param channel string
---@param hash integer What it sends when focused or selected.
local function writeRowBase(path, enabled, channel, hash)
    set(path, "dynamic_list_item_enabled", "bool", enabled)
    set(path, "dynamic_list_item_visible", "bool", true)
    set(path, "dynamic_list_item_event_channel_hash", "hash", channel)
    set(path, "dynamic_list_item_focus_hash", "hash", hash)
    set(path, "dynamic_list_item_select_hash", "hash", hash)
    set(path, "dynamic_list_item_prompt_text", "hash", "IB_SELECT")
    set(path, "dynamic_list_item_prompt_enabled", "bool", enabled)
    set(path, "dynamic_list_item_prompt_visible", "bool", enabled)
end

--- Hides a player row's bottom line (BOTTOM_SPLIT_IMAGE), head shot slot and
--- status icon, which show unless hidden; the rows here have none of them.
---@param path string The row's container.
local function hideRowExtras(path)
    set(path, "dynamic_list_item_extra_img_one_visible", "bool", false)
    set(path, "dynamic_list_item_main_img_visible", "bool", false)
    set(path, "dynamic_list_item_status_icon_visible", "bool", false)
end

--- Writes one player row.
---@param session table
---@param path string
---@param id any The player's id.
---@param index integer The row, from 1.
local function writePlayer(session, path, id, index)
    local value = createReader(session, "player", id)

    writeRowBase(path, value("enabled"), Render.MENU_CHANNEL, Render.PLAYER_HASH)
    set(path, "dynamic_list_item_link", "hash", value("enabled") and PLAYER_LINK or 0)
    set(path, "dynamic_list_item_main_color", "hash", value("color"))
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(value("name")))
    set(path, "dynamic_list_item_entry_player_index", "int", index)
    hideRowExtras(path)

    local rank = value("rank")
    set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", rank and Text.ToString(rank) or "")
    set(path, "dynamic_list_item_secondary_text_visible", "bool", rank ~= false and rank ~= nil)

    local dict, texture = readImage(value("icon"))
    set(path, "dynamic_list_item_end_img_texture_dic", "hash", dict or 0)
    set(path, "dynamic_list_item_end_img_texture", "hash", texture or 0)
    set(path, "dynamic_list_item_end_img_visible", "bool", dict ~= nil)
end

--- Writes one outfit row.
---@param session table
---@param path string
---@param id any The outfit's id.
local function writeOutfit(session, path, id)
    local value = createReader(session, "outfit", id)

    writeRowBase(path, value("enabled"), Render.MENU_CHANNEL, Render.OUTFIT_HASH)
    set(path, "dynamic_list_item_link", "hash", 0)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(value("label")))

    local dict, texture = readImage(value("icon"))
    set(path, "dynamic_list_item_end_img_texture_dic", "hash", dict or 0)
    set(path, "dynamic_list_item_end_img_texture", "hash", texture or 0)
    set(path, "dynamic_list_item_end_img_visible", "bool", dict ~= nil)
end

--- Writes a list's rows, building the list again when the rows it holds changed.
---@param session table
---@param kind string The rows' kind.
---@param ids any[] The rows' element ids, in order.
---@param listPath string
---@param rowPath string The rows' containers' path, with %d for the row.
---@param template string
---@param writer fun(session: table, path: string, id: any, index: integer)
local function writeList(session, kind, ids, listPath, rowPath, template, writer)
    for index, id in ipairs(ids) do
        writer(session, rowPath:format(index), id, index)
    end

    -- The players page and the invite players page share their list
    local parts = { kind }
    for index, id in ipairs(ids) do
        parts[index + 1] = Util.GetValueKey(id)
    end

    local key = table.concat(parts, "|")
    if key == Render.shown[listPath] then return end

    Bind.ClearList(listPath)
    for index, id in ipairs(ids) do
        local path = rowPath:format(index)
        Bind.Insert(listPath, path, template)
        remember(path, kind, id)
    end

    Render.shown[listPath] = key
end

--- Gets the outfits the outfits page shows, leaving out hidden ones.
---@param session table
---@return any[] ids
local function getShownOutfits(session)
    local shown = {}
    for _, id in ipairs(session.lists.outfit) do
        if read(session, "outfit", id, "visible") then
            shown[#shown + 1] = id
        end
    end

    return shown
end

--- Writes the player options page, for the player chosen on the players page.
---@param session table
local function writePlayerOptions(session)
    local player = session.selected
    set(SUB_HEADER, "dynamic_list_item_enabled", "bool", true)
    set(SUB_HEADER, "dynamic_list_item_visible", "bool", true)
    set(SUB_HEADER, "dynamic_list_item_main_color", "hash", player ~= nil and read(session, "player", player, "color") or "COLOR_WHITE")
    set(SUB_HEADER, "dynamic_list_item_raw_text_entry", "raw", player ~= nil and Text.ToString(read(session, "player", player, "name")) or "")

    -- The rank badge at the right of the name, as the player's row shows it
    local rank = player ~= nil and read(session, "player", player, "rank") or nil
    local dict, texture = readImage(player ~= nil and read(session, "player", player, "icon") or nil)
    set(SUB_HEADER, "dynamic_list_item_secondary_raw_text_entry", "raw", rank and Text.ToString(rank) or "")
    set(SUB_HEADER, "dynamic_list_item_secondary_text_visible", "bool", rank ~= false and rank ~= nil)
    set(SUB_HEADER, "dynamic_list_item_end_img_texture_dic", "hash", dict or 0)
    set(SUB_HEADER, "dynamic_list_item_end_img_texture", "hash", texture or 0)
    set(SUB_HEADER, "dynamic_list_item_end_img_visible", "bool", dict ~= nil)

    for _, action in ipairs(Elements.ACTIONS) do
        local value = createReader(session, "action", action.id)

        if action.visible then
            set(PLAYER_OPTIONS, action.visible, "bool", value("visible"))
        end

        if action.enabled then
            set(PLAYER_OPTIONS, action.enabled, "bool", value("enabled"))
        end

        if action.label then
            set(PLAYER_OPTIONS, action.label, "raw", getLabelString(value("label")))
        end

        if action.count then
            set(PLAYER_OPTIONS, action.count, "raw", Text.ToString(value("count")))
        end
    end
end

--- Writes the game options page's steppers.
---@param session table
local function writeOptions(session)
    for _, option in ipairs(Elements.OPTIONS) do
        local value = createReader(session, "option", option.id)

        local path = OPTIONS .. "." .. option.container
        writeStepper(path, {
            label = value("label"),
            values = value("values"),
            index = value("index"),
            visible = value("visible"),
            enabled = value("enabled"),
            channel = Render.MENU_CHANNEL,
            change = option.change,
        })
        remember(path, "option", option.id)
    end
end

-- ===================================================================
-- Side Pages
-- ===================================================================

--- Gets the tab a side page shows, from 1; nil when it has no tabs.
---@param session table
---@param page string The page's id in Elements.PAGES.
---@return integer? tab
function Render.GetTab(session, page)
    local tabs = read(session, "page", page, "tabs")
    local count = type(tabs) == "table" and #tabs or 0
    if count == 0 then return nil end

    return math.max(1, math.min(math.floor(tonumber(read(session, "page", page, "tab")) or 1), count))
end

--- Gets the rows of a kind a page shows: the visible ones, on the tab shown when
--- the page has tabs (a row without a tab shows on every tab), and passing a
--- filter of its own.
---@param session table
---@param kind string
---@param page string? The page whose tab filters the rows.
---@param filter (fun(id: any): boolean)?
---@return any[] ids
function Render.GetShown(session, kind, page, filter)
    local tab = page and Render.GetTab(session, page)
    local shown = {}
    for _, id in ipairs(session.lists[kind]) do
        local itemTab = read(session, kind, id, "tab")
        local onTab = tab == nil or itemTab == nil or itemTab == tab
        if onTab and read(session, kind, id, "visible") and (filter == nil or filter(id)) then
            shown[#shown + 1] = id
        end
    end

    return shown
end

--- Writes a side page's tab: how many there are, the one shown and its name.
---@param session table
---@param page string The page's id in Elements.PAGES.
local function writeTabs(session, page)
    local definition = Elements.PAGES[page]
    local tabs = read(session, "page", page, "tabs")
    local tab = Render.GetTab(session, page)
    local base = definition.container
    set(base, "filterCount", "int", math.max(tab and #tabs or 0, 1))
    Bind.ForceSet(base .. ".filterIndex", "int", (tab or 1) - 1)

    local name = tab and tabs[tab] or ""
    if definition.raw then
        set(base, definition.label, "raw", Text.ToString(name))
    else
        set(base, definition.label, "label", tab and Bind.GetLabel(name) or 0)
    end
end

--- Reads the tab the player turned a side page to: the one the UI wrote back, or
--- the next or previous one when it wrote nothing.
---@param session table
---@param page string The page's id in Elements.PAGES.
---@param step integer 1 for the next tab, -1 for the previous one.
---@return integer? tab From 1; nil when the page has no tabs.
function Render.ReadTab(session, page, step)
    local current = Render.GetTab(session, page)
    if not current then return nil end

    local path = Elements.PAGES[page].container .. ".filterIndex"
    local written = Bind.ReadInt(path)
    Bind.fields[path] = written

    local count = #read(session, "page", page, "tabs")
    if written and written + 1 ~= current and written >= 0 and written < count then
        return written + 1
    end

    return (current - 1 + step) % count + 1
end

--- Writes the end icon that ticks a row.
---@param path string The row's container.
---@param icon table { dict, texture }.
---@param on boolean
local function writeTick(path, icon, on)
    set(path, "dynamic_list_item_end_img_texture_dic", "hash", icon[1])
    set(path, "dynamic_list_item_end_img_texture", "hash", icon[2])
    set(path, "dynamic_list_item_end_img_visible", "bool", on == true)
end

--- Writes a price split into dollars and cents, as the price fields show it.
---@param cents any The price in cents.
---@return string dollars
---@return string cents
local function splitPrice(cents)
    return Format.SplitMoneyTexts(math.max(math.floor(tonumber(cents) or 0), 0) / 100)
end

--- Writes one stable row.
---@param session table
---@param path string
---@param id any The horse's id.
local function writeHorse(session, path, id)
    local value = createReader(session, "horse", id)

    writeRowBase(path, value("enabled"), Render.MENU_CHANNEL, Render.HORSE_HASH)
    set(path, "dynamic_list_item_link", "hash", 0)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(value("name")))
    writeTick(path, CHECK, value("chosen"))
    set(path, "dynamic_list_item_prompt_r3_text", "label", INFO_PROMPT)
    set(path, "dynamic_list_item_prompt_r3_enabled", "bool", true)
    set(path, "dynamic_list_item_prompt_r3_visible", "bool", true)
    set(path, "dynamic_list_item_select_r3_select_hash", "hash", Render.HORSE_INFO_HASH)
end

--- Writes one starting inventory row.
---@param session table
---@param path string
---@param id any The item's id.
local function writeItem(session, path, id)
    writeRowBase(path, read(session, "item", id, "enabled"), Render.CHANNEL, Render.ITEM_HASH)
    set(path, "dynamic_list_item_link", "hash", 0)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(read(session, "item", id, "label")))
    writeTick(path, TICK, read(session, "item", id, "chosen"))
end

--- Writes one weapon row of the weapon loadout's weapons page.
---@param session table
---@param path string
---@param id any The weapon's id.
local function writeWeapon(session, path, id)
    writeRowBase(path, read(session, "weapon", id, "enabled"), Render.CHANNEL, Render.WEAPON_HASH)
    set(path, "dynamic_list_item_link", "hash", 0)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(read(session, "weapon", id, "label")))
    writeTick(path, CHECK, read(session, "weapon", id, "chosen"))
end

--- Writes one purchases row: hold to buy it, and Buy Max when it has one.
---@param session table
---@param path string
---@param id any The purchase's id.
local function writePurchase(session, path, id)
    local value = createReader(session, "purchase", id)

    local enabled = value("enabled")
    local buyMax = value("buyMax")
    local hasMax = buyMax ~= false and buyMax ~= nil
    set(path, "dynamic_list_item_enabled", "bool", enabled)
    set(path, "dynamic_list_item_visible", "bool", true)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_event_channel_hash", "hash", Render.CHANNEL)
    set(path, "dynamic_list_item_focus_hash", "hash", Render.PURCHASE_HASH)
    set(path, "dynamic_list_item_select_hash", "hash", Render.PURCHASE_HASH)
    set(path, "dynamic_list_item_prompt_enabled", "bool", enabled)
    set(path, "dynamic_list_item_prompt_visible", "bool", enabled)
    set(path, "dynamic_list_item_purchase_raw_text_entry", "raw", Text.ToString(value("label")))
    set(path, "uiItemSale", "bool", value("sale") == true)
    set(path, "dynamic_list_item_prompt_option_raw_text", "raw", hasMax and Text.ToString(buyMax) or "")
    set(path, "dynamic_list_item_prompt_option_enabled", "bool", hasMax and enabled)
    set(path, "dynamic_list_item_prompt_option_visible", "bool", hasMax)
    set(path, "dynamic_list_item_prompt_option_select_hash", "hash", Render.PURCHASE_MAX_HASH)
end

--- Writes one mission row of the nominate page: its title and text in its color,
--- and the image at its left in its tint, with a tick on the mission chosen.
---@param session table
---@param path string
---@param id any The mission's id.
local function writeMission(session, path, id)
    local value = createReader(session, "mission", id)

    writeRowBase(path, value("enabled"), Render.MENU_CHANNEL, Render.MISSION_HASH)
    set(path, "dynamic_list_item_focus_hash", "hash", Render.MISSION_FOCUS_HASH)
    set(path, "dynamic_list_item_link", "hash", 0)
    set(path, "dynamic_list_item_main_color", "hash", value("color"))
    set(path, "dynamic_list_item_secondary_color", "hash", "COLOR_WHITE")

    -- The game's row has one multiline text, so the text goes on a line under the
    -- title
    local title = Text.ToString(value("title"))
    local text = Text.ToString(value("text") or "")
    set(path, "dynamic_list_item_raw_text_entry", "raw", text ~= "" and (title .. "~n~" .. text) or title)

    -- The row's tertiary color tints its image
    local dict, texture, tint = Bind.ReadImage(value("image"))
    set(path, "dynamic_list_item_main_img_texture_dic", "hash", dict or 0)
    set(path, "dynamic_list_item_main_img_texture", "hash", texture or 0)
    set(path, "dynamic_list_item_tertiary_color", "hash", tint or "COLOR_WHITE")
    set(path, "dynamic_list_item_overlay_tick_visible", "bool", value("chosen") == true)
end

--- Writes one invite row: its title, text and image, and the profile prompt when
--- it has one.
---@param session table
---@param path string
---@param id any The invite's id.
local function writeInvite(session, path, id)
    local value = createReader(session, "invite", id)

    set(path, "dynamic_list_item_enabled", "bool", value("enabled"))
    set(path, "dynamic_list_item_visible", "bool", true)
    set(path, "dynamic_list_item_event_channel_hash", "hash", Render.MENU_CHANNEL)
    set(path, "dynamic_list_item_main_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_secondary_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_tertiary_color", "hash", "COLOR_WHITE")
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(value("title")))
    set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", Text.ToString(value("text")))

    local dict, texture = readImage(value("image"))
    set(path, "dynamic_list_item_main_img_texture_dic", "hash", dict or 0)
    set(path, "dynamic_list_item_main_img_texture", "hash", texture or 0)

    -- The lobby's flow has no invite details page, so a row sends its select
    set(path, "inviteSupportsDetailsView", "bool", false)
    set(path, "dynamic_list_item_prompt_r3_text", "label", PROFILE_PROMPT)
    set(path, "dynamic_list_item_prompt_r3_visible", "bool", value("profile") == true)
end

--- Writes one row of the invite players page.
---@param session table
---@param path string
---@param id any The invitee's id.
---@param index integer The row, from 1.
local function writeInvitee(session, path, id, index)
    local value = createReader(session, "invitee", id)

    writeRowBase(path, value("enabled"), Render.MENU_CHANNEL, Render.INVITEE_HASH)
    set(path, "dynamic_list_item_link", "hash", 0)
    set(path, "dynamic_list_item_main_color", "hash", value("color"))
    set(path, "dynamic_list_item_raw_text_entry", "raw", Text.ToString(value("name")))
    set(path, "dynamic_list_item_entry_player_index", "int", index)
    hideRowExtras(path)

    local rank = value("rank")
    set(path, "dynamic_list_item_secondary_raw_text_entry", "raw", rank and Text.ToString(rank) or "")
    set(path, "dynamic_list_item_secondary_text_visible", "bool", rank ~= false and rank ~= nil)

    local dict, texture = readImage(value("icon"))
    set(path, "dynamic_list_item_end_img_texture_dic", "hash", dict or 0)
    set(path, "dynamic_list_item_end_img_texture", "hash", texture or 0)
    set(path, "dynamic_list_item_end_img_visible", "bool", dict ~= nil)
end

--- Gets the element focused when it is of a kind.
---@param session table
---@param kind string
---@return any? id
local function getFocused(session, kind)
    local focus = session.focus
    if focus and focus.kind == kind and session.elements[kind][focus.id] then return focus.id end
    return nil
end

--- Gets the horse the stable's panel is about: the focused one, else the chosen
--- one, else the first one.
---@param session table
---@return any? id
local function getPanelHorse(session)
    local horse = getFocused(session, "horse")
    if horse ~= nil then return horse end

    local shown = Render.GetShown(session, "horse", "stable")
    for _, id in ipairs(shown) do
        if read(session, "horse", id, "chosen") then return id end
    end

    return shown[1]
end

--- Writes the stable's horse panel: the focused horse's stats, else the chosen
--- horse's, else the first one's.
---@param session table
local function writeHorseStats(session)
    local horse = getPanelHorse(session)
    local value = createReader(session, "horse", horse)

    local view = read(session, "page", "stable", "view") == "info" and "HRS_IT_INFO" or "HRS_IT_STATS"
    set(HORSE_STATS, "dynamic_list_item_visible", "bool", horse ~= nil)
    set(HORSE_STATS, "horse_rpg_stat_type", "hash", view)
    for _, key in ipairs({ "type", "breed", "gender", "coat", "handling" }) do
        set(HORSE_STATS, ("horse_%s_text"):format(key), "label", Bind.GetLabel(value(key)))
    end

    set(HORSE_STATS, "horse_speed_value", "int", value("speed"))
    set(HORSE_STATS, "horse_speed_min_value", "int", 0)
    set(HORSE_STATS, "horse_speed_max_value", "int", value("speedMax"))
    set(HORSE_STATS, "horse_acceleration_value", "int", value("acceleration"))
    set(HORSE_STATS, "horse_acceleration_min_value", "int", 0)
    set(HORSE_STATS, "horse_acceleration_max_value", "int", value("accelerationMax"))
end

--- Writes the starting inventory's panel: the focused item's title, contents and
--- price.
---@param session table
local function writeItemInfo(session)
    local item = getFocused(session, "item")

    local value = createReader(session, "item", item)

    local title = value("title")
    local contents = value("contents")
    local price = value("price")
    local gold = value("gold")
    local hasPrice = price ~= nil and price ~= false
    local hasGold = gold ~= nil and gold ~= false
    local hasInfo = (title ~= nil and title ~= false) or Text.ToString(contents or "") ~= "" or hasPrice or hasGold
    -- The Price label shows with the panel, so an item without a price shows $0.00
    local showCash = hasPrice or (hasInfo and not hasGold)
    local dollars, cents = splitPrice(hasPrice and price or 0)
    set(INVENTORY, "item_info_visible", "bool", hasInfo)
    set(INVENTORY, "description_title", "label", Bind.GetLabel(title))
    set(INVENTORY, "contents", "raw", Text.ToString(contents or ""))
    set(INVENTORY, "item_use_cash_price", "bool", showCash)
    set(INVENTORY, "item_dollar_price", "raw", showCash and dollars or "")
    set(INVENTORY, "item_cents_price", "raw", showCash and cents or "")
    set(INVENTORY, "item_use_gold_price", "bool", hasGold)
    set(INVENTORY, "item_gold_price", "raw", hasGold and tostring(math.max(math.floor(tonumber(gold) or 0), 0)) or "")
    set(INVENTORY, "item_is_affordable", "bool", value("affordable") ~= false)
end

--- Writes the purchases page's panel: the focused purchase's description, RPG
--- effects and price.
---@param session table
local function writePurchaseInfo(session)
    local purchase = getFocused(session, "purchase")

    local value = createReader(session, "purchase", purchase)

    local description = Text.ToString(value("description") or "")
    local price = value("price")
    local hasPrice = price ~= nil and price ~= false
    set(PURCHASES, "item_description", "raw", description)
    set(PURCHASES, "item_desc_visible", "bool", description ~= "")

    -- The effect icons' panel; its visible field is the game's item_icon_visible
    local effects = value("effects")
    local hasEffects = type(effects) == "table" and next(effects) ~= nil
    set(PURCHASES, "item_icon_visible", "bool", hasEffects)
    NativeLib.Details.WriteEffects(Bind.CreateWriter(PURCHASES .. ".item_effect"), hasEffects and effects or nil)
    set(PURCHASES, "lobby_purchase_refill_price", "int", hasPrice and price or 0)
    set(PURCHASES, "lobby_purchase_refill_price_visible", "bool", hasPrice)
    set(PURCHASES, "lobby_purchase_refill_price_enabled", "bool", value("affordable") ~= false)
    set(PURCHASES, "lobby_purchase_refill_price_text", "label", Bind.GetLabel(value("priceLabel") or Text.GetGameText("MP_LOBBY_PURCHASES_REFILL")))
end

--- Writes the weapon loadout page's slots.
---@param session table
local function writeSlots(session)
    for _, slot in ipairs(Elements.SLOTS) do
        set(LOADOUT, "secondaryText_" .. slot.field, "raw", Text.ToString(read(session, "slot", slot.id, "text")))
        set(LOADOUT, "bEnabled_" .. slot.field, "bool", read(session, "slot", slot.id, "enabled"))
    end
end

--- Writes the invite players page's own fields.
---@param session table
local function writeInvitePlayers(session)
    local inviteAll = read(session, "page", "invitePlayers", "inviteAll") == true

    -- The left / right prompt the page's own input shows, and the text that shows
    -- while no player does
    local prompt = read(session, "page", "invitePlayers", "prompt")
    local hasPrompt = type(prompt) == "table"
    set(PLAYERS, "dynamic_list_item_prompt_dpad_left_right_text", "raw", hasPrompt and Text.ToString(prompt.text or "") or "")
    set(PLAYERS, "dynamic_list_item_prompt_dpad_left_right_visible", "bool", hasPrompt and prompt.visible ~= false)
    set(PLAYERS, "dynamic_list_item_prompt_dpad_left_right_enabled", "bool", hasPrompt and prompt.enabled ~= false)
    set(PLAYERS, "player_list_info_text", "label", Bind.GetLabel(read(session, "page", "invitePlayers", "info") or ""))
    set(DATA, "invite_all_visible", "bool", inviteAll)
    set(DATA, "invite_all_enabled", "bool", inviteAll)
    set(PLAYERS, "show_gamercard_visible", "bool", session.playerPage == "invitePlayers")

    -- The page's second counter and arrows, which the game's script turns off: the
    -- list's own counter and arrows show instead
    set(PLAYERS, "player_list_count_displayed", "bool", false)
    set(PLAYERS, "player_list_display_manual_scroll_lines", "bool", false)
    set(PLAYERS, "display_scroll_arrow_top", "bool", false)
    set(PLAYERS, "display_scroll_arrow_bottom", "bool", false)
    set(PLAYERS, "player_list_current_index", "int", 0)
    set(PLAYERS, "player_list_total_count", "int", 0)
end

--- Writes the side pages: their tabs, panels and lists.
---@param session table
local function writeSidePages(session)
    for page in pairs(Elements.PAGES) do
        writeTabs(session, page)
    end

    writeHorseStats(session)
    writeItemInfo(session)
    writePurchaseInfo(session)
    writeSlots(session)
    writeInvitePlayers(session)

    local slot = session.slot
    local weapons = Render.GetShown(session, "weapon", nil, function(id)
        return slot ~= nil and read(session, "weapon", id, "slot") == slot
    end)

    local invites = Render.GetShown(session, "invite", "invites")
    set(INVITES, "invite_count", "raw", tostring(#invites))

    writeList(session, "horse", Render.GetShown(session, "horse", "stable"), STABLE_LIST, STABLE .. ".Stable_List_Entry_%d", HORSE_TEMPLATE, writeHorse)
    writeList(session, "item", Render.GetShown(session, "item"), INVENTORY_LIST, INVENTORY .. ".Item_List_Root_%d", OUTFIT_TEMPLATE, writeItem)
    writeList(session, "weapon", weapons, WEAPON_LIST, LOADOUT .. ".Weapon_List_Root_%d", OUTFIT_TEMPLATE, writeWeapon)
    writeList(session, "purchase", Render.GetShown(session, "purchase", "purchases"), PURCHASE_LIST, PURCHASES .. ".Purchase_List_Root_%d", PURCHASE_TEMPLATE, writePurchase)
    writeList(session, "mission", Render.GetShown(session, "mission", "missions"), MISSION_LIST, MISSIONS .. ".Mission_List_Root_%d", MISSION_TEMPLATE, writeMission)
    writeList(session, "invite", invites, INVITE_LIST, INVITES .. ".Invite_Root_%d", INVITE_TEMPLATE, writeInvite)
end

-- ===================================================================
-- Footer & Everything
-- ===================================================================

--- Gets what the footer shows: the focused row's tooltip, else the lobby's
--- footer.
---@param session table
---@return any text
function Render.GetFooter(session)
    local focus = session.focus
    if focus then
        local tooltip = read(session, focus.kind, focus.id, "tooltip")
        if tooltip ~= nil and tooltip ~= false and tooltip ~= "" then return tooltip end
    end

    return readLobby(session, "footer")
end

--- Writes what follows the focus, as a row is focused: the footer and the side
--- pages' panels.
---@param session table
function Render.Focus(session)
    set(DATA, "main_footer", "raw", Text.ToString(Render.GetFooter(session)))
    writeNominateArea(session)
    writeHorseStats(session)
    writeItemInfo(session)
    writePurchaseInfo(session)
end

--- Writes everything the lobby shows.
---@param session table
function Render.All(session)
    writeLobby(session)
    writeRows(session)
    writeOptions(session)
    writePlayerOptions(session)
    writeSidePages(session)
    if session.playerPage == "invitePlayers" then
        writeList(session, "invitee", Render.GetShown(session, "invitee", "invitePlayers"), PLAYER_LIST, PLAYERS .. ".Invitee_List_Root_%d", PLAYER_TEMPLATE, writeInvitee)
    else
        writeList(session, "player", Render.GetShownPlayers(session), PLAYER_LIST, PLAYERS .. ".Player_List_Root_%d", PLAYER_TEMPLATE, writePlayer)
    end

    writeList(session, "outfit", getShownOutfits(session), OUTFIT_LIST, OUTFITS .. ".Outfit_List_Root_%d", OUTFIT_TEMPLATE, writeOutfit)
end

--- Reads the team tab the player turned the players page to, as the UI writes the
--- index back itself.
---@return integer index From 1.
function Render.ReadTeamTab()
    local index = Bind.ReadInt(DATA .. ".filterIndex")
    Bind.fields[DATA .. ".filterIndex"] = index
    return (index or 0) + 1
end

--- Gets what a UI event's datastore is: a list row or a stepper.
---@param datastore integer The event's datastore.
---@return table? element { kind, id }.
function Render.Find(datastore)
    return Render.byHandle[Util.ToUnsigned(datastore)]
end

--- Makes the containers and empties the lists, which outlive a restart. Every
--- field is written again, as the mission info screen shares and removes them.
function Render.Begin()
    Bind.ForgetAll()
    Render.oneWay = {}
    Render.turned = {}
    Bind.GetContainer(DATA)
    for _, list in ipairs(LISTS) do
        Bind.ClearList(list)
    end

    Render.shown = {}
    Render.byHandle = {}
end

--- Empties the lists when the lobby closes, so nothing of it shows next time.
function Render.Finish()
    for _, list in ipairs(LISTS) do
        Bind.ClearList(list)
    end

    Render.shown = {}
    Render.byHandle = {}
end
