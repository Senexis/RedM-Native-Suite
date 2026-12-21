-- The resource's settings. The roles themselves aren't config: the server adds
-- them with NativeRoles.AddRole

local Config = {}
NativeRoles.Config = Config

-- The toasts the resource shows: when the player reaches a rank in a role
Config.toasts = {
    rankUp = true,
}

-- The sounds of unlocking a role, taking a kit item and the toasts: { name,
-- soundSet }, or false for none
Config.sounds = {
    unlock = { "season_reward_major_update", "Season_Rewards_Sounds" },
    take = { "season_reward_minor_update", "Season_Rewards_Sounds" },
    toast = { "season_reward", "HUD_Toast_Soundset" },
}

-- The screen effect that plays while a role's page is open, as in the game; false
-- for none
Config.screenEffect = "MP_RewardsExposureLoop"

-- The library's settings this resource changes, one method each. Every other one
-- keeps its default. Change or add one here to change it for this resource only;
-- the docs' library settings page lists every method and its default
NativeLib.SetInterrupts("menu")
