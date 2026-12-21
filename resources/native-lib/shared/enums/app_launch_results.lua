-- What launching a UI app answers (eUiLaunchResult), named as the game's shops
-- print it (shop_general ENUM_TO_STRING_APP_LAUNCH)

NativeLib.Enums.AppLaunchResults = NativeLib.Enum.New({
    APP_LAUNCH_SUCCESS = 0,
    APP_LAUNCH_BLOCKED = 1,
    APP_LAUNCH_FAILED = 2,
})
