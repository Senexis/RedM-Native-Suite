-- The moonshiner's texts that count or hold amounts; the others are written in
-- place

return {
    moonshiner = {
        progress = "{strength}: {percent}",
        makes = { one = "Makes {count} bottle", other = "Makes {count} bottles" },
        mash = {
            one = "{duration} to make {count} bottle",
            other = "{duration} to make {count} bottles",
        },
        readyIn = "Ready in {duration}",
        bottles = { one = "{count}/{max} Bottle", other = "{count}/{max} Bottles" },
        bonus = "+{amount} a bottle",
        takes = { one = "Takes the bottle", other = "Takes all {count} bottles" },
        sold = {
            one = "Sold {count} bottle for {amount}",
            other = "Sold {count} bottles for {amount}",
        },
    },
}
