-- The UI feed's channels (eUIFeedChannel), as UI_FEED_CLEAR_CHANNEL and
-- UI_FEED_GET_CURRENT_MESSAGE take them: each kind of feed message shows on one

NativeLib.Enums.FeedChannels = NativeLib.Enum.New({
    HELP = 1,
    LOCATION = 2,
    OBJECTIVE = 3,
    SUBTITLE = 4,
    TICKER = 5,
    TOAST = 6,
    ISOLATED = 7,
    -- The same channel: the game's channel list (data/ui/feeds/timedchannels.ymt)
    -- has the transaction feed between the toasts and transportation
    TRANSACTION = 7,
    TRANSPORTATION = 8,
    MISSION_NAME = 9,
    RETICLE_MESSAGE = 10,
    SHARDS = 11,
    -- Game updates: its feed shows only in the score timer's scene
    SCORETIMER_MESSAGE = 12,
    -- Posts only while the voice chat setting is on
    VOICE_CHAT = 13,
})
