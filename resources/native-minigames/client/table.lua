-- The table game HUD's datastore, MinigamesDataStore, built as the game's table
-- game scripts build it before they enter the HUD's flow block. One table is
-- open at a time, for the resource that opened it. Each property the HUD reads is
-- a key of a handle, named by an id:
--   table          the token textures and which stacks show
--   timer          the score timer at the top
--   menu           the rules menu
--   player<n>      a seat in the player stack
--   player<n>.token<m>, player<n>.second<m>  a token in a seat's hands
--   community<m>   a community card
--   total<n>       a row of the totals stack: a text and an amount
-- Only the table's owner sets keys; every resource reads them

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local Games <const> = NativeMinigames.Games
local Screen <const> = NativeMinigames.Screen

-- The datastore container the HUD reads, and its parts
local ROOT <const> = "MinigamesDataStore"
local PLAYER_DATA <const> = ROOT .. ".playerStack.playerData"
local PLAYER_LIST <const> = ROOT .. ".playerStack.playerList"
local TOTALS <const> = ROOT .. ".totalsStack"
local TOTALS_LIST <const> = TOTALS .. ".totalsItemArray"
local TOTALS_DATA <const> = TOTALS .. ".totalsTextItemData"
local COMMUNITY_LIST <const> = TOTALS .. ".communityGameTokenItemArray"
local COMMUNITY_DATA <const> = TOTALS .. ".communityGameTokenItemData"

-- The lives' states by the number the HUD reads: 0 faded, 1 full, 2 faded with the
-- cross over it
local LIFE_STATES <const> = {
    dim = 0,
    lit = 1,
    struck = 2,
}

-- The turn timer's range: -1 hides the meter, 0 to 100 fills it
local TURN_TIMER_MIN <const> = -1
local TURN_TIMER_MAX <const> = 100

--- Checks a texture or dictionary name.
---@param value any
---@return boolean ok
---@return string want
local function checkName(value)
    return type(value) == "string", "a string"
end

--- Checks a color: the name of one of the game's colors, or its hash.
---@param value any
---@return boolean ok
---@return string want
local function checkColor(value)
    return type(value) == "string" or math.type(value) == "integer", 'a color name such as "COLOR_RED"'
end

--- Checks the turn timer's value.
---@param value any
---@return boolean ok
---@return string want
local function checkTurnTimer(value)
    return math.type(value) == "integer" and value >= TURN_TIMER_MIN and value <= TURN_TIMER_MAX, "a whole number from -1 to 100"
end

--- Checks a life's state.
---@param value any
---@return boolean ok
---@return string want
local function checkLifeState(value)
    return LIFE_STATES[value] ~= nil, '"dim", "lit" or "struck"'
end

-- The keys of each kind of handle: the field each writes under the handle's
-- container, its kind, its check and its default (a function gets the session and
-- the handle's indexes). "text" writes a pair of fields: the label one for a game
-- text and the raw one for any other. A key with no field is bookkeeping. An
-- optional key has a fallback in place of a default: its field isn't written
-- until the key is set
local KEYS <const> = {
    table = {
        playersVisible = {
            field = "playerStack.isVisible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = true,
        },
        totalsVisible = {
            field = "totalsStack.isVisible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = true,
        },
        tokenDictionary = {
            field = "gameSettings.gameTokenSetTextureDictionary",
            kind = "raw",
            check = checkName,
            default = function(session)
                return session.layout.dictionary:format(session.set)
            end,
        },
    },
    timer = {
        visible = {
            field = "isVisible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        text = { field = "timerString", kind = "raw", check = OwnedKeys.CheckText, default = "" },
        low = {
            field = "isTimerLow",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        message = {
            field = "timerMessageString",
            kind = "raw",
            check = OwnedKeys.CheckText,
            default = "",
        },
        messageLow = {
            field = "isTimerMessageLow",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        leftScoreVisible = {
            field = "score.leftScoreVisible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        leftScore = {
            field = "score.leftScore",
            kind = "raw",
            check = OwnedKeys.CheckText,
            default = "",
        },
        leftScoreColor = {
            field = "score.leftScoreColor",
            kind = "hash",
            check = checkColor,
            default = "COLOR_MP_OBJECTIVE_FRIENDLY",
        },
        leftScoreTextColor = {
            field = "score.leftScoreTextColor",
            kind = "hash",
            check = checkColor,
            optional = "COLOR_WHITE",
        },
        rightScoreVisible = {
            field = "score.rightScoreVisible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        rightScore = {
            field = "score.rightScore",
            kind = "raw",
            check = OwnedKeys.CheckText,
            default = "",
        },
        rightScoreColor = {
            field = "score.rightScoreColor",
            kind = "hash",
            check = checkColor,
            default = "COLOR_MP_OBJECTIVE_ENEMY",
        },
        rightScoreTextColor = {
            field = "score.rightScoreTextColor",
            kind = "hash",
            check = checkColor,
            optional = "COLOR_WHITE",
        },
    },
    menu = {
        visible = { check = OwnedKeys.CheckBoolean, default = false },
        header = { field = "Header", kind = "text", check = OwnedKeys.CheckText, default = "" },
        subHeader = {
            field = "SubHeader",
            kind = "text",
            check = OwnedKeys.CheckText,
            default = "",
        },
        footer = { field = "Footer", kind = "text", check = OwnedKeys.CheckText, default = "" },
        description = {
            field = "Description",
            kind = "text",
            check = OwnedKeys.CheckText,
            default = "",
        },
        textureDictionary = {
            field = "textureDictionary",
            kind = "raw",
            check = checkName,
            default = "",
        },
        texture = { field = "texture", kind = "raw", check = checkName, default = "" },
    },
    player = {
        visible = {
            field = "isVisible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        enabled = {
            field = "isEnabled",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = true,
        },
        active = {
            field = "isActivePlayer",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        current = {
            field = "isCurrentPlayer",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        dealer = {
            field = "isDealer",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        state = { field = "stateText", kind = "raw", check = OwnedKeys.CheckText, default = "" },
        money = { field = "moneyText", kind = "raw", check = OwnedKeys.CheckText, default = "" },
        moneyVisible = {
            field = "isMoneyTextVisible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = function(session)
                return session.layout.moneyVisible
            end,
        },
        iconDictionary = {
            field = "playerIconTextureDictionary",
            kind = "raw",
            check = checkName,
            default = "minigames_hud",
        },
        icon = {
            field = "playerIconTextureName",
            kind = "raw",
            check = checkName,
            default = "avatar_generic",
        },
        turnTimer = {
            field = "turnTimerValue",
            kind = "int",
            check = checkTurnTimer,
            default = TURN_TIMER_MIN,
        },
        turnTimerPulse = {
            field = "enableTurnTimerPulse",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = false,
        },
        background = {
            field = "backgroundVisible",
            kind = "bool",
            check = OwnedKeys.CheckBoolean,
            default = function(session)
                return session.layout.background
            end,
        },
    },
    token = {
        texture = { field = "textureName", kind = "raw", check = checkName, default = "" },
        faceDown = { check = OwnedKeys.CheckBoolean, default = false },
        hand = {
            field = "handTextureName",
            kind = "raw",
            check = checkName,
            default = function(session, _, token)
                if not session.layout.lives then return "" end
                return ("FIVE_FINGER_HAND_%d"):format(token)
            end,
        },
        cross = {
            field = "crossTextureName",
            kind = "raw",
            check = checkName,
            default = function(session, _, token)
                if not session.layout.lives then return "" end
                return ("FIVE_FINGER_STRIKE_%d"):format(token)
            end,
        },
        state = { field = "state", kind = "life", check = checkLifeState, default = "dim" },
    },
    total = {
        visible = { check = OwnedKeys.CheckBoolean, default = true },
        text = { field = "text", kind = "raw", check = OwnedKeys.CheckText, default = "" },
        money = { field = "moneyText", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    },
}

-- The key names of each kind, for the problem texts
local KEY_NAMES <const> = {
    table = "playersVisible, totalsVisible and tokenDictionary",
    timer = "visible, text, low, message, messageLow, and leftScore/rightScore with their Visible, Color and TextColor",
    menu = "visible, header, subHeader, footer, description, textureDictionary and texture",
    player = "visible, enabled, active, current, dealer, state, money, moneyVisible, iconDictionary, icon, turnTimer, turnTimerPulse and background",
    token = "texture, faceDown, hand, cross and state",
    total = "visible, text and money",
}

---@class MinigameSession
---@field game string The game's name.
---@field set integer The token set.
---@field layout MinigameLayout The game's layout.
---@field owner string The resource that opened the table.
---@field keys table<string, table> The keys the owner set, by handle id.
---@field secondHands table<integer, boolean> The seats whose second hand exists.
---@field written table<string, boolean> The fields we wrote, by path.

---@class Table
---@field session MinigameSession? The open table, or nil.
local Table = {
    session = nil,
}
NativeMinigames.Table = Table

for _, path in ipairs({ PLAYER_LIST, TOTALS_LIST, COMMUNITY_LIST }) do
    Bind.MarkList(path)
end

--- Gets a seat's hand list and its data container.
---@param player integer The seat, from 1.
---@param second boolean Whether it's the second hand.
---@return string list
---@return string data
local function getHandPaths(player, second)
    local base = ("%s.%d"):format(PLAYER_DATA, player - 1)
    if second then return base .. ".secondPlayerHandList", base .. ".secondPlayerHandData" end
    return base .. ".playerHandList", base .. ".playerHandData"
end

--- Reads a handle id: its kind, its container's path and its indexes, when the
--- open table has it.
---@param id any The handle id, such as "player2.token1".
---@return string? kind Nil when the table has no such handle.
---@return string? path
---@return integer? first The seat, community card or total row, from 1.
---@return integer? second The token in the seat's hand, from 1.
local function readId(id)
    local session = Table.session
    if type(id) ~= "string" or not session then return nil end

    local layout = session.layout
    if id == "table" then return "table", ROOT end
    if id == "timer" then return "timer", ROOT .. ".centralScoretimer" end
    if id == "menu" then return "menu", ROOT .. ".gameSettings.menu" end

    local player = tonumber(id:match("^player(%d+)$"))
    if player and player >= 1 and player <= layout.players then
        return "player", ("%s.%d"):format(PLAYER_DATA, player - 1), player
    end

    local hand, token = id:match("^player%d+%.(%a+)(%d+)$")
    player = tonumber(id:match("^player(%d+)%."))
    token = tonumber(token)
    if player and player >= 1 and player <= layout.players and token and token >= 1 then
        if hand == "token" and token <= layout.tokens then
            local _, data = getHandPaths(player, false)
            return "token", ("%s.%d"):format(data, token - 1), player, token
        elseif hand == "second" and token <= layout.secondTokens then
            local _, data = getHandPaths(player, true)
            return "token", ("%s.%d"):format(data, token - 1), player, token
        end
    end

    local card = tonumber(id:match("^community(%d+)$"))
    if card and card >= 1 and card <= layout.community then
        return "token", ("%s.%d"):format(COMMUNITY_DATA, card - 1), card, card
    end

    local row = tonumber(id:match("^total(%d+)$"))
    if row and row >= 1 and row <= layout.totals then
        return "total", ("%s.%d"):format(TOTALS_DATA, row - 1), row
    end
end

--- Gets a key as it shows: the one the owner set, or its default.
---@param id string The handle id.
---@param key string The key.
---@return any value
function Table.Get(id, key)
    local kind, _, first, second = readId(id)
    local definition = kind and KEYS[kind][key]
    if not definition then return nil end

    local value = Table.session.keys[id] and Table.session.keys[id][key]
    if value ~= nil then return value end

    local default = definition.default
    if type(default) == "function" then return default(Table.session, first, second) end
    return default
end

--- Writes a text key: as a label key when it is a game text, as raw text
--- otherwise.
---@param path string The handle's path.
---@param field string The key's field name.
---@param value any The text.
local function writeText(path, field, value)
    local gameKey = Text.GetGameTextKey(value)
    local rawText = Text.ToString(value)
    if gameKey then
        rawText = ""
    end

    Bind.Set(("%s.text%s"):format(path, field), "label", gameKey or 0)
    Bind.Set(("%s.rawText%s"):format(path, field), "raw", rawText)
end

--- Writes one key to its field, as it shows.
---@param id string The handle id.
---@param key string The key.
local function write(id, key)
    local kind, path = readId(id)
    local definition = KEYS[kind][key]
    if not definition.field then return end

    -- Leave an optional field out until it is set; once written, nil writes its
    -- fallback, since a field can't be taken back out
    local fieldPath = path .. "." .. definition.field
    local value = Table.Get(id, key)

    -- A face down token shows the set's back in place of its face
    if kind == "token" and key == "texture" and Table.Get(id, "faceDown") then
        value = Table.session.layout.back
    end
    if value == nil and definition.optional then
        if not Table.session.written[fieldPath] then return end
        value = definition.optional
    end

    -- Write a text as a label key when it is a game text, as raw text otherwise
    if definition.kind == "text" then
        writeText(path, definition.field, value)
        return
    end

    -- The rules menu sits over the player stack at the bottom left, and the stack
    -- shows through it, so the stack hides while the menu shows
    if id == "table" and key == "playersVisible" and Table.Get("menu", "visible") then
        value = false
    end

    -- Write the rest by their kind
    if definition.kind == "life" then
        Bind.Set(fieldPath, "int", LIFE_STATES[value])
    elseif definition.kind == "raw" then
        Bind.Set(fieldPath, "raw", Text.ToString(value))
    else
        Bind.Set(fieldPath, definition.kind, value)
    end

    Table.session.written[fieldPath] = true
end

--- Writes every key of a handle, as it shows.
---@param id string The handle id.
local function writeHandle(id)
    local kind = readId(id)
    for key in pairs(KEYS[kind]) do
        write(id, key)
    end
end

--- Builds a seat's hand: its list, cleared, with one token per slot.
---@param player integer The seat, from 1.
---@param second boolean Whether it's the second hand.
local function buildHand(player, second)
    local layout = Table.session.layout
    local list, data = getHandPaths(player, second)
    Bind.MarkList(list)
    Bind.ClearList(list)
    for token = 1, second and layout.secondTokens or layout.tokens do
        local entry = ("%s.%d"):format(data, token - 1)
        Bind.GetContainer(entry)
        writeHandle(("player%d.%s%d"):format(player, second and "second" or "token", token))
        Bind.Insert(list, entry, "single_game_token", token - 1)
    end
end

--- Builds the totals stack's list: the community cards first, when the game has
--- them, then each total row that shows, in order.
local function buildTotals()
    local layout = Table.session.layout
    Bind.ClearList(TOTALS_LIST)
    local index = 0
    if layout.community > 0 then
        Bind.Insert(TOTALS_LIST, TOTALS, "community_cards", index)
        index = index + 1
    end

    for row = 1, layout.totals do
        if Table.Get("total" .. row, "visible") then
            Bind.Insert(TOTALS_LIST, ("%s.%d"):format(TOTALS_DATA, row - 1), "money_with_text", index)
            index = index + 1
        end
    end
end

--- Builds the whole datastore, as the game's scripts build it before they enter
--- the HUD: the settings, the totals stack with its community cards and rows, the
--- player stack with each seat and its hand, the score timer and the menu.
local function build()
    local layout = Table.session.layout
    writeHandle("table")

    -- Add the totals rows and the community cards, then list them
    for row = 1, layout.totals do
        Bind.GetContainer(("%s.%d"):format(TOTALS_DATA, row - 1))
        writeHandle("total" .. row)
    end

    if layout.community > 0 then
        Bind.ClearList(COMMUNITY_LIST)
        for card = 1, layout.community do
            local entry = ("%s.%d"):format(COMMUNITY_DATA, card - 1)
            Bind.GetContainer(entry)
            writeHandle("community" .. card)
            Bind.Insert(COMMUNITY_LIST, entry, "single_game_token_big", card - 1)
        end
    end

    buildTotals()

    -- Add each seat with its hand, in order
    Bind.ClearList(PLAYER_LIST)
    for player = 1, layout.players do
        local entry = ("%s.%d"):format(PLAYER_DATA, player - 1)
        Bind.GetContainer(entry)
        writeHandle("player" .. player)
        Bind.Insert(PLAYER_LIST, entry, "player_stack_item", player - 1)
        buildHand(player, false)
    end

    writeHandle("timer")
    writeHandle("menu")
end

--- Writes every handle again, as after a language change.
local function rewriteAll()
    local session = Table.session
    if not session then return end

    for _, id in ipairs({ "table", "timer", "menu" }) do
        writeHandle(id)
    end

    for player = 1, session.layout.players do
        writeHandle("player" .. player)
        for token = 1, session.layout.tokens do
            writeHandle(("player%d.token%d"):format(player, token))
        end

        if session.secondHands[player] then
            for token = 1, session.layout.secondTokens do
                writeHandle(("player%d.second%d"):format(player, token))
            end
        end
    end

    for card = 1, session.layout.community do
        writeHandle("community" .. card)
    end

    for row = 1, session.layout.totals do
        writeHandle("total" .. row)
    end
end

--- Checks whether a game name is one of the HUD's.
---@param game any
---@return boolean
function Table.IsGame(game)
    return type(game) == "string" and Games[game] ~= nil
end

--- Gets how many seats, tokens and rows the open table has.
---@return table? limits { players, tokens, secondTokens, community, totals, sets
--- }, or nil when no table is open.
function Table.GetLimits()
    local session = Table.session
    if not session then return nil end

    local layout = session.layout
    return {
        players = layout.players,
        tokens = layout.tokens,
        secondTokens = layout.secondTokens,
        community = layout.community,
        totals = layout.totals,
        sets = layout.sets,
    }
end

--- Opens the table HUD for a game, in place of the one open when the same resource
--- opened it.
---@param game string "poker", "dominoes" or "fillet".
---@param set integer? The token set, from 1; 1 by default.
---@param resource string The resource that opens it.
---@return boolean ok
---@return string? problem
function Table.Open(game, set, resource)
    if not Table.IsGame(game) then
        return false, ('%q isn\'t a game: "poker", "dominoes" or "fillet"'):format(tostring(game))
    end

    local layout = Games[game]
    set = set or 1
    if math.type(set) ~= "integer" or set < 1 or set > layout.sets then
        return false, ("set should be a whole number from 1 to %d for %s"):format(layout.sets, game)
    end

    if Table.session and Table.session.owner ~= resource then
        return false, ("the table is open for '%s'"):format(Table.session.owner)
    end

    if Table.session then
        Table.Close()
    end

    Table.session = {
        game = game,
        set = set,
        layout = layout,
        owner = resource,
        keys = {},
        secondHands = {},
        written = {},
    }
    build()
    Screen.ShowHud(layout.entry:format(set), layout.machine)
    Util.Trace("A minigame table opened:", {
        { "Game", game },
        { "Set", set },
        { "Resource", resource },
    })
    return true
end

--- Closes the table HUD: its menu and flow go off the screen and its datastore is
--- removed, as the game's scripts do when a table game ends.
function Table.Close()
    if not Table.session then return end

    Screen.HideAll()
    Bind.Remove(ROOT)
    Table.session = nil
end

--- Checks a key and its value against the handle's rules.
---@param session table The open table.
---@param kind string The handle's kind.
---@param id string The handle id.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@return string? problem
local function checkSet(session, kind, id, key, value)
    local definition = KEYS[kind][key]
    if not definition then
        return ("%q isn't a key of %s: it takes %s"):format(tostring(key), id, KEY_NAMES[kind])
    end

    if value ~= nil then
        local ok, want = definition.check(value)
        if not ok then return ("%s should be %s or nil"):format(key, want) end
    end

    if key == "faceDown" and value and not session.layout.back then
        return ("%s has no face down texture"):format(session.game)
    end
end

--- Shows a key that was just set: a seat's second hand is built the first time one
--- of its tokens is set, and the menu and totals show or hide their parts.
---@param session table The open table.
---@param handle table The handle: kind, id and first, the seat's first token.
---@param key string The key.
---@param value any The value.
local function showKey(session, handle, key, value)
    local kind = handle.kind
    local id = handle.id
    if id:find("%.second%d+$") and not session.secondHands[handle.first] then
        session.secondHands[handle.first] = true
        buildHand(handle.first, true)
    elseif kind == "menu" and key == "visible" then
        write("table", "playersVisible")
        if value then
            Screen.ShowMenu()
        else
            Screen.HideMenu()
        end
    elseif kind == "total" and key == "visible" then
        buildTotals()
    elseif key == "faceDown" then
        write(id, "texture")
    else
        write(id, key)
    end
end

--- Sets one of a handle's keys, checking it, and writes it at once.
---@param id string The handle id.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Table.Set(id, key, value, resource)
    -- Check who sets it, and the handle, the key and the value
    local session = Table.session
    if not session then return false, "no table is open" end
    if session.owner ~= resource then
        return false, ("the table is open for '%s'"):format(session.owner)
    end

    local kind, _, first = readId(id)
    if not kind then
        return false, ("%q isn't a handle of the %s table"):format(tostring(id), session.game)
    end

    local problem = checkSet(session, kind, id, key, value)
    if problem then return false, problem end

    -- Keep the key, then show it
    session.keys[id] = session.keys[id] or {}
    session.keys[id][key] = value
    showKey(session, { kind = kind, id = id, first = first }, key, value)
    return true
end

--- Closes the table when the resource that opened it stops.
---@param resource string The resource.
function Table.Forget(resource)
    if Table.session and Table.session.owner == resource then
        Table.Close()
    end
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    rewriteAll()
end)
