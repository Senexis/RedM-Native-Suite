-- The location example's own texts: the line under the place name. {time} and
-- {temperature} are in the player's clock and units, and {amount} is money

return {
    time = "{time} | {temperature}",
    law = {
        deadOrAlive = "~COLOR_RED~Wanted Dead or Alive~s~",
        restricted = "~COLOR_RED~Restricted Area~s~",
        bounty = "~COLOR_RED~BOUNTY: {amount}~s~",
    },
    water = {
        lake = "Lake",
        river = "River",
        swamp = "Swamp",
    },
}
