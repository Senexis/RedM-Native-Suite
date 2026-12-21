-- The feed tickers the game posts for each playstyle step, as a helper: nothing
-- posts them by default. The game's texts come first; native-playstyle's own show
-- when RedM doesn't have one, or when a delay isn't the 30 seconds the game's
-- texts say

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Feed <const> = NativeLib.Feed

---@class Tickers
local Tickers = {}
NativePlaystyle.Tickers = Tickers

-- Each step's game text key; the steps with a delay have a key only for the 30
-- seconds the game's text says
local GAME_KEYS <const> = {
    enabling = "DEFENSIVE_INITIAL",
    defensive = "DEFENSIVE_CONFIRMED",
    disabling = "OFFENSIVE_INITIAL",
    offensive = "OFFENSIVE_CONFIRMED",
    revoked = "NET_DEFENSIVE_DISABLED",
}

-- The steps with a delay, and the delay the game's texts are written for
local DELAYED <const> = { enabling = true, disabling = true }
local GAME_DELAY_SECONDS <const> = 30

-- The game's text block with the playstyle's texts, which its multiplayer main
-- script loads (only NET_DEFENSIVE_DISABLED is in the texts RedM always has),
-- and how long loading it may take
local TEXT_BLOCKS <const> = { "MSMN" }
local TEXT_BLOCK_WAIT_MS <const> = 5000

--- Checks whether a step is one the tickers have.
---@param step any The step.
---@return boolean
function Tickers.IsStep(step)
    return GAME_KEYS[step] ~= nil
end

--- Posts a step's ticker.
---@param step string "enabling", "defensive", "disabling", "offensive" or
--- "revoked".
---@param seconds integer? The delay, for "enabling" and "disabling"; 30 by
--- default.
function Tickers.Post(step, seconds)
    seconds = math.ceil(tonumber(seconds) or GAME_DELAY_SECONDS)

    local own = Text.GetText("ticker." .. step, { seconds = seconds })
    if DELAYED[step] and seconds ~= GAME_DELAY_SECONDS then
        Feed.PostTicker(own)
        return
    end

    Feed.PostTicker(Text.GetGameString(GAME_KEYS[step], nil) or own)
end

--- Loads the game's text block with the playstyle's texts. Only a thread can wait.
function Tickers.LoadTexts()
    local loaded = Text.LoadBlocks(TEXT_BLOCKS, TEXT_BLOCK_WAIT_MS)
    Util.Trace("The playstyle's text block was asked for:", {
        { "Block", TEXT_BLOCKS[1] },
        { "Loaded", tostring(loaded) },
    })
end
