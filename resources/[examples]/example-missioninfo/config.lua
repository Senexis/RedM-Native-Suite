-- The example's settings: a mission briefing on the game's mission info screen.
-- native-missioninfo only shows the screen; the mission, the lobby and what Ready
-- Up does are this example's

local Config = {
    -- The mission's picture: a texture dictionary and texture, as the game shows its
    -- story missions' map cards
    image = { "map_card_story_clay2_rhodes", "image" },

    -- How many players the mission takes
    minPlayers = 1,
    maxPlayers = 4,

    -- How long the lobby's start timer counts down, in seconds, and how much faster
    -- it runs once the player is ready
    countdownSeconds = 60,
    readyCountdownSeconds = 10,

    -- How long before the start the lobby's posse locks, in seconds
    lockBeforeSeconds = 5,

    -- The ammo the lobby's panel shows for the player's weapon
    ammoClip = 6,
    ammoReserve = 48,

    -- Whether the screen plays the game's sound as it shows and hides
    playSounds = true,
}
ExampleMissioninfo.Config = Config
