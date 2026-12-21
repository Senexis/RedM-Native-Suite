-- Red Dead Online's poker, played in the example: Texas hold'em at a table of
-- bots, shown on native-minigames' table HUD as the game's poker table shows it.
-- Everything here is the example's: the deck, the blinds, the bets, the turns,
-- the bots' choices and who wins. native-minigames only shows what we set:
--   each seat: a line saying what it did ("$0.50, Called"), the dealer button, a
--   turn timer that drains while it's its turn, and its two cards in place of its
--   money while it's in the hand, a bot's face down until the showdown
--   the totals stack: the five community cards, face down until dealt, a row per
--   pot ("Pot", or "Main pot" and the side pots once a player is all-in), and
--   under them your stack
-- Your seat is the first: it shows your cards from the deal (a seat shows its
-- money or its cards, never both, so your stack is in the totals stack), and you
-- act with the prompts on your turn (or /poker fold, /poker call and /poker
-- raise). Money here is only shown: nobody pays or wins anything

local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format
local Prompts <const> = NativeLib.Prompts
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Config <const> = ExampleMinigames.Config
local Cards <const> = ExampleMinigames.Cards

-- How long the steps of a hand show, as the game's script paces them
local DEAL_MS <const> = 250
local STREET_MS <const> = 1000
local SHOWDOWN_MS <const> = 6000
local BETWEEN_HANDS_MS <const> = 2000

-- The control context that turns on the game's poker controls
local POKER_CONTROL_CONTEXT <const> = `minigamepoker`

-- The texts of the pot rows, by how many pots there are, as the game names them
local POT_NAMES <const> = {
    "pot.main",
    "pot.side1",
    "pot.side2",
    "pot.side3",
    "pot.side4",
    "pot.side5",
}

-- How many cards each street deals to the board
local STREETS <const> = { 3, 1, 1 }

---@class Poker
---@field run integer The current game's number: a new one stops the one before.
---@field game table? The game at the table, or nil.
---@field pending string? The action you chose by command on your turn.
local Poker = {
    run = 0,
    game = nil,
    pending = nil,
}
ExampleMinigames.Poker = Poker

--- Gets one of the example's texts, read when it shows so it follows the language.
---@param key string The text's key in locales/en.lua.
---@param values table? The values for its placeholders.
---@return table text
local function getText(key, values)
    return Text.GetText(key, values)
end

--- Gets an amount of money as the game shows it.
---@param cents integer
---@return string text Such as "$1.50".
local function formatMoney(cents)
    return Format.Money(cents / 100)
end

--- Waits for a step's time, and checks whether the game still runs.
---@param run integer The game's number.
---@param durationMs integer How long the step shows.
---@return boolean running False once the game stopped.
local function hold(run, durationMs)
    Wait(durationMs)
    return Poker.run == run
end

--- Gets the seat after one, going around the table.
---@param game table
---@param index integer
---@return integer next
local function getNextSeat(game, index)
    return index % #game.seats + 1
end

--- Gets the next seat after one that is still in the hand.
---@param game table
---@param index integer
---@return integer next
local function getNextInHand(game, index)
    local seat = getNextSeat(game, index)
    while game.seats[seat].folded and seat ~= index do
        seat = getNextSeat(game, seat)
    end

    return seat
end

--- Counts the seats still in the hand.
---@param game table
---@return integer count
local function countInHand(game)
    local count = 0
    for _, seat in ipairs(game.seats) do
        if not seat.folded then
            count = count + 1
        end
    end

    return count
end

--- Shows a seat's money.
---@param seat table
local function showMoney(seat)
    seat.handle:SetMoney(formatMoney(seat.cents))
end

--- Shows the pot rows, one row per pot, then your stack in the row under them,
--- and hides the rest.
---@param game table
---@param pots table[]? The pots as { cents }; one pot of everything bet by
--- default.
local function showPots(game, pots)
    if not pots then
        local cents = 0
        for _, seat in ipairs(game.seats) do
            cents = cents + seat.total
        end

        pots = { { cents = cents } }
    end

    game.shownPots = pots
    for row = 1, #POT_NAMES do
        local pot = pots[row]
        local name = getText(POT_NAMES[row])
        if #pots == 1 then
            name = getText("pot.only")
        end

        local money = pot and formatMoney(pot.cents) or ""
        if row == #pots + 1 then
            name = getText("pot.stack")
            money = formatMoney(game.seats[1].cents)
        end

        game.table:GetTotal(row):Update({
            visible = pot ~= nil or row == #pots + 1,
            text = (pot or row == #pots + 1) and name or "",
            money = money,
        })
    end
end

--- Puts money from a seat's stack into the pot.
---@param game table
---@param seat table
---@param cents integer How much; capped at the seat's stack.
---@return integer cents How much went in.
local function putIn(game, seat, cents)
    cents = math.min(cents, seat.cents)
    seat.cents = seat.cents - cents
    seat.bet = seat.bet + cents
    seat.total = seat.total + cents
    seat.allIn = seat.cents == 0
    showMoney(seat)
    showPots(game)
    return cents
end

--- Shows what a seat did: an amount and its action, as the game's lines read.
---@param seat table
---@param action string The text key under action.
---@param cents integer? The amount the line shows.
local function showAction(seat, action, cents)
    if cents then
        seat.handle:SetState(getText("action.withAmount", {
            amount = formatMoney(cents),
            action = getText("action." .. action),
        }))
        return
    end

    seat.handle:SetState(getText("action." .. action))
end

--- Marks whose turn it is: the seat lights up and its timer starts full, as the
--- game's script marks it; every other seat's turn ends.
---@param game table
---@param turn integer? The seat whose turn it is; nil for nobody.
local function showTurn(game, turn)
    for index, seat in ipairs(game.seats) do
        local isTurn = index == turn
        seat.handle:Update({
            active = isTurn,
            current = isTurn,
            turnTimer = isTurn and 100 or -1,
            turnTimerPulse = false,
        })
    end
end

--- Drains a seat's turn timer over a time, as the game drains it while a player
--- thinks, and waits for it or for an answer.
---@param run integer The game's number.
---@param seat table
---@param durationMs integer The turn's length.
---@param isAnswered fun(): boolean? Checks whether the seat answered.
---@return boolean running False once the game stopped.
local function drainTimer(run, seat, durationMs, isAnswered)
    local startedAt = GetSystemTime()
    local shown = nil
    while GetSystemTime() - startedAt < durationMs do
        if Poker.run ~= run then return false end
        if isAnswered and isAnswered() then return true end

        -- Show the time left only when the meter moves
        local left = math.floor((1 - (GetSystemTime() - startedAt) / durationMs) * 100)
        if left ~= shown then
            shown = left
            seat.handle:Update({ turnTimer = left, turnTimerPulse = true })
        end

        Wait(0)
    end

    return Poker.run == run
end

--- Picks a bot's action from its cards: strong hands raise, weak ones fold to a
--- bet, the rest call or check, with some chance.
---@param game table
---@param seat table
---@param toCall integer What it takes to call.
---@return string action "fold", "call" or "raise".
local function chooseBotAction(game, seat, toCall)
    local strength = 1
    if #game.board > 0 then
        local cards = { seat.cards[1], seat.cards[2], table.unpack(game.board) }
        strength = Cards.Rank(cards).score[1]
    elseif seat.cards[1].rank == seat.cards[2].rank or seat.cards[1].rank + seat.cards[2].rank >= 22 then
        strength = 2
    end

    local roll = math.random()
    if strength >= 3 and roll < 0.4 then return "raise" end
    if strength >= 2 then return "call" end
    if toCall == 0 then
        if roll < 0.1 then return "raise" end
        return "call"
    end

    if toCall > Config.poker.bigBlindCents * 2 and roll < 0.6 then return "fold" end
    if roll < 0.3 then return "fold" end
    return "call"
end

--- Waits for your action on your turn: the prompts, a /poker command, or the turn
--- running out (check when you can, fold otherwise).
---@param run integer The game's number.
---@param game table
---@param seat table
---@param toCall integer What it takes to call.
---@return string? action "fold", "call" or "raise"; nil once the game stopped.
local function askPlayer(run, game, seat, toCall)
    local raiseTo = game.currentBet + game.minRaise
    local callText = getText("prompt.check")
    if toCall > 0 then
        callText = getText("prompt.call", { amount = formatMoney(math.min(toCall, seat.cents)) })
    end

    local raiseText = getText("prompt.raise", { amount = formatMoney(raiseTo) })
    if game.currentBet == 0 then
        raiseText = getText("prompt.bet", { amount = formatMoney(raiseTo) })
    end

    local prompts = {
        fold = Prompts.Create(Config.poker.controls.fold, getText("prompt.fold"), { press = true }),
        call = Prompts.Create(Config.poker.controls.call, callText, { press = true }),
        raise = Prompts.Create(Config.poker.controls.raise, raiseText, {
            press = true,
            enabled = seat.cents > toCall,
        }),
    }

    -- Wait for a prompt or a command, while the turn timer drains
    Poker.pending = nil
    local chosen = nil
    local running = drainTimer(run, seat, Config.poker.turnMs, function()
        -- The poker controls work only in the poker control context, which the
        -- game sets every frame at the table
        SetControlContext(4, POKER_CONTROL_CONTEXT)

        for action, prompt in pairs(prompts) do
            if UiPrompt.HasStandardModeCompleted(prompt) then
                chosen = action
            end
        end

        chosen = chosen or Poker.pending
        return chosen ~= nil
    end)
    for _, prompt in pairs(prompts) do
        Prompts.Delete(prompt)
    end

    Poker.pending = nil
    if not running then return nil end
    if chosen then return chosen end
    if toCall == 0 then return "call" end
    return "fold"
end

--- Applies a seat's action: its money goes in and its line says what it did.
---@param game table
---@param seat table
---@param action string "fold", "call" or "raise".
---@param toCall integer What it takes to call.
local function applyAction(game, seat, action, toCall)
    if action == "fold" then
        seat.folded = true
        seat.handle:Update({ enabled = false, moneyVisible = seat.bot })
        showAction(seat, "fold")
        return
    end

    if action == "raise" and seat.cents > toCall then
        local wasBet = game.currentBet == 0
        local raiseTo = game.currentBet + game.minRaise
        local put = putIn(game, seat, raiseTo - seat.bet)
        game.minRaise = math.max(game.minRaise, seat.bet - game.currentBet)
        game.currentBet = math.max(game.currentBet, seat.bet)
        for _, other in ipairs(game.seats) do
            other.acted = false
        end

        local name = "raise"
        if seat.allIn then
            name = "allIn"
        elseif wasBet then
            name = "bet"
        end

        showAction(seat, name, put)
        return
    end

    if toCall == 0 then
        showAction(seat, "check")
        return
    end

    local put = putIn(game, seat, toCall)
    showAction(seat, seat.allIn and "allIn" or "call", put)
end

--- Plays one betting round, from a seat around the table, until every seat still
--- in has matched the bet or is all-in.
---@param run integer The game's number.
---@param game table
---@param first integer The seat that acts first.
---@return boolean running False once the game stopped.
local function playRound(run, game, first)
    local seatIndex = first
    local passes = 0
    while countInHand(game) > 1 do
        local seat = game.seats[seatIndex]
        local canAct = not seat.folded and not seat.allIn and not seat.out

        -- End the round once every seat that can act has acted and matched the bet
        local done = true
        for _, other in ipairs(game.seats) do
            if not other.folded and not other.allIn and not other.out and (not other.acted or other.bet < game.currentBet) then
                done = false
            end
        end

        if done then
            break
        end

        if canAct then
            local toCall = game.currentBet - seat.bet
            showTurn(game, seatIndex)
            local action
            if seat.bot then
                if not drainTimer(run, seat, Config.poker.botThinkMs) then return false end
                action = chooseBotAction(game, seat, toCall)
            else
                action = askPlayer(run, game, seat, toCall)
                if not action then return false end
            end

            seat.acted = true
            applyAction(game, seat, action, toCall)
        end

        seatIndex = getNextSeat(game, seatIndex)
        passes = passes + 1

        -- Stop after a long run of turns, in case no seat ever ends the round
        if passes > #game.seats * 20 then
            break
        end
    end

    showTurn(game, nil)
    for _, seat in ipairs(game.seats) do
        seat.bet = 0
        seat.acted = false
    end

    game.currentBet = 0
    game.minRaise = Config.poker.bigBlindCents
    return Poker.run == run
end

--- Splits everything bet into the main pot and side pots, as the game does once a
--- player is all-in: each pot is what every seat put in up to an all-in amount.
---@param game table
---@return table[] pots As { cents, seats }: the seats that can win it.
local function buildPots(game)
    local levels = {}
    for _, seat in ipairs(game.seats) do
        if not seat.folded and seat.total > 0 then
            levels[seat.total] = true
        end
    end

    local sorted = {}
    for level in pairs(levels) do
        sorted[#sorted + 1] = level
    end

    table.sort(sorted)
    local pots = {}
    local below = 0
    for _, level in ipairs(sorted) do
        local pot = { cents = 0, seats = {} }
        for _, seat in ipairs(game.seats) do
            pot.cents = pot.cents + math.max(0, math.min(seat.total, level) - below)
            if not seat.folded and seat.total >= level then
                pot.seats[#pot.seats + 1] = seat
            end
        end

        if pot.cents > 0 then
            pots[#pots + 1] = pot
        end

        below = level
    end

    -- Add what folded seats put in above the last level to the last pot
    local counted = 0
    for _, pot in ipairs(pots) do
        counted = counted + pot.cents
    end

    local total = 0
    for _, seat in ipairs(game.seats) do
        total = total + seat.total
    end

    if #pots > 0 then
        pots[#pots].cents = pots[#pots].cents + total - counted
    end

    return pots
end

--- Shows the showdown and pays each pot out: every seat still in shows its cards
--- and names its hand, and the winners' lines say what they won.
---@param game table
local function showdown(game)
    local pots = buildPots(game)
    showPots(game, pots)
    for _, seat in ipairs(game.seats) do
        if not seat.folded then
            seat.hand = Cards.Rank({ seat.cards[1], seat.cards[2], table.unpack(game.board) })
            seat.handle:GetToken(1):SetFaceDown(false)
            seat.handle:GetToken(2):SetFaceDown(false)
            seat.handle:Update({ moneyVisible = false, state = seat.hand.name })
        end
    end

    -- Pay each pot to its best hands, splitting a tie
    local won = {}
    for _, pot in ipairs(pots) do
        local winners = {}
        for _, seat in ipairs(pot.seats) do
            local order = winners[1] and Cards.Compare(seat.hand, winners[1].hand) or 1
            if order > 0 then
                winners = { seat }
            elseif order == 0 then
                winners[#winners + 1] = seat
            end
        end

        local share = pot.cents // #winners
        for index, seat in ipairs(winners) do
            local cents = share
            if index == 1 then
                cents = cents + pot.cents - share * #winners
            end

            seat.cents = seat.cents + cents
            won[seat] = (won[seat] or 0) + cents
        end
    end

    for seat, cents in pairs(won) do
        seat.handle:SetState(getText("action.wonWith", {
            hand = seat.hand.name,
            amount = formatMoney(cents),
        }))
    end
end

--- Pays the whole pot to the last seat in, as the game does when everyone else
--- folds: its cards stay hidden.
---@param game table
local function payLastSeat(game)
    local cents = 0
    for _, seat in ipairs(game.seats) do
        cents = cents + seat.total
    end

    for _, seat in ipairs(game.seats) do
        if not seat.folded then
            seat.cents = seat.cents + cents
            seat.handle:Update({
                moneyVisible = seat.bot,
                state = getText("action.won", { amount = formatMoney(cents) }),
            })
        end
    end
end

--- Starts a hand: moves the dealer button, clears the board and the seats, and
--- posts the blinds.
---@param game table
local function startHand(game)
    game.deck = Cards.CreateDeck()
    game.board = {}
    game.currentBet = 0
    game.minRaise = Config.poker.bigBlindCents
    for card = 1, 5 do
        game.table:GetCommunityCard(card):Update({ texture = "", faceDown = true })
    end

    for _, seat in ipairs(game.seats) do
        seat.out = seat.cents == 0
        seat.folded = seat.out
        seat.allIn = false
        seat.acted = false
        seat.bet = 0
        seat.total = 0
        seat.cards = {}
        seat.hand = nil
        seat.handle:Update({
            enabled = not seat.out,
            moneyVisible = seat.out,
            state = seat.out and getText("action.out") or "",
        })
        seat.handle:GetToken(1):Update({ texture = "", faceDown = false })
        seat.handle:GetToken(2):Update({ texture = "", faceDown = false })
        showMoney(seat)
    end

    -- Move the button to the next seat still playing
    game.dealer = getNextInHand(game, game.dealer)
    for index, seat in ipairs(game.seats) do
        seat.handle:SetDealer(index == game.dealer)
    end

    showPots(game)
    local small = getNextInHand(game, game.dealer)
    local big = getNextInHand(game, small)
    showAction(game.seats[small], "smallBlind", putIn(game, game.seats[small], Config.poker.smallBlindCents))
    showAction(game.seats[big], "bigBlind", putIn(game, game.seats[big], Config.poker.bigBlindCents))
    game.currentBet = Config.poker.bigBlindCents
    game.bigBlind = big
end

--- Plays one hand: the blinds, the deal, the four betting rounds with the flop,
--- turn and river between them, and the showdown.
---@param run integer The game's number.
---@param game table
---@return boolean running False once the game stopped.
local function playHand(run, game)
    startHand(game)

    -- Deal two cards to each seat still playing, one at a time; yours show, the
    -- bots' stay face down until the showdown
    for _ = 1, 2 do
        local seatIndex = game.dealer
        repeat
            seatIndex = getNextInHand(game, seatIndex)
            local seat = game.seats[seatIndex]
            local card = table.remove(game.deck)
            seat.cards[#seat.cards + 1] = card
            seat.handle:GetToken(#seat.cards):Update({
                texture = Cards.GetTexture(card),
                faceDown = seat.bot,
            })
            if not hold(run, DEAL_MS) then return false end
        until seatIndex == game.dealer
    end

    -- Bet before the flop from the seat after the big blind, then deal each street
    if not playRound(run, game, getNextSeat(game, game.bigBlind)) then return false end

    for _, count in ipairs(STREETS) do
        if countInHand(game) < 2 then
            break
        end
        if not hold(run, STREET_MS) then return false end

        for _ = 1, count do
            local card = table.remove(game.deck)
            game.board[#game.board + 1] = card
            game.table:GetCommunityCard(#game.board):Update({
                texture = Cards.GetTexture(card),
                faceDown = false,
            })
        end

        if not playRound(run, game, getNextSeat(game, game.dealer)) then return false end
    end

    -- Pay the pot out
    if countInHand(game) > 1 then
        showdown(game)
    else
        payLastSeat(game)
    end

    for _, seat in ipairs(game.seats) do
        showMoney(seat)
    end

    showPots(game, game.shownPots)
    return hold(run, SHOWDOWN_MS)
end

--- Counts the seats with money left.
---@param game table
---@return integer count
local function countPlaying(game)
    local count = 0
    for _, seat in ipairs(game.seats) do
        if seat.cents > 0 then
            count = count + 1
        end
    end

    return count
end

--- Fills the rules menu with the example's texts about the game.
---@param tableHandle table
local function fillMenu(tableHandle)
    tableHandle:GetMenu():Update({
        header = getText("menu.header"),
        subHeader = getText("menu.subHeader"),
        description = getText("menu.description"),
        footer = getText("menu.footer", {
            small = formatMoney(Config.poker.smallBlindCents),
            big = formatMoney(Config.poker.bigBlindCents),
        }),
        textureDictionary = "minigames_hud",
        texture = "dealer_icon",
    })
end

--- Sits you at a table of bots and plays hands until you stop, run out of money or
--- take every bot's.
---@param set integer? The look of the cards, from 1 to 9.
function Poker.Play(set)
    Poker.run = Poker.run + 1
    local run = Poker.run
    local tableHandle = NativeMinigames.Open("poker", set or Config.poker.cardSet)
    if not tableHandle then return end

    -- Seat you and the bots, each with the buy-in
    local game = { table = tableHandle, seats = {}, dealer = 0 }
    Poker.game = game
    local seatCount = math.min(Config.poker.seats, tableHandle:GetLimits().players)
    for index = 1, seatCount do
        local seat = {
            handle = tableHandle:GetPlayer(index),
            bot = index > 1,
            cents = Config.poker.buyInCents,
            total = 0,
        }
        game.seats[index] = seat
        seat.handle:Update({ visible = true, state = getText("action.waiting") })
        showMoney(seat)
    end

    fillMenu(tableHandle)

    -- Play hands while you and at least one bot have money
    while Poker.run == run and countPlaying(game) > 1 and game.seats[1].cents > 0 do
        if not playHand(run, game) then return end
        if not hold(run, BETWEEN_HANDS_MS) then return end
    end

    if Poker.run == run then
        Poker.Stop()
    end
end

--- Stops the game and closes the table.
function Poker.Stop()
    Poker.run = Poker.run + 1
    Poker.game = nil
    NativeMinigames.Close()
end

--- Answers your turn by command, as the prompts do.
---@param action string "fold", "call" or "raise".
function Poker.Act(action)
    Poker.pending = action
end
