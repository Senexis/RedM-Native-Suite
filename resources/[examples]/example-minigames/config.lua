-- The example's settings: table games, played here against
-- bots. native-minigames only shows the table; the seats, cards, bets, turns and
-- who wins are this example's. Money here is only shown: nobody pays or wins
-- anything

local Config = {
    poker = {
        -- How many seats play: you and the bots, up to the table's six
        seats = 5,

        -- The look of the cards when /poker names none, from 1 to 9
        cardSet = 1,

        -- What each seat sits down with, in cents
        buyInCents = 2000,

        -- The blinds, in cents
        smallBlindCents = 25,
        bigBlindCents = 50,

        -- How long your turn lasts before the example checks or folds for you
        turnMs = 20000,

        -- How long a bot thinks before it acts
        botThinkMs = 1500,

        -- The controls of your turn's prompts: the game's poker controls, which
        -- check or call on Bet as the game's prompts do, and raise on Check/Fold
        controls = {
            fold = "INPUT_MINIGAME_POKER_FOLD",
            call = "INPUT_MINIGAME_POKER_BET",
            raise = "INPUT_MINIGAME_POKER_CHECK_FOLD",
        },
    },

    dominoes = {
        -- The look of the tiles when /dominoes names none, from 1 to 6
        tileSet = 1,
    },
}
ExampleMinigames.Config = Config
