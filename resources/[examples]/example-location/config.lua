-- The example's settings: Red Dead Online's location bar, run here.
-- native-location only shows the bar; which place it names, the line under it
-- and when it shows are this example's, as the game's own scripts decide them

local Config = {
    -- How long the bar shows. The game shows it for 4 seconds
    durationMs = 4000,

    -- Whether the bar shows when the player reveals the HUD, as the game does
    showOnReveal = true,

    -- Whether the bar shows on the way into a town or settlement, as the game does
    showOnArrival = true,

    -- Whether the bar warns on the way into a district where the player's bounty
    -- makes them wanted, or which is restricted, as the game does
    showOnDistrictChange = true,

    -- Whether the places the story names only in its epilogue (Pronghorn Ranch,
    -- Shepherd's Rise, Beecher's Hope) show their name. When off, the place takes
    -- its district's or state's name instead
    showEpilogueNames = false,

    -- How often we check where the player is, for arriving in town and changing
    -- districts. The game checks a few times a second
    checkIntervalMs = 250,
}
ExampleLocation.Config = Config
