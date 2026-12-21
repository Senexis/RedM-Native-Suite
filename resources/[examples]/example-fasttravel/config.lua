-- The example's settings

local Config = {
    -- The example's command: "/fasttravel_example" opens the menu; "cash", "bounty",
    -- "refuse", "manual" and "events" change what it does
    command = "fasttravel_example",

    -- The fare: this many dollars a kilometer, at least the minimum
    farePerKm = 0.5,
    minimumFare = 2,

    -- Within this distance of a station, the player is at it and can't travel there
    hereDistanceM = 150.0,

    -- The cash the example says the player has, until "/fasttravel_example cash"
    -- changes it; destinations that cost more are disabled
    cash = 15.0,

    -- How long the stand-in for a server takes to take the fare, with "manual" on
    serverDelayMs = 1500,

    -- The trip, as the game's fast travel makes it: how long the screen takes to
    -- fade out before the move and back in after it, how long the move waits for
    -- the ground to load before the screen fades in, and whether the player's horse
    -- or vehicle travels with them
    fadeMs = 1000,
    groundWaitMs = 5000,
    withMount = true,

    -- Where a horse or vehicle arrives: on the closest road within this distance of
    -- the station, else at the station; how long the move waits for the roads to load
    roadDistanceM = 80.0,
    roadWaitMs = 2000,

    -- The ground is taken within this many meters of the arrival's height; with
    -- none, the player goes back where they were and gets the fare back
    groundRangeM = 10.0,
}
ExampleFasttravel.Config = Config
