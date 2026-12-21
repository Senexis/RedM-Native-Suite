-- /native_ledger: the resource's own command, for integrators checking the book
--   /native_ledger            prints whether the book is open, its spread and
--                             the price the player points at

local Util <const> = NativeLib.Util
local Pages <const> = NativeLedger.Pages
local Book <const> = NativeLedger.Book

RegisterCommand("native_ledger", function()
    local book = Book.current
    Util.Log("The ledger:", {
        { "Open", book and ("yes, by %s (%s)"):format(book.owner, book.state) or "no" },
        { "Spread", tostring(Pages.spread) },
        { "Focus", tostring(Pages.focus) },
        { "Pages", tostring(Pages.Get("book", "pages")) },
        { "Flow Block", Util.ToHex(Book.FLOW_BLOCK) },
    })
end, false)
