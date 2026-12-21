-- Dominoes, played in the example: a block game of double-six dominoes at a
-- table of four, shown on native-minigames' table HUD with the game's domino
-- textures. Each seat draws seven tiles and plays one on an open end of the line
-- in turn, or passes; the first to empty its hand wins the round and scores the
-- pips left in the other hands. Your seat (the first) shows your tiles, and the
-- example plays for you; the bots' seats show their scores. The totals stack shows
-- the line's open ends and their sum, the edge score the game's All Fives counts.
-- native-minigames only shows the tiles, texts and turns we set

local Text <const> = NativeLib.Text
local Config <const> = ExampleMinigames.Config

-- How long the steps of a round show
local DEAL_MS <const> = 150
local TURN_MS <const> = 1500
local ROUND_END_MS <const> = 5000

-- How many tiles each seat draws
local HAND_TILES <const> = 7

---@class Dominoes
---@field run integer The current game's number: a new one stops the one before.
local Dominoes = {
    run = 0,
}
ExampleMinigames.Dominoes = Dominoes

--- Gets one of the example's texts, read when it shows so it follows the language.
---@param key string The text's key in locales/en.lua.
---@param values table? The values for its placeholders.
---@return table text
local function getText(key, values)
    return Text.GetText(key, values)
end

--- Waits for a step's time, and checks whether the game still runs.
---@param run integer The game's number.
---@param durationMs integer How long the step shows.
---@return boolean running False once the game stopped.
local function hold(run, durationMs)
    Wait(durationMs)
    return Dominoes.run == run
end

--- Builds the shuffled double-six set: 28 tiles.
---@return table[] tiles As { low, high }.
local function createSet()
    local tiles = {}
    for low = 0, 6 do
        for high = low, 6 do
            tiles[#tiles + 1] = { low = low, high = high }
        end
    end

    for index = #tiles, 2, -1 do
        local other = math.random(index)
        tiles[index], tiles[other] = tiles[other], tiles[index]
    end

    return tiles
end

--- Gets a tile's texture in the game's domino sets.
---@param tile table
---@return string texture Such as "DOMINO_3_5".
local function getTexture(tile)
    return ("DOMINO_%d_%d"):format(tile.low, tile.high)
end

--- Shows a seat's hand: your tiles in your seat, nothing in a bot's.
---@param seat table
---@param tokens integer How many tokens a hand has.
local function showHand(seat, tokens)
    for index = 1, tokens do
        local tile = seat.tiles[index]
        local texture = ""
        if tile and not seat.bot then
            texture = getTexture(tile)
        end

        seat.handle:GetToken(index):SetTexture(texture)
    end
end

--- Finds a tile in a hand that fits an open end of the line.
---@param seat table
---@param line table? The line's open ends { left, right }; nil before the first
--- tile.
---@return integer? index The tile's place in the hand.
---@return string? side "left" or "right".
local function findMove(seat, line)
    for index, tile in ipairs(seat.tiles) do
        if not line then return index, "left" end
        if tile.low == line.left or tile.high == line.left then return index, "left" end
        if tile.low == line.right or tile.high == line.right then return index, "right" end
    end
end

--- Counts the pips in a hand.
---@param seat table
---@return integer pips
local function countPips(seat)
    local pips = 0
    for _, tile in ipairs(seat.tiles) do
        pips = pips + tile.low + tile.high
    end

    return pips
end

--- Shows the line's open ends and their sum in the totals stack.
---@param tableHandle table
---@param line table? The line's open ends.
local function showLine(tableHandle, line)
    if not line then
        tableHandle:GetTotal(1):Update({ text = getText("dominoes.ends"), money = "" })
        tableHandle:GetTotal(2):Update({ text = getText("dominoes.edgeScore"), money = "" })
        return
    end

    tableHandle:GetTotal(1):Update({
        text = getText("dominoes.ends"),
        money = ("%d | %d"):format(line.left, line.right),
    })
    tableHandle:GetTotal(2):Update({
        text = getText("dominoes.edgeScore"),
        money = tostring(line.left + line.right),
    })
end

--- Plays a tile from a seat's hand onto the line.
---@param line table? The line's open ends; nil before the first tile.
---@param tile table
---@param side string "left" or "right".
---@return table line The new open ends.
local function placeTile(line, tile, side)
    if not line then return { left = tile.low, right = tile.high } end

    local open = line[side]
    local far = tile.high
    if tile.high == open then
        far = tile.low
    end

    line[side] = far
    return line
end

--- Deals seven tiles to each seat, one at a time around the table.
---@param run integer The game's number.
---@param seats table[]
---@param tokens integer How many tokens a hand has.
---@return boolean running False once the game stopped.
local function dealTiles(run, seats, tokens)
    local set = createSet()
    for _, seat in ipairs(seats) do
        seat.tiles = {}
        seat.handle:SetState("")
    end

    for _ = 1, HAND_TILES do
        for _, seat in ipairs(seats) do
            seat.tiles[#seat.tiles + 1] = table.remove(set)
            showHand(seat, tokens)
        end

        if not hold(run, DEAL_MS) then return false end
    end

    return true
end

--- Marks the seat whose turn it is, with its turn timer running.
---@param seats table[]
---@param turn integer The seat's place at the table.
local function showTurn(seats, turn)
    for index, other in ipairs(seats) do
        local isTurn = index == turn
        other.handle:Update({
            active = isTurn,
            current = isTurn,
            turnTimer = isTurn and 100 or -1,
        })
    end
end

--- Plays a seat's tile onto the line, or has it pass when none fits.
---@param seat table
---@param line table? The line's open ends; nil before the first tile.
---@param tableHandle table
---@param tokens integer How many tokens a hand has.
---@return table? line The line after the turn.
---@return boolean passed Whether the seat passed.
local function takeTurn(seat, line, tableHandle, tokens)
    local index, side = findMove(seat, line)
    if not index then
        seat.handle:SetState(getText("dominoes.passed"))
        return line, true
    end

    local tile = table.remove(seat.tiles, index)
    line = placeTile(line, tile, side)
    local name = ("%d|%d"):format(tile.low, tile.high)
    seat.handle:SetState(getText("dominoes.played", { tile = name }))
    showHand(seat, tokens)
    showLine(tableHandle, line)
    return line, false
end

--- Gets the seat that wins when every seat passed: the one with the fewest pips.
---@param seats table[]
---@return table seat
local function getLightestSeat(seats)
    local winner = nil
    for _, seat in ipairs(seats) do
        if not winner or countPips(seat) < countPips(winner) then
            winner = seat
        end
    end

    return winner
end

--- Scores a round: the winner takes the pips left in the other hands.
---@param seats table[]
---@param winner table The seat that won.
local function scoreRound(seats, winner)
    local points = 0
    for _, seat in ipairs(seats) do
        seat.handle:Update({ active = false, current = false, turnTimer = -1 })
        if seat ~= winner then
            points = points + countPips(seat)
        end
    end

    winner.score = winner.score + points
    winner.handle:SetState(getText("dominoes.won", { points = points }))
    for _, seat in ipairs(seats) do
        seat.handle:SetMoney(getText("dominoes.score", { points = seat.score }))
    end
end

--- Plays one round: the deal, then turns until a hand is empty or every seat
--- passes. The winner scores the pips left in the other hands.
---@param run integer The game's number.
---@param tableHandle table
---@param seats table[]
---@param tokens integer How many tokens a hand has.
---@return boolean running False once the game stopped.
local function playRound(run, tableHandle, seats, tokens)
    if not dealTiles(run, seats, tokens) then return false end

    -- Take turns around the table
    local line = nil
    local passes = 0
    local turn = 1
    local winner = nil
    showLine(tableHandle, line)
    while not winner and passes < #seats do
        local seat = seats[turn]
        showTurn(seats, turn)
        if not hold(run, TURN_MS) then return false end

        local passed
        line, passed = takeTurn(seat, line, tableHandle, tokens)
        passes = passed and passes + 1 or 0
        if not passed and #seat.tiles == 0 then
            winner = seat
        end

        turn = turn % #seats + 1
    end

    -- Score the round: the emptied hand wins, or the lightest one when all pass
    winner = winner or getLightestSeat(seats)
    scoreRound(seats, winner)
    return hold(run, ROUND_END_MS)
end

--- Sits you at a table of three bots and plays rounds until you stop.
---@param set integer? The look of the tiles, from 1 to 6.
function Dominoes.Play(set)
    Dominoes.run = Dominoes.run + 1
    local run = Dominoes.run
    local tableHandle = NativeMinigames.Open("dominoes", set or Config.dominoes.tileSet)
    if not tableHandle then return end

    -- Seat everyone: your seat shows your tiles, the bots' their scores
    local limits = tableHandle:GetLimits()
    local seats = {}
    for index = 1, limits.players do
        local seat = {
            handle = tableHandle:GetPlayer(index),
            bot = index > 1,
            score = 0,
            tiles = {},
        }
        seats[index] = seat
        seat.handle:Update({
            visible = true,
            moneyVisible = seat.bot,
            money = getText("dominoes.score", { points = 0 }),
        })
    end

    tableHandle:GetMenu():Update({
        header = getText("dominoes.menuHeader"),
        subHeader = getText("dominoes.menuSubHeader"),
        description = getText("dominoes.menuDescription"),
        footer = getText("dominoes.menuFooter", {
            players = limits.players,
            tiles = limits.tokens,
        }),
        textureDictionary = "minigames_hud",
        texture = "domino_block_game",
    })

    while Dominoes.run == run do
        if not playRound(run, tableHandle, seats, limits.tokens) then return end
    end
end

--- Stops the game and closes the table.
function Dominoes.Stop()
    Dominoes.run = Dominoes.run + 1
    NativeMinigames.Close()
end
