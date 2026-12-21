-- The example's settings: how the sample lobby plays out. native-lobby only shows
-- the lobby; who is ready, which team each player is on and when the match starts
-- are this example's

local Config = {
    -- How many players each team takes
    teamSize = 4,

    -- How long each sample player waits before readying up, in ms
    readyDelayMs = 4000,

    -- How long the teams lock timer runs from the open, in seconds
    teamsLockSeconds = 60,

    -- How long the start countdown runs once everyone is ready, in seconds
    countdownSeconds = 10,

    -- The cash the purchases and starting inventory spend, in cents
    startingCash = 5000,
}
ExampleLobby.Config = Config
