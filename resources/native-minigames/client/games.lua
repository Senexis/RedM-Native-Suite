-- The table games the HUD knows. Each is a layout of the one HUD: which entry
-- point loads its token textures, how many seats, tokens and total rows it has,
-- and the defaults the game's script writes. The counts are the game's own array
-- sizes, the HUD's only real limits

---@class MinigameLayout
---@field entry string The flow block's entry point; "%d" takes the set.
---@field dictionary string The token texture dictionary; "%d" takes the set.
---@field sets integer How many token sets the game has (1 when there's one).
---@field machine integer The UI state machine the game's script creates.
---@field players integer How many seats.
---@field tokens integer How many tokens each seat's hand holds.
---@field secondTokens integer How many tokens each seat's second hand holds.
---@field community integer How many community tokens (0 for none).
---@field totals integer How many total rows.
---@field back string? The texture of a face down token, nil when the set has none.
---@field lives boolean Whether the tokens are lives (hand and cross textures).
---@field moneyVisible boolean Whether a seat shows its money by default.
---@field background boolean Whether a seat shows its hand background by default.

-- Every game, by the name the API takes. The state machine hashes are the ones
-- the game's scripts create; their names aren't known
local Games = {
    poker = {
        entry = "card_set_%d",
        dictionary = "card_set_%d",
        sets = 9,
        machine = -1631983120,
        players = 6,
        tokens = 2,
        secondTokens = 1,
        community = 5,
        totals = 6,
        back = "BACK",
        lives = false,
        moneyVisible = true,
        background = false,
    },
    dominoes = {
        entry = "dominos_set_%d",
        dictionary = "dominos_set_%d",
        sets = 6,
        machine = -1631983120,
        players = 4,
        tokens = 15,
        secondTokens = 1,
        community = 0,
        totals = 2,
        lives = false,
        moneyVisible = true,
        background = false,
    },
    fillet = {
        entry = "fivefingerfillet",
        dictionary = "minigames_hud",
        sets = 1,
        machine = -1399811580,
        players = 2,
        tokens = 5,
        secondTokens = 1,
        community = 0,
        totals = 4,
        lives = true,
        moneyVisible = false,
        background = true,
    },
}
NativeMinigames.Games = Games
