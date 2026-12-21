-- Playing cards for the poker example: a shuffled deck, each card's texture in
-- the game's card sets (HEARTS_2 to SPADES_A, and BACK), and the best poker hand
-- out of a player's cards and the board, as the game's poker script ranks and
-- names it. None of this is native-minigames': the HUD only shows the textures
-- and texts we give it

local Text <const> = NativeLib.Text

-- The suits, in the order the game's script numbers them, with their texture
-- names and the text keys of their names
local SUITS <const> = {
    { texture = "HEARTS", name = "hearts" },
    { texture = "DIAMONDS", name = "diamonds" },
    { texture = "SPADES", name = "spades" },
    { texture = "CLUBS", name = "clubs" },
}

-- Each rank's texture suffix and the text key of its name, from 2 to the ace (14)
local RANKS <const> = {
    [2] = { texture = "2", name = "two" },
    [3] = { texture = "3", name = "three" },
    [4] = { texture = "4", name = "four" },
    [5] = { texture = "5", name = "five" },
    [6] = { texture = "6", name = "six" },
    [7] = { texture = "7", name = "seven" },
    [8] = { texture = "8", name = "eight" },
    [9] = { texture = "9", name = "nine" },
    [10] = { texture = "10", name = "ten" },
    [11] = { texture = "J", name = "jack" },
    [12] = { texture = "Q", name = "queen" },
    [13] = { texture = "K", name = "king" },
    [14] = { texture = "A", name = "ace" },
}

-- The hands, from the lowest; a hand's category is its place here
local CATEGORIES <const> = {
    "high",
    "pair",
    "twoPair",
    "three",
    "straight",
    "flush",
    "house",
    "four",
    "straightFlush",
}

-- How many cards make a hand
local HAND_SIZE <const> = 5

---@class Cards
local Cards = {}
ExampleMinigames.Cards = Cards

--- Builds a shuffled deck of 52 cards.
---@return table[] deck Cards as { rank, suit }; deal from the end.
function Cards.CreateDeck()
    local deck = {}
    for suit = 1, #SUITS do
        for rank = 2, 14 do
            deck[#deck + 1] = { rank = rank, suit = suit }
        end
    end

    for index = #deck, 2, -1 do
        local other = math.random(index)
        deck[index], deck[other] = deck[other], deck[index]
    end

    return deck
end

--- Gets a card's texture in the game's card sets.
---@param card table? The card; nil gives the back of a card.
---@return string texture Such as "SPADES_A".
function Cards.GetTexture(card)
    if not card then return "BACK" end
    return ("%s_%s"):format(SUITS[card.suit].texture, RANKS[card.rank].texture)
end

--- Gets the name of a rank, one card or many of it.
---@param rank integer From 2 to 14.
---@param plural boolean? Whether to name many: "Kings" instead of "King".
---@return table text
local function getRankName(rank, plural)
    if plural then return Text.GetText("ranks." .. RANKS[rank].name) end
    return Text.GetText("rank." .. RANKS[rank].name)
end

--- Finds the highest card of a straight in a set of ranks, the ace counting low
--- too.
---@param present table<integer, boolean> The ranks there are.
---@return integer? high Nil when there's no straight.
local function findStraight(present)
    for high = 14, 5, -1 do
        local found = true
        for rank = high - 4, high do
            local real = rank
            if rank == 1 then
                real = 14
            end

            if not present[real] then
                found = false
                break
            end
        end

        if found then return high end
    end
end

--- Counts the cards by rank and by suit.
---@param cards table[] The cards.
---@return table<integer, integer> counts How many cards there are of each rank.
---@return table<string, table<integer, boolean>> bySuit The ranks present, by
--- suit.
---@return table<integer, boolean> present The ranks present in any suit.
local function countCards(cards)
    local counts = {}
    local bySuit = {}
    local present = {}
    for _, card in ipairs(cards) do
        counts[card.rank] = (counts[card.rank] or 0) + 1
        present[card.rank] = true
        bySuit[card.suit] = bySuit[card.suit] or {}
        bySuit[card.suit][card.rank] = true
    end

    return counts, bySuit, present
end

--- Finds the suit that has a flush: HAND_SIZE or more ranks.
---@param bySuit table<string, table<integer, boolean>> The ranks present, by suit.
---@return string? suit
local function findFlushSuit(bySuit)
    local flushSuit = nil
    for suit, ranks in pairs(bySuit) do
        local count = 0
        for _ in pairs(ranks) do
            count = count + 1
        end

        if count >= HAND_SIZE then
            flushSuit = suit
        end
    end

    return flushSuit
end

--- Groups the ranks by how many of each there are, the most and highest first.
---@param counts table<integer, integer> How many cards there are of each rank.
---@return table[] groups { rank, count } each.
local function groupRanks(counts)
    local groups = {}
    for rank, count in pairs(counts) do
        groups[#groups + 1] = { rank = rank, count = count }
    end

    table.sort(groups, function(left, right)
        if left.count ~= right.count then return left.count > right.count end
        return left.rank > right.rank
    end)

    return groups
end

--- Gets the highest ranks present, leaving some out.
---@param present table<integer, boolean> The ranks present.
---@param amount integer How many.
---@param skip table<integer, boolean> The ranks to leave out.
---@return integer[] ranks
local function getKickers(present, amount, skip)
    local kickers = {}
    for rank = 14, 2, -1 do
        if #kickers < amount and present[rank] and not skip[rank] then
            kickers[#kickers + 1] = rank
        end
    end

    return kickers
end

--- Ranks the best poker hand in a player's cards and the board.
---@param cards table[] Every card the player can use: 5 to 7.
---@return table hand { score (a list compared in order), category, name }.
function Cards.Rank(cards)
    local counts, bySuit, present = countCards(cards)

    -- Find a flush and a straight flush in it
    local flushSuit = findFlushSuit(bySuit)
    if flushSuit then
        local high = findStraight(bySuit[flushSuit])
        if high then return Cards.Describe({ 9, high }, flushSuit) end
    end

    -- Score the hand by its category, then the ranks that break ties
    local groups = groupRanks(counts)
    local top = groups[1]
    local runnerUp = groups[2]
    if top.count == 4 then
        return Cards.Describe({
            8,
            top.rank,
            table.unpack(getKickers(present, 1, { [top.rank] = true })),
        })
    end

    if top.count == 3 and runnerUp and runnerUp.count >= 2 then
        return Cards.Describe({ 7, top.rank, runnerUp.rank })
    end

    if flushSuit then
        return Cards.Describe({
            6,
            table.unpack(getKickers(bySuit[flushSuit], HAND_SIZE, {})),
        }, flushSuit)
    end

    local straight = findStraight(present)
    if straight then return Cards.Describe({ 5, straight }) end

    if top.count == 3 then
        return Cards.Describe({
            4,
            top.rank,
            table.unpack(getKickers(present, 2, { [top.rank] = true })),
        })
    end

    if top.count == 2 and runnerUp and runnerUp.count == 2 then
        local skip = { [top.rank] = true, [runnerUp.rank] = true }
        return Cards.Describe({
            3,
            top.rank,
            runnerUp.rank,
            table.unpack(getKickers(present, 1, skip)),
        })
    end

    if top.count == 2 then
        return Cards.Describe({
            2,
            top.rank,
            table.unpack(getKickers(present, 3, { [top.rank] = true })),
        })
    end

    return Cards.Describe({ 1, table.unpack(getKickers(present, HAND_SIZE, {})) })
end

--- Names a ranked hand as the game's poker script does: "Pair of Kings", "Ace high
--- heart flush".
---@param score integer[] The hand's category, then its ranks.
---@param suit integer? The flush's suit.
---@return table hand { score, category, name }.
function Cards.Describe(score, suit)
    local category = CATEGORIES[score[1]]
    local values = {
        rank = getRankName(score[2]),
        ranks = getRankName(score[2], true),
    }
    if score[3] then
        values.other = getRankName(score[3], true)
    end

    if suit then
        values.suit = Text.GetText("suit." .. SUITS[suit].name)
    end

    local key = "hand." .. category
    if category == "straightFlush" and score[2] == 14 then
        key = "hand.royalFlush"
    end

    return { score = score, category = category, name = Text.GetText(key, values) }
end

--- Compares two ranked hands.
---@param left table A hand from Cards.Rank.
---@param right table Another.
---@return integer order 1 when left wins, -1 when right wins, 0 for a tie.
function Cards.Compare(left, right)
    for index = 1, math.max(#left.score, #right.score) do
        local leftValue = left.score[index] or 0
        local rightValue = right.score[index] or 0
        if leftValue ~= rightValue then
            if leftValue > rightValue then return 1 end
            return -1
        end
    end

    return 0
end
