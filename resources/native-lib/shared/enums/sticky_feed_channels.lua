-- The sticky feed's channels (eUIStickyFeedChannel), as
-- _UI_STICKY_FEED_IS_CHANNEL_ACTIVE takes them. 5 is known only by its hash,
-- 0xD6C6B7A5

NativeLib.Enums.StickyFeedChannels = NativeLib.Enum.New({
    STATUS_ALERT = 1,
    WARNING = 2,
    WARNING_SIDE_MENU = 3,
    TOAST = 4,
    UNNAMED_5 = 5,
})
