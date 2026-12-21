-- The board's fields in the game's PostMatchAndLeaderboard datastore. Every write
-- goes through NativeLib.Bind, which writes a field only when its value changed.
-- Each row keeps its own container, named by its slot as the game names them;
-- the list is cleared and filled again only when its containers or their order
-- change

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local State <const> = NativeLeaderboard.State

---@class Render
---@field sequence string? The list's containers and templates as last inserted,
--- joined.
---@field entries table<string, true> The row containers written, by path.
local Render = {
    sequence = nil,
    entries = {},
}
NativeLeaderboard.Render = Render

local ROOT <const> = "PostMatchAndLeaderboard"
local LIST <const> = ROOT .. ".LeaderboardList"

-- The stat fields, in the order the columns show on screen, left to right
local STAT_FIELDS <const> = { "Stat0", "StatRounds", "Stat1", "Stat2", "Stat3" }

-- The row templates, the start of their containers' names, and the game's padding
-- rule: a list of fewer than PAD_BELOW rows is filled with blanks up to PAD_TO
local TEMPLATES <const> = {
    team = { "LeaderboardHeader", "LeaderboardListHeader_" },
    player = { "LeaderboardListItem", "LeaderboardListItem_" },
    blank = { "LeaderboardListItemBlank", "LeaderboardListBlank_" },
}
local PAD_BELOW <const> = 3
local PAD_TO <const> = 4

-- The avatar's alpha (0-255) of a row with dimmed = true, such as a player who is
-- out, unless the row sets avatarAlpha
local DIMMED_ALPHA <const> = 90

-- The mini leaderboard's rows, MiniListItem_01 to _04
local MINI_ROWS <const> = 4

-- The small overlay over a player's avatar, as the game's int picks it
local MARKS <const> = { cross = 0, tick = 1 }

-- The results' prompt containers, and the game's text each shows when no text is
-- given
local PROMPTS <const> = {
    accept = { "acceptButton", "IB_PROCEED" },
    back = { "backButton", "IB_CANCEL" },
    option = { "menuOptionButton", "IB_OPTIONS" },
    toggle = { "toggleButton", "IB_AGREE" },
    reveal = { "revealScoreboardButton", "UIC_EF_LDB" },
}

-- The prompts on when results leave prompts out
local DEFAULT_PROMPTS <const> = { accept = true, reveal = true }

-- The game's labels of the results, and the resource's text when the game has none
-- loaded
local WINNER_KEY <const> = "UIC_EF_WIN"
local WINNERS_KEY <const> = "UIC_EF_WINS"
local MVP_KEY <const> = "UGC_END_MVP"

-- The rewards' fields, and how a number is written in each
local REWARDS <const> = {
    { "gold", "06", "%.2f" },
    { "cash", "07", "%.2f" },
    { "xp", "08", "%d" },
}

--- Gets a color as the int fields take it: a COLOR_* name's hash, signed.
---@param color any A name, a hash or nil.
---@param default string The color when none is given.
---@return integer
local function getColor(color, default)
    if math.type(color) == "integer" then return Util.ToSigned(color) end
    return Util.ToSigned(Util.GetHash(type(color) == "string" and color or default))
end

--- Writes a text field.
---@param path string
---@param value any
local function setText(path, value)
    Bind.Set(path, "raw", State.ToText(value))
end

--- Writes a heading and the five stat fields with their colors, as the title and
--- team rows have.
---@param path string The container.
---@param heading any The heading's text.
---@param color any The heading's color.
---@param stats table? The five texts, or { text, color } entries.
---@param statColor any The stats' color when an entry has none.
local function writeHeading(path, heading, color, stats, statColor)
    setText(path .. ".Heading", heading)
    Bind.Set(path .. ".HeadingColor", "int", getColor(color, "COLOR_WHITE"))

    for index, field in ipairs(STAT_FIELDS) do
        local stat = type(stats) == "table" and stats[index] or nil
        local text = stat
        local entryColor = nil
        if type(stat) == "table" and not Text.IsTextValue(stat) then
            text = stat.text or stat[1]
            entryColor = stat.color or stat[2]
        end

        setText(path .. "." .. field, text)
        Bind.Set(path .. "." .. field .. "Color", "int", getColor(entryColor or statColor, "COLOR_WHITE"))
    end
end

--- Writes the title row.
---@param board table
function Render.Title(board)
    writeHeading(ROOT .. ".Title", board.title, board.titleColor, board.columns, nil)
end

--- Writes a player row's fields. A board with a cursor highlights the row the
--- cursor is on in place of the rows set highlighted.
---@param path string The row's container.
---@param row table
---@param board table
local function writePlayer(path, row, board)
    local highlighted = row.highlighted == true
    if board.cursor then
        highlighted = row.slot == board.focusSlot
    end

    Bind.Set(path .. ".isHighlighted", "bool", highlighted)
    setText(path .. ".Position", row.position)

    local avatar = type(row.avatar) == "table" and row.avatar or {}
    Bind.Set(path .. ".AvatarDictionary", "raw", avatar.dict or avatar[1] or "")
    Bind.Set(path .. ".AvatarTexture", "raw", avatar.texture or avatar[2] or "")
    local alpha = math.tointeger(row.avatarAlpha)
    Bind.Set(path .. ".AvatarAlpha", "int", alpha and Util.Clamp(alpha, 0, 255) or (row.dimmed and DIMMED_ALPHA or 255))

    local blip = row.blip
    local blipColor = nil
    if type(blip) == "table" then
        blipColor = blip.color or blip[2]
        blip = blip.name or blip[1]
    end

    Bind.Set(path .. ".ShowBlip", "bool", type(blip) == "string")
    Bind.Set(path .. ".Blip", "raw", type(blip) == "string" and blip or "")
    Bind.Set(path .. ".BlipColor", "int", getColor(blipColor, "COLOR_WHITE"))

    Bind.Set(path .. ".HeadsetIconVisible", "bool", row.headset ~= nil and row.headset ~= false)
    Bind.Set(path .. ".HeadsetIconColor", "hash", Util.GetHash(type(row.headset) == "string" and row.headset or "COLOR_PURE_WHITE"))

    setText(path .. ".Gamertag", row.name)
    Bind.Set(path .. ".GamertagColor", "int", getColor(row.color, "COLOR_WHITE"))

    local rankVisible = row.rankVisible
    if type(rankVisible) ~= "boolean" then
        rankVisible = row.level ~= nil and row.level ~= false and row.spectating ~= true
    end
    Bind.Set(path .. ".ShowRank", "bool", rankVisible)
    setText(path .. ".Rank", row.level)
    Bind.Set(path .. ".Spectating", "bool", row.spectating == true)

    local stats = type(row.stats) == "table" and row.stats or {}
    for index, field in ipairs(STAT_FIELDS) do
        setText(path .. "." .. field, stats[index])
    end

    Bind.Set(path .. ".ShowCross", "bool", row.crossed ~= nil and row.crossed ~= false)
    Bind.Set(path .. ".CrossColor", "hash", Util.GetHash(type(row.crossed) == "string" and row.crossed or "COLOR_RED"))

    local mark = MARKS[row.mark]
    Bind.Set(path .. ".SetOverlayImg", "int", mark or MARKS.tick)
    Bind.Set(path .. ".ShowOverlay", "bool", mark ~= nil)
end

--- Writes one row's container and gives back where it goes in the list.
---@param row table
---@param board table
---@return string path The container.
---@return string template
local function writeRow(row, board)
    local kind = State.GetKind(row)
    local template = TEMPLATES[kind][1]
    local prefix = TEMPLATES[kind][2]
    local path = ROOT .. "." .. prefix .. row.slot

    if kind == "team" then
        writeHeading(path, row.team, row.color, row.stats, row.color)
    elseif kind == "player" then
        writePlayer(path, row, board)
    else
        Bind.GetContainer(path)
    end

    return path, template
end

--- Writes every row, and fills the list again when its containers changed.
---@param board table
function Render.Rows(board)
    local entries = {}
    local order = {}
    for _, row in ipairs(board.rows) do
        local path, template = writeRow(row, board)
        entries[#entries + 1] = { path, template }
        order[#order + 1] = path .. "=" .. template
    end

    if #entries < PAD_BELOW then
        for pad = #entries + 1, PAD_TO do
            local path = ROOT .. ".LeaderboardListPad_" .. pad
            Bind.GetContainer(path)
            entries[#entries + 1] = { path, TEMPLATES.blank[1] }
            order[#order + 1] = path
        end
    end

    local sequence = table.concat(order, " ")
    if sequence == Render.sequence then return end

    Bind.MarkList(LIST)
    Bind.ClearList(LIST)
    for index, entry in ipairs(entries) do
        Bind.Insert(LIST, entry[1], entry[2], index - 1)
    end

    -- Containers of rows that went are removed, and forgotten
    local used = {}
    for _, entry in ipairs(entries) do
        used[entry[1]] = true
    end

    for path in pairs(Render.entries) do
        if not used[path] then
            Bind.Remove(path)
        end
    end

    Render.entries = used
    Render.sequence = sequence
end

--- Gets a label's text: the one given, else the game's when it has it loaded, else
--- ours.
---@param given any The text given.
---@param key string The game's text key.
---@param fallback string The resource's text key.
---@return string
local function getLabel(given, key, fallback)
    if given ~= nil and given ~= false then return State.ToText(given) end
    return Text.GetGameString(Util.GetHash(key), Text.Translate(fallback))
end

--- Writes the winner or MVP component.
---@param name string "winner" or "mvp".
---@param part table? { name, label, color, labelColor, plural }.
---@param key string The game's label key.
---@param fallback string The resource's label key.
local function writePerson(name, part, key, fallback)
    local shown = type(part) == "table"
    local show = name == "winner" and "showWinnerComponent" or "showMvpComponent"
    Bind.Set(ROOT .. "." .. show, "bool", shown)
    if not shown then return end

    Bind.Set(ROOT .. "." .. name .. "LabelRawText", "raw", getLabel(part.label, key, fallback))
    Bind.Set(ROOT .. "." .. name .. "LabelColor", "int", getColor(part.labelColor or part.color, "COLOR_WHITE"))
    Bind.Set(ROOT .. "." .. name .. "NameRawText", "raw", State.ToText(part.name))
    Bind.Set(ROOT .. "." .. name .. "NameColor", "int", getColor(part.color, "COLOR_WHITE"))
end

--- Writes one prompt of the results.
---@param container string The prompt's container.
---@param value any True for the game's text, a text, or false/nil for hidden.
---@param defaultKey string? The game's text when value is true.
---@param enabled boolean Whether it can be used.
local function writePrompt(container, value, defaultKey, enabled)
    local path = ROOT .. "." .. container
    local shown = value ~= nil and value ~= false
    Bind.Set(path .. ".visible", "bool", shown)
    Bind.Set(path .. ".enabled", "bool", shown and enabled)
    if defaultKey and shown then
        local text = value == true and Text.GetGameText(defaultKey) or value
        Bind.Set(path .. ".labelText", "label", Bind.GetLabel(text))
    end
end

--- Writes the results' reward lines.
---@param results table
local function writeRewards(results)
    local rewards = type(results.rewards) == "table" and results.rewards or {}
    for _, reward in ipairs(REWARDS) do
        local value = rewards[reward[1]]
        Bind.Set(ROOT .. ".info_visible_" .. reward[2], "bool", value ~= nil and value ~= false)

        local text = value
        if type(value) == "number" then
            text = reward[3] == "%d" and ("%d"):format(math.floor(value)) or reward[3]:format(value)
        end

        setText(ROOT .. ".info_value_" .. reward[2], text)
    end
end

--- Writes the results' prompts and the vote buttons.
---@param board table
---@param results table
local function writeResultPrompts(board, results)
    local prompts = type(results.prompts) == "table" and results.prompts or {}
    local enabled = type(results.promptsEnabled) == "table" and results.promptsEnabled or {}
    for name, prompt in pairs(PROMPTS) do
        local value = prompts[name]
        if value == nil then
            value = DEFAULT_PROMPTS[name]
        end

        writePrompt(prompt[1], value, prompt[2], enabled[name] ~= false)
    end

    local voting = results.voting == true
    local voteEnabled = results.voteEnabled
    if type(voteEnabled) ~= "boolean" then
        voteEnabled = board.vote == nil
    end

    writePrompt("likeButton", voting, nil, voteEnabled)
    writePrompt("dislikeButton", voting, nil, voteEnabled)
end

--- Writes the results' timer, the host's TIMER_GRID at the top right: a small
--- label over a large time. A timer in seconds shows what is left as the game does.
---@param board table
function Render.Timer(board)
    local results = board.results or {}
    local timer = type(results.timer) == "table" and results.timer or {}
    local time = timer.text or timer[2]
    if type(timer.seconds) == "number" and board.timerEndsAt then
        local left = math.max(math.ceil((board.timerEndsAt - GetGameTimer()) / 1000), 0)
        time = ("%02d:%02d"):format(left // 60, left % 60)
    end

    setText(ROOT .. ".gameStartTimerLabel", timer.label or timer[1])
    setText(ROOT .. ".gameStartTimer", time)
end

--- Writes the results screen's parts, and the prompts.
---@param board table
function Render.Results(board)
    local results = board.results or {}
    local winner = results.winner
    local winnerKey = type(winner) == "table" and winner.plural and WINNERS_KEY or WINNER_KEY
    local winnerFallback = type(winner) == "table" and winner.plural and "results.winners" or "results.winner"
    writePerson("winner", winner, winnerKey, winnerFallback)
    writePerson("mvp", results.mvp, MVP_KEY, "results.mvp")
    writeRewards(results)
    writeResultPrompts(board, results)

    Bind.Set(ROOT .. ".revealScoreboard", "bool", board.revealed == true)
    Render.Timer(board)
end

--- Picks the mini leaderboard's rows: the ones its rows key names by id, else the
--- leader, then the three rows around the highlighted one (or the next three when
--- it is among them).
---@param board table
---@param players table[]
---@return table[] rows
local function pickMini(board, players)
    local ids = type(board.mini) == "table" and board.mini.rows
    if type(ids) == "table" then
        local rows = {}
        for index = 1, MINI_ROWS do
            local found = State.FindRow(board, ids[index])
            rows[index] = found and board.rows[found] or false
        end

        return rows
    end

    local highlighted = nil
    for index, row in ipairs(players) do
        if row.highlighted then
            highlighted = index
            break
        end
    end

    local first = 2
    if highlighted and highlighted > MINI_ROWS then
        first = math.min(highlighted - 1, #players - (MINI_ROWS - 2))
    end

    local rows = { players[1] }
    for index = first, first + MINI_ROWS - 2 do
        rows[#rows + 1] = players[index] or false
    end

    return rows
end

--- Writes the mini leaderboard's four rows.
---@param board table
function Render.Mini(board)
    local column = type(board.mini) == "table" and math.tointeger(board.mini.column) or 1
    column = Util.Clamp(column or 1, 1, State.MAX_COLUMNS)

    local rows = pickMini(board, State.GetPlayers(board))
    for index = 1, MINI_ROWS do
        local row = rows[index]
        local path = ("%s.MiniListItem_%02d"):format(ROOT, index)
        Bind.Set(path .. ".isVisible", "bool", row ~= nil and row ~= false)
        setText(path .. ".Position", row and row.position)
        setText(path .. ".Gamertag", row and row.name)
        Bind.Set(path .. ".GamertagColor", "int", getColor(row and row.color, "COLOR_WHITE"))
        setText(path .. ".StatPriority", row and type(row.stats) == "table" and row.stats[column] or nil)
    end
end

--- Writes the whole board. Fields that didn't change aren't written.
---@param board table
function Render.All(board)
    Render.Title(board)
    Render.Rows(board)
    Render.Results(board)
    if board.mini then
        Render.Mini(board)
    end
end

--- Removes the board's datastore, so the next board starts empty.
function Render.Clear()
    Bind.Remove(ROOT)
    Render.sequence = nil
    Render.entries = {}
end
