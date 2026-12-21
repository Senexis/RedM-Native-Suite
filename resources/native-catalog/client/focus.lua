-- Focus in the open book: which slot of the spread is selected, how the
-- directions move it inside a page and across to the other page, and where it
-- lands after a turn. A focus is { page, slot }: the page number and the slot of
-- Pages.GetFocusSlots (the layout slot, or the row on the index page)

local Util <const> = NativeLib.Util
local Pages <const> = NativeCatalog.Pages
local Layouts <const> = NativeCatalog.Layouts

local BookFocus = {}
NativeCatalog.BookFocus = BookFocus

--- Gets the focusable slots of a page and their navigation graph.
---@param catalog table The open catalog.
---@param page integer The page number.
---@return table[] slots The focusable slots.
---@return table graph The slot to move to in each direction, by slot position.
local function getSlots(catalog, page)
    local slots = Pages.GetFocusSlots(catalog, page)
    return slots, Layouts.GetGraph(slots)
end

--- Gets the first focusable slot of a spread, left page first unless the right
--- page is preferred.
---@param catalog table The open catalog.
---@param page integer Any page of the spread.
---@param preferRight boolean? Whether to look at the right page first.
---@return table? focus Nil when neither page has a focusable slot.
function BookFocus.GetFirst(catalog, page, preferRight)
    local left = page - page % 2
    local order = preferRight and { left + 1, left } or { left, left + 1 }
    for _, number in ipairs(order) do
        local slots = Pages.GetFocusSlots(catalog, number)
        if slots[1] then return { page = number, slot = slots[1].slot } end
    end

    return nil
end

--- Gets the focus on an item, when it is laid out somewhere.
---@param catalog table The open catalog.
---@param itemId any The item's id.
---@return table? focus Nil when the item is not laid out.
function BookFocus.GetItemFocus(catalog, itemId)
    local where = catalog.where and catalog.where[itemId]
    if not where then return nil end
    return { page = where.page, slot = where.slot }
end

--- Moves focus one step in a direction. Up and down stay in the page; left and
--- right cross to the other page of the spread at its facing edge.
---@param catalog table The open catalog.
---@param focus table The current focus.
---@param direction string "up", "down", "left" or "right".
---@return table? focus Nil when there is nowhere to go.
function BookFocus.Move(catalog, focus, direction)
    local slots, graph = getSlots(catalog, focus.page)
    local index = Util.FindIndex(slots, "slot", focus.slot)
    if not index then return BookFocus.GetFirst(catalog, focus.page) end

    -- Move inside the page when the graph has a slot that way
    local target = graph[index][direction]
    if target then return { page = focus.page, slot = slots[target].slot } end

    -- Cross to the other page of the spread: rightward from the left page, or back
    local isLeft = focus.page % 2 == 0
    local other
    if direction == "right" and isLeft then
        other = focus.page + 1
    elseif direction == "left" and not isLeft then
        other = focus.page - 1
    end

    if not other then return nil end

    -- Land on the other page's slot at the facing edge, in the same row
    local otherSlots = Pages.GetFocusSlots(catalog, other)
    local entry = Layouts.GetEntry(otherSlots, slots[index].row, isLeft and "left" or "right")
    if not entry then return nil end
    return { page = other, slot = otherSlots[entry].slot }
end

--- Checks whether a focus is still on a focusable slot of the spread of a page.
---@param catalog table The open catalog.
---@param focus table? The focus to check.
---@param page integer Any page of the spread.
---@return boolean
function BookFocus.IsValid(catalog, focus, page)
    if not focus then return false end
    if focus.page - focus.page % 2 ~= page - page % 2 then return false end
    return Util.FindIndex(Pages.GetFocusSlots(catalog, focus.page), "slot", focus.slot) ~= nil
end

--- Gets the item at a focus.
---@param catalog table The open catalog.
---@param focus table? The focus.
---@return table? item Nil for index rows and title pages, which have none.
function BookFocus.GetItem(catalog, focus)
    if not focus then return nil end

    local page = catalog.pages[focus.page]
    if not page or page.kind ~= "items" then return nil end

    local item = page.items[focus.slot]
    return type(item) == "table" and item or nil
end
