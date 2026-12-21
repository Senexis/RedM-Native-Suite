-- The shop's flags for the UI events of a tick
-- events.lua raises them, and render.lua acts on them

local Enum <const> = NativeLib.Enum

local UiEventFlags = Enum.New({
    FOCUS = 2,
    PALETTE = 4,
    SELECT = 8,
    FOCUS_BY_PAGE = 32,
    TAB = 64,
    NEXT = 128,
    PREV = 256,
    EXIT = 512,
    DIRTY = 1024,
    COLLECTION = 4096,
    REQUEST = 8192,
    ADJUST = 16384,
    UNFOCUS = 32768,
})
NativeShop.UiEventFlags = UiEventFlags
