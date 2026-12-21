-- Server actions: the server side of the Server Actions demo. Each callback
-- shows one thing the core checks or does before or after a handler runs: an
-- audit line, the arguments a row sends, an ace permission, a rate limit, a
-- slow answer, a handler that fails and the value rows that change on the server

-- How often the bell was rung since the resource started, by anyone
local rings = 0

-- What each player has left to spend on beans, in dollars, by server id
local wallets = {}

-- How long the slow callback takes to answer
local SLOW_REPLY_MS <const> = 3000

-- How long saving the lamp takes
local SAVE_TIME_MS <const> = 1000

-- What one can of beans costs, in dollars
local BEAN_PRICE <const> = 2

-- What a player starts with, and gets back once it is spent, in dollars
local WALLET <const> = 20

-- The counts the Beans row offers
local BEAN_COUNTS <const> = { [1] = true, [5] = true, [20] = true }

-- The highest wager the house takes, in dollars
local WAGER_LIMIT <const> = 50

-- How often the Shaky Switch was called, by server id
local shakyCalls = {}

-- Every ring is printed to the server console as an audit line
NativeShop.RegisterCallback("ring", function()
    rings = rings + 1
    if rings == 1 then return true, "Rung once" end

    return true, ("Rung %d times"):format(rings)
end, { audit = true })

-- The check refuses counts the row doesn't offer, as from a modified client
NativeShop.RegisterCallback("beans", function(player, count)
    local wallet = wallets[player] or WALLET
    local cost = count * BEAN_PRICE
    if cost > wallet then
        wallets[player] = WALLET
        return false, ("Not enough money, wallet refilled to $%d"):format(WALLET)
    end

    wallets[player] = wallet - cost
    return true, ("Bought %d, $%d left"):format(count, wallets[player])
end, {
    check = function(_, count)
        return BEAN_COUNTS[count] == true, "Not a count the shop sells"
    end,
    audit = true,
})

-- Needs `add_ace group.admin basedemos.staff allow`
NativeShop.RegisterCallback("staff", function()
    return true, "Staff door opened"
end, { ace = "basedemos.staff", reason = "Staff only" })

-- Three calls per ten seconds; the fourth is refused with how long to wait
NativeShop.RegisterCallback("spam", function()
    return true, "Counted"
end, { rateLimit = { count = 3, perMs = 10000 } })

-- Stands in for a slow database: the row stays busy until the answer arrives
NativeShop.RegisterCallback("slow", function()
    Wait(SLOW_REPLY_MS)
    return true, "Answered after 3 seconds"
end)

-- Fails on purpose: the server console has the error, and the row says something
-- went wrong
NativeShop.RegisterCallback("broken", function()
    error("The broken callback fails on purpose.")
end)

-- Answers with a value for the client's own handler to use
NativeShop.RegisterCallback("time", function()
    return true, os.date("%H:%M:%S")
end)

-- Stands in for a server that saves the lamp after a second; the row shows the
-- change before
NativeShop.RegisterCallback("lamp", function(_, on)
    Wait(SAVE_TIME_MS)
    return true, on and "Lit" or "Out"
end)

-- Refuses wagers over the limit, so the row goes back to the last one the house
-- took
NativeShop.RegisterCallback("wager", function(_, amount)
    if type(amount) ~= "number" or amount > WAGER_LIMIT then
        return false, ("The house takes at most $%d"):format(WAGER_LIMIT)
    end

    return true, ("Wager of $%d taken"):format(amount)
end)

-- Refuses the Suite, so the Room stepper goes back to the room it was on
NativeShop.RegisterCallback("room", function(_, option)
    if option == 3 then return false, "The Suite is booked tonight" end

    return true, option == 2 and "Double room booked" or "Single room booked"
end)

-- Fails every other call on purpose, so the row offers Retry
NativeShop.RegisterCallback("shaky", function(player)
    shakyCalls[player] = (shakyCalls[player] or 0) + 1
    if shakyCalls[player] % 2 == 1 then
        error("The shaky callback fails every other call on purpose.")
    end

    return true, "Switched"
end)
