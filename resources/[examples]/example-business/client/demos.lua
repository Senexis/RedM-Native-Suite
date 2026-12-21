-- The business example: /businessdemo shows each board with sample stock, or plays
-- a short run of a business. Only the public API is used: NativeBusiness from
-- @native-business/client/api.lua. Every text on the boards is the game's own, so
-- the example has no texts of its own

-- The board on screen, and the play that drives it; a new demo bumps play so an
-- older one stops
local board = nil
local play = 0

--- Starts a new demo: stops the play before it and hides its board.
---@return integer mine This demo's play number.
local function startDemo()
    play = play + 1
    if board then
        board:Hide()
        board = nil
    end

    return play
end

--- Waits, then says whether the demo is still the one playing.
---@param mine integer The demo's play number.
---@param durationMs integer How long to wait.
---@return boolean playing
local function waitWhilePlaying(mine, durationMs)
    Wait(durationMs)
    return play == mine and board ~= nil and board:IsShown()
end

--- Shows a board.
---@param definition table
local function show(definition)
    startDemo()
    board = NativeBusiness.Show(definition)
end

-- Boards with sample stock, by name
local BOARDS <const> = {
    -- Materials with a preview of a pelt being added, goods past the small delivery
    trader = function()
        show({
            business = "trader",
            materials = { value = 60, maximum = 100, preview = 75 },
            goods = { value = 35, maximum = 100, threshold = 25 },
        })
    end,

    -- Out of materials: production halts, both bars red
    halted = function()
        show({
            business = "trader",
            materials = { value = 0, maximum = 100, low = true },
            goods = { value = 0, maximum = 100, low = true, threshold = 50 },
            halted = true,
        })
    end,

    -- A half-full still, a flavor and the bottles past the medium delivery
    moonshine = function()
        show({
            business = "moonshine",
            mash = { value = 25, maximum = 50 },
            flavor = "wildCider",
            bottles = { value = 30, maximum = 50, threshold = 50 },
        })
    end,
}

--- Shows the stew pot at a quality.
---@param quality string?
local function showStew(quality)
    show({ business = "stewPot", quality = quality or "high" })
end

--- Plays a trader's run: materials go into goods until the goods are full and
--- production halts, then a delivery empties the goods and production carries on.
local function playTrader()
    local mine = startDemo()
    local materials = 100
    local goods = 0
    board = NativeBusiness.Show({
        business = "trader",
        materials = { value = materials, maximum = 100 },
        goods = { value = goods, maximum = 100, threshold = 25, low = true },
    })
    if not board then return end

    while goods < 100 do
        if not waitWhilePlaying(mine, 250) then return end

        materials = materials - 2
        goods = goods + 4
        board:Update({
            materials = { value = materials, low = materials < 25 },
            goods = { value = goods, low = false, threshold = goods < 25 and 25 or 50 },
        })
    end

    board:Update({ halted = true })
    if not waitWhilePlaying(mine, 3000) then return end

    board:Update({ halted = false, goods = { value = 0, low = true, threshold = 25 } })
end

--- Plays a moonshiner's run: a flavor is added while its time bar fills, then the
--- name shows and the mash turns into bottles.
local function playMoonshine()
    local mine = startDemo()
    board = NativeBusiness.Show({
        business = "moonshine",
        mash = { value = 50, maximum = 50 },
        flavor = "berryMint",
        flavoring = { value = 0, maximum = 600 },
        bottles = { value = 0, maximum = 50, low = true },
    })
    if not board then return end

    for step = 1, 12 do
        if not waitWhilePlaying(mine, 250) then return end

        board:SetBar("flavoring", { value = step * 50 })
    end

    board:Update({ flavoring = false })
    for bottles = 1, 50 do
        if not waitWhilePlaying(mine, 100) then return end

        board:Update({
            mash = { value = 50 - bottles, low = 50 - bottles < 10 },
            bottles = { value = bottles, low = false, threshold = bottles < 25 and 25 or 50 },
        })
    end
end

--- Shows every flavor in turn, two seconds each.
local function playFlavors()
    local mine = startDemo()
    board = NativeBusiness.Show({ business = "moonshine", mash = { value = 25, maximum = 50 } })
    if not board then return end

    for _, flavor in ipairs(NativeBusiness.GetFlavors()) do
        board:Update({ flavor = flavor })
        if not waitWhilePlaying(mine, 2000) then return end
    end
end

local PLAYS <const> = { production = playTrader, distilling = playMoonshine, flavors = playFlavors }

RegisterCommand("businessdemo", function(_, arguments)
    local name = arguments[1]
    if name == "off" then
        startDemo()
        return
    end

    if name == "stew" then
        showStew(arguments[2])
        return
    end

    if BOARDS[name] then
        BOARDS[name]()
        return
    end

    if PLAYS[name] then
        CreateThread(PLAYS[name])
        return
    end

    print("/businessdemo trader | halted | moonshine | stew <base|low|medium|high|best|daily>")
    print("/businessdemo production | distilling | flavors | off")
end, false)
