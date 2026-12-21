-- The player menu's pages and the keys each one takes. For each key: the field
-- (or container) the page's screen reads, its kind (how menu.lua writes it: bool,
-- raw text, label, color, stepper, rows, cards, stable, ...), how a value is
-- checked and its default. A key's rewrites are the keys written again when it
-- changes

local Text <const> = NativeLib.Text
local Bind <const> = NativeLib.Bind
local OwnedKeys <const> = NativeLib.OwnedKeys

---@class Pages
local Pages = {}
NativePlayerMenu.Pages = Pages

-- The containers the pages write, removed when the menu closes
local MENU <const> = "player_menu_data"
local JOBS <const> = "job_list_data"
local MATCH <const> = "match_data"
local CAMP <const> = "camp_data"
local CAMP_SIZE <const> = "camp_size_data"
local CAMP_LOCATION <const> = "camp_location_data"
local POSSE_GENERAL <const> = "posse_general_data"
local STABLES <const> = "player_menu_stables"
local OPTIONS <const> = "options_data"
local EMOTES <const> = "emote_types_data"
local WALK <const> = "player_walk_types_data"
local SPIN <const> = "gun_spinning_types_data"
local PLAYERS_PAGES <const> = "players_pages"
local PLAYER_DATA <const> = "player_data"
local PLAYER_OPTIONS <const> = "player_options_data"
local POSSE_SELECT <const> = "posse_select_data"
local POSSE_OPTIONS <const> = "posse_options_data"
local POSSE_SETTINGS <const> = "posse_settings_data"
local POSSE_CREATE <const> = "posse_create_data"
local POSSE_PLAYER <const> = "posse_player_data"
local POSSE_VERSUS <const> = "posse_versus_data"
local POSITIONS <const> = "posse_member_positions_data"
local MOONSHINE <const> = "moonshine_property_data"
local CLOUD_DROP <const> = "cloud_drop_mission_data"
local SIGHTINGS <const> = "AnimalSightingMissions"
local BOUNTY_REPLAY <const> = "BountyHunterReplayMenu"
local STABLE <const> = "stable_data"
local GFH <const> = "gfh_missions_data"
local MINIGAME <const> = "minigame_data"
local POST_OFFICE <const> = "post_office_data"
local INVITES <const> = "invite_data"

Pages.CONTAINERS = {
    MENU,
    JOBS,
    MATCH,
    CAMP,
    CAMP_SIZE,
    CAMP_LOCATION,
    POSSE_GENERAL,
    STABLES,
    OPTIONS,
    EMOTES,
    WALK,
    SPIN,
    PLAYERS_PAGES,
    PLAYER_DATA,
    PLAYER_OPTIONS,
    POSSE_SELECT,
    POSSE_OPTIONS,
    POSSE_SETTINGS,
    POSSE_CREATE,
    POSSE_PLAYER,
    POSSE_VERSUS,
    POSITIONS,
    MOONSHINE,
    CLOUD_DROP,
    SIGHTINGS,
    BOUNTY_REPLAY,
    STABLE,
    GFH,
    MINIGAME,
    POST_OFFICE,
    INVITES,
}

-- The post office's mail list: a UI item list the screen's creator reads, which
-- has to exist before the menu launches
Pages.POST_OFFICE_LIST = POST_OFFICE .. ".post_office_collection"
Bind.MarkList(Pages.POST_OFFICE_LIST)

-- Free Roam Missions' container and the channel its screen sends on
Pages.GFH = GFH
Pages.GFH_CHANNEL = "GFH_MENU"

-- The UI event kinds a tab filter sends when turned back or on
Pages.TAB_DECREMENT = 0xD4E9057D
Pages.TAB_INCREMENT = 0x29EB385C

-- The invites page's container, its list and rows, the details card the
-- details screen reads, and the hashes a row sends with the details view on
-- (View) and the tab filter sends. The rows' own select hash,
-- PLAYER_MENU_INVITE_ITEM_SCRIPT_EVENT, comes with the row's container
Pages.INVITES = INVITES
Pages.INVITE_LIST = INVITES .. ".invite_collection"
Pages.INVITE_ROW = INVITES .. ".Invite_Root_%d"
Pages.INVITE_DETAILS = INVITES .. ".current_invite_details"
Pages.INVITE_VIEW = "PLAYER_MENU_INVITE_ITEM_VIEW_DETAILS"
Pages.INVITE_FILTER = "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT"
Pages.INVITE_DETAILS_BACK = "back"

-- The root page's voice status icons (OVERHEAD dictionary), by status
Pages.STATUS_ICONS = {
    normal = "OVERHEAD_NORMAL",
    speaker = "OVERHEAD_SPEAKER",
    speakerOff = "OVERHEAD_SPEAKER_OFF",
    leader = "OVERHEAD_LEADER",
}

-- The single player Log's tabs, by the index its tab filter starts on
Pages.LOG_TABS = { tasks = 0, challenges = 1, notifications = 2, invites = 3 }

-- The telegram mission details' fields, written for the focused mission
Pages.CLOUD_DROP = CLOUD_DROP

-- The stable pages' container, whose stats block shows the focused horse or
-- vehicle
Pages.STABLE = STABLE

-- The stats / info toggle prompt's hashes (PLAYER_MENU channel), by the page
-- whose list it turns
Pages.STABLE_VIEW_HASHES = {
    PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT = "horses",
    PLAYER_MENU_VEHICLE_SWAP_STATS_SELECTION_EVENT = "vehicles",
}

-- The bonding ring's icon: horse_rpg_bonding_item converts these hashes of
-- bonding.bondingRankTexture to toast_rpg_level_bonding_horse textures, levels
-- 0 to 4
Pages.BONDING_ICON = "BLIP_HORSE_OWNED_BONDING_%d"
Pages.BONDING_MAX = 4

-- The players list, its rows' containers, the link and hash a row sends, and
-- the player options page's sub header
Pages.PLAYER_LIST = PLAYER_DATA .. ".player_collection"
Pages.PLAYER_ROW = PLAYER_DATA .. ".Player_List_Entry_%d"
Pages.PLAYER_LINK = "to_player_options"
Pages.PLAYER_HASH = 0x0F0D84B7
Pages.PLAYER_HEADER = MENU .. ".player_sub_header"

-- The players list's left / right prompt: its channel and hash, which the game
-- writes as ints
Pages.PLAYERS_PAGES = PLAYERS_PAGES
Pages.FILTER_HASH = 0x89016CD2

-- The emote list, its rows' containers and the dictionary its pictures are in
Pages.EMOTE_CONTAINER = EMOTES
Pages.EMOTE_LIST = EMOTES .. ".emote_specific_type_collection"
Pages.EMOTE_ROW = EMOTES .. ".emote_specific_%d"
Pages.EMOTE_DICT = "multiwheel_emotes"

-- The posse list, its rows' containers, the hash a row sends and its link; the
-- posse description panel of the focused posse (or the picked player's), the
-- posse member panel, and Posse Versus' modes with the hashes a mode sends
Pages.POSSE_LIST = POSSE_SELECT .. ".posse_collection"
Pages.POSSE_ROW = POSSE_SELECT .. ".Posse_Entry_Root_%d"
Pages.POSSE_HASH = 0x11C818C4
Pages.POSSE_LINK = "to_posse_options"
Pages.POSSE_PANEL = POSSE_GENERAL .. ".posse_description_panel"
Pages.MEMBER_PANEL = POSSE_PLAYER .. ".posse_member_description_panel"
Pages.VERSUS_LIST = POSSE_VERSUS .. ".posse_versus_collection"
Pages.VERSUS_ROW = POSSE_VERSUS .. ".Posse_Versus_Root_%d"
Pages.VERSUS_SELECT = 0x3111D25C
Pages.VERSUS_FOCUS = 0x538A2EAA
Pages.VERSUS_INFIGHTING_LINK = "to_versus_infighting"

-- Member positions' list, its rows and the hash a row sends; Team Infighting's
-- Change Team prompt (players_pages' D-pad prompt, player_menu func_1093)
Pages.POSITION_LIST = POSSE_PLAYER .. ".posse_player_and_text_collection"
Pages.POSITION_ROW = POSSE_PLAYER .. ".Posse_Position_Root_%d"
Pages.POSITION_HASH = "PLAYER_MENU_POSSE_MEMBER_POSITION_SELECT_EVENT"
Pages.SWAP_TEAM_HASH = "PLAYER_MENU_POSSE_VERSUS_INFIGHTING_SWAP_TEAM_EVENT"

-- The screens Show moves to, by the link no row of the screen hosting it names
Pages.SHOWN = {
    positions = { from = "pm_posse_settings", link = "to_posse_member_positions" },
    vehicleSpecialty = { from = "pm_stable_vehicles", link = "to_specialty" },
}

-- Quick Join's lines and their containers
Pages.MATCH_LIST = MATCH .. ".match_data_entries"
Pages.MATCH_ROW = MATCH .. ".Match_Entry_%d"

--- Checks a number of dollars.
---@param value any
---@return boolean ok
---@return string want
local function checkMoney(value)
    return type(value) == "number" and value >= 0, "a number of dollars, 0 or more"
end

--- Checks a picture: { dict, texture } or { dict = ..., texture = ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkImage(value)
    return Bind.ReadImage(value) ~= nil, "{ dict, texture }"
end

--- Checks a color: its name, such as "COLOR_RED", or its hash.
---@param value any
---@return boolean ok
---@return string want
local function checkColor(value)
    return type(value) == "string" or math.type(value) == "integer", 'a color name such as "COLOR_RED"'
end

--- Checks a stepper: { values = { text, ... }, index, label, enabled, visible }.
---@param value any
---@return boolean ok
---@return string want
local function checkStepper(value)
    local want = "{ values = { text, ... }, index = n }"
    if type(value) ~= "table" or type(value.values) ~= "table" then return false, want end

    for _, entry in ipairs(value.values) do
        if not Text.IsText(entry) then return false, want end
    end

    if value.index ~= nil and math.type(value.index) ~= "integer" then return false, want end
    if value.label ~= nil and not Text.IsText(value.label) then return false, want end
    return true, want
end

--- Checks a price footer: a table native-lib's price detail reads.
---@param value any
---@return boolean ok
---@return string want
local function checkPrice(value)
    local want = "{ cash = n } or { gold = n }"
    if type(value) ~= "table" then return false, want end
    if value.cash ~= nil and type(value.cash) ~= "number" then return false, want end
    if value.gold ~= nil and type(value.gold) ~= "number" then return false, want end
    return true, want
end

--- Checks a list of rows: { { id, label, checked, enabled }, ... }; an emote
--- row's image and description too.
---@param value any
---@return boolean ok
---@return string want
local function checkRows(value)
    local want = "{ { id = ..., label = text }, ... }"
    if type(value) ~= "table" then return false, want end

    for _, row in ipairs(value) do
        if type(row) ~= "table" or row.id == nil or not Text.IsText(row.label) then
            return false, want
        end
        if row.image ~= nil and Bind.ReadImage(row.image) == nil then return false, want end
        if row.description ~= nil and not Text.IsText(row.description) then return false, want end
    end

    return true, want
end

--- Checks a posse description panel: { leader, reputation, type, hostility,
--- hostilityColor, pictures }.
---@param value any
---@return boolean ok
---@return string want
local function checkPanel(value)
    local want = "{ leader = text, reputation = text, type = text, hostility = text, pictures = { { dict, texture }, ... } }"
    if type(value) ~= "table" then return false, want end

    for _, name in ipairs({ "leader", "reputation", "type", "hostility" }) do
        if value[name] ~= nil and not Text.IsText(value[name]) then return false, want end
    end

    if value.hostilityColor ~= nil and not checkColor(value.hostilityColor) then
        return false, want
    end
    if value.pictures ~= nil and type(value.pictures) ~= "table" then return false, want end
    for _, picture in ipairs(value.pictures or {}) do
        if Bind.ReadImage(picture) == nil then return false, want end
    end

    return true, want
end

--- Checks the players list: { { id, name, rank, color, icon, enabled, position,
--- reputation, hostility, hostilityColor, posse }, ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkPlayers(value)
    local want = "{ { id = ..., name = text }, ... }"
    if type(value) ~= "table" then return false, want end

    for _, player in ipairs(value) do
        if type(player) ~= "table" or player.id == nil or not Text.IsText(player.name) then
            return false, want
        end
        if player.icon ~= nil and Bind.ReadImage(player.icon) == nil then return false, want end
        if player.rank ~= nil and not Text.IsText(player.rank) then return false, want end
        if player.color ~= nil and not checkColor(player.color) then return false, want end
        if player.hostilityColor ~= nil and not checkColor(player.hostilityColor) then
            return false, want
        end
        for _, name in ipairs({ "position", "reputation", "hostility" }) do
            if player[name] ~= nil and not Text.IsText(player[name]) then return false, want end
        end
        if player.posse ~= nil and not checkPanel(player.posse) then return false, want end
    end

    return true, want
end

--- Checks the posse list: { { id, name, members, icon, checked, enabled, details },
--- ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkPosses(value)
    local want = '{ { id = ..., name = text, members = text, icon = "leader" or "deputy" }, ... }'
    if type(value) ~= "table" then return false, want end

    for _, posse in ipairs(value) do
        if type(posse) ~= "table" or posse.id == nil or not Text.IsText(posse.name) then
            return false, want
        end
        if posse.members ~= nil and not Text.IsText(posse.members) then return false, want end
        if posse.icon ~= nil and posse.icon ~= "leader" and posse.icon ~= "deputy" then
            return false, want
        end
        if posse.details ~= nil and not checkPanel(posse.details) then return false, want end
    end

    return true, want
end

--- Checks Posse Versus' modes: { { id, label, enabled }, ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkModes(value)
    local want = "{ { id = ..., label = text }, ... }"
    if type(value) ~= "table" then return false, want end

    for _, mode in ipairs(value) do
        if type(mode) ~= "table" or mode.id == nil or not Text.IsText(mode.label) then
            return false, want
        end
        if mode.infighting ~= nil and type(mode.infighting) ~= "boolean" then return false, want end
    end

    return true, want
end

--- Checks the Form a Posse fee: dollars, or a text such as "Free".
---@param value any
---@return boolean ok
---@return string want
local function checkFee(value)
    local want = "a number of dollars, 0 or more, or a text"
    if type(value) == "number" then return value >= 0, want end
    return Text.IsText(value), want
end

--- Checks where the root page's Posse row lands: "list", "options" or "empty".
---@param value any
---@return boolean ok
---@return string want
local function checkLanding(value)
    return value == "list" or value == "options" or value == "empty", '"list", "options" or "empty"'
end

--- Checks which alert Quit to Free Roam asks with: "solo" or "posseMember".
---@param value any
---@return boolean ok
---@return string want
local function checkQuitAlert(value)
    return value == "solo" or value == "posseMember", '"solo" or "posseMember"'
end

--- Checks a list of mission cards: { { id, title, subtitle, image, done, timed,
--- enabled, location, mission, details, prompt, description, note, cost,
--- affordable, tab }, ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkCards(value)
    local want = "{ { id = ..., title = text }, ... }"
    if type(value) ~= "table" then return false, want end

    for _, card in ipairs(value) do
        if type(card) ~= "table" or card.id == nil or not Text.IsText(card.title) then
            return false, want
        end
        if card.subtitle ~= nil and not Text.IsText(card.subtitle) then return false, want end
        if card.image ~= nil and Bind.ReadImage(card.image) == nil then return false, want end
        if card.location ~= nil and type(card.location) ~= "string" then return false, want end
        if card.cost ~= nil and type(card.cost) ~= "number" then return false, want end
        if card.tab ~= nil and math.type(card.tab) ~= "integer" then return false, want end
        for _, name in ipairs({ "prompt", "description", "note" }) do
            if card[name] ~= nil and not Text.IsText(card[name]) then return false, want end
        end
        if card.mission ~= nil and type(card.mission) ~= "string" and math.type(card.mission) ~= "integer" then
            return false, want
        end
        local details = card.details
        if details ~= nil and (type(details) ~= "table" or (details.image ~= nil and Bind.ReadImage(details.image) == nil)) then
            return false, want
        end
    end

    return true, want
end

--- Checks the tab an invite shows on: a tab's number, or a list of them.
---@param tab any
---@return boolean ok
local function checkInviteTab(tab)
    if math.type(tab) == "integer" then return true end
    if type(tab) ~= "table" then return false end

    for _, entry in ipairs(tab) do
        if math.type(entry) ~= "integer" then return false end
    end

    return true
end

--- Checks the invites: { { id, title, subtitle, image, enabled, profile, tab,
--- details = { title, image, description, players, from } }, ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkInvites(value)
    local want = "{ { id = ..., title = text }, ... }"
    if type(value) ~= "table" then return false, want end

    for _, invite in ipairs(value) do
        if type(invite) ~= "table" or invite.id == nil or not Text.IsText(invite.title) then
            return false, want
        end
        if invite.subtitle ~= nil and not Text.IsText(invite.subtitle) then return false, want end
        if invite.image ~= nil and Bind.ReadImage(invite.image) == nil then return false, want end
        if invite.tab ~= nil and not checkInviteTab(invite.tab) then return false, want end

        local details = invite.details
        if details ~= nil then
            if type(details) ~= "table" then return false, want end
            if details.image ~= nil and Bind.ReadImage(details.image) == nil then
                return false, want
            end
            for _, name in ipairs({ "title", "description", "players", "from" }) do
                if details[name] ~= nil and not Text.IsText(details[name]) then
                    return false, want
                end
            end
        end
    end

    return true, want
end

--- Checks a stable list: { { id, name, subtitle, icon, checked, enabled, stats },
--- ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkStable(value)
    local want = "{ { id = ..., name = text, stats = { ... } }, ... }"
    if type(value) ~= "table" then return false, want end

    for _, entry in ipairs(value) do
        if type(entry) ~= "table" or entry.id == nil or not Text.IsText(entry.name) then
            return false, want
        end
        if entry.subtitle ~= nil and not Text.IsText(entry.subtitle) then return false, want end
        if entry.icon ~= nil and Bind.ReadImage(entry.icon) == nil then return false, want end
        if entry.stats ~= nil and type(entry.stats) ~= "table" then return false, want end
    end

    return true, want
end

--- Checks a number of difficulty stars: 0 to 5.
---@param value any
---@return boolean ok
---@return string want
local function checkStars(value)
    return math.type(value) == "integer" and value >= 0 and value <= 5, "a whole number of stars, 0 to 5"
end

--- Checks the root page's status icon: "normal", "speaker", "speakerOff" or
--- "leader".
---@param value any
---@return boolean ok
---@return string want
local function checkStatus(value)
    return Pages.STATUS_ICONS[value] ~= nil, '"normal", "speaker", "speakerOff" or "leader"'
end

--- Checks a Log tab: "tasks", "challenges", "notifications" or "invites".
---@param value any
---@return boolean ok
---@return string want
local function checkLogTab(value)
    return Pages.LOG_TABS[value] ~= nil, '"tasks", "challenges", "notifications" or "invites"'
end

--- Checks the pages' own headers: { [page] = text or false, ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkHeaders(value)
    local want = "{ [page] = text or false, ... }"
    if type(value) ~= "table" then return false, want end

    for page, header in pairs(value) do
        if type(page) ~= "string" or (header ~= false and not Text.IsText(header)) then
            return false, want
        end
    end

    return true, want
end

--- Checks a list of texts: { text, ... }.
---@param value any
---@return boolean ok
---@return string want
local function checkLines(value)
    local want = "{ text, ... }"
    if type(value) ~= "table" then return false, want end

    for _, line in ipairs(value) do
        if not Text.IsText(line) then return false, want end
    end

    return true, want
end

--- Makes a bool key.
---@param path string
---@param default boolean
---@return table definition
local function bool(path, default)
    return { path = path, kind = "bool", check = OwnedKeys.CheckBoolean, default = default }
end

--- Makes a text key of a kind: raw by default, or another text kind.
---@param path string
---@param kind string?
---@param default any?
---@return table definition
local function text(path, kind, default)
    return {
        path = path,
        kind = kind or "raw",
        check = OwnedKeys.CheckText,
        default = default or "",
    }
end

--- Makes a color key.
---@param path string
---@return table definition
local function color(path)
    return { path = path, kind = "color", check = checkColor, default = "COLOR_WHITE" }
end

--- Makes a money key, in dollars.
---@param path string
---@return table definition
local function money(path)
    return { path = path, kind = "cents", check = checkMoney, default = 0 }
end

--- Makes a picture key: two hash fields, and a visible field when the page has one.
---@param dict string The dictionary's field.
---@param texture string The texture's field.
---@param visible string? The visible field.
---@return table definition
local function image(dict, texture, visible)
    return { kind = "image", dict = dict, texture = texture, visible = visible, check = checkImage }
end

--- Checks whether matchmaking runs, as the matchmaking page's active key says.
---@return boolean
local function isMatchmaking()
    return NativePlayerMenu.Menu.Get("matchmaking", "active") == true
end

--- Makes a stepper key on a dynamic list item container, sending its focus and
--- change hashes on the menu's channel.
---@param path string The container.
---@param label string The game's label key for its text.
---@param change string|integer The hash it sends when turned.
---@param focus string|integer? The hash it sends when focused.
---@return table definition
local function stepper(path, label, change, focus)
    return {
        path = path,
        kind = "stepper",
        check = checkStepper,
        label = label,
        change = change,
        focus = focus,
    }
end

--- Makes a list key: rows of the game's text and end image template, each
--- sending a hash when focused or selected.
---@param list string The list.
---@param row string Its rows' containers, with %d for the row's index.
---@param hash string|integer The hash a row sends.
---@param item string The item an event about a row names.
---@param field string? The row's own int field the game writes its index to.
---@param template string? The rows' template, when not the plain text and end
--- image.
---@param prompt string? The rows' Select prompt label, when not IB_SELECT.
---@return table definition
local function rows(list, row, hash, item, field, template, prompt)
    return {
        kind = "rows",
        list = list,
        row = row,
        hash = hash,
        item = item,
        field = field,
        template = template,
        prompt = prompt,
        check = checkRows,
    }
end

--- Makes a mission card list key: rows of the game's large image and stacked
--- text template (or another), each sending a hash when selected.
---@param list string The list.
---@param row string Its rows' containers, with %d for the row's index.
---@param select integer The hash a row sends when selected.
---@param focus integer? The hash it sends when focused, when not the select one.
---@param item string The item an event about a row names.
---@param fields table? The row's own fields: name (its title, raw), location
--- (its map location hash), slot (its index), mission (its mission hash) and
--- prompt (its hold prompt's raw text).
---@param template string? The rows' template.
---@param channel string? The channel its rows send on, when not the menu's.
---@param holdPrompt any? The hold prompt's text for a card with none.
---@return table definition
local function cards(list, row, select, focus, item, fields, template, channel, holdPrompt)
    return {
        channel = channel,
        holdPrompt = holdPrompt,
        kind = "cards",
        list = list,
        row = row,
        hash = select,
        focus = focus,
        item = item,
        fields = fields or {},
        template = template or "pm_dynamic_large_image_and_stacked_text",
        check = checkCards,
    }
end

--- Gives a list key's rows a link: an enabled row moves the flow on with it
--- when selected.
---@param definition table
---@param link integer The link's hash.
---@return table definition
local function linked(definition, link)
    definition.link = link
    return definition
end

--- Makes an emote category key: the emote rows the list shows once the player
--- picks the category.
---@param label string The category's game label.
---@param hash string The hash the category's row sends.
---@return table definition
local function emotes(label, hash)
    return { kind = "emotes", label = label, hash = hash, check = checkRows }
end

--- Marks a key as one of the header the camp location page and the players list
--- share: it shows only while its page owns the header.
---@param definition table
---@return table definition
local function shared(definition)
    definition.header = true
    return definition
end

--- Marks a key as the list of players the players page and the posse members
--- page share: it shows only while its page owns the list.
---@param definition table
---@return table definition
local function playerList(definition)
    definition.playerList = true
    return definition
end

-- Each page's keys, by page id
Pages.DEFINITIONS = {
    -- The frame (sidemenu_pm), the root page (root_options) and Camp & Properties
    main = {
        header = text(MENU .. ".header_text", "header"),
        headers = {
            kind = "none",
            check = checkHeaders,
            default = {},
            rewrites = { { "main", "header" } },
        },
        footer = text(MENU .. ".footer_tooltip_text"),
        rank = { kind = "rootHeader", check = OwnedKeys.CheckText },
        status = { kind = "rootHeader", check = checkStatus, default = "normal" },
        footerColor = color(MENU .. ".footer_tooltip_color"),
        playersEnabled = bool(MENU .. ".player_menu_players_enabled", false),
        invitesEnabled = bool(MENU .. ".player_menu_invites_enabled", false),
        invitesBadge = bool(MENU .. ".player_menu_invites_icon_visible", false),
        invitePlayersEnabled = bool(MENU .. ".player_menu_invite_players_enabled", false),
        telegramsEnabled = bool(MENU .. ".player_menu_telegrams_enabled", false),
        pinnedEnabled = bool(MENU .. ".player_menu_pinned_enabled", false),
        logEnabled = bool(MENU .. ".player_menu_log_enabled", false),
        dailyChallengesEnabled = bool(MENU .. ".player_menu_daily_challenges_enabled", false),
        dailyChallengesFocused = bool(MENU .. ".player_menu_daily_challenges_focused", false),
        posseEnabled = bool(MENU .. ".player_menu_posse_enabled", true),
        campAndPropertiesEnabled = bool(MENU .. ".player_menu_camp_and_property_enabled", true),
        campAndPropertiesVisible = bool(MENU .. ".player_menu_camp_and_property_visible", true),
        stablesEnabled = bool(MENU .. ".player_menu_stables_enabled", true),
        jobsEnabled = bool(MENU .. ".player_menu_jobs_enabled", true),
        jobsText = text(JOBS .. ".jobs_text", "labelString", function()
            return Text.GetGameText(isMatchmaking() and "MATCHMAKING_ACTIVE_LINK" or "MATCHMAKING_LINK")
        end),
        jobsPromptVisible = bool(JOBS .. ".select_prompt_visible", true),
        optionsVisible = bool(MENU .. ".options_menu_visible", true),
        optionsEnabled = bool(MENU .. ".player_menu_options_enabled", true),
        quitVisible = bool(MENU .. ".player_menu_quit_to_free_roam", false),
        quitAlert = { kind = "setting", check = checkQuitAlert },
        cancelMatchmakingVisible = bool(MATCH .. ".cancel_matchmaking_visible", isMatchmaking),
        campEnabled = bool(MENU .. ".player_menu_camp_enabled", true),
        moonshineEnabled = bool(MENU .. ".player_menu_moonshine_property_enabled", false),
        moonshineInviteEnabled = bool(MENU .. ".moonshine_property.invite_enabled", false),
        moonshineLocationEnabled = bool(MENU .. ".moonshine_property.location_enabled", false),
    },

    -- The camp page (camp) and Camp Stats (camp_stats)
    camp = {
        hasCamp = bool(CAMP .. ".local_player_has_camp", false),
        locationEnabled = bool(CAMP .. ".set_camp_location_enabled", true),
        statsEnabled = bool(CAMP .. ".camp_stats_enabled", true),
        flag = stepper(CAMP .. ".camp_flag_status_root", "NET_CAMP_FLAG_STATUS", "satchel_ui_script_option_stepper_event_camp_flag_status_selection", "PLAYER_MENU_FLAG_STATUS_SCRIPT_EVENT"),
        district = text(MENU .. ".camp_district_text"),
        size = text(MENU .. ".camp_size_text"),
        dailyFee = money(MENU .. ".camp_daily_fee"),
        description = text(MENU .. ".camp_location_desc"),
        image = image(MENU .. ".camp_image_texture_dictionary", MENU .. ".camp_image_texture"),
    },

    -- The camp size page (camp_size)
    campSize = {
        smallEnabled = bool(CAMP_SIZE .. ".camp_size_smallest_enabled", true),
        largeEnabled = bool(CAMP_SIZE .. ".camp_size_largest_enabled", true),
        description = text(CAMP_SIZE .. ".camp_size_description_text", "label"),
        dailyFee = money(CAMP_SIZE .. ".camp_size_daily_price"),
        dailyFeeEnabled = bool(CAMP_SIZE .. ".camp_size_daily_price_enabled", true),
    },

    -- The camp location page (camp_location)
    campLocation = {
        title = shared(text(POSSE_GENERAL .. ".posse_subheader_label", "label")),
        titleArrows = shared(bool(POSSE_GENERAL .. ".posse_subheader_nav_visible", false)),
        locations = rows(CAMP_LOCATION .. ".camp_location_collection", CAMP_LOCATION .. ".Camp_Location_Root_%d", 0x5F8C83CD, "location"),
        image = image(CAMP_LOCATION .. ".camp_district_image_texture", CAMP_LOCATION .. ".camp_district_image"),
        price = money(CAMP_LOCATION .. ".camp_selection_price"),
        priceEnabled = bool(CAMP_LOCATION .. ".camp_selection_price_enabled", false),
    },

    -- The stables index (stables)
    stables = {
        horsesEnabled = bool(STABLES .. ".horses_enabled", true),
        horsesVisible = bool(STABLES .. ".horses_visible", true),
        vehiclesEnabled = bool(STABLES .. ".vehicles_enabled", true),
        vehiclesVisible = bool(STABLES .. ".vehicles_visible", true),
    },

    -- Online Options (mp_options)
    options = {
        respawnEnabled = bool(OPTIONS .. ".kill_yourself_enabled", true),
        voice = stepper(OPTIONS .. ".voice_options_root", "NM_FR_VOICE_OPTIONS_LINK", "satchel_ui_script_option_stepper_event_voice_chat_selection", "PLAYER_MENU_VOICE_CHAT_FOCUS_EVENT"),
        session = stepper(OPTIONS .. ".session_preference_root", "NM_FR_SESSION_PREFERENCE_LINK", "satchel_ui_script_option_stepper_event_session_preference_selection", "PLAYER_MENU_SESSION_PREFERENCE_FOCUS_EVENT"),
        passive = stepper(OPTIONS .. ".passive_options_root", "NM_FR_PASSIVE_OPTIONS_LINK", "satchel_ui_script_option_stepper_event_passive_selection", "PLAYER_MENU_PASSIVE_FOCUS_EVENT"),
        emotesEnabled = bool(EMOTES .. ".emote_options_enabled", false),
        walkStylesEnabled = bool("walk_options_enabled", false),
        gunSpinningEnabled = bool("gun_spinning_enabled", false),
        hostility = {
            kind = "hostility",
            path = OPTIONS .. ".hostility_options_root",
            check = OwnedKeys.CheckText,
        },
        hostilityColor = { kind = "hostility", check = checkColor, default = "COLOR_WHITE" },
        changeAppearanceEnabled = {
            kind = "appearance",
            path = OPTIONS .. ".change_appearance_options_root",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        changeAppearanceNew = {
            kind = "appearance",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        changeAppearanceSale = {
            kind = "appearance",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        image = image(OPTIONS .. ".details_photo_dictionary", OPTIONS .. ".details_photo_image", OPTIONS .. ".details_photo_visibility"),
        imageColor = color(OPTIONS .. ".details_photo_color"),
        text = {
            kind = "details",
            path = OPTIONS .. ".details_text",
            check = OwnedKeys.CheckText,
            default = "",
        },
        price = { kind = "price", path = OPTIONS .. ".price_details", check = checkPrice },
    },

    -- Quick Join (matchmaking): the matchmaking lines, and whether matchmaking
    -- runs, which the root page's Quick Join row and Exit Matchmaking prompt show
    matchmaking = {
        lines = { kind = "lines", check = checkLines },
        active = {
            kind = "setting",
            check = OwnedKeys.CheckBoolean,
            default = false,
            rewrites = { { "main", "jobsText" }, { "main", "cancelMatchmakingVisible" } },
        },
    },

    -- The emote types and an emote type's emotes (emote_selector_types,
    -- emote_selector_specific_emotes)
    emotes = {
        greets = emotes("EMOTE_CATEGORY_NAME_GREET", "PLAYER_MENU_EMOTE_TYPES_GREET_EVENT"),
        taunts = emotes("EMOTE_CATEGORY_NAME_ANTAGONIZE", "PLAYER_MENU_EMOTE_TYPES_ANTAGONIZE_EVENT"),
        actions = emotes("EMOTE_CATEGORY_NAME_ACTIONS", "PLAYER_MENU_EMOTE_TYPES_ACTION_EVENT"),
        reactions = emotes("EMOTE_CATEGORY_NAME_REACTIONS", "PLAYER_MENU_EMOTE_TYPES_REACTION_EVENT"),
        showingEquipped = { kind = "emoteFilter", check = OwnedKeys.CheckBoolean, default = false },
    },

    -- The walk styles (walk_style_selector)
    walkStyles = {
        styles = rows(WALK .. ".player_walk_types_collection", WALK .. ".walk_type_%d", 0x8ECB5A33, "style", "dynamic_list_item_walk_enum"),
    },

    -- Gun spinning's tricks (gun_spinning_selector)
    gunSpinning = {
        tricks = rows(SPIN .. ".player_gun_spinning_collection", SPIN .. ".gun_spin_type_%d", 0x0B2D6197, "trick", "dynamic_list_item_spin_enum"),
        previewEnabled = bool(SPIN .. ".player_options_prompt_preview_enabled", false),
    },

    -- The players list (players_pages, invite_players): its header is the
    -- camp location page's, shown once the player opens Players
    players = {
        filter = shared(text(POSSE_GENERAL .. ".posse_subheader_label", "label")),
        filterArrows = shared(bool(POSSE_GENERAL .. ".posse_subheader_nav_visible", false)),
        players = playerList({ kind = "players", check = checkPlayers, item = "player" }),
        filterPrompt = text(PLAYERS_PAGES .. ".dynamic_list_item_prompt_dpad_left_right_text", "dpadPrompt"),
        filterPromptEnabled = bool(PLAYERS_PAGES .. ".dynamic_list_item_prompt_dpad_left_right_enabled", false),
        filterPromptVisible = bool(PLAYERS_PAGES .. ".dynamic_list_item_prompt_dpad_left_right_visible", false),
        inviteAllEnabled = bool(PLAYERS_PAGES .. ".invite_all_enabled", false),
        inviteAllVisible = bool(PLAYERS_PAGES .. ".invite_all_visible", false),
    },

    -- A player's options (player_options, player_report_cheating): its rows'
    -- Enabled and Visible are added below; the sub header shows the player picked
    playerOptions = {
        voiceChat = text(PLAYER_OPTIONS .. ".voiceChatChannel", "voiceChat"),
        muteText = text(PLAYER_OPTIONS .. ".player_options_prompt_mute_player_text", "label"),
        muteEnabled = bool(PLAYER_OPTIONS .. ".player_options_prompt_mute_player_enabled", false),
        muteVisible = bool(PLAYER_OPTIONS .. ".player_options_prompt_mute_player_visible", false),
        abilityLoadoutVisible = bool(PLAYER_OPTIONS .. ".view_ability_loadout_focused", false),
        reportText = text(PLAYER_OPTIONS .. ".report_data.report_player_text"),
    },

    -- The posse list and its empty page (posse_join_list, posse_join_list_empty):
    -- where the root page's Posse row lands, and the focused posse's details
    posses = {
        landing = { kind = "setting", check = checkLanding },
        title = text(POSSE_SELECT .. ".subheader_raw_label"),
        titleArrows = bool(POSSE_SELECT .. ".subheader_nav_visible", false),
        posses = { kind = "posses", check = checkPosses },
        createEnabled = bool(POSSE_SELECT .. ".create_posse_enabled", true),
        emptyText = text(POSSE_SELECT .. ".posse_list_empty_text"),
    },

    -- A posse's options (posse_options), its members (view_current_posse) and
    -- Posse Versus (posse_versus): the option rows' Enabled and Visible are
    -- added below; the members list and its header are the players page's
    posse = {
        title = text(POSSE_OPTIONS .. ".subheader_raw_label"),
        titleArrows = bool(POSSE_OPTIONS .. ".subheader_nav_visible", false),
        details = {
            kind = "posseDetails",
            path = POSSE_OPTIONS .. ".posse_description_panel",
            check = checkPanel,
        },
        memberCount = text(POSSE_GENERAL .. ".posse_member_count_text"),
        members = playerList({ kind = "players", check = checkPlayers, item = "member" }),
        membersTitle = shared(text(POSSE_GENERAL .. ".posse_subheader_label", "label")),
        membersTitleArrows = shared(bool(POSSE_GENERAL .. ".posse_subheader_nav_visible", false)),
        modes = { kind = "versus", check = checkModes },
        positions = { kind = "positions", check = checkPlayers },
        promoteEnabled = bool(POSITIONS .. ".promote_enabled", false),
        demoteEnabled = bool(POSITIONS .. ".demote_enabled", false),
        changeTeam = {
            kind = "setting",
            check = OwnedKeys.CheckText,
            default = function()
                return Text.GetGameText("NM_MW_POSSE_VERSUS_CHANGE_TEAM")
            end,
        },
        changeTeamEnabled = { kind = "setting", check = OwnedKeys.CheckBoolean, default = true },
    },

    -- A posse's settings (posse_settings): the rows' Enabled and Visible are
    -- added below; the Camp row shows the camp page's district
    posseSettings = {
        name = { kind = "posseName", check = OwnedKeys.CheckText, default = "" },
        type = text(POSSE_SETTINGS .. ".posse_type_text", "labelString"),
        privacy = stepper(POSSE_SETTINGS .. ".posse_privacy_stepper", "POSSE_PRIVACY", "satchel_ui_script_option_stepper_event_posse_options_privacy_selection", "pm_posse_settings_button_privacy"),
        outfit = stepper(POSSE_SETTINGS .. ".posse_outfit_stepper", "NM_MW_OUTFIT_STYLE", "satchel_ui_script_option_stepper_event_posse_options_outfit_style_selection", "pm_posse_settings_button_outfit_style"),
        friendlyFire = stepper(POSSE_SETTINGS .. ".posse_ff_stepper", "NM_MW_POSSE_FRIENDLY_FIRE", "satchel_ui_script_option_stepper_event_posse_options_friendly_fire_selection", "pm_posse_settings_button_friendly_fire"),
    },

    -- Form a Posse (posse_create)
    posseCreate = {
        type = stepper(POSSE_CREATE .. ".posse_persistence_stepper", "NM_MW_POSSE_TYPE", "satchel_ui_script_option_stepper_event_posse_create_type_selection", "satchel_ui_script_option_stepper_event_posse_create_type_selection"),
        privacy = stepper(POSSE_CREATE .. ".posse_privacy_stepper", "POSSE_PRIVACY", "satchel_ui_script_option_stepper_event_posse_create_privacy_selection", "satchel_ui_script_option_stepper_event_posse_create_privacy_selection"),
        friendlyFire = stepper(POSSE_CREATE .. ".posse_friendly_fire_stepper", "NM_MW_POSSE_FRIENDLY_FIRE", "satchel_ui_script_option_stepper_event_posse_create_friendly_fire_selection", "satchel_ui_script_option_stepper_event_posse_create_friendly_fire_selection"),
        camp = text(POSSE_CREATE .. ".posse_camp_text"),
        campEnabled = bool(POSSE_CREATE .. ".posse_camp_enabled", true),
        name = text(POSSE_CREATE .. ".posse_name_text"),
        nameEnabled = bool(POSSE_CREATE .. ".posse_name_enabled", true),
        submitEnabled = bool(POSSE_CREATE .. ".posse_create_subbmit_enabled", true),
        submitVisible = bool(POSSE_CREATE .. ".posse_create_subbmit_visible", true),
        fee = { kind = "posseFee", check = checkFee },
        feeEnabled = bool(POSSE_CREATE .. ".posse_create_cost_enabled", true),
    },

    -- The horses (stable_horses, horses, the specialty pages' lists): the
    -- prompt and stats keys show on the vehicles list too
    horses = {
        access = stepper(STABLE .. ".horse_access_options_root", "HORSE_ACCESS_LINK", "satchel_ui_script_option_stepper_event_horse_access_selection", "PLAYER_MENU_STABLE_HORSE_ACCESS_FOCUS_EVENT"),
        cargoAccess = stepper(STABLE .. ".horse_cargo_access_options_root", "HORSE_CARGO_ACCESS_LINK", "satchel_ui_script_option_stepper_event_horse_cargo_access_selection", "PLAYER_MENU_STABLE_HORSE_CARGO_ACCESS_FOCUS_EVENT"),
        leading = stepper(STABLE .. ".allow_leading_root", "ALLOW_LEADING_LINK", "satchel_ui_script_option_stepper_event_horse_leading_selection", "PLAYER_MENU_STABLE_LEADING_FOCUS_EVENT"),
        dismountEnabled = bool(STABLE .. ".dismountEnabled", false),
        horses = {
            kind = "stable",
            list = STABLE .. ".horseList",
            row = STABLE .. ".horse_%d",
            template = "pm_dynamic_horse_list_item",
            hash = 0xB98E36D6,
            link = "to_horse_options",
            icon = { "blips", "blip_horse_owned_active" },
            item = "horse",
            check = checkStable,
        },
        filter = text(STABLE .. ".horse_filter_name", "labelString", Text.GetGameText("NM_STABLE_FILTER_OWNED_HORSES")),
        filterIcons = bool(STABLE .. ".horse_filter_icons_visible", false),
        name = text(STABLE .. ".horse_name.value"),
        dismissEnabled = bool(STABLE .. ".dismissHorseEnabled", true),
        summary = text(STABLE .. ".horseSummary"),
        statsPromptVisible = bool(STABLE .. ".dynamic_list_item_prompt_r3_visible", true),
        statsPromptText = text(STABLE .. ".dynamic_list_item_stats_info_toggle_prompt_text", "label", Text.GetGameText("HORSE_INFO_LINK")),
        statsVisible = bool(STABLE .. ".shop_stats_block_visible", true),
    },

    -- The vehicles (stable_vehicles, vehicles, the specialty pages' lists)
    vehicles = {
        access = stepper(STABLE .. ".vehicle_access_options_root", "VEHICLE_ACCESS_LINK", "satchel_ui_script_option_stepper_event_vehicle_access_selection", "PLAYER_MENU_STABLE_VEHICLE_ACCESS_FOCUS_EVENT"),
        vehicles = {
            kind = "stable",
            list = STABLE .. ".vehicleList",
            row = STABLE .. ".vehicle_%d",
            template = "pm_dynamic_vehicle_list_item",
            hash = 0x8F535831,
            link = "to_vehicle_options",
            icon = { "blips_mp", "blip_mp_player_wagon_hitched" },
            item = "vehicle",
            check = checkStable,
        },
        filter = text(STABLE .. ".vehicle_filter_name", "labelString"),
        filterIcons = bool(STABLE .. ".vehicle_filter_icons_visible", false),
        name = text(STABLE .. ".vehicle_name.value"),
        dismissEnabled = bool(STABLE .. ".dismissVehicleEnabled", true),
    },

    -- The moonshine shack locations (moonshine_properties): its header is the
    -- camp location page's, shown once it opens
    moonshine = {
        title = shared(text(POSSE_GENERAL .. ".posse_subheader_label", "label")),
        titleArrows = shared(bool(POSSE_GENERAL .. ".posse_subheader_nav_visible", false)),
        locations = rows(MOONSHINE .. ".moonshine_property_collection", MOONSHINE .. ".Moonshine_Location_Root_%d", 0x0FFA9CF8, "location", nil, "pm_dynamic_text_and_end_image_hold", "IB_PURCHASE"),
        image = image(MOONSHINE .. ".moonshine_district_image_texture", MOONSHINE .. ".moonshine_district_image"),
        price = {
            kind = "price",
            path = MOONSHINE .. ".location_price_details",
            check = checkPrice,
        },
    },

    -- The telegram playlists (cloud_drop_mission_playlists): a selected playlist
    -- opens the telegram missions, and the focused one shows its description
    telegrams = {
        title = text(CLOUD_DROP .. ".cloud_drop_mission_playlists_sub_header_rawtext", "playlistTitle", function()
            return Text.GetGameText("TELEGRAM_MENU_SUBH")
        end),
        playlists = linked(cards(CLOUD_DROP .. ".cloud_drop_mission_playlist_collection", CLOUD_DROP .. ".listItemDataContainer.listitem%d", 0xE2DFBD4C, nil, "playlist", { name = "dynamic_list_item_mission_playlist_name", slot = "dynamic_list_item_mission_hash" }, "pm_dynamic_text_item"), 0x27C232D1),
    },

    -- The telegram missions (cloud_drop_mission_info) and a mission's details
    -- (cloud_drop_mission_info_details), shown for the focused mission
    cloudDrop = {
        title = { kind = "cloudTitle", check = OwnedKeys.CheckText, default = "" },
        missions = cards(CLOUD_DROP .. ".cloud_drop_mission_collection", CLOUD_DROP .. ".Cloud_Drop_Mission_%d", 0x7FFAA6C0, 0xCADD03D1, "mission", { name = "dynamic_list_item_cloud_drop_mission_name" }),
        description = text(CLOUD_DROP .. ".cloud_drop_playlist_desc", "labelString"),
        detailsEnabled = bool(CLOUD_DROP .. ".player_options_prompt_details_enabled", true),
    },

    -- Legendary Animal Sightings (animal_sighting_missions)
    animalSightings = {
        sightings = cards(SIGHTINGS .. ".listItems", SIGHTINGS .. ".listItemDataContainer.listItemData%d", 0xB2F1A6F1, nil, "sighting", { location = "map_location", slot = "slot_idx" }),
        location = {
            kind = "hashName",
            path = SIGHTINGS .. ".locationTexture",
            check = OwnedKeys.CheckText,
            default = "TALL_TREES",
        },
        hideoutEnabled = bool(SIGHTINGS .. ".hideoutMissionPromptEnabled", false),
    },

    -- Legendary Bounty replays (legendary_bounty_replay): its header is the camp
    -- location page's, shown once it opens
    bountyReplay = {
        title = shared(text(POSSE_GENERAL .. ".posse_subheader_label", "label")),
        titleArrows = shared(bool(POSSE_GENERAL .. ".posse_subheader_nav_visible", false)),
        bounties = cards(BOUNTY_REPLAY .. ".itemsList", BOUNTY_REPLAY .. ".listItemDataContainer.listItemData%d", 0x1F48DB9B, nil, "bounty", { mission = "dynamic_list_item_mission_hash" }, "pm_dynamic_text_item"),
        difficulty = {
            path = BOUNTY_REPLAY .. ".setDifficulty",
            kind = "int",
            check = checkStars,
            default = 0,
        },
        description = text(BOUNTY_REPLAY .. ".descriptionText", "label"),
    },

    -- Free Roam Missions (gfh_missions): the cards of the tab shown, the tab
    -- filter, the difficulty and Details prompts, and the focused card's
    -- descriptions and Capitale cost. Its rows and prompts send on GFH_MENU
    gfhMissions = {
        missions = cards(GFH .. ".itemsList", GFH .. ".Gfh_Mission_%d", 0xAF7DE645, nil, "mission", {
            mission = "dynamic_list_item_mission_hash",
            prompt = "dynamic_list_item_prompt_text_raw",
        }, "pm_dynamic_large_image_and_stacked_text_with_hold", Pages.GFH_CHANNEL),
        tabs = { kind = "tabs", check = checkLines, default = {} },
        difficulty = {
            kind = "difficulty",
            check = checkStepper,
            label = "GFH_MISSION_MENU__DIFFICULTY",
        },
        detailsText = text(GFH .. ".details_text", "label", Text.GetGameText("IB_DETAILS")),
        detailsEnabled = bool(GFH .. ".details_enabled", false),
        detailsVisible = bool(GFH .. ".details_visible", false),
        costText = text(GFH .. ".currency_text", "label"),
    },

    -- The post office (post_office): the mail rows. The screen maps the plain
    -- large image card to a template no flow loads, so the rows are the hold
    -- one; a row's hold sends the select hash
    postOffice = {
        letters = cards(Pages.POST_OFFICE_LIST, POST_OFFICE .. ".Post_Office_%d", "POST_OFFICE_LETTER_SELECT", nil, "letter", {
            prompt = "dynamic_list_item_prompt_text_raw",
        }, "pm_dynamic_large_image_and_stacked_text_with_hold", nil, Text.GetGameText("IB_ACCEPT")),
    },

    -- The invites (invites) and an invite's details (log_notification_game_invite):
    -- the invites of the tab shown, the tab filter, and the focused invite's
    -- details card
    invites = {
        invites = { kind = "invites", list = Pages.INVITE_LIST, check = checkInvites },
        tabs = { kind = "inviteTabs", check = checkLines, default = {} },
    },

    -- The single player Log (sp/log_root): the tab it opens on. Its Invites tab
    -- lists the invites page's invites; the other tabs are the game's own
    log = {
        tab = {
            kind = "logTab",
            path = MENU .. ".player_menu_root_filter_index",
            check = checkLogTab,
            default = "tasks",
        },
    },

    -- The minigame menus (pm_flow_minigame): the index page
    -- (root_minigame_options), its Game Details, the landing page and the join in
    -- progress landing page
    minigame = {
        title = text(MINIGAME .. ".minigame_sub_header_raw_text"),
        image = image(MINIGAME .. ".minigame_game_details_texture_dictionary", MINIGAME .. ".minigame_game_details_texture"),
        description = text(MINIGAME .. ".minigame_game_details_body_text", "labelString"),
        forced = bool(MINIGAME .. ".minigame_ui_is_forced", false),
        buyIn = text(MINIGAME .. ".minigame_game_buy_in_raw_text"),
        buyInVisible = bool(MINIGAME .. ".minigame_game_buy_in_visible", true),
        buyInEnabled = bool(MINIGAME .. ".minigame_game_buy_in_enabled", true),
        publicBuyIn = text(MINIGAME .. ".minigame_game_landing_public_buy_in_raw_text"),
        publicBuyInVisible = bool(MINIGAME .. ".minigame_game_landing_public_buy_in_visible", true),
        publicBuyInEnabled = bool(MINIGAME .. ".minigame_game_landing_public_buy_in_enabled", false),
        privateVisible = bool(MINIGAME .. ".minigame_game_landing_private_visible", true),
        privateEnabled = bool(MINIGAME .. ".minigame_game_landing_private_enabled", false),
    },

    -- Jobs (jobs, jobs_showdown, jobs_elimination): each playlist's Enabled and
    -- Visible are added below
    jobs = {
        image = image(JOBS .. ".details_photo_dictionary", JOBS .. ".details_photo_image"),
        socialClubVisible = bool(JOBS .. ".social_club_visible", false),
        socialClubEnabled = bool(JOBS .. ".social_club_enable", false),
    },
}

-- The jobs page's playlists: the key's stem, the field's stem and the hash its
-- row sends. Every playlist the game's page has, its debug and console ones too
Pages.PLAYLISTS = {
    { key = "hardcore", field = "HardcoreSeries", hash = "PLAYER_MENU_MATCHMAKE_HARDCORE_EVENT" },
    { key = "capture", field = "CaptureSeries", hash = "PLAYER_MENU_MATCHMAKE_CAPTURE_EVENT" },
    { key = "shootout", field = "ShootoutSeries", hash = "PLAYER_MENU_MATCHMAKE_SHOOTOUT_EVENT" },
    { key = "psn1", field = "PSN1Series", hash = "PLAYER_MENU_MATCHMAKE_PSN1_EVENT" },
    { key = "psn2", field = "PSN2Series", hash = "PLAYER_MENU_MATCHMAKE_PSN2_EVENT" },
    { key = "featured", field = "Featured001", hash = "PLAYER_MENU_MATCHMAKE_FEATURED_001_EVENT" },
    {
        key = "showdownSmall",
        field = "AdversarySmall",
        hash = "PLAYER_MENU_MATCHMAKE_ADVERSARY_SMALL_EVENT",
    },
    {
        key = "showdown",
        field = "AdversaryMedium",
        hash = "PLAYER_MENU_MATCHMAKE_ADVERSARY_MEDIUM_EVENT",
    },
    {
        key = "showdownLarge",
        field = "AdversaryLarge",
        hash = "PLAYER_MENU_MATCHMAKE_ADVERSARY_LARGE_EVENT",
    },
    {
        key = "elimination",
        field = "EliminationMedium",
        hash = "PLAYER_MENU_MATCHMAKE_ELIMINATION_MEDIUM_EVENT",
    },
    {
        key = "eliminationLarge",
        field = "EliminationLarge",
        hash = "PLAYER_MENU_MATCHMAKE_ELIMINATION_LARGE_EVENT",
    },
    { key = "race", field = "RaceSeries", hash = "PLAYER_MENU_MATCHMAKE_RACE_EVENT" },
    {
        key = "nominated",
        field = "NominatedSeries",
        hash = "PLAYER_MENU_MATCHMAKE_NOMINATED_EVENT",
    },
    {
        key = "debug1",
        field = "DebugPlay1Series",
        hash = "PLAYER_MENU_MATCHMAKE_DEBUG_PLAY_SERIES_1_EVENT",
    },
    {
        key = "debug2",
        field = "DebugPlay2Series",
        hash = "PLAYER_MENU_MATCHMAKE_DEBUG_PLAY_SERIES_2_EVENT",
    },
    {
        key = "debug3",
        field = "DebugPlay3Series",
        hash = "PLAYER_MENU_MATCHMAKE_DEBUG_PLAY_SERIES_3_EVENT",
    },
    { key = "story", field = "StorySeries", hash = "PLAYER_MENU_MATCHMAKE_STORY_EVENT" },
    { key = "onCall", field = "SeriesOnCall", hash = "PLAYER_MENU_MATCHMAKE_SERIES_ON_CALL_EVENT" },
}

-- The fixed rows a Visible key shows, by page and key: the hash each row sends
-- when focused
Pages.ROW_HASHES = { jobs = {}, playerOptions = {}, posse = {}, posseSettings = {} }

for _, playlist in ipairs(Pages.PLAYLISTS) do
    local base = JOBS .. ".JobMenuPlaylist" .. playlist.field
    Pages.DEFINITIONS.jobs[playlist.key .. "Enabled"] = bool(base .. "Enabled", false)
    Pages.DEFINITIONS.jobs[playlist.key .. "Visible"] = bool(base .. "Visible", false)
    Pages.ROW_HASHES.jobs[playlist.key .. "Visible"] = playlist.hash
end

-- The player options page's rows: the key's stem, the row's container, whether
-- the game shows it by default and the hash it sends
Pages.PLAYER_OPTIONS = {
    {
        key = "kickFromPosse",
        visible = false,
        hash = "PLAYER_MENU_PLAYER_OPTIONS_KICK_POSSE_MEMBER_SELECT_EVENT",
    },
    {
        key = "inviteToPosse",
        visible = false,
        hash = "PLAYER_MENU_PLAYER_OPTIONS_INVITE_TO_POSSE_SELECT_EVENT",
    },
    {
        key = "inviteToSession",
        visible = true,
        hash = "PLAYER_MENU_PLAYER_OPTIONS_INVITE_TO_SESSION_SELECT_EVENT",
    },
    {
        key = "joinSession",
        visible = true,
        hash = "PLAYER_MENU_PLAYER_OPTIONS_JOIN_SESSION_SELECT_EVENT",
    },
    {
        key = "viewAbilityLoadout",
        visible = true,
        hash = "PLAYER_MENU_VIEW_ABILITY_LOADOUT_FOCUS_EVENT",
    },
    {
        key = "viewPosse",
        visible = true,
        hash = "PLAYER_MENU_PLAYER_OPTIONS_VIEW_POSSE_FOCUS_EVENT",
    },
    {
        key = "addFriend",
        visible = true,
        hash = "PLAYER_MENU_PLAYER_OPTIONS_ADD_FRIEND_SELECT_EVENT",
    },
    {
        key = "removeFriend",
        visible = false,
        hash = "PLAYER_MENU_PLAYER_OPTIONS_REMOVE_FRIEND_EVENT",
    },
    { key = "message", visible = true, hash = "PLAYER_MENU_PLAYER_OPTIONS_MESSAGE_SELECT_EVENT" },
    { key = "report", visible = true, hash = "PLAYER_MENU_PLAYER_OPTIONS_REPORT_FOCUS_EVENT" },
    {
        key = "gamerCard",
        visible = true,
        hash = "PLAYER_MENU_PLAYER_OPTIONS_GAMERCARD_SELECT_EVENT",
    },
}

for _, option in ipairs(Pages.PLAYER_OPTIONS) do
    local base = PLAYER_OPTIONS .. "." .. option.key .. ".dynamic_list_item_"
    Pages.DEFINITIONS.playerOptions[option.key .. "Enabled"] = bool(base .. "enabled", option.enabled ~= false)
    Pages.DEFINITIONS.playerOptions[option.key .. "Visible"] = bool(base .. "visible", option.visible)
    Pages.ROW_HASHES.playerOptions[option.key .. "Visible"] = option.hash
end

-- The posse options page's and the posse settings page's rows: the key's stem,
-- the row's container, whether it shows by default and the hash it sends
Pages.POSSE_ROWS = {
    posse = {
        {
            key = "join",
            field = "posse_join",
            visible = false,
            hash = "PLAYER_MENU_VIEW_POSSE_JOIN_EVENT",
        },
        {
            key = "reform",
            field = "posse_activate",
            visible = false,
            hash = "PLAYER_MENU_VIEW_POSSE_ACTIVATE_EVENT",
        },
        {
            key = "rejoin",
            field = "posse_activate_m",
            visible = false,
            hash = "PLAYER_MENU_VIEW_POSSE_REJOIN_EVENT",
        },
        {
            key = "versus",
            field = "posse_versus",
            visible = true,
            hash = "PLAYER_MENU_VIEW_POSSE_VERSUS_EVENT",
        },
        {
            key = "settings",
            field = "posse_settings",
            visible = true,
            hash = "PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_SETTINGS",
        },
        {
            key = "invite",
            field = "posse_invite",
            visible = true,
            hash = "PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_PLAYER_INVITE",
        },
        {
            key = "abandon",
            field = "posse_leave",
            visible = true,
            hash = "PLAYER_MENU_POSSE_SETTINGS_LEAVE_POSSE_EVENT",
        },
        {
            key = "standDown",
            field = "posse_stand_down",
            visible = false,
            hash = "PLAYER_MENU_POSSE_SETTINGS_DEACTIVATE_POSSE_EVENT",
        },
    },
    posseSettings = {
        {
            key = "camp",
            field = "posse_camp",
            visible = true,
            hash = "PM_POSSE_SETTINGS_BUTTON_CAMP",
        },
        {
            key = "rename",
            field = "posse_name",
            visible = true,
            hash = "PLAYER_MENU_POSSE_SETTINGS_POSSE_NAME_EVENT",
        },
        {
            key = "disband",
            field = "posse_disband",
            visible = true,
            hash = "PLAYER_MENU_POSSE_SETTINGS_DISBAND_POSSE_EVENT",
        },
        {
            key = "abandon",
            field = "posse_abandon",
            visible = false,
            hash = "PLAYER_MENU_POSSE_SETTINGS_ABANDON_POSSE_EVENT",
        },
    },
}

for page, list in pairs(Pages.POSSE_ROWS) do
    local container = page == "posse" and POSSE_OPTIONS or POSSE_SETTINGS
    for _, row in ipairs(list) do
        local base = container .. "." .. row.field .. ".dynamic_list_item_"
        Pages.DEFINITIONS[page][row.key .. "Enabled"] = bool(base .. "enabled", true)
        Pages.DEFINITIONS[page][row.key .. "Visible"] = bool(base .. "visible", row.visible)
        Pages.ROW_HASHES[page][row.key .. "Visible"] = row.hash
    end
end

-- The link that builds a page's screen again and the wrapper state it passes
-- through, by page: no field moves a screen's focus, and the screen built again
-- focuses a row that shows. Of the pages in Pages.ROW_HASHES, only the posse
-- options page's flow has one
Pages.REFRESH = {
    posse = { link = "to_refresh", wrapper = "PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT" },
}

-- The fixed rows' hashes, as each row sends them when focused or selected: the
-- page and the item an event names
Pages.ITEMS = {
    PLAYER_MENU_CAMP_SET_LOCATION_FOCUS_EVENT = { page = "camp", item = "location" },
    PLAYER_MENU_CAMP_STATS_SCRIPT_EVENT = { page = "camp", item = "stats" },
    PLAYER_MENU_FLAG_STATUS_SCRIPT_EVENT = { page = "camp", item = "flag" },
    PLAYER_MENU_CAMP_SET_SIZE_SMALLEST_SCRIPT_EVENT = { page = "campSize", item = "small" },
    PLAYER_MENU_CAMP_SET_SIZE_LARGEST_SCRIPT_EVENT = { page = "campSize", item = "large" },
    PLAYER_MENU_OPTIONS_KILL_SELF_EVENT = { page = "options", item = "respawn" },
    PLAYER_MENU_VOICE_CHAT_FOCUS_EVENT = { page = "options", item = "voice" },
    PLAYER_MENU_SESSION_PREFERENCE_FOCUS_EVENT = { page = "options", item = "session" },
    PLAYER_MENU_PASSIVE_FOCUS_EVENT = { page = "options", item = "passive" },
    PLAYER_MENU_HOSTILITY_FOCUS_EVENT = { page = "options", item = "hostility" },
    PLAYER_MENU_EMOTES_ROOT_SCRIPT_EVENT = { page = "options", item = "emotes" },
    PLAYER_MENU_WALK_STYLES_ROOT_SCRIPT_EVENT = { page = "options", item = "walkStyles" },
    PLAYER_MENU_GUN_SPINNING_ROOT_SCRIPT_EVENT = { page = "options", item = "gunSpinning" },
    PLAYER_MENU_CHARACTER_CREATOR = { page = "options", item = "changeAppearance" },
    PLAYER_MENU_CHARACTER_CREATOR_LAUNCH = { page = "options", item = "changeAppearanceConfirm" },
    PLAYER_MENU_EXIT_TO_FREEROAM_EVENT = { page = "main", item = "quit" },
    PLAYER_MENU_CANCEL_MATCHMAKING_SELECTION_EVENT = { page = "matchmaking", item = "cancel" },
    PLAYER_MENU_GUN_SPINNING_PREVIEW_EVENT = { page = "gunSpinning", item = "preview" },
}

for _, playlist in ipairs(Pages.PLAYLISTS) do
    Pages.ITEMS[playlist.hash] = { page = "jobs", item = playlist.key }
end

for _, option in ipairs(Pages.PLAYER_OPTIONS) do
    Pages.ITEMS[option.hash] = { page = "playerOptions", item = option.key }
end

for page, list in pairs(Pages.POSSE_ROWS) do
    for _, row in ipairs(list) do
        Pages.ITEMS[row.hash] = { page = page, item = row.key }
    end
end

Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MENU_POSSE_MEMBERS = { page = "posse", item = "members" }
Pages.ITEMS.PLAYER_MENU_POSSE_TYPE_FOCUS_EVENT = { page = "posseSettings", item = "type" }
Pages.ITEMS.PLAYER_MENU_NAVIGATION_BACK_POSSE_SETTINGS_SCRIPT_EVENT = {
    page = "posseSettings",
    item = "back",
}
Pages.ITEMS.PLAYER_MENU_POSSE_CREATE_CAMP_FOCUS_EVENT = { page = "posseCreate", item = "camp" }
Pages.ITEMS.PLAYER_MENU_POSSE_CREATE_POSSE_NAME_EVENT = { page = "posseCreate", item = "name" }
Pages.ITEMS.PLAYER_MENU_POSSE_SELECTION_EVENT_CREATE_POSSE = {
    page = "posseCreate",
    item = "submit",
}
Pages.ITEMS.LAUNCH_HIDEOUT_MISSION = { page = "animalSightings", item = "hideout" }
Pages.ITEMS.PLAYER_MENU_STABLE_HORSES_FOCUS_EVENT = { page = "horses", item = "horses" }
Pages.ITEMS.PLAYER_MENU_STABLE_HORSE_SPECIALTY_FOCUS_EVENT = { page = "horses", item = "specialty" }
Pages.ITEMS.PLAYER_MENU_STABLE_HORSE_DISMOUNT_FOCUS_EVENT = { page = "horses", item = "dismount" }

Pages.ITEMS.PLAYER_MENU_PLAYERS_ROOT_SCRIPT_EVENT = { page = "main", item = "players" }

-- The root page's other rows (root_options) and its Cancel Matchmaking prompt;
-- Invites and Log show on the poker index page too, where their events name the
-- minigame page (shared)
Pages.ITEMS.PLAYER_MENU_INVITES_ROOT_SCRIPT_EVENT = {
    page = "main",
    item = "invites",
    shared = true,
}
Pages.ITEMS.PLAYER_MENU_LOG_ROOT_SCRIPT_EVENT = { page = "main", item = "log", shared = true }
Pages.ITEMS.PLAYER_MENU_TELEGRAM_ROOT_SCRIPT_EVENT = { page = "main", item = "telegrams" }
Pages.ITEMS.PLAYER_MENU_PINNED_ROOT_SCRIPT_EVENT = { page = "main", item = "pinned" }
Pages.ITEMS.PLAYER_MENU_DAILY_CHALLENGES_SCRIPT_EVENT = { page = "main", item = "dailyChallenges" }
Pages.ITEMS.PLAYER_MENU_POSSE_ROOT_SCRIPT_EVENT = { page = "main", item = "posse" }
Pages.ITEMS.PLAYER_MENU_UI_CAMP_AND_PROPERTIES_ROOT_FOCUS_EVENT = {
    page = "main",
    item = "campAndProperties",
}
Pages.ITEMS.PLAYER_MENU_STABLES_ROOT_SCRIPT_EVENT = { page = "main", item = "stables" }
Pages.ITEMS.PLAYER_MENU_JOBS_ROOT_SCRIPT_EVENT = { page = "main", item = "jobs" }
Pages.ITEMS.PLAYER_MENU_OPTIONS_ROOT_SCRIPT_EVENT = { page = "main", item = "options" }
Pages.ITEMS.PLAYER_MENU_EXIT_TO_FREEROAM_ROOT_SCRIPT_EVENT = { page = "main", item = "quitRow" }
Pages.ITEMS.PLAYER_MENU_CANCEL_MATCHMAKING_SCRIPT_EVENT = {
    page = "main",
    item = "cancelMatchmaking",
}

-- Camp & Properties' rows (camp_and_properties), the moonshine property page's
-- rows (moonshine_property) and the stables page's rows (stables)
Pages.ITEMS.PLAYER_MENU_CAMP_ROOT_SCRIPT_EVENT = { page = "camp", item = "open" }
Pages.ITEMS.PLAYER_MENU_UI_MOONSHINE_ROOT_FOCUS_EVENT = { page = "moonshine", item = "open" }
Pages.ITEMS.PLAYER_MENU_MOONSHINE_LOCATION_ROOT_SCRIPT_EVENT = {
    page = "moonshine",
    item = "propertyLocation",
}
Pages.ITEMS.PLAYER_MENU_MOONSHINE_INVITE_ROOT_SCRIPT_EVENT = {
    page = "moonshine",
    item = "propertyInvite",
}
Pages.ITEMS.PLAYER_MENU_STABLE_HORSES_SCRIPT_EVENT = { page = "stables", item = "horses" }
Pages.ITEMS.PLAYER_MENU_STABLE_VEHICLES_SCRIPT_EVENT = { page = "stables", item = "vehicles" }

-- The horse and vehicle pages' other rows: the vehicles index page
-- (stable_vehicles), the specialty pages' rows (horse_defaults,
-- vehicle_defaults), the access wrappers (the stable flows) and the lists'
-- stats toggle prompt (horses, vehicles)
Pages.ITEMS.PLAYER_MENU_STABLE_VEHICLES_FOCUS_EVENT = { page = "vehicles", item = "vehicles" }
Pages.ITEMS.PLAYER_MENU_STABLE_VEHICLE_ACCESS_FOCUS_EVENT = { page = "vehicles", item = "access" }
Pages.ITEMS.PLAYER_MENU_STABLE_VEHICLE_DISMOUNT_FOCUS_EVENT = {
    page = "vehicles",
    item = "dismount",
}
Pages.ITEMS.PLAYER_MENU_HORSE_ACCESS_SELECTION_EVENT = { page = "horses", item = "accessMenu" }
Pages.ITEMS.PLAYER_MENU_VEHICLE_ACCESS_SELECTION_EVENT = { page = "vehicles", item = "accessMenu" }
Pages.ITEMS.PLAYER_MENU_HORSE_SWAP_STATS_SELECTION_EVENT = { page = "horses", item = "swapStats" }
Pages.ITEMS.PLAYER_MENU_VEHICLE_SWAP_STATS_SELECTION_EVENT = {
    page = "vehicles",
    item = "swapStats",
}
for _, mode in ipairs({ "Race", "Coop", "Competitive", "Freeroam" }) do
    local name = mode:upper()
    Pages.ITEMS["PLAYER_MENU_STABLE_HORSE_SPECIALTY_MENU_" .. name .. "_FOCUS_EVENT"] = {
        page = "horses",
        item = "specialty" .. mode,
    }
    Pages.ITEMS["PLAYER_MENU_STABLE_VEHICLE_SPECIALTY_MENU_" .. name .. "_FOCUS_EVENT"] = {
        page = "vehicles",
        item = "specialty" .. mode,
    }
end

-- The player options page's report pages (player_report,
-- player_report_cheating, player_report_offensive)
Pages.ITEMS.PLAYER_MENU_PLAYER_REPORT_CHEATING_SELECT_EVENT = {
    page = "playerOptions",
    item = "reportCheating",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_REPORT_CHEATING_SCRIPT_EVENT = {
    page = "playerOptions",
    item = "reportCheatingSubmit",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_REPORT_ABUSIVE_CHAT_SELECT_EVENT = {
    page = "playerOptions",
    item = "reportAbusiveChat",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_REPORT_DISRUPTIVE_BEHAVIOUR_SELECT_EVENT = {
    page = "playerOptions",
    item = "reportDisruptive",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_REPORT_OFFENSIVE_BEHAVIOUR_SELECT_EVENT = {
    page = "playerOptions",
    item = "reportOffensive",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_REPORT_OPN_SELECT_EVENT = {
    page = "playerOptions",
    item = "reportOffensiveName",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_REPORT_OHN_SELECT_EVENT = {
    page = "playerOptions",
    item = "reportOffensiveHorseName",
}

-- The posse member pages: the hierarchy page's row (manage_hierarchy), the
-- positions page's prompts (posse_member_positions) and Posse Versus' start
-- infighting wrapper (the posse flow), which has no link to move it on
Pages.ITEMS.PLAYER_MENU_VIEW_POSSE_FOCUS_EVENT = { page = "posse", item = "hierarchy" }
Pages.ITEMS.PLAYER_MENU_POSSE = { page = "posse", item = "startInfighting" }
Pages.ITEMS.PLAYER_MENU_PLAYER_OPTIONS_PROMOTE_PLAYER_DEPUTY_EVENT = {
    page = "posse",
    item = "promote",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_OPTIONS_DEMOTE_PLAYER_MEMBER_EVENT = {
    page = "posse",
    item = "demote",
}

-- The Invites and Log pages' prompts (invites, log_root,
-- log_notification_game_invite), the custom job page's start prompt
-- (custom_job) and the Legendary Bounties page's Read prompt
Pages.ITEMS.PLAYER_MENU_INVITE_ITEM_SELECTION_EVENT = { page = "invites", item = "accept" }
Pages.ITEMS.PLAYER_MENU_INVITE_ITEM_DELETION_EVENT = { page = "invites", item = "delete" }
Pages.ITEMS.PLAYER_MENU_INVITE_ITEM_R3_EVENT = { page = "invites", item = "profile" }
Pages.ITEMS.PLAYER_MENU_INVITE_ITEM_FILTER_EVENT = { page = "invites", item = "filter" }
Pages.ITEMS.PLAYER_MENU_CUSTOM_JOB_START_EVENT = { page = "jobs", item = "customJob" }
Pages.ITEMS.PLAYER_MENU_REPLAY_BOUNTY_TRANSLATE_SCRIPT_EVENT = {
    page = "bountyReplay",
    item = "read",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_LIST_INVITE_ALL_PLAYERS_EVENT = {
    page = "players",
    item = "inviteAll",
}
Pages.ITEMS.PLAYER_MENU_PLAYER_OPTIONS_MUTE_SELECT_EVENT = { page = "playerOptions", item = "mute" }
Pages.ITEMS[Pages.FILTER_HASH] = { page = "players", item = "filter" }

Pages.ITEMS.GFH_MISSION_MENU_UI_DETAILS = { page = "gfhMissions", item = "details" }
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_PLAYERS_EVENT = {
    page = "minigame",
    item = "players",
}
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_GAME_DETAILS_EVENT = {
    page = "minigame",
    item = "details",
}
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_RULES_EVENT = { page = "minigame", item = "rules" }
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_INVITE_PLAYERS_EVENT = {
    page = "minigame",
    item = "invitePlayers",
}
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_EXIT_TO_FREEROAM_EVENT = {
    page = "minigame",
    item = "leave",
}
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_GAME_BUY_IN_EVENT = {
    page = "minigame",
    item = "buyIn",
}
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_HOST_PRIVATE_EVENT = {
    page = "minigame",
    item = "hostPrivate",
}
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_PUBLIC_BUY_IN_EVENT = {
    page = "minigame",
    item = "publicBuyIn",
}
Pages.ITEMS.PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_CONTINUE_FROM_JIP_EVENT = {
    page = "minigame",
    item = "continue",
}

-- The join in progress landing page's Continue, and the link that moves it on to
-- the minigame's index page (the screen fires none)
Pages.MINIGAME_CONTINUE = "PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_CONTINUE_FROM_JIP_EVENT"
Pages.MINIGAME_CONTINUE_LINK = "continue"

-- The minigame index page's Players row, which shows the players list
Pages.MINIGAME_PLAYERS = "PLAYER_MENU_UI_EVENT_SELECT_MINIGAME_PLAYERS_EVENT"

-- Free Roam Missions' events on GFH_MENU: the tab filter turned (its two event
-- kinds and its hash) and the difficulty prompt turned (a stepper change event,
-- the direction in its int)
Pages.GFH_TAB_EVENTS = { Pages.TAB_DECREMENT, Pages.TAB_INCREMENT }
Pages.GFH_TAB_HASH = "GFH_MISSION_MENU_UI_FILTER_CHANGE_EVENT"
Pages.GFH_DIFFICULTY_HASH = "GFH_MISSION_MENU_UI_OPTION_STEPPER_EVENT_DIFFICULTY_CHANGED"

-- The wrapper state the player options page's Back passes through, and the
-- link that moves it on
Pages.PLAYER_OPTIONS_BACK = "PLAYER_MENU_PLAYER_OPTIONS_CLEANUP_EVENT"

-- The hashes an emote row sends (names unknown): selected or focused, its
-- option prompt (Favor) and its toggle prompt (Show All or Show Equipped), and
-- the items an event about them names
Pages.EMOTE_HASHES = {
    { hash = 0xB1F126F9, item = "emote" },
    { hash = 0x45E9EB2C, item = "favorite" },
    { hash = 0xE103B3B1, item = "filter" },
}

-- The wrapper state the camp page's Set Camp Location row passes through, and
-- the link that moves it on to the size page
Pages.CAMP_LOCATION_WRAPPER = "PLAYER_MENU_NAVIGATION_CAMP_LOCATION_SCRIPT_EVENT"
Pages.CAMP_LOCATION_NEXT = "next"

-- The posse and stable pages' wrapper states, each waiting for a link: the page
-- and item an event about it names, and the link (or, for the Posse row, the
-- link per landing; for the posse options page's Back, the link per where it
-- came from; for Quit to Free Roam, the link per alert)
Pages.WRAPPERS = {
    PLAYER_MENU_HORSES_SELECTION_EVENT = { page = "horses", item = "open", link = "next" },
    PLAYER_MENU_HORSE_DISMOUNT_SELECTION_EVENT = {
        page = "horses",
        item = "dismount",
        link = "next",
    },
    PLAYER_MENU_VEHICLES_SELECTION_EVENT = { page = "vehicles", item = "open", link = "next" },
    PLAYER_MENU_VEHICLE_DISMOUNT_SELECTION_EVENT = {
        page = "vehicles",
        item = "dismount",
        link = "next",
    },
    PLAYER_MENU_NAVIGATION_POSSE_SCRIPT_EVENT = {
        page = "posses",
        item = "open",
        links = {
            list = "to_posse_list",
            options = "to_posse_options",
            empty = "to_posse_list_empty",
        },
    },
    PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_SCRIPT_EVENT = {
        page = "posse",
        item = "open",
        link = "next",
    },
    PLAYER_MENU_NAVIGATION_POSSE_OPTIONS_BACKOUT_EVENT = {
        page = "posse",
        item = "back",
        links = { list = "to_posse_list", main = "to_player_menu" },
    },
    PLAYER_MENU_NAVIGATION_POSSE_CREATE_ENTER_EVENT = {
        page = "posses",
        item = "create",
        link = "to_posse_create",
    },
    PLAYER_MENU_NAVIGATION_POSSE_CREATE_EXIT_EVENT = {
        page = "posseCreate",
        item = "back",
        link = "next",
    },
    PLAYER_MENU_PLAYER_OPTIONS_POSSE_OPTIONS_SELECT_EVENT = {
        page = "playerOptions",
        item = "openPosse",
        link = "next",
    },
    PLAYER_MENU_CHOOSE_EXIT_ALERT_SCREEN = {
        page = "main",
        item = "quitPrompt",
        links = { solo = "to_verify_exit_solo", posseMember = "to_verify_exit_posse_member" },
    },
    PLAYER_MENU_NAVIGATION_LOG_TASK_CHECKLIST_EVENT = {
        page = "log",
        item = "checklist",
        link = "next",
    },
    PLAYER_MENU_POSSE_VERSUS_INFIGHTING_SWAP_TEAM_EVENT = {
        page = "posse",
        item = "swapTeam",
        link = "next",
    },
    PLAYER_MENU_POSSE_SETTINGS_RAISE_LOWER_FLAG_EVENT = {
        page = "posseSettings",
        item = "flag",
        link = "next",
    },
    PLAYER_MENU_POSSE_SETTINGS_PERSISTENCE_TOGGLE_EVENT = {
        page = "posseSettings",
        item = "persistence",
        link = "next",
    },
}

-- The pages, in the order they're written and printed, and each page's keys
Pages.ORDER = {
    "main",
    "camp",
    "campSize",
    "campLocation",
    "stables",
    "options",
    "jobs",
    "matchmaking",
    "emotes",
    "walkStyles",
    "gunSpinning",
    "players",
    "playerOptions",
    "posses",
    "posse",
    "posseSettings",
    "posseCreate",
    "moonshine",
    "telegrams",
    "cloudDrop",
    "animalSightings",
    "bountyReplay",
    "horses",
    "vehicles",
    "gfhMissions",
    "minigame",
    "postOffice",
    "invites",
    "log",
}
Pages.KEY_ORDER = {}
for _, page in ipairs(Pages.ORDER) do
    local keys = {}
    for key in pairs(Pages.DEFINITIONS[page]) do
        keys[#keys + 1] = key
    end

    table.sort(keys)
    Pages.KEY_ORDER[page] = keys
end

-- The screens the player menu's script titles, by their activity: the name
-- whose hash _GET_UIAPP_CURRENT_ACTIVITY_BY_HASH gives while the screen shows
-- (player_menu func_355). Each has the page whose headers entry titles it and
-- the header the script writes there (func_1067); the root page (pm_mp) shows
-- the main page's header. A screen left out keeps the header shown before it:
-- pm_posse_main (func_44 skips it), gfh_mission_details,
-- pm_game_invite_details, pm_vehicle_defaults (func_1067 gives it "NULL") and
-- the vehicle specialty selections (func_355 has none)
Pages.SCREENS = {
    pm_mp = {},
    pm_camp_and_properties = { page = "main", header = "CAMP_AND_PROPERTIES_HEADER" },
    pm_moonshine_property = { page = "main", header = "CAMP_AND_PROPERTIES_HEADER" },
    pm_property_players_invite = { page = "main", header = "PROPERTY_INVITE_HEADER" },
    pm_mp_invites = { page = "invites", header = "INVITES_HEADER" },
    pm_log = { page = "log", header = "LOG_HEADER" },
    pm_log_mission_details = { header = "LOG_HEADER" },
    pm_daily_challenges = { header = "DAILY_HEADER" },
    pm_daily_challenges_today = { header = "DAILY_HEADER" },
    pm_players = { page = "players", header = "PLAYERS_HEADER" },
    pm_invite_players = { page = "players", header = "POSSE_INVITE_HEADER" },
    pm_player_options = { page = "playerOptions", header = "PLAYERS_OPTIONS_HEADER" },
    pm_player_report = { page = "playerOptions", header = "PLAYER_REPORT_HEADER" },
    pm_player_report_offensive = { page = "playerOptions", header = "PLAYER_REPORT_HEADER" },
    pm_player_report_cheating = { page = "playerOptions", header = "PLAYER_REPORT_HEADER" },
    pm_jobs = { page = "jobs", header = "MATCHMAKING_HEADER" },
    pm_post_office = { page = "postOffice", header = "POST_OFFICE_HEADER" },
    pm_posse_list = { page = "posses", header = "POSSE_HEADER" },
    pm_posse_list_empty = { page = "posses", header = "POSSE_HEADER" },
    pm_posse_create = { page = "posseCreate", header = "POSSE_HEADER" },
    pm_posse_options = { page = "posse", header = "POSSE_HEADER" },
    pm_posse_settings = { page = "posseSettings", header = "POSSE_HEADER" },
    pm_view_current_posse = { page = "posse", header = "POSSE_HEADER" },
    pm_posse_versus = { page = "posse", header = "POSSE_HEADER" },
    pm_posse_versus_infighting = { page = "posse", header = "POSSE_VERSUS_INFIGHTING_HEADER" },
    pm_posse_players_invite = { page = "posse", header = "POSSE_INVITE_HEADER" },
    pm_stables = { page = "stables", header = "STABLES_HEADER" },
    pm_stable_horses = { page = "horses", header = "STABLES_HEADER" },
    pm_horses = { page = "horses", header = "OWNED_HORSES_HEADER" },
    pm_horse_defaults = { page = "horses", header = "HORSE_SPECIALTY_HEADER" },
    pm_horse_defaults_freeroam_selection = {
        page = "horses",
        header = "HORSE_SPECIALTY_FREEROAM_SELECTION_HEADER",
    },
    pm_horse_defaults_race_selection = {
        page = "horses",
        header = "HORSE_SPECIALTY_RACE_SELECTION_HEADER",
    },
    pm_horse_defaults_coop_selection = {
        page = "horses",
        header = "HORSE_SPECIALTY_COOP_SELECTION_HEADER",
    },
    pm_horse_defaults_competitive_selection = {
        page = "horses",
        header = "HORSE_SPECIALTY_COMPETITIVE_SELECTION_HEADER",
    },
    pm_stable_vehicles = { page = "vehicles", header = "STABLES_HEADER" },
    pm_vehicles = { page = "vehicles", header = "OWNED_VEHICLES_HEADER" },
    pm_camp = { page = "camp", header = "CAMP_HEADER" },
    pm_camp_stats = { page = "camp", header = "CAMP_HEADER" },
    pm_camp_location = { page = "campLocation", header = "CAMP_LOCATION_HEADER" },
    pm_camp_size = { page = "campSize", header = "CAMP_LOCATION_HEADER" },
    pm_options = { page = "options", header = "ONLINE_OPTIONS_HEADER" },
    pm_bounty_mp = { header = "BOUNTY_HEADER_MP_OPEN_BOUNTIES" },
    pm_emotes = { page = "emotes", header = "EMOTES_HEADER" },
    pm_emotes_specific_type = { page = "emotes", header = "EMOTES_HEADER" },
    pm_player_walk_styles = { page = "walkStyles", header = "PLAYER_WALK_STYLES_HEADER" },
    pm_player_gun_spinning = { page = "gunSpinning", header = "PLAYER_GUN_SPINNING_HEADER" },
    pm_minigame_options = { page = "minigame", header = "MINIGAME_POKER_HEADER" },
    pm_minigame_details = { page = "minigame", header = "MINIGAME_POKER_HEADER" },
    pm_minigame_landing = { page = "minigame", header = "MINIGAME_POKER_HEADER" },
    pm_minigame_jip_landing = { page = "minigame", header = "MINIGAME_POKER_HEADER" },
    pm_minigame_players = { page = "minigame", header = "PLAYERS_HEADER" },
    pm_moonshine_properties = { page = "moonshine", header = "MOONSHINE_LOCATIONS_HEADER" },
    cloud_drop_mission_info = { page = "cloudDrop", header = "CLOUD_DROP_SUBH" },
    cloud_drop_mission_playlists = { page = "telegrams", header = "TELEGRAMS_HEADER" },
    gfh_missions = { page = "gfhMissions", header = "GFH_MISSIONS" },
    -- net_gun_for_hire_offline writes this one as it opens the page
    legendary_bounty_replay = { page = "bountyReplay", header = "BOUNTY_REPLAY_HEADER" },
}

-- The screen each page of Pages.ENTRIES lands on, followed until the app's
-- activity changes from the one it had before the menu opened
Pages.LANDINGS = {
    main = "pm_mp",
    campSize = "pm_camp_size",
    matchmaking = "pm_mp",
    emotes = "pm_emotes",
    moonshine = "pm_moonshine_properties",
    telegrams = "cloud_drop_mission_playlists",
    cloudDrop = "cloud_drop_mission_info",
    bountyReplay = "legendary_bounty_replay",
    gfhMissions = "gfh_missions",
    postOffice = "pm_post_office",
    invites = "pm_mp_invites",
    log = "pm_log",
    minigame = "pm_minigame_options",
    minigameLanding = "pm_minigame_landing",
    minigameJoin = "pm_minigame_jip_landing",
}

-- Where Open lands: the launcher flow's entry for each page it can open on
Pages.ENTRIES = {
    main = "mp",
    campSize = "mp_camp_selection",
    -- The flow lands this entry on the root page: flow_mp has no matchmaking host
    matchmaking = "mp_matchmaking",
    emotes = "mp_emote_types",
    moonshine = "mp_moonshine_selection",
    telegrams = "mp_telegram",
    cloudDrop = "cloud_drop_mission_info",
    animalSightings = "mp_animal_sighting_missions",
    bountyReplay = "mp_legendary_bounty_replay_menu",
    gfhMissions = "mp_gfh_missions_menu",
    postOffice = "mp_post_office",
    invites = "mp_invites",
    log = "sp",
    minigame = "mp_minigame",
    minigameLanding = "mp_minigame_landing",
    minigameJoin = "mp_minigame_jip_landing",
}
