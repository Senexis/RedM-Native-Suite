-- The example's settings: Red Dead Online's playstyles, run here. native-playstyle
-- only shows the passive icon (and posts the game's tickers when asked); the
-- switching, its delays, the passive flag and revoking it on an attack are this
-- example's

local Config = {
    -- How long going Defensive and leaving it take, while the icon pulses. The game
    -- takes 30 seconds for both
    enableDelayMs = 30000,
    disableDelayMs = 30000,

    -- How long the red icon shows after Defensive was revoked, before it hides
    revokedShowMs = 3000,

    -- Whether Defensive sets the game's passive flag (NETWORK_SET_PLAYER_IS_PASSIVE),
    -- as the game does
    setPassive = true,

    -- Whether hurting another player revokes Defensive, as the game does for hostile
    -- acts
    revokeOnAttack = true,

    -- Whether the playstyle is kept for the next session, and put back when the
    -- example starts
    remember = true,

    -- Whether switches post the game's feed tickers ("Defensive enabled")
    tickers = true,

    -- The sounds of going Defensive and leaving it: { name, soundSet }, or false for
    -- none
    sounds = {
        enabled = { "Defense_Enabled", "RDRO_Notoriety_Sounds" },
        disabled = { "Defense_Disabled", "RDRO_Notoriety_Sounds" },
    },
}
ExamplePlaystyle.Config = Config
