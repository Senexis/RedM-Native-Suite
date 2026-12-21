-- The one board: who made it, its parts and its rows. Definitions and patches
-- from consumers are checked and merged here; render.lua turns the board into
-- fields and screen.lua puts its screens on screen

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text

---@class State
---@field current table? The board: { id, owner, title, titleColor, columns, rows,
--- results, mini, hold, cursor, interrupts, vote, focusSlot, timerEndsAt }.
---@field serial integer The last board id handed out.
---@field slots integer The last row slot handed out; each row keeps its slot, and
--- so its container.
local State = {
    current = nil,
    serial = 0,
    slots = 0,
}
NativeLeaderboard.State = State

-- The most stat columns the game has
State.MAX_COLUMNS = 5

-- The keys a definition or an update can name, besides rows and results
local PART_KEYS <const> = {
    title = true,
    titleColor = true,
    columns = true,
    mini = true,
    hold = true,
    cursor = true,
    interrupts = true,
}

-- The keys of results, and of its prompts
local RESULT_KEYS <const> = {
    winner = true,
    mvp = true,
    rewards = true,
    voting = true,
    revealed = true,
    prompts = true,
    promptsEnabled = true,
    voteEnabled = true,
    timer = true,
}

-- The results' prompts a board can name
State.PROMPTS = { "accept", "back", "option", "toggle", "reveal" }

--- Says, in debug mode, what a definition got wrong.
---@param owner string The resource.
---@param message string What is wrong.
---@param details table? Detail lines.
local function warn(owner, message, details)
    Util.DebugWarn(owner, message, details)
end

--- Copies a value deeply.
---@param value any
---@return any
local function copy(value)
    if type(value) ~= "table" then return value end

    local result = {}
    for key, entry in pairs(value) do
        result[key] = copy(entry)
    end

    return result
end

--- Checks whether a value is the API's marker that clears a key.
---@param value any
---@return boolean
local function isUnset(value)
    return type(value) == "table" and value.__nativeLeaderboardUnset == true
end

--- Gets a row's kind: "team", "blank" or "player".
---@param row table
---@return string kind
function State.GetKind(row)
    if row.team ~= nil and row.team ~= false then return "team" end
    if row.blank == true then return "blank" end
    return "player"
end

--- Makes a row from what a consumer gave, keeping the slot of the row it replaces.
---@param owner string The resource, for warnings.
---@param given any The row.
---@param slot integer? The slot of the row it replaces.
---@return table? row Nil when it isn't a table.
local function makeRow(owner, given, slot)
    if type(given) ~= "table" then
        warn(owner, "A leaderboard row must be a table, so it is left out:", {
            { "Row", tostring(given) },
        })
        return nil
    end

    local row = copy(given)
    if row.stats ~= nil and type(row.stats) ~= "table" then
        warn(owner, "A row's stats must be a list, so they are left out:", {
            { "Row", tostring(row.id) },
        })
        row.stats = nil
    end

    if not slot then
        State.slots = State.slots + 1
        slot = State.slots
    end

    row.slot = slot
    return row
end

--- Replaces a board's rows. Rows with the id of a row before keep its slot, so a
--- list whose rows stay the same writes only the fields that changed.
---@param board table
---@param rows any The rows.
function State.SetRows(board, rows)
    local slots = {}
    for _, row in ipairs(board.rows) do
        if row.id ~= nil then
            slots[row.id] = row.slot
        end
    end

    board.rows = {}
    if type(rows) ~= "table" then return end

    for _, given in ipairs(rows) do
        local id = type(given) == "table" and given.id or nil
        local row = makeRow(board.owner, given, id ~= nil and slots[id] or nil)
        if row then
            if id ~= nil then
                slots[id] = nil
            end

            board.rows[#board.rows + 1] = row
        end
    end
end

--- Finds a row by id.
---@param board table
---@param id any
---@return integer? index
function State.FindRow(board, id)
    if id == nil then return nil end

    return Util.FindIndex(board.rows, "id", id)
end

--- Merges keys into one row, or removes it.
---@param board table
---@param id any The row's id.
---@param patch table|false The keys to change, or false to remove the row.
---@return boolean ok False when there is no such row.
function State.PatchRow(board, id, patch)
    local index = State.FindRow(board, id)
    if not index then
        warn(board.owner, "A row patch named a row the board doesn't have, so it does nothing:", {
            { "Row", tostring(id) },
        })
        return false
    end

    if patch == false then
        table.remove(board.rows, index)
        State.KeepFocus(board)
        return true
    end

    if type(patch) ~= "table" then return false end

    local row = board.rows[index]
    for key, value in pairs(patch) do
        if isUnset(value) then
            row[key] = nil
        elseif key ~= "id" and key ~= "slot" then
            row[key] = copy(value)
        end
    end

    return true
end

--- Merges keys into the results: a key set to false clears it, prompts merge by
--- prompt.
---@param board table
---@param results table|false
local function mergeResults(board, results)
    if results == false then
        board.results = nil
        return
    end

    if type(results) ~= "table" then return end

    board.results = board.results or {}
    for key, value in pairs(results) do
        if not RESULT_KEYS[key] then
            warn(board.owner, "The results have no such key, so it is ignored:", {
                { "Key", tostring(key) },
            })
        elseif (key == "prompts" or key == "promptsEnabled") and type(value) == "table" then
            board.results[key] = board.results[key] or {}
            for prompt, text in pairs(value) do
                board.results[key][prompt] = copy(text)
            end
        elseif isUnset(value) or (value == false and key ~= "voting" and key ~= "revealed" and key ~= "voteEnabled") then
            board.results[key] = nil
        else
            board.results[key] = copy(value)
        end
    end

    if results.revealed ~= nil then
        board.revealed = results.revealed == true
    end

    -- A timer given in seconds counts down from now
    if results.timer ~= nil then
        local seconds = type(board.results.timer) == "table" and board.results.timer.seconds
        board.timerEndsAt = type(seconds) == "number" and GetGameTimer() + math.max(seconds, 0) * 1000 or nil
    end
end

--- Gets the player row the cursor is on.
---@param board table
---@return table? row Nil when the board has no cursor or no player rows.
function State.GetFocused(board)
    if not board.cursor then return nil end

    for _, row in ipairs(State.GetPlayers(board)) do
        if row.slot == board.focusSlot then return row end
    end

    return nil
end

--- Keeps the cursor on a player row: the one it is on while it stays, else the
--- first highlighted player, else the first player.
---@param board table
function State.KeepFocus(board)
    if not board.cursor or State.GetFocused(board) then return end

    local players = State.GetPlayers(board)
    local first = players[1]
    for _, row in ipairs(players) do
        if row.highlighted then
            first = row
            break
        end
    end

    board.focusSlot = first and first.slot or nil
end

--- Puts the cursor on the player row with an id.
---@param board table
---@param id any The row's id.
---@return boolean ok False when no player row has the id.
function State.SetFocused(board, id)
    local index = State.FindRow(board, id)
    local row = index and board.rows[index]
    if not row or State.GetKind(row) ~= "player" then
        warn(board.owner, "The cursor goes only to a player row the board has, so it stays:", {
            { "Row", tostring(id) },
        })
        return false
    end

    board.focusSlot = row.slot
    return true
end

--- Moves the cursor up or down the player rows, stopping at the ends.
---@param board table
---@param step integer -1 for up, 1 for down.
---@return table? row The row it moved to; nil when it didn't move.
function State.MoveFocus(board, step)
    local players = State.GetPlayers(board)
    local current = nil
    for index, row in ipairs(players) do
        if row.slot == board.focusSlot then
            current = index
        end
    end

    local target = current and players[current + step]
    if not target then return nil end

    board.focusSlot = target.slot
    return target
end

--- Merges parts into a board: rows replace every row, results merge by key, others
--- replace.
---@param board table
---@param parts table
function State.Merge(board, parts)
    for key, value in pairs(parts) do
        if PART_KEYS[key] then
            board[key] = copy(value)
        elseif key == "rows" then
            State.SetRows(board, value)
        elseif key == "results" then
            mergeResults(board, value)
        elseif key ~= "onAction" and key ~= "focused" then
            warn(board.owner, "A leaderboard has no such part, so it is ignored:", {
                { "Part", tostring(key) },
            })
        end
    end

    -- The row focused names is looked up once the rows are in
    if parts.focused ~= nil then
        State.SetFocused(board, parts.focused)
    end

    State.KeepFocus(board)
    if type(board.columns) == "table" and #board.columns > State.MAX_COLUMNS then
        warn(board.owner, "A leaderboard has at most five columns; the rest are left out:", {
            { "Columns", #board.columns },
        })
    end
end

--- Gets a copy of one part of a board, for board:Get.
---@param board table
---@param key string The part: a definition key, rows, results or focused (the
--- id of the row the cursor is on).
---@return any value Rows without the slots the core gave them.
function State.GetPart(board, key)
    if key == "focused" then
        local row = State.GetFocused(board)
        return row and row.id
    end

    if key == "rows" then
        local rows = {}
        for index, row in ipairs(board.rows) do
            rows[index] = copy(row)
            rows[index].slot = nil
        end

        return rows
    end

    if key == "results" or PART_KEYS[key] then return copy(board[key]) end
    return nil
end

--- Makes a new board, replacing the one before.
---@param owner string The resource making it.
---@param definition table
---@return table board
function State.Create(owner, definition)
    State.serial = State.serial + 1
    local board = {
        id = State.serial,
        owner = owner,
        rows = {},
        revealed = false,
        vote = nil,
    }

    State.Merge(board, definition)
    State.current = board
    return board
end

--- Gets the board with an id while it is the current one.
---@param id integer
---@return table? board
function State.Get(id)
    local board = State.current
    if board and board.id == id then return board end
    return nil
end

--- Gets the player rows, in order.
---@param board table
---@return table[] rows
function State.GetPlayers(board)
    local players = {}
    for _, row in ipairs(board.rows) do
        if State.GetKind(row) == "player" then
            players[#players + 1] = row
        end
    end

    return players
end

--- Reads a text for a field: "" for nil.
---@param value any A string, a number or a text value.
---@return string
function State.ToText(value)
    if value == nil or value == false then return "" end
    return Text.ToString(value)
end
