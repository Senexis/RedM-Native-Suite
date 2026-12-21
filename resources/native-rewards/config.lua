-- The resource's settings. The pass itself isn't config: a resource sets it with
-- NativeRewards.SetPass

local Config = {}
NativeRewards.Config = Config

-- The sounds the page plays while it is open, when a resource gives the player a
-- reward (claim), a rank (rank: its ruler lit) or the VIP track (vip), and the
-- toasts' sound: { name, soundSet }, or false for none
Config.sounds = {
    claim = { "season_reward_minor_update", "Season_Rewards_Sounds" },
    rank = { "season_reward_minor_update", "Season_Rewards_Sounds" },
    vip = { "season_reward_major_update", "Season_Rewards_Sounds" },
    toast = { "season_reward", "HUD_Toast_Soundset" },
}

-- The screen effect that plays while the rewards page is open, as in the game;
-- false for none
Config.screenEffect = "MP_RewardsExposureLoop"

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu")
