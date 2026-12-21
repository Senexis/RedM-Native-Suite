-- What the lobby shows, as elements: each one a kind ("lobby", "row", "prompt",
-- "timer", "team", "player", "option", "action", "outfit", "page", "slot",
-- "horse", "item", "weapon", "purchase", "mission", "invite" or "invitee") and an
-- id, with the keys a resource sets on it. A key a resource never set reads its
-- default here, which is the game's own where the game has one. The fixed
-- elements (the main page's rows, the prompts, the timers, the game options, the
-- player options, the side pages and the weapon loadout's slots) are listed with
-- the datastore fields and hashes the game's lobby uses for them; teams, players,
-- outfits and the side pages' rows are lists the resource gives

local Text <const> = NativeLib.Text

---@class Elements
local Elements = {}
NativeLobby.Elements = Elements

-- The kinds whose elements are a list the resource gives, in its order
Elements.LISTS = {
    team = true,
    player = true,
    outfit = true,
    horse = true,
    item = true,
    weapon = true,
    purchase = true,
    mission = true,
    invite = true,
    invitee = true,
}

-- Every kind, with the ids it has when it is fixed
Elements.KINDS = {
    lobby = true,
    row = true,
    prompt = true,
    timer = true,
    team = true,
    player = true,
    option = true,
    action = true,
    outfit = true,
    page = true,
    slot = true,
    horse = true,
    item = true,
    weapon = true,
    purchase = true,
    mission = true,
    invite = true,
    invitee = true,
}

-- The main page's rows, in the order the page shows them: the hash the row sends
-- when it is focused or selected, its fields in lobby_main_menu_data (visible,
-- enabled), the game's tooltip, and whether the row is on by default. The teams
-- and position rows are steppers with a container of their own; the others are
-- fixed rows the page labels itself. The position row's widget
-- (pm_dynamic_text_and_string_option_stepper) binds its index one way, from the UI
-- to the datastore (oneWay)
Elements.ROWS = {
    {
        id = "teams",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_TEAMS",
        stepper = "teams",
        label = "MP_LOBBY_TEAM",
    },
    {
        id = "players",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_PLAYERS",
        visible = "players_visible",
        tooltip = "MP_LOBBY_PLAYERS_TOOLTIP",
        on = true,
    },
    {
        id = "position",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_POSITION",
        stepper = "roles",
        label = "MP_LOBBY_PREFERRED_POSITION",
        tooltip = "MP_LOBBY_POSITION_TOOLTIP",
        oneWay = true,
    },
    {
        id = "inventory",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_INVENTORY",
        visible = "starting_inventory_visible",
        tooltip = "MP_LOBBY_INVENTORY_TOOLTIP",
    },
    {
        id = "stable",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_STABLE",
        visible = "stable_visible",
        enabled = "stable_enabled",
        tooltip = "MP_LOBBY_STABLE_TOOLTIP",
    },
    {
        id = "details",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_DETAILS",
        visible = "game_details_visible",
        tooltip = "MP_LOBBY_DETAILS_TOOLTIP",
        on = true,
    },
    {
        id = "options",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_OPTIONS",
        visible = "game_options_visible",
        enabled = "game_options_enabled",
        tooltip = "MP_LOBBY_OPTIONS_TOOLTIP",
    },
    {
        id = "nominate",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_NOMINATE",
        visible = "nominate_visible",
        enabled = "nominate_enabled",
    },
    {
        id = "loadout",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_WEAPON_LOADOUT",
        visible = "weapon_loadout_visible",
        enabled = "weapon_loadout_enabled",
        tooltip = "MP_LOBBY_WEAPON_LOADOUT_TOOLTIP",
    },
    {
        id = "invitePlayers",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_INVITE_PLAYERS",
        visible = "invite_players_visible",
        enabled = "invite_players_enabled",
        tooltip = "MP_LOBBY_INVITE_PLAYERS_TOOLTIP",
    },
    {
        id = "backfill",
        hash = "NET_UGC_LOBBY_UI_EVENT_TOGGLE_BACKFILL",
        visible = "toggle_backfill_visible",
        enabled = "toggle_backfill_enabled",
        label = "MP_LOBBY_TOGGLE_BACKFILL",
    },
    {
        id = "purchases",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_PURCHASES",
        visible = "purchases_visible",
        enabled = "purchases_enabled",
        tooltip = "MP_LOBBY_PURCHASES_TOOLTIP",
    },
    {
        id = "outfits",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_OUTFITS",
        visible = "outfits_visible",
        enabled = "outfits_enabled",
        tooltip = "MP_LOBBY_OUTFITS_TOOLTIP",
    },
    {
        id = "invites",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_INVITES",
        visible = "invites_visible",
        enabled = "invites_enabled",
        tooltip = "MP_LOBBY_INVITES_TOOLTIP",
    },
    {
        id = "quit",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_QUIT_TO_FREEROAM",
        enabled = "quit_enabled",
        tooltip = "MP_LOBBY_QUIT_TO_FREEROAM_TOOLTIP",
        on = true,
    },
}

-- The game options page's steppers, in its order: the container in
-- lobby_game_options, the hash the row sends when focused, the game's label and
-- tooltip, and the hash the game's stepper sends when it turns
Elements.OPTIONS = {
    {
        id = "targetWins",
        container = "target_wins",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_WINS",
        label = "MP_TARGET_WINS",
        tooltip = "MP_LOBBY_TARGET_WINS",
        change = -128178694,
    },
    {
        id = "targetScore",
        container = "target_score",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_SCORE",
        label = "MP_TARGET_SCORE",
        tooltip = "MP_LOBBY_TARGET_SCORE",
        change = 1805386311,
    },
    {
        id = "timeLimit",
        container = "time_limit",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_TIME_LIMIT",
        label = "MP_TIME_LIMIT",
        tooltip = "MP_LOBBY_TIME_LIMIT",
        change = -63064432,
    },
    {
        id = "timeOfDay",
        container = "time_of_day",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_TOD",
        label = "MP_TIME_OF_DAY",
        change = -233831798,
    },
    {
        id = "weather",
        container = "weather",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_WEATHER",
        label = "MP_WEATHER",
        tooltip = "MP_LOBBY_WEATHER",
        change = 786798524,
    },
    {
        id = "cameraLock",
        container = "camera_lock",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_CAMERA_LOCK",
        label = "MP_CAMERALOCK",
        tooltip = "MP_LOBBY_CAMERA_LOCK",
        change = -761702459,
    },
    {
        id = "timeCycle",
        container = "timecycle",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_TIME_CYCLE",
        label = "MP_TIMECYCLE",
        tooltip = "MP_LOBBY_TIME_CYCLE",
        change = -1775919669,
    },
}

-- The player options page's rows, in its order: the hash the row sends when it is
-- focused, the event its select sends, its fields in lobby_player_options
-- (visible, enabled, label, count) and the game's label and tooltip. The page
-- labels the invite and profile rows itself
Elements.ACTIONS = {
    {
        id = "invite",
        event = "NET_UGC_LOBBY_UI_EVENT_INVITE_PLAYER",
        visible = "invite_player_visible",
    },
    {
        id = "kick",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_KICK_LOBBY",
        event = "NET_UGC_LOBBY_UI_EVENT_VOTE_TO_KICK",
        enabled = "kick_enabled",
        label = "kick_label",
        count = "kick_vote_count",
        gameLabel = "MP_LOBBY_KICK_VOTE",
        tooltip = "MP_LOBBY_PLYR_OPTIONS_KICK_TOOLTIP",
    },
    {
        id = "addFriend",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_ADD_FRIEND",
        event = "NET_UGC_LOBBY_UI_EVENT_ADD_FRIEND",
        visible = "add_friend_visible",
        enabled = "add_friend_enabled",
        label = "add_friend_string",
        gameLabel = "MP_LOBBY_ADD_FRIEND",
    },
    {
        id = "removeFriend",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_REMOVE_FRIEND",
        event = "NET_UGC_LOBBY_UI_EVENT_REMOVE_FRIEND",
        visible = "remove_friend_visible",
        enabled = "remove_friend_enabled",
        label = "remove_friend_string",
        gameLabel = "MP_LOBBY_REMOVE_FRIEND",
    },
    {
        id = "profile",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_PROFILE",
        event = "NET_UGC_LOBBY_UI_EVENT_VIEW_PROFILE",
        visible = "view_player_card_visible",
    },
    {
        id = "report",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_REPORT",
        enabled = "report_enabled",
    },
    {
        id = "mute",
        hash = "NET_UGC_LOBBY_UI_EVENT_FOCUS_MUTE",
        event = "NET_UGC_LOBBY_UI_EVENT_MUTE_PLAYER",
        enabled = "mute_enabled",
        label = "mute_text",
        gameLabel = "NM_MW_ENTRY_PLAYER_MUTE",
    },
}

-- The prompts at the bottom of the pages: ready up on every page, join team on the
-- main and players pages, show stable on the players page. A prompt with
-- noEnabled has no enabled field: its visible field turns it on too
Elements.PROMPTS = {
    readyUp = {
        container = "lobby_data",
        field = "ready_up",
        hash = "NET_UGC_LOBBY_UI_EVENT_READY_UP",
    },
    joinTeam = {
        container = "lobby_main_menu_data",
        field = "join_team",
        hash = "NET_UGC_LOBBY_UI_EVENT_JOIN_TEAM",
    },
    showStable = {
        container = "lobby_player_data",
        field = "show_stable",
        hash = "NET_UGC_LOBBY_UI_EVENT_SHOW_STABLE",
        noEnabled = true,
    },
}

-- The timers on the right of the lobby: the game's start and the teams' lock
Elements.TIMERS = {
    start = { field = "game_start_timer", text = true },
    teamsLock = { field = "teams_lock_timer" },
}

-- The weapon loadout page's slots, in its order: the suffix of their fields in
-- weapon_loadout_types_data (secondaryText_<suffix>, bEnabled_<suffix>) and the
-- game's tooltip. The page labels each slot itself; a slot's row sends its place
-- on the page (from 0) with the select weapon loadout type hash
Elements.SLOTS = {
    {
        id = "shortArmLeft",
        field = "ShortArmLeft",
        tooltip = "MP_LOBBY_WEAPON_LOADOUT_SHORT_ARM_LEFT_TOOLTIP",
    },
    {
        id = "shortArmRight",
        field = "ShortArmRight",
        tooltip = "MP_LOBBY_WEAPON_LOADOUT_SHORT_ARM_RIGHT_TOOLTIP",
    },
    { id = "longArm", field = "LongArm", tooltip = "MP_LOBBY_WEAPON_LOADOUT_LONG_ARM_TOOLTIP" },
    {
        id = "longArmBackup",
        field = "LongArmBackup",
        tooltip = "MP_LOBBY_WEAPON_LOADOUT_LONG_ARM_BACKUP_TOOLTIP",
    },
    {
        id = "melee",
        field = "MeleeWeapons",
        tooltip = "MP_LOBBY_WEAPON_LOADOUT_MELEE_WEAPONS_TOOLTIP",
    },
    {
        id = "throwables",
        field = "Throwables",
        tooltip = "MP_LOBBY_WEAPON_LOADOUT_THROWABLES_TOOLTIP",
    },
}

-- The side pages with tabs of their own: the list kind each tab filters, the
-- container the tab fields are in, the field the tab's name goes in and whether
-- that field takes raw text or a text key, and the hash the page's tab sends when
-- the player turns it
Elements.PAGES = {
    stable = {
        kind = "horse",
        container = "lobby_stable_data",
        label = "filter_raw_text",
        raw = true,
        hash = "MAIN_LOBBY_HOST_STABLE_FILTER",
    },
    purchases = {
        kind = "purchase",
        container = "lobby_purchases_data",
        label = "filterLabel",
        hash = "NET_UGC_LOBBY_PURCHASE_FILTER_EVENT",
    },
    missions = {
        kind = "mission",
        container = "nominate_mission_data",
        label = "filterLabel",
        hash = "NET_UGC_LOBBY_NOMINATE_FILTER_EVENT",
    },
    invites = {
        kind = "invite",
        container = "invite_data",
        label = "filter",
        hash = "PLAYER_MENU_INVITE_ITEM_FILTER_EVENT",
    },
    invitePlayers = {
        kind = "invitee",
        container = "lobby_player_data",
        label = "invite_filter",
        hash = "NET_UGC_LOBBY_INVITE_FILTER_EVENT",
    },
}

-- The defaults of the keys a resource never set, by kind; a fixed element's own
-- defaults (its label, tooltip, whether it is on) are added below
local DEFAULTS <const> = {
    lobby = {
        title = "",
        subtitle = "",
        footer = "",
        currency = false,
        ammo = false,
        ammoClip = 0,
        ammoReserve = 0,
        queue = false,
        photo = false,
        description = "",
        playerCount = "",
        nominateTip = false,
        mission = false,
        exitAlert = "solo",
    },
    row = { visible = false, enabled = true },
    prompt = { visible = true, enabled = true },
    timer = { visible = true, enabled = false, time = "" },
    team = { label = "", count = "" },
    player = {
        name = "",
        color = "COLOR_WHITE",
        rank = false,
        icon = false,
        team = nil,
        visible = true,
        enabled = true,
    },
    option = { visible = false, enabled = true, values = {}, index = 1 },
    action = { visible = true, enabled = true, count = "" },
    outfit = { label = "", icon = false, visible = true, enabled = true },
    page = { tabs = {}, tab = 1 },
    slot = { text = "", enabled = true },
    horse = {
        name = "",
        tab = nil,
        chosen = false,
        visible = true,
        enabled = true,
        type = false,
        breed = false,
        gender = false,
        coat = false,
        handling = false,
        speed = 0,
        speedMax = 10,
        acceleration = 0,
        accelerationMax = 10,
    },
    item = {
        label = "",
        chosen = false,
        visible = true,
        enabled = true,
        title = false,
        contents = "",
        price = false,
        gold = false,
        affordable = true,
    },
    weapon = { label = "", slot = nil, chosen = false, visible = true, enabled = true },
    purchase = {
        label = "",
        tab = nil,
        visible = true,
        enabled = true,
        sale = false,
        description = "",
        price = false,
        affordable = true,
        buyMax = false,
        effects = false,
    },
    mission = {
        title = "",
        text = "",
        color = "COLOR_WHITE",
        image = false,
        tab = nil,
        chosen = false,
        visible = true,
        enabled = true,
    },
    invite = {
        title = "",
        text = "",
        image = false,
        tab = nil,
        profile = false,
        visible = true,
        enabled = true,
    },
    invitee = {
        name = "",
        color = "COLOR_WHITE",
        rank = false,
        icon = false,
        tab = nil,
        visible = true,
        enabled = true,
    },
}

-- The own defaults of the fixed elements, by kind and id
local OWN <const> = {
    row = {},
    option = {},
    action = {},
    prompt = {},
    timer = {},
    page = {},
    slot = {},
}

for _, row in ipairs(Elements.ROWS) do
    OWN.row[row.id] = {
        visible = row.on == true,
        tooltip = row.tooltip and Text.GetGameText(row.tooltip) or false,
        label = row.label and Text.GetGameText(row.label) or nil,
        values = row.stepper and {} or nil,
        index = row.stepper and 1 or nil,
    }
end

for _, option in ipairs(Elements.OPTIONS) do
    OWN.option[option.id] = {
        label = Text.GetGameText(option.label),
        tooltip = option.tooltip and Text.GetGameText(option.tooltip) or false,
    }
end

for _, action in ipairs(Elements.ACTIONS) do
    OWN.action[action.id] = {
        label = action.gameLabel and Text.GetGameText(action.gameLabel) or nil,
        tooltip = action.tooltip and Text.GetGameText(action.tooltip) or false,
    }
end

for _, slot in ipairs(Elements.SLOTS) do
    OWN.slot[slot.id] = { tooltip = Text.GetGameText(slot.tooltip) }
end

for id in pairs(Elements.PAGES) do
    OWN.page[id] = {}
end

OWN.page.stable.view = "stats"
OWN.page.invitePlayers.inviteAll = true
OWN.page.invitePlayers.prompt = false
OWN.page.invitePlayers.info = Text.GetGameText("PLAYERS_EMPTY")

OWN.prompt.readyUp = { text = Text.GetText("readyUp") }
OWN.prompt.joinTeam = { text = Text.GetGameText("MP_LOBBY_JOIN_TEAM"), visible = false }
OWN.prompt.showStable = { text = Text.GetGameText("MP_LOBBY_SHOW_STABLE"), visible = false }
OWN.timer.start = { text = Text.GetGameText("GAME_START_TIMER") }
OWN.timer.teamsLock = {}

-- The fixed ids of each fixed kind
local FIXED <const> = {
    lobby = { lobby = true },
    row = {},
    option = {},
    action = {},
    prompt = {},
    timer = {},
    page = {},
    slot = {},
}
for kind, byId in pairs(OWN) do
    for id in pairs(byId) do
        FIXED[kind][id] = true
    end
end

--- Checks whether an element exists in every lobby: the lobby itself, a main page
--- row, a prompt, a timer, a game option, a player option, a side page or a weapon
--- loadout slot.
---@param kind string
---@param id any
---@return boolean
function Elements.IsFixed(kind, id)
    return FIXED[kind] ~= nil and FIXED[kind][id] == true
end

--- Gets the value a key of an element shows: the one a resource set, else the
--- element's own default, else its kind's.
---@param kind string The element's kind.
---@param id any The element's id.
---@param record table? The keys the resource set.
---@param key string The key.
---@return any value
function Elements.Read(kind, id, record, key)
    if record and record[key] ~= nil then return record[key] end

    local own = OWN[kind] and OWN[kind][id]
    if own and own[key] ~= nil then return own[key] end

    return DEFAULTS[kind][key]
end

--- Finds a fixed element's definition.
---@param list table[] Elements.ROWS, OPTIONS, ACTIONS or SLOTS.
---@param id string
---@return table? definition
function Elements.Find(list, id)
    for _, definition in ipairs(list) do
        if definition.id == id then return definition end
    end

    return nil
end
