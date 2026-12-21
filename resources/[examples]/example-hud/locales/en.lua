-- The HUD example's own texts: the messages it shows in the timer's place, the
-- corner's labels, the countdown splash's and circle's last word, the capitale
-- count, the sample transition screens, the corona's
-- title card, the score stack's rows and the bait counter's tackle. {players},
-- {count} and {maximum} are counts

return {
    corner = {
        you = "You",
        rival = "Rival",
    },
    message = {
        getReady = "Get Ready",
        finalLap = "Final Lap",
        overtime = "Overtime",
        pull = "Pull!",
    },
    splash = {
        go = "Go",
    },
    circle = {
        go = "GO",
    },
    capitale = {
        count = "{count}/{maximum}",
    },
    transition = {
        posse = "The Night Riders",
        team = "Team Blue",
        place = "1st Place",
        kills = "Kills: 12",
        headshots = "Headshots: 5",
        xp = "XP: 450",
        winner = "Winner",
        winnerResult = "Held the Flag for 2:31",
        rival = "Rival",
        sharpshooter = "Sharpshooter",
        survivor = "Survivor",
        mvp = "Most Valuable Player",
        mission = "Dead Drop",
        mode = "Free Roam Event",
        description = "Collect the package from the drop point & deliver it to the buyer before anyone else does.",
        map = "Valentine",
        shootout = "Shootout",
        shootoutDescription = "The team with the most kills when time runs out wins.",
    },
    corona = {
        series = "Races",
        waiting = "{players} of 8 Players",
    },
    bait = {
        bread = "Bread Bait",
        corn = "Corn Bait",
        cheese = "Cheese Bait",
        lakeLure = "Lake Lure",
    },
    stack = {
        posse = "Posse Score",
        lap = "Lap",
        stamina = "Stamina",
        place1 = "1st",
        place2 = "2nd",
        place3 = "3rd",
        place4 = "4th",
        rider = {
            you = "You",
            rival1 = "Rival 1",
            rival2 = "Rival 2",
            rival3 = "Rival 3",
        },
    },
}
