-- The game's translation overlay: a page of text over the game, which the game
-- shows when the player reads a catalog item, a journal page or a newspaper in
-- another language, or the rules of a card game. One UI app (TRANSLATION_OVERLAY)
-- has an entry point for each page layout, each reading its rows from its own
-- datastore root. One page shows at a time. The overlay closes itself on Back,
-- except the minigame page, which closes on our own Back watch

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Text <const> = NativeLib.Text
local UiApps <const> = NativeLib.Natives.UiApps
local App <const> = NativeLib.App
local Interrupts <const> = NativeLib.Interrupts
local Prompts <const> = NativeLib.Prompts
local AppLaunchResults <const> = NativeLib.Enums.AppLaunchResults
local Config <const> = NativeTranslate.Config

---@class Overlay
---@field current table? The page on screen: id, owner, layout, onClose, watch,
--- startedAt, shown and closeReason.
---@field serial integer The last id given to a page.
local Overlay = {
    current = nil,
    serial = 0,
}
NativeTranslate.Overlay = Overlay

local APP <const> = "TRANSLATION_OVERLAY"

-- The control the overlay closes on, which we watch for the pages that don't close
-- themselves
local BACK <const> = "INPUT_GAME_MENU_CANCEL"

-- A newspaper page's article turns, as doc_newspaper shows them while the overlay
-- runs: the control, the prompt's text and the step
local ARTICLE_TURNS <const> = {
    { control = "INPUT_DOCUMENT_PAGE_PREV", text = "NEWS_PREV_ARTICLE", step = -1 },
    { control = "INPUT_DOCUMENT_PAGE_NEXT", text = "NEWS_NEXT_ARTICLE", step = 1 },
}

-- The row styles, as the game's text templates name them, by the names a page uses
Overlay.STYLES = {
    header = 0,
    subHeader = 1,
    left = 2,
    center = 3,
    justify = 4,
    leftAuto = 5,
    centerAuto = 6,
}

-- The style a struck-through text takes by default, by its row's style: the auto
-- styles size the text to its words, so the strike line covers only them
local STRIKE_STYLES <const> = {
    [Overlay.STYLES.left] = Overlay.STYLES.leftAuto,
    [Overlay.STYLES.justify] = Overlay.STYLES.leftAuto,
    [Overlay.STYLES.center] = Overlay.STYLES.centerAuto,
}

-- The page layouts: the overlay's entry point, the datastore root its rows go
-- under, and how many rows it has. The newspaper's root is shared with the edition
-- on the paper (native-documents), so only its own parts are removed. The catalog
-- writes its sub-header rows as plain strings and its other rows as text labels.
-- The minigame page's text and cards are fixed in the game's scene: only the card
-- set its cards are drawn from is the page's. Its heading and hand names come from
-- the MGPKR text block, so the page requests it
Overlay.LAYOUTS = {
    generic = {
        entry = "generic",
        root = "Translate",
        base = "Translate.Generic",
        rows = 24,
        strikes = true,
    },
    catalog = {
        entry = "catalogue",
        root = "Translate",
        base = "Translate.Catalogue",
        rows = 25,
        dividers = 25,
        rawStyles = { [1] = true },
    },
    journal = { entry = "journal", root = "Journal", base = "Journal", rows = 16, dividers = 15 },
    newspaper = {
        entry = "newspaper",
        root = "Newspaper",
        base = "Newspaper",
        subheadings = 4,
        body = 10,
    },
    minigame = {
        entry = "minigame",
        root = "MinigamesDataStore",
        base = "MinigamesDataStore.gameSettings",
        decks = 9,
        textBlocks = { "MGPKR" },
    },
}

-- The keys a page takes beyond its layout, by layout kind
local PAGE_KEYS_BY_KIND <const> = {
    rows = { rows = true },
    newspaper = {
        heading = true,
        subheadings = true,
        body = true,
        articles = true,
        article = true,
    },
    minigame = { deck = true },
}

-- How long a card set may take to load before the page doesn't show
local DECK_TIMEOUT_MS <const> = 5000

-- How long a minigame page waits for its text block before it shows without it
local TEXT_BLOCK_TIMEOUT_MS <const> = 5000

-- ===================================================================
-- Writing a Page
-- ===================================================================

--- Gets a row's style number from its name or number.
---@param style any A style name, a number from 0 to 6, or nil.
---@param default integer The style when none is given.
---@return integer style
local function getStyle(style, default)
    if Overlay.STYLES[style] then return Overlay.STYLES[style] end
    if math.type(style) == "integer" and style >= 0 and style <= 6 then return style end
    return default
end

--- Reads a row: a text alone, or { text, style, divider, strike, strikeStyle }.
---@param row any The row.
---@return table? row { text, style, divider, strike }; nil for a row left empty.
local function readRow(row)
    if row == nil or row == false then return nil end
    if Text.IsText(row) then return { text = row } end
    if type(row) == "table" and row.text ~= nil then return row end
    return nil
end

--- Writes a row's text: a game text by its key, a sub-header of the catalog as a
--- plain string, anything else as a text label.
---@param writer table The row's writer.
---@param layout table The page's layout.
---@param style integer The row's style.
---@param text any The row's text.
local function writeText(writer, layout, style, text)
    if layout.rawStyles and layout.rawStyles[style] then
        writer:WriteRaw("text", Text.ToString(text))
        return
    end

    local key = Text.GetGameTextKey(text)
    if math.type(key) == "integer" then
        writer:WriteHash("text", key)
    else
        writer:WriteLabel("text", text)
    end
end

--- Empties a row's text that an open page showed before. The overlay keeps
--- showing a row whose container is removed, so its text is written empty, in
--- the kind of field it was written as.
---@param name string The row's container.
local function emptyText(name)
    if not Bind.containers[name] then return end

    local writer = Bind.CreateWriter(name)
    if Bind.fieldKinds[name .. ".text"] == "raw" then
        writer:WriteRaw("text", "")
    else
        writer:WriteLabel("text", false)
    end
end

--- Writes the numbered rows of a generic, catalog or journal page.
---@param layout table The page's layout.
---@param rows table The page's rows, in order; false or nil leaves a row empty.
---@param clear boolean? Whether to empty the rows and strikes left empty, as an
--- update of an open page does.
local function writeRows(layout, rows, clear)
    for index = 1, layout.rows do
        local row = readRow(rows[index])
        local name = ("%s.textField%d"):format(layout.base, index - 1)
        if clear and not row then
            emptyText(name)
        end

        if clear and layout.strikes and not (row and row.strike ~= nil) then
            emptyText(name .. "Strike")
        end

        if row then
            local style = getStyle(row.style, Overlay.STYLES.left)
            local writer = Bind.CreateWriter(name)
            writer:WriteInt("style", style)
            writeText(writer, layout, style, row.text)

            if layout.strikes and row.strike ~= nil then
                local strike = Bind.CreateWriter(name .. "Strike")
                local strikeStyle = getStyle(row.strikeStyle, STRIKE_STYLES[style] or style)
                strike:WriteInt("style", strikeStyle)
                writeText(strike, layout, strikeStyle, row.strike)
            end
        end

        -- Dividers sit under rows, so the last row has none
        if layout.dividers and index <= layout.dividers then
            local divider = Bind.CreateWriter(("%s.divider%d"):format(layout.base, index - 1))
            divider:WriteBool("isVisible", row ~= nil and row.divider == true)
        end
    end
end

--- Writes one part of a newspaper page: its text, style and whether it shows.
---@param layout table The newspaper layout.
---@param name string The part's container, such as ArticleBody1.
---@param row any The part's row.
---@param default integer The part's style when the row gives none.
local function writeArticlePart(layout, name, row, default)
    row = readRow(row)
    local writer = Bind.CreateWriter(layout.base .. "." .. name)
    writer:WriteBool("isVisible", row ~= nil)
    if row then
        local style = getStyle(row.style, default)
        writer:WriteInt("style", style)
        writeText(writer, layout, style, row.text)
    end
end

--- Writes a newspaper page: a heading, up to 4 sub-headings and up to 10
--- paragraphs.
---@param layout table The newspaper layout.
---@param page table The page: heading, subheadings and body.
local function writeArticle(layout, page)
    writeArticlePart(layout, "ArticleHeading", page.heading, Overlay.STYLES.header)
    local subheadings = type(page.subheadings) == "table" and page.subheadings or {}
    for index = 1, layout.subheadings do
        writeArticlePart(layout, "ArticleSubHeading" .. index, subheadings[index], Overlay.STYLES.subHeader)
    end

    local body = type(page.body) == "table" and page.body or {}
    for index = 1, layout.body do
        writeArticlePart(layout, "ArticleBody" .. index, body[index], Overlay.STYLES.left)
    end
end

--- Gets the newspaper article a page shows: one of its articles, or the page
--- itself when it has none.
---@param page table The newspaper page.
---@return table article heading, subheadings and body.
---@return integer index The article's number, from 1.
---@return integer count How many articles the page has.
local function getArticle(page)
    local articles = type(page.articles) == "table" and page.articles or nil
    if not articles or #articles == 0 then return page, 1, 1 end

    local index = math.tointeger(page.article) or 1
    index = math.max(1, math.min(index, #articles))
    return type(articles[index]) == "table" and articles[index] or {}, index, #articles
end

--- Gets the containers a newspaper page writes under its root.
---@param layout table The newspaper layout.
---@return string[] parts
local function getArticleParts(layout)
    local parts = { "ArticleHeading" }
    for index = 1, layout.subheadings do
        parts[#parts + 1] = "ArticleSubHeading" .. index
    end

    for index = 1, layout.body do
        parts[#parts + 1] = "ArticleBody" .. index
    end

    return parts
end

--- Removes what a page's layout wrote: its root, or a newspaper's own parts.
---@param layout table The page's layout.
local function removeLayout(layout)
    if not layout.body then
        Bind.Remove(layout.root)
        return
    end

    for _, part in ipairs(getArticleParts(layout)) do
        Bind.Remove(layout.base .. "." .. part)
    end
end

--- Gets the kind of a layout: how its page is written.
---@param layout table The layout.
---@return string kind "rows", "newspaper" or "minigame".
local function getKind(layout)
    if layout.decks then return "minigame" end
    if layout.body then return "newspaper" end
    return "rows"
end

--- Gets the texture dictionary a minigame page's cards are drawn from: one of the
--- game's card sets by number, or any dictionary by name.
---@param owner string The resource that set it.
---@param layout table The minigame layout.
---@param deck any A card set from 1 to 9, a texture dictionary's name, or nil.
---@return string dict
local function getDeck(owner, layout, deck)
    if deck == nil or deck == false then return "card_set_1" end
    if math.type(deck) == "integer" and deck >= 1 and deck <= layout.decks then
        return "card_set_" .. deck
    end
    if type(deck) == "string" and deck ~= "" then return deck end

    Util.Warn(("A minigame page's deck must be a card set from 1 to %d or a texture dictionary's name. Using card set 1."):format(layout.decks), {
        { "Resource", owner },
        { "Deck", tostring(deck) },
    })
    return "card_set_1"
end

--- Writes a page: its rows, its article or its card set.
---@param layout table The page's layout.
---@param page table The page.
---@param clear boolean? Whether to empty the rows left empty, as an update of an
--- open page does.
---@param dict string? The minigame page's card set, once it loaded.
local function writePage(layout, page, clear, dict)
    local kind = getKind(layout)
    if kind == "newspaper" then
        writeArticle(layout, (getArticle(page)))
    elseif kind == "minigame" then
        if dict then
            Bind.CreateWriter(layout.base):WriteRaw("gameTokenSetTextureDictionary", dict)
        end
    else
        writeRows(layout, type(page.rows) == "table" and page.rows or {}, clear)
    end
end

--- Checks a page and warns about what it leaves out.
---@param owner string The resource that opens it.
---@param page table The page.
---@return table? layout Nil when the page has no layout by that name.
local function checkPage(owner, page)
    local layout = Overlay.LAYOUTS[page.layout or "generic"]
    if not layout then
        Util.Warn("A translation overlay page has a layout that doesn't exist, so it doesn't open:", {
            { "Resource", owner },
            { "Layout", tostring(page.layout) },
        })
        return nil
    end

    -- Say when the page has keys its layout doesn't show
    local keys = PAGE_KEYS_BY_KIND[getKind(layout)]
    for key in pairs(page) do
        if key ~= "layout" and not keys[key] then
            Util.Warn(("A '%s' page doesn't show '%s', so it does nothing."):format(page.layout or "generic", tostring(key)), {
                { "Resource", owner },
            })
        end
    end

    -- Say when a newspaper's article isn't one of its articles
    local articles = type(page.articles) == "table" and #page.articles or 0
    local article = page.article
    if article ~= nil and (articles == 0 or math.type(article) ~= "integer" or article < 1 or article > articles) then
        Util.Warn(("A newspaper page's article must be a whole number from 1 to its %d articles. Showing the nearest."):format(articles), {
            { "Resource", owner },
            { "Article", tostring(article) },
        })
    end

    -- Say when rows go past what the layout has
    local count = type(page.rows) == "table" and #page.rows or 0
    if layout.rows and count > layout.rows then
        Util.Warn(("A '%s' page has %d rows. Leaving out the rows past %d."):format(page.layout or "generic", count, layout.rows), {
            { "Resource", owner },
        })
    end

    return layout
end

-- ===================================================================
-- Opening & Closing
-- ===================================================================

--- Ends the page on screen: removes its rows and tells its owner why it closed.
---@param reason string Why it closed.
local function finish(reason)
    local page = Overlay.current
    if not page then return end

    Overlay.current = nil
    for _, prompt in pairs(page.prompts) do
        Prompts.Delete(prompt)
    end

    removeLayout(page.layout)
    for dict in pairs(page.dicts) do
        SetStreamedTextureDictAsNoLongerNeeded(dict)
    end

    -- Let go of the text blocks the page loaded, not those already loaded (a poker
    -- table's)
    for block in pairs(page.blocks) do
        TextBlockDelete(block)
    end

    Util.Trace("The translation overlay closed:", { { "Owner", page.owner }, { "Reason", reason } })

    if page.onClose then
        Util.CallOwned(page.owner, "A translation overlay", "onClose", page.onClose, {
            reason = reason,
            shown = page.shown == true,
        })
    end
end

--- Checks whether a control was pressed this frame, enabled or disabled.
---@param name string The control's name.
---@return boolean
local function isJustPressed(name)
    local control = Util.GetHash(name)
    return Util.IsTrue(IsControlJustPressed(0, control)) or Util.IsTrue(IsDisabledControlJustPressed(0, control))
end

--- Shows a newspaper page's Previous and Next Article prompts while there is an
--- article that way, and turns to it on its control.
---@param page table The page on screen.
local function turnArticles(page)
    local _, index, count = getArticle(page.page)
    for _, turn in ipairs(ARTICLE_TURNS) do
        local target = index + turn.step
        local available = page.shown and not page.closeReason and target >= 1 and target <= count
        local prompt = page.prompts[turn.control]
        if available and not prompt then
            page.prompts[turn.control] = Prompts.Create(turn.control, Text.GetGameText(turn.text), { press = true })
        elseif not available and prompt then
            Prompts.Delete(prompt)
            page.prompts[turn.control] = nil
        end

        if available and isJustPressed(turn.control) then
            page.page.article = target
            writePage(page.layout, page.page, true)
            return
        end
    end
end

--- Runs one frame of the page on screen: notices when the overlay shows and closes,
--- closes it on Back should it not close itself, and closes it for an interrupt or
--- a Close call.
---@param page table The page on screen.
---@return boolean open Whether the page is still open.
local function runFrame(page)
    -- Another app over the overlay stops it but keeps it active, and the game runs
    -- it again once that app closes: the page stays, its controls left alone
    local held = page.shown and App.IsHeld(APP)
    if App.IsRunning(APP) then
        page.shown = true
    elseif held then
        if page.closeReason then
            App.CloseHeld(APP)
            finish(page.closeReason)
            return false
        end
    elseif page.shown or GetGameTimer() - page.startedAt > Config.showTimeoutMs then
        finish(page.closeReason or (page.shown and "player" or "error"))
        return false
    end

    -- Close for a Close call or an interrupt, and close on Back should the overlay not
    Interrupts.Poll(page, Config.notifyDurationMs)
    if held then return true end

    local back = Util.GetHash(BACK)
    local backReleased = Util.IsTrue(IsControlJustReleased(0, back)) or Util.IsTrue(IsDisabledControlJustReleased(0, back))
    if page.closeReason or (page.shown and backReleased) then
        App.Close(APP)
    end

    if Config.hudContext then
        EnableHudContextThisFrame(Util.GetHash(Config.hudContext))
    end

    if page.layout.body then
        turnArticles(page)
    end

    return true
end

--- Launches the overlay at a layout's entry.
---@param owner string The resource that opens it.
---@param layout table The page's layout.
---@return boolean launched
---@return string? reason "busy" or "error" when it didn't launch.
local function launch(owner, layout)
    local result = UiApps.Launch(APP, layout.entry)
    if result == nil or result == AppLaunchResults.APP_LAUNCH_SUCCESS then return true, nil end

    removeLayout(layout)
    Util.Warn("The translation overlay did not launch.", {
        { "Resource", owner },
        { "Result", AppLaunchResults:ToString(result) },
    })
    return false, result == AppLaunchResults.APP_LAUNCH_BLOCKED and "busy" or "error"
end

--- Requests a minigame page's card set, to let go of when the page closes.
---@param page table The page.
---@param dict string The card set's texture dictionary.
local function requestDeck(page, dict)
    if not Bind.DoesDictExist(dict) then return end

    page.dicts[dict] = true
    RequestStreamedTextureDict(dict, false)
end

--- Requests the text blocks a page's layout reads, keeping those that weren't
--- loaded yet to let go of when the page closes.
---@param page table The page.
local function requestTextBlocks(page)
    for _, block in ipairs(page.layout.textBlocks or {}) do
        if not Util.IsTrue(TextBlockIsLoaded(block)) then
            page.blocks[block] = true
        end
    end

    Text.RequestBlocks(page.layout.textBlocks or {})
end

--- Waits for a minigame page's card set to load. A dictionary the game doesn't
--- have fails at once: the game may count it as loaded, and the page's cards
--- would then never draw.
---@param page table The page.
---@param dict string The card set's texture dictionary.
---@return boolean loaded False when it didn't load in time or doesn't exist.
---@return string? failure "missing" or "timeout" when it didn't load.
local function waitForDeck(page, dict)
    if not Bind.DoesDictExist(dict) then return false, "missing" end

    local loaded = Util.WaitFor(function()
        return Overlay.current ~= page or page.deck ~= dict or page.closeReason ~= nil or Util.IsTrue(HasStreamedTextureDictLoaded(dict))
    end, DECK_TIMEOUT_MS)
    return loaded, not loaded and "timeout" or nil
end

--- Warns that a minigame page's card set didn't load.
---@param page table The page.
---@param dict string The card set's texture dictionary.
---@param failure string? "missing" or "timeout".
---@param what string What didn't load: "card set" or "new card set".
---@param outcome string What the player sees instead.
local function warnDeckFailure(page, dict, failure, what, outcome)
    local cause = failure == "missing" and "did not load: no texture dictionary has that name" or "did not load in time"
    Util.Warn(("A minigame page's %s %s, so %s."):format(what, cause, outcome), {
        { "Resource", page.owner },
        { "Deck", dict },
    })
end

--- Waits for a minigame page's text blocks, warning when they don't load in time.
---@param page table The page.
local function waitForTextBlocks(page)
    local blocks = page.layout.textBlocks or {}
    local loaded = Util.WaitFor(function()
        return Overlay.current ~= page or page.closeReason ~= nil or Text.AreBlocksLoaded(blocks)
    end, TEXT_BLOCK_TIMEOUT_MS)
    if not loaded then
        Util.Warn("A minigame page's text block did not load, so its heading and hand names may read empty.", {
            { "Resource", page.owner },
            { "Blocks", table.concat(blocks, ", ") },
        })
    end
end

--- Launches a minigame page once its card set loaded, as the game loads a card set
--- before its card games show it.
---@param page table The page.
---@return boolean launched False when the page ended instead.
local function launchDeckPage(page)
    local loaded, failure = waitForDeck(page, page.deck)
    while loaded and Overlay.current == page and not page.closeReason and not Util.IsTrue(HasStreamedTextureDictLoaded(page.deck)) do
        -- The deck changed while it loaded: wait for the new one
        loaded, failure = waitForDeck(page, page.deck)
    end

    if Overlay.current ~= page then return false end
    if page.closeReason then
        finish(page.closeReason)
        return false
    end

    if not loaded then
        warnDeckFailure(page, page.deck, failure, "card set", "the page doesn't show")
        finish("error")
        return false
    end

    waitForTextBlocks(page)
    if Overlay.current ~= page then return false end
    if page.closeReason then
        finish(page.closeReason)
        return false
    end

    writePage(page.layout, page.page, false, page.deck)
    if not launch(page.owner, page.layout) then
        finish("error")
        return false
    end

    page.loading = false
    page.startedAt = GetGameTimer()
    return true
end

--- Changes the card set of a minigame page, once the new one loaded. The cards
--- keep the old set until then.
---@param page table The page.
---@param dict string The new card set's texture dictionary.
local function changeDeck(page, dict)
    if dict == page.deck then return end

    page.deck = dict
    requestDeck(page, dict)

    -- A page still loading launches with the newest set
    if page.loading then return end

    CreateThread(function()
        local loaded, failure = waitForDeck(page, dict)
        if Overlay.current ~= page or page.deck ~= dict or page.closeReason then return end
        if not loaded then
            warnDeckFailure(page, dict, failure, "new card set", "its cards stay as they were")
            return
        end

        writePage(page.layout, page.page, false, dict)
    end)
end

--- Opens the overlay on a page.
---@param owner string The resource that opens it.
---@param page table The page: layout, then rows, or heading, subheadings and body
--- (or articles of those and article) for a newspaper, or deck for a minigame page.
---@param options table interrupts (a table over the config, or false for none)
--- and onClose.
---@return integer? id The page's id; nil when it doesn't open.
---@return string? reason "busy", "disabled", "bad page", "error" or an interrupt's
--- reason.
function Overlay.Open(owner, page, options)
    if Overlay.current or App.IsRunning(APP) then return nil, "busy" end

    local enabled, reason = Interrupts.Admit(options.interrupts, Config.notifyDurationMs)
    if not enabled then return nil, reason end

    local notifyPlayer = options.interrupts ~= false
    local layout = checkPage(owner, page)
    if not layout then return nil, "bad page" end

    -- Write the page, then launch the overlay at its layout's entry. A minigame page
    -- launches once its card set loaded
    removeLayout(layout)
    writePage(layout, page)

    local deck = layout.decks and getDeck(owner, layout, page.deck) or nil
    if not deck then
        local launched, failure = launch(owner, layout)
        if not launched then return nil, failure end
    end

    -- Watch for interrupts only once the open can no longer fail
    local watch = Interrupts.Watch(enabled)
    Overlay.serial = Overlay.serial + 1
    local current = {
        id = Overlay.serial,
        owner = owner,
        layout = layout,
        layoutName = page.layout or "generic",
        page = Util.Copy(page),
        onClose = options.onClose,
        notify = notifyPlayer,
        watch = watch,
        startedAt = GetGameTimer(),
        dicts = {},
        blocks = {},
        prompts = {},
        loading = deck ~= nil,
    }
    Overlay.current = current
    if deck then
        current.deck = deck
        requestDeck(current, deck)
        requestTextBlocks(current)
    end

    Util.Trace("The translation overlay opened:", {
        { "Owner", owner },
        { "Layout", current.layoutName },
    })

    CreateThread(function()
        if current.loading and not launchDeckPage(current) then return end

        while Overlay.current == current and runFrame(current) do
            Wait(0)
        end
    end)

    return current.id, nil
end

--- Changes keys of the page on screen and writes it again. The layout can't change
--- while the page is open.
---@param id integer The page's id.
---@param patch table Any of rows, heading, subheadings, body, articles, article
--- and deck, as the page's layout takes; each replaces the page's.
---@return boolean ok False when that page isn't on screen.
function Overlay.Update(id, patch)
    local current = Overlay.current
    if not current or current.id ~= id then return false end

    local keys = PAGE_KEYS_BY_KIND[getKind(current.layout)]
    for key, value in pairs(patch) do
        if keys[key] then
            current.page[key] = value
        else
            Util.DebugWarn(current.owner, "A translation overlay page update has a key its layout doesn't take, so the key does nothing:", {
                { "Key", tostring(key) },
                { "Layout", current.layoutName },
            })
        end
    end

    checkPage(current.owner, current.page)
    if current.deck then
        changeDeck(current, getDeck(current.owner, current.layout, current.page.deck))
    else
        writePage(current.layout, current.page, true)
    end

    return true
end

--- Gets one key of the page on screen, as it was set.
---@param id integer The page's id.
---@param key string layout, rows, heading, subheadings, body, articles, article
--- or deck.
---@return any value Nil when that page isn't on screen.
function Overlay.Get(id, key)
    local current = Overlay.current
    if not current or current.id ~= id then return nil end
    if key == "layout" then return current.layoutName end
    if key == "article" and current.layout.body then
        return (select(2, getArticle(current.page)))
    end
    return Util.Copy(current.page[key])
end

--- Closes the page on screen, with the overlay's close animation.
---@param id integer? The page's id; any page when nil.
---@param reason string? Why: "script" by default.
---@return boolean closing False when that page is not on screen.
function Overlay.Close(id, reason)
    local page = Overlay.current
    if not page or (id ~= nil and page.id ~= id) then return false end

    page.closeReason = page.closeReason or reason or "script"
    return true
end

--- Closes the page on screen at once, as when the resource stops and no frame
--- follows.
---@param reason string Why it closed.
function Overlay.CloseNow(reason)
    if not Overlay.current then return end

    if App.IsRunning(APP) then
        App.Close(APP, true)
    end

    finish(reason)
end

-- Close the page when any resource turns the suite's UIs off, and tell the player
-- why
Interrupts.OnDisable = function(text)
    local page = Overlay.current
    if not page then return end

    Overlay.Close(page.id, "disabled")
    if page.notify then
        Interrupts.Notify(text or Interrupts.GetReasonText("now"), Config.notifyDurationMs)
    end
end
