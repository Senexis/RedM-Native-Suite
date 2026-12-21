-- The core's side of the API, with one export for each call api.lua makes. Every
-- call is made as the calling resource: the keys it sets and the book it opens
-- are its own. The callbacks of an open book are the owner's functions

local Consumers <const> = NativeLib.Consumers
local Pages <const> = NativeLedger.Pages
local Book <const> = NativeLedger.Book

Consumers.AddExports()

exports("SetKey", function(id, key, value)
    return Pages.Set(id, key, value, Consumers.GetCaller())
end)

exports("GetKey", function(id, key)
    return Pages.Get(id, key)
end)

exports("Open", function(options, onClose, onSelect, onFocus, onTurn)
    options = type(options) == "table" and options or {}
    local id, reason = Book.Open(Consumers.GetCaller(), {
        coords = options.coords,
        heading = options.heading,
        page = options.page,
        interrupts = options.interrupts,
        onClose = onClose,
        onSelect = onSelect,
        onFocus = onFocus,
        onTurn = onTurn,
    })

    return { ok = id ~= nil, id = id, err = reason }
end)

exports("Close", function()
    -- Close only a book the caller opened
    local book = Book.current
    if not book or book.owner ~= Consumers.GetCaller() then return false end

    return Book.Close(book.id)
end)

exports("IsOpen", function()
    return Book.current ~= nil
end)

exports("GetFocus", function()
    return Pages.focus
end)

exports("GetSpread", function()
    return Pages.spread
end)

-- A resource's keys go back to their defaults and its book closes when the
-- resource stops; everything closes when this resource does
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        Book.CloseNow("stop")
        return
    end

    Consumers.Forget(resource)
    Pages.Forget(resource)
    local book = Book.current
    if book and book.owner == resource then
        -- Its callbacks can't run any more
        book.callbacks = {}
        Book.CloseNow("stop")
    end
end)
