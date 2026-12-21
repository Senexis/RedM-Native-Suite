-- Fakes the game's side of a playstyle for the tests of native-playstyle and
-- example-playstyle: the passive flag, the feed ticker, the game's ticker texts,
-- text blocks and players' state bags

local Playstyle = {}

-- The game's texts the tickers use
local TICKER_TEXTS <const> = {
    DEFENSIVE_INITIAL = "Defensive will enable in 30 seconds...",
    DEFENSIVE_CONFIRMED = "Defensive enabled",
    OFFENSIVE_INITIAL = "Defensive will disable in 30 seconds...",
    OFFENSIVE_CONFIRMED = "Offensive enabled",
    NET_DEFENSIVE_DISABLED = "~COLOR_ENEMY~Defensive disabled~s~",
}

--- Installs the fakes into the mock's globals. The game table it returns keeps
--- what they were given.
---@param Mock table The mock.
---@return table game { passive, passiveCalls, tickers, bags, textBlocks } with
--- tickers' texts in order and state bags by server id as a string.
function Playstyle.InstallGame(Mock)
    local globals = Mock.globals
    local game = { passive = false, passiveCalls = 0, tickers = {}, bags = {}, textBlocks = {} }

    globals.TextBlockRequest = function(block)
        game.textBlocks[block] = true
    end

    globals.NetworkSetPlayerIsPassive = function(passive)
        game.passive = passive
        game.passiveCalls = game.passiveCalls + 1
    end

    for key, text in pairs(TICKER_TEXTS) do
        globals.AddTextEntry(key, text)
    end

    local invoke = globals.Citizen.InvokeNative
    globals.Citizen.InvokeNative = function(nativeHash, ...)
        if nativeHash ~= 0xB2920B9760F0F36B then -- _UI_FEED_POST_FEED_TICKER
            return invoke(nativeHash, ...)
        end

        local _, display = ...
        local pointer = Mock.DataView.Wrap(display):GetInt64(8)
        game.tickers[#game.tickers + 1] = Mock.varText[pointer]
        return 0
    end

    globals.Player = function(playerId)
        local key = tostring(playerId)
        game.bags[key] = game.bags[key] or {}
        local bag = game.bags[key]
        local state = setmetatable({
            set = function(_, name, value)
                bag[name] = value
            end,
        }, { __index = bag })

        return { state = state }
    end

    return game
end

--- Gets the last ticker posted after a count of tickers, or nil.
---@param game table The fakes' game table.
---@param from integer The ticker count before.
---@return string?
function Playstyle.GetTickerSince(game, from)
    return game.tickers[from + 1] and game.tickers[#game.tickers] or nil
end

--- Reads one of the icon's fields.
---@param Mock table The mock.
---@param name string "isVisible" or "setState".
---@return any
function Playstyle.GetIconField(Mock, name)
    return Mock.get("PassiveIcon." .. name)
end

return Playstyle
