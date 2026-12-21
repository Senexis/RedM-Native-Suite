-- The rank example: /rankdemo shows a rank on the game's rank bar, fills it with
-- XP, or shows the top rank or a header of its own. The bar only shows the keys it
-- is given: the XP curve, ranking up and the top rank are the example's. Hold the
-- weapon wheel open to see the bar. Only the public API is used: NativeRank from
-- @native-rank/client/api.lua and the library's Text and Format for this
-- resource's own texts

local Text <const> = NativeLib.Text
local Format <const> = NativeLib.Format

-- How long each step of the demo takes
local STEP_MS <const> = 500

-- The XP each rank starts at: every rank takes 1,000 XP more than the one before
local TOP_RANK <const> = 20

--- Gets the XP a rank starts at.
---@param rank integer
---@return integer xp
local function getRankXp(rank)
    return 500 * rank * (rank - 1)
end

--- Gets the bar's keys for a total of XP on the example's curve. At the top rank
--- the meter shows full and the header faded.
---@param xp integer The player's total XP.
---@return table keys
local function getKeys(xp)
    local rank = 1
    while rank < TOP_RANK and xp >= getRankXp(rank + 1) do
        rank = rank + 1
    end

    if rank == TOP_RANK then
        return {
            rank = rank,
            value = 1,
            min = 0,
            max = 1,
            text = Text.Translate("header.top", { xp = Format.Number(xp) }),
            dimmed = true,
        }
    end

    return {
        rank = rank,
        value = xp,
        min = getRankXp(rank),
        max = getRankXp(rank + 1),
        text = false,
        dimmed = false,
    }
end

-- The demo that runs; a new demo bumps it so a running gain stops
local play = 0

--- Starts a demo, stopping the one before.
---@return integer mine This demo's number.
local function startDemo()
    play = play + 1
    return play
end

--- Prints what the bar shows now, or why it doesn't.
---@param ok boolean
---@param problem string?
local function report(ok, problem)
    if not ok then
        print(("[ExampleRank] The rank wasn't shown: %s"):format(tostring(problem)))
        return
    end

    print(("[ExampleRank] Rank %s, meter %s of %s. Hold the weapon wheel open to see the bar."):format(tostring(NativeRank.GetRank()), tostring(NativeRank.GetValue()), tostring(NativeRank.GetMax())))
end

local DEMOS <const> = {
    -- Rank 12, a quarter into the rank
    show = function()
        startDemo()
        report(NativeRank.Set(getKeys(getRankXp(12) + 3000)))
    end,

    -- XP comes in for ten seconds and the player ranks up twice
    gain = function()
        local mine = startDemo()
        local xp = getRankXp(4) + 2500
        report(NativeRank.Set(getKeys(xp)))

        CreateThread(function()
            for _ = 1, 20 do
                Wait(STEP_MS)
                if play ~= mine then return end

                xp = xp + 500
                local keys = getKeys(xp)
                if keys.rank == NativeRank.GetRank() then
                    NativeRank.SetValue(keys.value)
                else
                    NativeRank.Update(keys)
                end
            end

            report(true)
        end)
    end,

    -- XP that counts from 0 at each rank, one key at a time
    simple = function()
        startDemo()
        NativeRank.Clear()
        NativeRank.SetRank(3)
        NativeRank.SetMax(100)
        NativeRank.SetText(false)
        report(NativeRank.SetValue(40))
    end,

    -- The top rank: a full meter and a faded header
    top = function()
        startDemo()
        report(NativeRank.Set(getKeys(getRankXp(TOP_RANK) + 1234)))
    end,

    -- A header of the example's own in place of the game's
    prestige = function()
        startDemo()
        local keys = getKeys(getRankXp(7) + 500)
        keys.text = Text.Translate("header.prestige", { level = 2 })
        report(NativeRank.Set(keys))
    end,

    -- Asks the server to set the rank, then to add XP to it
    server = function()
        startDemo()
        TriggerServerEvent(ExampleRank.NAME .. ":serverDemo")
        print("[ExampleRank] Asked the server to set the rank. /rankdemo server again adds 750 XP.")
    end,

    off = function()
        startDemo()
        print(("[ExampleRank] Cleared: %s"):format(tostring(NativeRank.Clear())))
    end,
}

local NAMES <const> = { "show", "gain", "simple", "top", "prestige", "server", "off" }

RegisterCommand("rankdemo", function(_, arguments)
    local demo = DEMOS[arguments[1] or ""]
    if demo then
        demo()
        return
    end

    print("[ExampleRank] Usage: /rankdemo " .. table.concat(NAMES, "|"))
end, false)
