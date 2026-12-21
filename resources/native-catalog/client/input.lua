-- The book's prompts and input, as the game's handheld book has them
-- One Pages prompt holds both page-turn controls (Previous Page or Next Page alone
-- where the book can only turn one way), then Select, a held Buy, Index or Close
-- on Back, View and Read
-- We time taps and holds here, so the book (book.lua) gets one action per frame

local Util <const> = NativeLib.Util
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Prompts <const> = NativeLib.Prompts
local Pages <const> = NativeCatalog.Pages
local Config <const> = NativeCatalog.Config

---@class BookInput
---@field prompts table<string, table> Each prompt by name: { handle, definition,
--- label, enabled, visible }.
---@field presses table<string, integer> The game time each control went down, by
--- control name.
---@field fired table<string, boolean> The controls whose hold has acted, by
--- control name.
---@field hovered table? The { page, slot } the mouse was last over.
---@field grouped boolean Whether new prompts go in the handheld book's group.
---@field closing boolean? Whether Back has been held long enough to read
--- "Closing...".
local BookInput = {
    prompts = {},
    presses = {},
    fired = {},
    hovered = nil,
    grouped = true,
}
NativeCatalog.BookInput = BookInput

-- The prompt group the game's handheld book gives its prompts, which the item
-- interaction shows
-- The counter's prompts have no group, as the game's, so they show by themselves
local GROUP <const> = 0x4E18FD04

-- How long a tap may last before it counts as a hold, as in the game
local TAB_HOLD_MS <const> = 500
local BACK_TAP_MS <const> = 250

-- How long Accept is a tap on an item with both Select and Buy, after which the
-- prompt reads Buy
-- It is longer than the game's tap, so Select shows for a moment first
local SELECT_TAP_MS <const> = 500

local TAB_LEFT <const> = "INPUT_GAME_MENU_TAB_LEFT"
local TAB_RIGHT <const> = "INPUT_GAME_MENU_TAB_RIGHT"
local ACCEPT <const> = "INPUT_GAME_MENU_ACCEPT"
local CANCEL <const> = "INPUT_GAME_MENU_CANCEL"
local VIEW <const> = "INPUT_GAME_MENU_EXTRA_OPTION"
local READ <const> = "INPUT_GAME_MENU_OPTION"
local CLICK <const> = "INPUT_CURSOR_ACCEPT"

-- The game reads a click on the book with this native, and we fall back to the
-- cursor control
local POINTER_RELEASED <const> = PointerIsLeftButtonJustReleased

-- The hand pointer the game shows over something on the book
-- (mouse_cursor_style_hand_finger), and its dimmed sprite over an item that can't
-- be chosen (femga's cursor sprite list)
local CURSOR_HAND <const> = 11
local CURSOR_HAND_DIMMED <const> = 12

local cursorStyleWorks = true

--- Shows the hand pointer this frame, as the game does over a row or an item. A
--- failure turns it off with one warning.
---@param dimmed boolean? Whether to show the dimmed hand, for an item that can't
--- be chosen.
local function showHandCursor(dimmed)
    if not cursorStyleWorks then return end

    local style = dimmed and CURSOR_HAND_DIMMED or CURSOR_HAND
    local ok = pcall(function()
        if SetMouseCursorStyle then
            SetMouseCursorStyle(style)
        else
            SetMouseCursorStyle(style)
        end
    end)
    if not ok then
        cursorStyleWorks = false
        Util.Warn("Could not set the catalog's hand pointer. Using the default pointer instead.")
    end
end

local DIRECTIONS <const> = {
    { control = "INPUT_GAME_MENU_UP", direction = "up" },
    { control = "INPUT_GAME_MENU_DOWN", direction = "down" },
    { control = "INPUT_GAME_MENU_LEFT", direction = "left" },
    { control = "INPUT_GAME_MENU_RIGHT", direction = "right" },
}

-- The page-turn prompt, by the ways the book can turn
-- Only one exists at a time, and we make it again when the ways change, since the
-- group shows only the first of two prompts on one control
local TURNS <const> = {
    both = {
        name = "pages",
        controls = { TAB_LEFT, TAB_RIGHT },
        label = { "SHOP_PAGES", "Pages" },
        priority = 2,
    },
    previous = {
        name = "pages",
        controls = { TAB_LEFT },
        label = { "SHOP_PREV_PAGE", "Previous Page" },
        priority = 2,
    },
    next = {
        name = "pages",
        controls = { TAB_RIGHT },
        label = { "SHOP_NEXT_PAGE", "Next Page" },
        priority = 2,
    },
}

-- The prompts, in the order the game registers them
-- hold is the standardized hold the game gives the prompt, and quiet sets the
-- game's attributes 19 and 20, with which a hold prompt looks like a plain one
-- until it is held (Back, as in the game, while Buy always looks held)
local SELECT <const> = {
    name = "select",
    controls = { ACCEPT },
    label = { "IB_SELECT", "Select" },
    priority = 3,
}
local BUY <const> = {
    name = "buy",
    controls = { ACCEPT },
    label = { "SHOP_BUY", "Buy" },
    priority = 3,
    hold = `LONG_TIMED_EVENT`,
}
local PROMPTS <const> = {
    TURNS.both,
    SELECT,
    BUY,
    {
        name = "back",
        controls = { CANCEL },
        label = { "SHOP_INDEX", "Index" },
        priority = 3,
        hold = `MEDIUM_TIMED_EVENT`,
        quiet = true,
    },
    { name = "view", controls = { VIEW }, label = { "SHOP_VIEW", "View" }, priority = 3 },
    { name = "read", controls = { READ }, label = { "SHOP_READ", "Read" }, priority = 3 },
}

-- Buy on an item that also has Select, as the game's one Accept prompt
-- It reads as Select and looks like a plain prompt until Accept is held, then
-- reads as Buy and fills (as Back turns into "Closing..."), and a tap selects
local BUY_WITH_SELECT <const> = {
    name = "buy",
    controls = { ACCEPT },
    label = { "SHOP_BUY", "Buy" },
    priority = 3,
    hold = `LONG_TIMED_EVENT`,
    quiet = true,
}

-- Select as a hold, for `select = { hold = true }` on an item without Buy
local SELECT_HOLD <const> = {
    name = "select",
    controls = { ACCEPT },
    label = { "IB_SELECT", "Select" },
    priority = 3,
    hold = `MEDIUM_TIMED_EVENT`,
}

-- The counter's Zoom, held as long as the player holds it
-- Type 0 is the one prompt type that shows while a shop menu is open, so it stays
-- while a weapon is customized
local ZOOM <const> = {
    name = "zoom",
    controls = { "INPUT_INSPECT_ZOOM" },
    label = { "SHOP_ZOOM", "Zoom" },
    priority = 3,
    indefinite = true,
    type = 0,
}

--- Creates one prompt, in the order the game's use contexts make theirs: the mode
--- before the prompt is registered, the attributes and the group after.
---@param definition table An entry of PROMPTS, TURNS or ITEMS, or another prompt
--- definition.
---@return integer handle The prompt's handle.
local function createPrompt(definition)
    local handle = UiPrompt.RegisterBegin()
    for _, control in ipairs(definition.controls) do
        UiPrompt.SetControlAction(handle, Util.GetHash(control))
    end

    UiPrompt.SetText(handle, Util.CreateVarString(Util.GetGameString(definition.label[1], definition.label[2])))
    if definition.type then
        UiPrompt.SetType(handle, definition.type)
    end

    -- Set the priority, the transport mode and the mode before registering
    UiPrompt.SetPriority(handle, definition.priority)
    UiPrompt.SetTransportMode(handle, 0)
    UiPrompt.SetAttribute(handle, 18, true)
    if definition.hold then
        UiPrompt.SetStandardizedHoldMode(handle, definition.hold)
    elseif definition.indefinite then
        UiPrompt.SetHoldIndefinitelyMode(handle)
    else
        UiPrompt.SetStandardMode(handle, #definition.controls > 1)
    end

    UiPrompt.SetVisible(handle, false)
    UiPrompt.RegisterEnd(handle)

    -- Set the attributes and the group after registering
    UiPrompt.SetAttribute(handle, 13, true)
    UiPrompt.SetAttribute(handle, 10, true)
    UiPrompt.SetAttribute(handle, 14, true)
    if definition.quiet then
        UiPrompt.SetAttribute(handle, 19, true)
        UiPrompt.SetAttribute(handle, 20, true)
    end

    if BookInput.grouped then
        UiPrompt.SetGroup(handle, GROUP, 0)
    end

    return Prompts.Track(handle)
end

-- The counter's weapon view moves between items on the page-turn controls
-- Its prompts exist only while a weapon is shown, and the page-turn prompt only
-- while none is, since the group shows only the first of two prompts on one
-- control
-- With items both ways, one prompt holds both controls, as Pages does for page
-- turns
local ITEMS <const> = {
    both = {
        name = "items",
        controls = { TAB_LEFT, TAB_RIGHT },
        label = { "", "Items" },
        priority = 2,
    },
    previous = {
        name = "items",
        controls = { TAB_LEFT },
        label = { "SHOP_PREV_ITEM", "Previous Item" },
        priority = 2,
    },
    next = {
        name = "items",
        controls = { TAB_RIGHT },
        label = { "SHOP_NEXT_ITEM", "Next Item" },
        priority = 2,
    },
}

--- Makes the book's prompts.
---@param counter boolean? Whether the book is at the counter: with Zoom, and in no
--- group.
function BookInput.Start(counter)
    BookInput.Stop()
    BookInput.grouped = not counter
    local definitions = { table.unpack(PROMPTS) }
    if counter then
        definitions[#definitions + 1] = ZOOM
    end

    for _, definition in ipairs(definitions) do
        BookInput.prompts[definition.name] = {
            handle = createPrompt(definition),
            definition = definition,
        }
    end
end

--- Removes the book's prompts and forgets every press.
function BookInput.Stop()
    for _, prompt in pairs(BookInput.prompts) do
        if UiPrompt.IsValid(prompt.handle) then
            Prompts.Delete(prompt.handle)
        end
    end

    BookInput.prompts = {}
    BookInput.presses = {}
    BookInput.fired = {}
    BookInput.hovered = nil
end

--- Shows a prompt with a label, or hides it. Only what changed reaches the game.
---@param name string The prompt's name.
---@param shown table? Takes label and enabled; nil hides the prompt.
local function showPrompt(name, shown)
    local prompt = BookInput.prompts[name]
    if not prompt then return end

    local visible = shown ~= nil
    if prompt.visible ~= visible then
        prompt.visible = visible
        UiPrompt.SetVisible(prompt.handle, visible)
    end

    if not visible then return end

    local label = shown.label or Util.GetGameString(prompt.definition.label[1], prompt.definition.label[2])
    if prompt.label ~= label then
        prompt.label = label
        UiPrompt.SetText(prompt.handle, Util.CreateVarString(label))
    end

    local enabled = shown.enabled ~= false
    if prompt.enabled ~= enabled then
        prompt.enabled = enabled
        UiPrompt.SetEnabled(prompt.handle, enabled)
    end
end

--- Deletes a prompt, when it exists.
---@param name string The prompt's name.
local function deletePrompt(name)
    local prompt = BookInput.prompts[name]
    if not prompt then return end

    Prompts.Delete(prompt.handle)
    BookInput.prompts[name] = nil
end

--- Makes a hold prompt again once its hold completed, so it can be held once more.
---@param name string The prompt's name.
local function renewPrompt(name)
    local prompt = BookInput.prompts[name]
    Prompts.Delete(prompt.handle)
    prompt.handle = createPrompt(prompt.definition)
    prompt.visible = nil
    prompt.label = nil
    prompt.enabled = nil
end

--- Checks whether a control went down this frame.
---@param control string The control's name.
---@return boolean
local function isJustPressed(control)
    return Util.IsTrue(IsControlJustPressed(0, Util.GetHash(control)))
end

--- Checks whether a control went down this frame, also while a disabled prompt
--- holds it. The game reads a refused Select this way.
---@param control string The control's name.
---@return boolean
local function isAnyJustPressed(control)
    return isJustPressed(control) or Util.IsTrue(IsDisabledControlJustPressed(0, Util.GetHash(control)))
end

--- Checks whether a control came up this frame, enabled or not.
---@param control string The control's name.
---@return boolean
local function isJustReleased(control)
    return Util.IsTrue(IsControlJustReleased(0, Util.GetHash(control))) or Util.IsTrue(IsDisabledControlJustReleased(0, Util.GetHash(control)))
end

--- Checks whether a control is down.
---@param control string The control's name.
---@return boolean
local function isPressed(control)
    return Util.IsTrue(IsControlPressed(0, Util.GetHash(control)))
end

--- Gets how long a control has been down, or how long it was down when it came up
--- this frame.
---@param control string The control's name.
---@return integer? heldFor The time in ms; nil while the control is up.
---@return boolean released Whether the control came up this frame.
local function getHeldTime(control)
    if isJustPressed(control) then
        BookInput.presses[control] = GetGameTimer()
        BookInput.fired[control] = nil
    end

    local since = BookInput.presses[control]
    if not since then return nil, false end

    local heldFor = GetGameTimer() - since
    if isJustReleased(control) or not isPressed(control) then
        BookInput.presses[control] = nil
        local fired = BookInput.fired[control]
        BookInput.fired[control] = nil
        if fired then return nil, false end

        return heldFor, true
    end

    return heldFor, false
end

--- Marks a held control as having acted, so it does nothing more until it is
--- pressed again.
---@param control string The control's name.
local function markFired(control)
    BookInput.fired[control] = true
end

--- Gets which ways the pages or items can turn.
---@param canPrevious boolean? Whether there is a previous page or item.
---@param canNext boolean? Whether there is a next page or item.
---@return string? direction "both", "previous" or "next"; nil when neither.
local function getTurnDirection(canPrevious, canNext)
    if canPrevious and canNext then
        return "both"
    elseif canPrevious then
        return "previous"
    elseif canNext then
        return "next"
    end

    return nil
end

--- Forgets the presses, when the book stops taking input for a moment (a turn).
function BookInput.Reset()
    BookInput.presses = {}
    BookInput.fired = {}
end

--- Checks whether Back came up this frame, enabled or not.
---@return boolean
function BookInput.IsBackReleased()
    return isJustReleased(CANCEL)
end

--- Turns the page-turn controls off for a frame, during turns, as the game does.
function BookInput.BlockTurns()
    DisableControlAction(0, Util.GetHash(TAB_LEFT), false)
    DisableControlAction(0, Util.GetHash(TAB_RIGHT), false)
    DisableControlAction(0, Util.GetHash(CANCEL), false)
end

--- Makes a prompt anew from a definition, deleting the one it has.
---@param name string The prompt's name in BookInput.prompts.
---@param definition table The prompt's definition.
local function replacePrompt(name, definition)
    deletePrompt(name)
    BookInput.prompts[name] = {
        handle = createPrompt(definition),
        definition = definition,
    }
end

--- Shows the item prompt in the weapon view, else the page-turn prompt.
---@param state table The prompt state, as BookInput.ShowPrompts takes it.
local function showMovePrompts(state)
    local turns = getTurnDirection(state.canPrevious, state.canNext)
    if state.viewing then
        deletePrompt("pages")
        local items = state.items or {}
        local steps = getTurnDirection(items.previous, items.next)
        local prompt = BookInput.prompts.items
        if steps and (not prompt or prompt.definition ~= ITEMS[steps]) then
            replacePrompt("items", ITEMS[steps])
        end

        showPrompt("items", steps and {} or nil)
    else
        deletePrompt("items")

        local pages = BookInput.prompts.pages
        if turns and (not pages or pages.definition ~= TURNS[turns]) then
            replacePrompt("pages", TURNS[turns])
        end
    end

    showPrompt("pages", turns and {} or nil)
end

--- Makes Select and Buy again when they change between a press and a hold. Buy is
--- made after Select, in the order the game registers them, since the group shows
--- only the first registered of two prompts on one control.
---@param state table The prompt state, as BookInput.ShowPrompts takes it.
local function updateAcceptPrompts(state)
    local selectDefinition = (state.select and state.select.hold and not state.buy) and SELECT_HOLD or SELECT
    local buyDefinition = (state.select and state.buy) and BUY_WITH_SELECT or BUY
    local select = BookInput.prompts.select
    local buy = BookInput.prompts.buy
    if select and select.definition ~= selectDefinition then
        replacePrompt("select", selectDefinition)
    end

    if buy and (buy.definition ~= buyDefinition or BookInput.prompts.select ~= select) then
        replacePrompt("buy", buyDefinition)
    end
end

--- Shows the Select, Buy, View and Read prompts. With both Select and Buy, the one
--- Accept prompt reads as Select until Accept is held.
---@param state table The prompt state, as BookInput.ShowPrompts takes it.
local function showItemPrompts(state)
    local acceptSince = BookInput.presses[ACCEPT]
    local buying = state.buy ~= nil and (state.select == nil or (acceptSince ~= nil and not BookInput.fired[ACCEPT] and GetGameTimer() - acceptSince >= SELECT_TAP_MS))
    local accept = buying and state.buy or state.select
    showPrompt("select", (state.select and not state.buy) and {
        label = state.select.label,
        enabled = not state.busy and state.select.enabled ~= false,
    } or nil)
    local acceptLabel = accept and accept.label
    if not buying and acceptLabel == nil then
        acceptLabel = Util.GetGameString(SELECT.label[1], SELECT.label[2])
    end

    showPrompt("buy", state.buy and {
        label = acceptLabel,
        enabled = not state.busy and accept.enabled ~= false,
    } or nil)
    showPrompt("view", state.view and {
        label = state.view.label,
        enabled = state.view.enabled ~= false,
    } or nil)
    showPrompt("read", state.read and {
        label = state.read.label,
        enabled = state.read.enabled ~= false,
    } or nil)
end

--- Gets what Back reads as: Closing while it is held, Catalogue in the weapon
--- view, Close on the cover or index, else Index.
---@param state table The prompt state, as BookInput.ShowPrompts takes it.
---@return string label
local function getBackLabel(state)
    if state.closing then return Util.GetGameString("SHOP_INDEX_CLOSING", "Closing...") end
    if state.viewing then return Util.GetGameString("SHOP_CATALOG", "Catalogue") end
    if state.onIndex or state.onCover then return Util.GetGameString("SHOP_CLOSE", "Close") end
    return Util.GetGameString("SHOP_INDEX", "Index")
end

--- Shows Back, which `back = false` hides and turns off, though the weapon view
--- always has it.
---@param state table The prompt state, as BookInput.ShowPrompts takes it.
local function showBackPrompt(state)
    local back = getBackLabel(state)
    if state.viewing or state.closing then
        showPrompt("back", { label = back })
    elseif state.back then
        showPrompt("back", {
            label = state.back.label or back,
            enabled = state.back.enabled ~= false,
        })
    else
        showPrompt("back", nil)
    end
end

--- Shows the prompts for what the book can do now.
---@param state table? Takes canPrevious, canNext, onIndex, onCover, select, buy,
--- view, read, busy, closing, zoom, viewing and items ({ previous, next }); nil
--- hides every prompt.
function BookInput.ShowPrompts(state)
    if not state then
        for name in pairs(BookInput.prompts) do
            showPrompt(name, nil)
        end

        return
    end

    showMovePrompts(state)
    updateAcceptPrompts(state)
    showItemPrompts(state)
    showBackPrompt(state)
    showPrompt("zoom", state.zoom and (type(state.zoom) == "table" and state.zoom or {}) or nil)
end

local lastTrace

--- Gets the slot under the mouse on the spread, left page first. The page layout
--- maps the mouse onto the bottom sheet (writeCatalog in book.lua), so only its
--- copy is read: the top sheet's items sit outside the page there.
---@param catalog table The open catalog.
---@param left integer The spread's left page.
---@return table? hovered The { page, slot } under the mouse; nil when there is
--- none.
local function getHoveredSlot(catalog, left)
    local hovered
    for page = left, left + 1 do
        for _, slot in ipairs(Pages.GetFocusSlots(catalog, page)) do
            if not hovered and Pages.IsHovered(catalog, page, slot.slot, true) then
                hovered = { page = page, slot = slot.slot }
            end
        end
    end

    local trace = hovered and ("%d:%d"):format(hovered.page, hovered.slot) or nil
    if trace ~= lastTrace then
        lastTrace = trace
        if hovered then
            Util.Trace("The mouse is over a catalog slot:", {
                { "Page", hovered.page },
                { "Slot", hovered.slot },
            })
        end
    end

    return hovered
end

--- Reads Back: a tap goes to the index or closes, a hold closes. Back does nothing
--- while its prompt is hidden or disabled.
---@param book table The open book, as BookInput.RunFrame takes it.
---@return table? action { kind = "close" } or { kind = "back" }.
local function readBack(book)
    local backPrompt = BookInput.prompts.back
    local backOff = not book.viewing and backPrompt ~= nil and (not backPrompt.visible or backPrompt.enabled == false)
    local backHeld, backReleased = getHeldTime(CANCEL)
    if backOff then
        backHeld = nil
        backReleased = false
    end

    BookInput.closing = backHeld ~= nil and not backReleased and backHeld >= BACK_TAP_MS
    if backHeld and not backReleased then
        local prompt = BookInput.prompts.back
        if (prompt and UiPrompt.HasHoldModeCompleted(prompt.handle)) or backHeld >= Config.bookCloseMs then
            markFired(CANCEL)
            BookInput.closing = false
            if prompt then
                renewPrompt("back")
            end

            return { kind = "close" }
        end
    elseif backReleased and backHeld < BACK_TAP_MS then
        return { kind = "back" }
    end

    return nil
end

--- Reads the page turns: a tap turns a spread, a hold jumps a section; in the
--- weapon view they step between items.
---@param book table The open book, as BookInput.RunFrame takes it.
---@return table? action A turn, jump or item action.
local function readTurns(book)
    for _, tab in ipairs({
        { control = TAB_LEFT, step = -1 },
        { control = TAB_RIGHT, step = 1 },
    }) do
        local heldFor, released = getHeldTime(tab.control)
        if book.viewing then
            if released then return { kind = "item", step = tab.step } end
        elseif heldFor and not released and heldFor >= TAB_HOLD_MS then
            markFired(tab.control)
            return { kind = "jump", step = tab.step }
        elseif released then
            return { kind = "turn", step = tab.step }
        end
    end

    return nil
end

--- Reads Select and Buy, which share Accept: with a Buy hold showing, Select is a
--- tap.
---@param book table The open book, as BookInput.RunFrame takes it.
---@return table? action { kind = "buy" } or { kind = "select" }.
local function readAccept(book)
    local acceptHeld, acceptReleased = getHeldTime(ACCEPT)
    if book.busy then return nil end

    local buy = BookInput.prompts.buy
    if book.hasBuy and buy and buy.visible and UiPrompt.HasHoldModeCompleted(buy.handle) then
        markFired(ACCEPT)
        renewPrompt("buy")
        return { kind = "buy" }
    end

    local select = BookInput.prompts.select
    if book.refused then
        if isAnyJustPressed(ACCEPT) then return { kind = "select" } end
    elseif book.hasSelect and select and select.definition == SELECT_HOLD then
        if select.visible and UiPrompt.HasHoldModeCompleted(select.handle) then
            markFired(ACCEPT)
            renewPrompt("select")
            return { kind = "select" }
        end
    elseif book.hasSelect then
        if book.hasBuy then
            if acceptReleased and acceptHeld < SELECT_TAP_MS then return { kind = "select" } end
        elseif isJustPressed(ACCEPT) then
            return { kind = "select" }
        end
    end

    return nil
end

--- Reads the directions, unless another menu control is held.
---@return table? action { kind = "move", direction }.
local function readDirections()
    if isPressed(ACCEPT) or isPressed(CANCEL) or isPressed(VIEW) then return nil end

    for _, entry in ipairs(DIRECTIONS) do
        if isJustPressed(entry.control) then
            return { kind = "move", direction = entry.direction }
        end
    end

    return nil
end

--- Reads the mouse: hovering focuses, and a click selects what is under it. A
--- click also selects what was under it last frame, should the press take the
--- hover away.
---@param catalog table The open catalog.
---@param book table The open book, as BookInput.RunFrame takes it.
---@return table? action { kind = "select", focus } or { kind = "focus", focus }.
local function readMouse(catalog, book)
    local hovered = getHoveredSlot(catalog, book.page - book.page % 2)
    local last = BookInput.hovered
    BookInput.hovered = hovered
    if hovered then
        showHandCursor(book.dimmed ~= nil and book.dimmed(hovered))
    end

    local clicked = (POINTER_RELEASED and Util.IsTrue(POINTER_RELEASED())) or isJustReleased(CLICK)
    if clicked and (hovered or last) and not book.busy then
        return { kind = "select", focus = hovered or last }
    end

    if hovered and (not last or last.page ~= hovered.page or last.slot ~= hovered.slot) then
        return { kind = "focus", focus = hovered }
    end

    return nil
end

--- Reads one frame of input in the book's base state.
---@param catalog table The open catalog.
---@param book table The open book: { page, focus, hasBuy, hasSelect, refused,
--- busy, dimmed(focus), viewing }; in the weapon view (viewing) the page-turn
--- controls step between items and nothing moves focus.
---@return table? action { kind = "turn", step = -1|1 } | { kind = "jump", step } |
--- { kind = "back" } | { kind = "close" } | { kind = "select", focus } | { kind =
--- "buy" } | { kind = "view" } | { kind = "read" } | { kind = "move", direction } |
--- { kind = "focus", focus } | { kind = "item", step } (the weapon view).
function BookInput.RunFrame(catalog, book)
    local mouse = Util.IsTrue(IsUsingKeyboardAndMouse(0))

    -- Read Back, the page turns, then Select and Buy
    local action = readBack(book) or readTurns(book) or readAccept(book)
    if action then return action end

    if isJustPressed(VIEW) then return { kind = "view" } end
    if isJustPressed(READ) and not isPressed(ACCEPT) then return { kind = "read" } end

    if book.viewing then return nil end

    -- Move focus with the directions, then read the mouse
    action = readDirections()
    if action then return action end

    if mouse then return readMouse(catalog, book) end
    return nil
end
