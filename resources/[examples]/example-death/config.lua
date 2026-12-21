-- The example's settings: Red Dead Online's death screen and respawn, played on
-- native-death. native-death only shows the screen and its prompts; noticing the
-- death, what the screen says, the timers and the respawn are this example's.
-- The prompts' timings are native-death's defaults, the game's: they show with
-- the screen, and Respawn fills by itself in 15 seconds or is held for 570 ms

local Config = {
    -- Whether the example takes over respawning from RedM's spawnmanager, which
    -- otherwise brings the player back by itself a few seconds after they die.
    -- It turns spawnmanager's auto spawn off when it starts and again on every
    -- death, since other resources (such as basic-gamemode) turn it back on
    takeOverRespawn = true,

    -- Whether the screen opens on the game's kill cam, looking at the killer. The
    -- screen's picture is the photo the kill cam takes: without one it shows
    -- whatever the game's texture held (stripes)
    killCam = true,

    -- Whether /death show runs the kill cam too, on the player, for the screen's
    -- picture
    sampleKillCam = true,

    -- How long after the screen shows the example brings the player back nearby
    -- itself, when the Respawn prompt hasn't. Nil turns it off
    respawnFallbackMs = 30000,

    -- Where Toggle Respawn can send the player besides nearby, as Red Dead Online
    -- offers the player's camp. Nil hides Toggle Respawn
    camp = {
        position = vector3(-282.8, 804.0, 119.4),
        heading = 280.0,
    },

    -- Whether a player's killer offers Parley, Press Charges and Feud
    parley = true,
    pressCharges = true,
    feud = true,

    -- How long the parley hint shows over the screen when another player killed
    -- the player, as the game shows its help text
    hintMs = 10000,

    -- How often the example looks for the player's death and the deaths the
    -- player caused
    checkIntervalMs = 250,
}
ExampleDeath.Config = Config
