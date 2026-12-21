-- The mission info example's own texts: the mission it briefs, the lobby's
-- lines and the long text /missioninfo set <key> long writes. {min}, {max} and
-- {count} are numbers

return {
    mission = {
        title = "The Widow's Ledger",
        subtitle = "MISSION",
        description = "A widow in Rhodes says her husband's partner kept two ledgers, and only one of them reached the bank. Meet her at the general store, find the second ledger and get it out of town before the partner's hired guns do.",
        players = "{min}-{max} Players",
        footer = "Rhodes, New Hanover",
    },
    lobby = {
        ready = "Ready Up",
        notReady = "Not Ready",
        readyFooter = "Waiting for the posse",
        startTimer = "Mission Start",
        lockTimer = "Posse Locks",
        team = "Posse",
        teamCount = "{count}/{max}",
        queue = "Waiting for the host to pick a mission",
    },
    test = {
        long = "A long description, to see how the box fits it. The widow says her husband kept the store's books for twelve years, and that his partner kept a second set for nearly as long. One ledger went to the bank every month. The other stayed in a locked drawer behind the counter, under the seed catalogs, until the night the store burned. She saw the partner leave with a satchel before the fire took the back room. The sheriff calls it an accident. The bank calls it a debt. She calls it theft, and she wants the second ledger found before it is burned too. Ride to the general store, search the ruins, follow the partner's trail to the river, and bring the ledger back to Rhodes in one piece.",
    },
}
