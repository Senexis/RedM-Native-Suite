-- The leaderboard example: /leaderboard_example shows free-for-all or team
-- standings, plays a short live match with the mini leaderboard and the hold key,
-- or shows the results screen. Only the public API is used: NativeLeaderboard from
-- @native-leaderboard/client/api.lua and the library's Text for this resource's
-- own texts

local Text <const> = NativeLib.Text

-- How often the made-up match updates
local UPDATE_INTERVAL_MS <const> = 2000

-- The avatar every row shows, from a dictionary the leaderboard loads itself
local AVATAR <const> = { "mp_lobby_textures", "TEMP_PEDSHOT" }

-- The other players of the sample matches
local NAMES <const> = { "Sadie", "Charles", "Javier", "Micah", "Hosea", "Lenny", "Bill" }

-- The award titles the first column shows, as the game's matches show a player's
local AWARDS <const> = {
    "cautious",
    "quickDraw",
    "coldBlooded",
    "survivor",
    "sureshot",
    "hardy",
    "spoilsport",
    "camper",
}

-- How long the standings stay open when a command opens them
local STANDINGS_MS <const> = 10000

-- The board shown, and the play that drives it; a new demo bumps play so an older
-- one stops
local board = nil
local play = 0

--- Gets one of this resource's texts, read when it shows.
---@param key string
---@param values table?
---@return table text
local function text(key, values)
    return Text.GetText(key, values)
end

--- Starts a new demo: stops the play before it and removes its board.
---@return integer mine This demo's play number.
local function startDemo()
    play = play + 1
    if board then
        board:Remove()
        board = nil
    end

    return play
end

--- Makes the sample players: the player first, then the others, with scores that
--- fall.
---@param count integer How many players, the player included.
---@return table[] players { id, name, color, kills, deaths }
local function makePlayers(count)
    local players = {}
    for index = 1, count do
        players[index] = {
            id = index,
            name = index == 1 and GetPlayerName(PlayerId()) or NAMES[(index - 2) % #NAMES + 1],
            color = "COLOR_NET_PLAYER" .. index,
            kills = math.max(9 - index, 0),
            deaths = index % 4,
        }
    end

    return players
end

--- Makes a player's row from their score, ranked by score.
---@param player table
---@param position integer Their place.
---@return table row
local function makeRow(player, position)
    return {
        id = player.id,
        name = player.name,
        color = player.color,
        position = position,
        avatar = AVATAR,
        level = 10 + player.id * 7,
        highlighted = player.id == 1,
        crossed = player.out == true,
        dimmed = player.out == true,
        headset = player.id == 3,
        blip = position == 1 and "BLIP_AMBIENT_KING" or nil,
        stats = {
            text("awards." .. AWARDS[(player.id - 1) % #AWARDS + 1]),
            player.kills,
            player.deaths,
            player.kills * 100 - player.deaths * 25,
        },
    }
end

--- Sorts players by score and gives back their rows.
---@param players table[]
---@return table[] rows
local function rank(players)
    table.sort(players, function(first, second)
        return first.kills * 100 - first.deaths * 25 > second.kills * 100 - second.deaths * 25
    end)

    local rows = {}
    for position, player in ipairs(players) do
        rows[position] = makeRow(player, position)
    end

    return rows
end

--- Gets the free-for-all columns. The first is the award titles', which the game
--- shows without a title.
---@return table columns
local function scoreColumns()
    return { "", text("columns.kills"), text("columns.deaths"), text("columns.score") }
end

--- Prints the row the cursor moved to, for the standings' boards.
---@param action string
---@param _ table The board.
---@param row any The id of the row the cursor is on.
local function onCursor(action, _, row)
    if action == "focus" then
        print("[ExampleLeaderboard] " .. Text.Translate("actions.focus", { row = tostring(row) }))
    end
end

--- Opens the board's standings for a while, then closes them.
---@param mine integer The demo's play number.
local function showStandings(mine)
    local ok, reason = board:Open("standings")
    if not ok then
        print(("[ExampleLeaderboard] The standings didn't open: %s"):format(tostring(reason)))
        return
    end

    Wait(STANDINGS_MS)
    if play == mine and board then
        board:Close()
    end
end

--- Shows a free-for-all showdown of eight players.
local function showdown()
    local mine = startDemo()
    board = NativeLeaderboard.Create({
        title = text("title.showdown"),
        columns = scoreColumns(),
        rows = rank(makePlayers(8)),
        cursor = true,
        onAction = onCursor,
    })

    if board then
        showStandings(mine)
    end
end

--- Shows a team shootout: two team rows with their totals, and their players under
--- them.
local function teams()
    local mine = startDemo()
    local players = makePlayers(6)
    local rows = {}
    for team, color in ipairs({ "COLOR_BLUE", "COLOR_RED" }) do
        local members = {}
        local kills = 0
        local deaths = 0
        for index = team, #players, 2 do
            local player = players[index]
            player.color = color
            members[#members + 1] = player
            kills = kills + player.kills
            deaths = deaths + player.deaths
        end

        rows[#rows + 1] = {
            id = team == 1 and "blue" or "red",
            team = text(team == 1 and "teams.blue" or "teams.red"),
            color = color,
            stats = { "", kills, deaths, kills * 100 - deaths * 25 },
        }

        for _, row in ipairs(rank(members)) do
            row.id = "player" .. row.id
            rows[#rows + 1] = row
        end
    end

    board = NativeLeaderboard.Create({
        title = text("title.teams"),
        columns = scoreColumns(),
        rows = rows,
        cursor = true,
        onAction = onCursor,
    })

    if board then
        showStandings(mine)
    end
end

--- Plays a live match for a minute: scores change every two seconds, the mini
--- leaderboard follows, and holding the leaderboard key shows the standings.
local function live()
    local mine = startDemo()
    local players = makePlayers(8)
    board = NativeLeaderboard.Create({
        title = text("title.showdown"),
        columns = scoreColumns(),
        rows = rank(players),
        mini = { column = 4 },
        hold = true,
    })

    for _ = 1, 30 do
        Wait(UPDATE_INTERVAL_MS)
        if play ~= mine or not board then return end

        local scorer = players[math.random(#players)]
        local victim = players[math.random(#players)]
        if scorer ~= victim then
            scorer.kills = scorer.kills + 1
            victim.deaths = victim.deaths + 1
            victim.out = victim.deaths >= 6
        end

        board:SetRows(rank(players))
    end
end

--- Shows the results screen after a showdown: winner, MVP, rewards, the vote,
--- three prompts and the next match's timer.
local function results()
    local mine = startDemo()
    local rows = rank(makePlayers(8))
    board = NativeLeaderboard.Create({
        title = text("title.showdown"),
        columns = scoreColumns(),
        rows = rows,
        results = {
            winner = { name = rows[1].name, color = rows[1].color },
            mvp = { name = rows[2].name, color = rows[2].color },
            rewards = { gold = 0.12, cash = 25.5, xp = 400 },
            voting = true,
            prompts = { option = text("prompts.again"), toggle = text("prompts.details") },
            timer = { label = text("timer"), seconds = 30 },
        },
        onAction = function(action)
            if action == "option" then
                print("[ExampleLeaderboard] " .. Text.Translate("actions.again"))
            elseif action ~= "closed" then
                print("[ExampleLeaderboard] " .. Text.Translate("actions.heard", {
                    action = action,
                }))
            end
        end,
    })

    if not board then return end

    local ok, reason = board:Open("results")
    if not ok and play == mine then
        print(("[ExampleLeaderboard] The results didn't open: %s"):format(tostring(reason)))
    end
end

-- The demos, by the command's argument
local DEMOS <const> = {
    showdown = showdown,
    teams = teams,
    live = live,
    results = results,
}

--- Prints the commands.
local function printUsage()
    print(table.concat({
        "[ExampleLeaderboard] /leaderboard_example <demo>:",
        "  showdown   free-for-all standings of eight players, for ten seconds",
        "  teams      two teams with their totals, for ten seconds",
        "  live       a minute-long match: the mini leaderboard follows the scores; hold the leaderboard key to look",
        "  results    the results screen: winner, MVP, rewards, the vote and prompts",
        "  off        removes the board",
    }, "\n"))
end

RegisterCommand("leaderboard_example", function(_, arguments)
    local name = arguments[1]
    if name == "off" then
        startDemo()
        return
    end

    local demo = DEMOS[name]
    if not demo then
        printUsage()
        return
    end

    CreateThread(demo)
end, false)
