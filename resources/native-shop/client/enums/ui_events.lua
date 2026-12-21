-- The game's generic shop UI events and prompts
-- Each is the hash the event channel sends

local Enum <const> = NativeLib.Enum

local UiEvents = Enum.New({
    NEW_PAGE = 0x8445624D,
    NEXT_SCENE = 0x43699251,
    PREV_SCENE = 0x89F1B2AC,
    NEXT_PAGE = 0xE80D9C09,
    PREV_PAGE = 0x1EC690D2,
    TAB_INCREMENT = 0x29EB385C,
    TAB_DECREMENT = 0xD4E9057D,
    ADJUSTABLE = 0xBB5C7348,
    PALETTE_FOCUS = 0x82801441,
    COLLECTION_INITIALIZED = 0xF8D8E7EA,
    COLLECTION_RESET = 0xF9307213,
    COLLECTION_REQUEST = 0x15F05555,
    EXIT = 0x4C999AAD,
    PALETTE_SELECT = 0xD47D24A1,
    SELECT = 0x8BD516E0,
})
NativeShop.UiEvents = UiEvents
