-- The handheld catalog book's anim events, by the name the book reads them
-- under. resetVelocity's game name is unknown

local Enum <const> = NativeLib.Enum

local BookAnimEvents = Enum.New({
    turnEnd = `turn_end`,
    nextPage = `next_page`,
    previousPage = `prev_page`,
    nextSection = `next_sect`,
    previousSection = `prev_sect`,
    previousChapter = `PREV_CHAPTER`,
    resetVelocity = 0x1844FF11,
})
NativeCatalog.BookAnimEvents = BookAnimEvents
