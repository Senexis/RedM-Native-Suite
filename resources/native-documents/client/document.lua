-- The game's documents in the player's hands, shown as the story's scripts show
-- them: the player journal (s_playerjournal01x), whose flow block draws two
-- sheets of pictures and gang take totals on the journal01x_ct render target, and
-- a newspaper (p_cs_newspaper_02x), whose edition is a UI scene that draws on the
-- prop through a movie view, with its dynamic articles as textures. The player
-- takes the journal out through the item interaction the game starts for it,
-- which makes and opens the prop and frames it. A newspaper's prop is made here
-- and held, since the game makes it only for an edition in the satchel; a prop
-- of the caller's is held the same way. Back puts the document away, and its
-- prompts join the interaction's own. A newspaper may let the player flip it,
-- with the interaction's own Flip prompt, and may show a Read prompt whose
-- reading is the caller's. A wanted poster is a UI scene on a poster prop of the
-- caller's, drawn through a movie view as a newspaper is, with its text and
-- suspect picture written to the poster's datastore. One document shows at a time

local Util <const> = NativeLib.Util
local UiStateMachine <const> = NativeLib.Natives.UiStateMachine
local Bind <const> = NativeLib.Bind
local Flow <const> = NativeLib.Flow
local Text <const> = NativeLib.Text
local Prompts <const> = NativeLib.Prompts
local UiPrompt <const> = NativeLib.Natives.UiPrompt
local Interrupts <const> = NativeLib.Interrupts
local App <const> = NativeLib.App
local Config <const> = NativeDocuments.Config

---@class Document
---@field current table? The document on screen: id, owner, kind, document,
--- given, object, entity, model, made, hold, held, block, machine, prompt,
--- watch, dicts, scene, screen, linked, flippable, side, readPrompt, reading,
--- overlaid, startedAt, awaySince and closeReason.
---@field serial integer The last id given to a document.
local Document = {
    current = nil,
    serial = 0,
}
NativeDocuments.Document = Document

-- The journal's model, its render target, flow block and state machine; the flow
-- block is entered at 0
local JOURNAL_MODEL <const> = `s_playerjournal01x`
local JOURNAL_TARGET <const> = "journal01x_ct"
local JOURNAL_FLOW <const> = "journal/flow_journal_content"
local JOURNAL_MACHINE <const> = 0x8DF884A4
local JOURNAL_ENTRY <const> = 0

-- The journal's sheets: the top and bottom half of its render target, each a
-- spread of pictures and gang take total rows
local SHEETS <const> = {
    top = "Journal.RtPagesTop",
    bottom = "Journal.RtPagesBottom",
}

-- How many pictures a sheet has, how many gang take rows, and how many digits a
-- row draws
local IMAGE_COUNT <const> = 20
local TAKE_COUNT <const> = 17
local TAKE_DIGITS <const> = 5
local TAKE_MAX <const> = 99999

-- The gang take digits' textures: journal_gt_numbers_<digit>a, and the _comma one
-- for the thousands digit
local DIGIT_TEXTURE <const> = "journal_gt_numbers_%da"
local DIGIT_COMMA_TEXTURE <const> = "journal_gt_numbers_%da_comma"

-- Where each gang take row's digits sit: a row's nudge down, its nudge right up
-- to a digit and after it, that digit, and the width and height scales. Rows 0
-- and 16 take the default
local TAKE_PLACES <const> = {
    [1] = { -1, 11, 13, 1, 1.2, 1.1 },
    [2] = { 2, 7, 9, 0, 1.0, 1.1 },
    [3] = { 5, 8, 7, 1, 1.0, 1.0 },
    [4] = { 0, 2, 5, 2, 0.9, 0.9 },
    [5] = { 2, 4, 5, 1, 1.0, 0.9 },
    [6] = { -5, 0, 1, 3, 1.1, 1.0 },
    [7] = { -3, 1, 0, 1, 1.1, 1.1 },
    [8] = { 1, -5, -3, 3, 0.9, 0.9 },
    [9] = { -2, 7, 5, 2, 1.0, 1.1 },
    [10] = { 7, 9, 10, 2, 1.1, 1.1 },
    [11] = { 4, -2, 1, 3, 0.9, 0.9 },
    [12] = { 0, 4, 5, 1, 1.0, 0.9 },
    [13] = { 2, 6, 5, 4, 1.0, 1.1 },
    [14] = { -2, -2, 0, 1, 1.1, 1.1 },
    [15] = { 0, 4, 3, 3, 0.9, 1.0 },
}
local TAKE_PLACE_DEFAULT <const> = { -1, -2, 0, 4, 1.0, 1.0 }

-- A gang take row's label: a picture (journal_gt_*) across the left page with the
-- row's name and amount drawn in
local TAKE_LABEL <const> = { top = 71, step = 52, left = 42, width = 684, height = 52 }

-- The take page's key icon over the rows, plain or the epilogue's
local TAKE_ICONS <const> = { [true] = "gang_takes_icon", special = "gang_takes_special_icon" }
local TAKE_ICON_PLACE <const> = { top = 11, left = 386, width = 81, height = 46 }

-- The bank debt page: its heading picture over a body picture, placed by the
-- body's layout (journal.meta LAYOUT_BEECHERS_DEBT_A/B), on the left or right page
local DEBT_HEADING <const> = "journal_beechers_debt_a"
local DEBT_LAYOUTS <const> = {
    a = {
        { top = 21, left = 51, width = 672, height = 113 },
        { top = 173, left = 50, width = 671, height = 808 },
    },
    b = {
        { top = 27, left = 54, width = 672, height = 113 },
        { top = 159, left = 54, width = 667, height = 803 },
    },
}
local PAGE_OFFSETS <const> = { left = 0, right = 750 }

-- The journal's toggle: the control that swaps its top sheet for the toggled one,
-- and the prompt's text while that is hidden and shown
local TOGGLE <const> = "INPUT_GAME_MENU_EXTRA_OPTION"
local TOGGLE_TEXTS <const> = {
    debt = { "JOURNAL_SHOW_DEBT", "JOURNAL_HIDE_DEBT" },
    takes = { "JOURNAL_SHOW_GANG_TAKES", "JOURNAL_HIDE_GANG_TAKES" },
}

-- The journal's page turns: the control context its interaction reads them in,
-- the anim events the interaction fires on the player, and the blackboard flags
-- that block each turn for a frame
local JOURNAL_CONTEXT <const> = `playerjournal`
local TURN_NEXT <const> = 0xA3FD6E28
local TURN_PREV <const> = 0xAA0E2DAD
local TURN_END <const> = 0xC95271F6
local BLOCK_PAGE_NEXT <const> = "JOURNAL_BLOCK_PAGE_NEXT"
local BLOCK_PAGE_PREV <const> = "JOURNAL_BLOCK_PAGE_PREV"
local BLOCK_CHAPTERS <const> = { "JOURNAL_BLOCK_CHAPTER_NEXT", "JOURNAL_BLOCK_CHAPTER_PREV" }

-- The newspaper's papers (the texture prefix of each), the editions each has,
-- and the screen of an edition; edition 1 also has a second printing
local PAPERS <const> = { bl = "BL_", nh = "NH_", sd = "SD_" }
local EDITIONS <const> = 14
local EDITION_SCREEN <const> = "newspapers/newspaper_%s_%02d%s"

-- An edition's inventory item, document_newspaper_ed_<nn> with the paper's
-- suffix, as the catalog names them
local NEWSPAPER_ITEM <const> = "document_newspaper_ed_%02d%s"
local ITEM_SUFFIXES <const> = { bl = "", nh = "_nh", sd = "_sd" }

-- How each kind is held: the interaction that takes the item out
-- (START_TASK_ITEM_INTERACTION), the one that holds a prop of the caller's
-- (_TASK_ITEM_INTERACTION_2), and the one that puts it away
local HOLDS <const> = {
    journal = {
        open = `book@w15-8_h20-6_infinite_pages_unholster`,
        base = `book@w15-8_h20-6_infinite_pages_base_ab`,
        away = `book@w15-8_h20-6_infinite_pages_holster_ab`,
    },
    newspaper = {
        open = `document_inspect@newspaper_intro`,
        base = `document_inspect@newspaper_base`,
        away = `document_inspect@newspaper_outro`,
    },
}
local JOURNAL_ITEM <const> = `document_player_journal`

-- The newspaper's prop, the model of every document_newspaper_ed_* item in the
-- catalog, made at the player's feet and held. An edition's movie view is
-- pointed at this model to draw on it
local NEWSPAPER_MODEL <const> = `p_cs_newspaper_02x`

-- The second argument an edition's scene is requested with
local SCENE_REQUEST <const> = -2

-- The models a wanted poster scene draws on, which sample the poster render
-- target; the first is the one the story's scripts name
local POSTER_MODELS <const> = {
    [Util.GetHash("p_cs_wantedalive01x")] = true,
    [Util.GetHash("p_cs_wantedalive01x_copy")] = true,
    [Util.GetHash("p_cs_poster2horfold")] = true,
}

-- The wanted posters: each one's screen (a name, or the hash of an unnamed one),
-- the datastore root it binds, and the kind of each of its Header, Headline and
-- Footer fields in order. A "text" field takes a label key and a "raw" one a
-- string; the suspect picture is a texture of the screen's own dictionaries.
-- Only chaingang is verified in game; a string in a Text field goes through a
-- label made with AddTextEntry, unverified
local POSTERS <const> = {
    chaingang = {
        screen = "wantedposters/wantedchaingang",
        root = "WantedPosterChainGang",
        header = { "text" },
        headline = { "text", "text" },
        footer = { "raw", "text", "text", "text" },
    },
    deadoralive = {
        screen = 0xAB51A0F8,
        root = "WantedPosterDeadOrAlive",
        header = { "raw", "text" },
        headline = { "text", "text" },
        footer = { "text", "text", "raw" },
    },
    capture = {
        screen = 0xE0318133,
        root = "WantedPosterDeadOrAlive",
        header = { "text" },
        headline = { "text", "text" },
        footer = { "raw", "text", "text", "text" },
    },
    lightning = {
        screen = "wantedposters/wantedridethelightning",
        root = "WantedPosterRTL",
        header = { "text" },
        headline = { "text", "text" },
        footer = { "raw", "text", "text", "text" },
    },
    blueprints = {
        screen = "wantedposters/poster_marstonblueprints",
        root = "WantedPosterRTL",
        header = { "text" },
        headline = { "text", "text" },
        footer = { "raw", "text", "text", "text" },
    },
    general = {
        screen = 0xF9AF4A6E,
        root = "WantedPosterGeneral",
        header = { "text" },
        headline = { "text", "text" },
        footer = { "text", "text" },
    },
}

-- A poster's text sections: the document's key and the field's name, in the
-- order they are written
local POSTER_SECTIONS <const> = {
    { key = "header", field = "Header" },
    { key = "headline", field = "Headline" },
    { key = "footer", field = "Footer" },
}
local POSTER_SUSPECT <const> = "SuspectTextureName"

-- The held prop's slot, and the blend into the put-away state
local PRIMARY_ITEM <const> = `PrimaryItem`
local AWAY_BLEND <const> = 0.25

-- The newspaper's article containers: two dynamic articles and the fishing one
local NEWSPAPER <const> = "Newspaper"
local ARTICLES <const> = { "DynamicArticle_01", "DynamicArticle_02" }
local FISHING <const> = "FishingArticle"

-- The keys each kind of document takes beyond kind
local KEYS <const> = {
    journal = { top = true, bottom = true, pages = true, page = true, toggle = true },
    newspaper = {
        paper = true,
        edition = true,
        alternate = true,
        articles = true,
        fishing = true,
        flip = true,
    },
    poster = { poster = true, header = true, headline = true, footer = true, suspect = true },
}

-- The blackboard flag that lets the newspaper's interaction flip it, with its own
-- Flip prompt (VI_FLIP), as doc_newspaper sets it for a CI_TAG_ITEM_ENABLE_FLIP
-- item
local FLIP_FLAG <const> = "GENERIC_DOCUMENT_FLIP_AVAILABLE"

-- The newspaper's interaction states it rests in, by the side up; the flips
-- between them are neither
local SIDES <const> = {
    [Util.GetHash("document_inspect@newspaper_base")] = "front",
    [Util.GetHash("document_inspect@newspaper_flipped_base")] = "back",
}

-- The Read prompt's control and text, the overlay a reader opens on it, and the
-- sound the game plays as the overlay opens and closes
local READ <const> = "INPUT_CONTEXT_X"
local READ_TEXT <const> = "VI_READ"
local OVERLAY <const> = "TRANSLATION_OVERLAY"
local READ_SOUND <const> = "READ"

-- The control that closes a document the player reads, and its prompt's text
local BACK <const> = "INPUT_GAME_MENU_CANCEL"
local BACK_TEXT <const> = "BUTCH_DONE"

-- The group the item interaction shows its own prompts in, under the item's name;
-- an ungrouped prompt is hidden while it runs
local PROMPT_GROUP <const> = `item_interaction_prompts`

-- The controls blocked while the player reads, so the player stays put
local BLOCKED <const> = {
    "INPUT_MOVE_LR",
    "INPUT_MOVE_UD",
    "INPUT_SPRINT",
    "INPUT_JUMP",
    "INPUT_ATTACK",
    "INPUT_AIM",
    "INPUT_ENTER",
    "INPUT_OPEN_WHEEL_MENU",
    "INPUT_OPEN_SATCHEL_MENU",
}

-- ===================================================================
-- Checking a Document
-- ===================================================================

--- Warns about a document part that is left out, as the owner set it.
---@param owner string The resource that set it.
---@param message string What is wrong.
---@param value any The value.
local function warn(owner, message, value)
    Util.Warn(message, {
        { "Resource", owner },
        { "Value", tostring(value) },
    })
end

--- Checks a whole number from a minimum to a maximum.
---@param value any
---@param min integer
---@param max integer
---@return boolean
local function isWhole(value, min, max)
    return math.type(value) == "integer" and value >= min and value <= max
end

--- Checks a name: a string that isn't empty.
---@param value any
---@return boolean
local function isName(value)
    return type(value) == "string" and value ~= ""
end

--- Reads a sheet's picture: { texture, top, left, width, height }, the texture
--- being the dictionary of the same name, as the journal binds both to Txd.
---@param owner string The resource that set it.
---@param image any The picture; false or nil leaves its place empty.
---@return table? image Nil for an empty place.
local function readImage(owner, image)
    if image == nil or image == false then return nil end
    if type(image) ~= "table" or not isName(image.texture) then
        warn(owner, "A journal picture needs a texture's name. Leaving its place empty.", image)
        return nil
    end

    if not Bind.DoesDictExist(image.texture) then
        warn(owner, "A journal picture's texture has no dictionary of the same name. Leaving its place empty.", image.texture)
        return nil
    end

    return {
        texture = image.texture,
        top = math.tointeger(image.top) or 0,
        left = math.tointeger(image.left) or 0,
        width = math.tointeger(image.width) or 1,
        height = math.tointeger(image.height) or 1,
    }
end

--- Reads a gang take total.
---@param owner string The resource that set it.
---@param total any A whole number from 0 to 99999; false or nil for none.
---@return integer? total
local function readTotal(owner, total)
    if total == nil or total == false then return nil end
    if not isWhole(total, 0, TAKE_MAX) then
        warn(owner, ("A gang take total must be a whole number from 0 to %d. Leaving it out."):format(TAKE_MAX), total)
        return nil
    end

    return total
end

--- Reads a gang take row: a total alone, or { label, total }.
---@param owner string The resource that set it.
---@param take any The row; false or nil leaves it empty.
---@return table? take { label, total }; nil for an empty row.
local function readTake(owner, take)
    if take == nil or take == false then return nil end
    if type(take) ~= "table" then
        local total = readTotal(owner, take)
        return total and { total = total } or nil
    end

    local label = take.label
    if label ~= nil and not isName(label) then
        warn(owner, "A gang take row's label must be a texture's name, such as \"journal_gt_home_rob\". Leaving it out.", label)
        label = nil
    end

    local total = readTotal(owner, take.total)
    if not label and not total then return nil end
    return { label = label, total = total }
end

--- Gets the bank debt page's two pictures: the heading and the body, where the
--- body's layout places them on its page.
---@param debt table { body, page }.
---@return table[] images
local function getDebtImages(debt)
    local layout = DEBT_LAYOUTS[debt.body:lower():match("_b_%d+$") and "b" or "a"]
    local offset = PAGE_OFFSETS[debt.page] or 0
    local images = {}
    for index, texture in ipairs({ DEBT_HEADING, debt.body }) do
        local place = layout[index]
        images[index] = {
            texture = texture,
            top = place.top,
            left = place.left + offset,
            width = place.width,
            height = place.height,
        }
    end

    return images
end

--- Gets the pictures a sheet draws besides its own, in the order the game places
--- them: the bank debt page, the take page's icon, then each row's label.
---@param debt table? The sheet's bank debt page, as read.
---@param icon string? The take page's icon texture.
---@param takes table The sheet's rows, as read.
---@return table[] images Each { texture, top, left, width, height }.
local function getExtraImages(debt, icon, takes)
    local images = debt and getDebtImages(debt) or {}
    if icon then
        images[#images + 1] = {
            texture = icon,
            top = TAKE_ICON_PLACE.top,
            left = TAKE_ICON_PLACE.left,
            width = TAKE_ICON_PLACE.width,
            height = TAKE_ICON_PLACE.height,
        }
    end

    for row = 1, TAKE_COUNT do
        local take = takes[row]
        if take and take.label then
            images[#images + 1] = {
                texture = take.label,
                top = TAKE_LABEL.top + (row - 1) * TAKE_LABEL.step,
                left = TAKE_LABEL.left,
                width = TAKE_LABEL.width,
                height = TAKE_LABEL.height,
            }
        end
    end

    return images
end

--- Reads a sheet's bank debt page.
---@param owner string The resource that set it.
---@param debt any { body, page }; nil for none.
---@return table? debt
local function readDebt(owner, debt)
    if debt == nil or debt == false then return nil end
    if type(debt) ~= "table" or not isName(debt.body) then
        warn(owner, "A journal sheet's bank debt page needs its body's texture, such as \"journal_beechers_debt_a_4\". Leaving it out.", debt)
        return nil
    end

    if debt.page ~= nil and not PAGE_OFFSETS[debt.page] then
        warn(owner, 'A bank debt page\'s page must be "left" or "right". Placing it on the left.', debt.page)
    end

    return { body = debt.body, page = PAGE_OFFSETS[debt.page] and debt.page or "left" }
end

--- Reads a sheet's take page icon.
---@param owner string The resource that set it.
---@param icon any true, "special", or nil for none.
---@return string? texture
local function readIcon(owner, icon)
    if icon == nil or icon == false then return nil end
    if not TAKE_ICONS[icon] then
        warn(owner, 'A journal sheet\'s takesIcon must be true or "special". Leaving it out.', icon)
        return nil
    end

    return TAKE_ICONS[icon]
end

--- Reads a journal sheet: up to 20 pictures, the take labels, icon and bank debt
--- page among them, and 17 gang take rows.
---@param owner string The resource that set it.
---@param sheet any The sheet; nil or false leaves it empty.
---@return table sheet { images, takes }, with each place's value or nil.
local function readSheet(owner, sheet)
    local result = { images = {}, takes = {} }
    if sheet == nil or sheet == false then return result end
    if type(sheet) ~= "table" then
        warn(owner, "A journal sheet must be a table of images and takes. Leaving it empty.", sheet)
        return result
    end

    local takes = type(sheet.takes) == "table" and sheet.takes or {}
    if #takes > TAKE_COUNT then
        warn(owner, ("A journal sheet has %d gang take rows at most. Leaving out the rest."):format(TAKE_COUNT), #takes)
    end

    for index = 1, TAKE_COUNT do
        result.takes[index] = readTake(owner, takes[index])
    end

    -- The sheet's own pictures keep their places; the others follow them
    local images = type(sheet.images) == "table" and sheet.images or {}
    local all = {}
    for index = 1, #images do
        all[index] = images[index]
    end

    local extra = getExtraImages(readDebt(owner, sheet.debt), readIcon(owner, sheet.takesIcon), result.takes)
    for index, image in ipairs(extra) do
        all[#images + index] = image
    end

    if #images + #extra > IMAGE_COUNT then
        warn(owner, ("A journal sheet has %d pictures at most, its take labels, icon and bank debt page included. Leaving out the rest."):format(IMAGE_COUNT), #images + #extra)
    end

    for index = 1, IMAGE_COUNT do
        result.images[index] = readImage(owner, all[index])
    end

    return result
end

--- Reads a journal's pages and the one open, shown on both sheets.
---@param owner string The resource that set it.
---@param document table The journal.
---@param journal table The journal as read, which gets pages, page, top and
--- bottom.
local function readPages(owner, document, journal)
    if document.top ~= nil or document.bottom ~= nil then
        warn(owner, "A journal with pages shows them on both sheets, so its top and bottom do nothing.", "pages")
    end

    local pages = type(document.pages) == "table" and document.pages or {}
    journal.pages = {}
    for index = 1, #pages do
        journal.pages[index] = readSheet(owner, pages[index])
    end

    if #journal.pages == 0 then
        warn(owner, "A journal's pages must be a list of sheets. Showing an empty page.", document.pages)
        journal.pages[1] = readSheet(owner, nil)
    end

    local page = document.page or 1
    if not isWhole(page, 1, #journal.pages) then
        warn(owner, ("A journal's page must be a whole number from 1 to %d. Opening the first."):format(#journal.pages), page)
        page = 1
    end

    journal.page = page
    journal.top = journal.pages[page]
    journal.bottom = journal.pages[page]
end

--- Reads a journal: its two sheets, or its pages and the one open, and its
--- toggled sheet.
---@param owner string The resource that set it.
---@param document table The journal.
---@return table journal
local function readJournal(owner, document)
    local journal = { kind = "journal" }
    if document.pages ~= nil then
        readPages(owner, document, journal)
    else
        journal.top = readSheet(owner, document.top)
        journal.bottom = readSheet(owner, document.bottom)
    end

    local toggle = document.toggle
    if toggle == nil or toggle == false then return journal end
    if type(toggle) ~= "table" or not TOGGLE_TEXTS[toggle.prompt or "debt"] then
        warn(owner, 'A journal\'s toggle must be { sheet, prompt = "debt" or "takes", shown }. Leaving it out.', toggle)
        return journal
    end

    journal.toggle = {
        sheet = readSheet(owner, toggle.sheet),
        texts = TOGGLE_TEXTS[toggle.prompt or "debt"],
        shown = toggle.shown == true,
    }
    return journal
end

--- Reads one of a newspaper's article names.
---@param owner string The resource that set it.
---@param article any The article's texture name; false or nil leaves it out.
---@param example string An article name for the warning.
---@return string? article
local function readArticle(owner, article, example)
    if article == nil or article == false then return nil end
    if not isName(article) then
        warn(owner, ("A newspaper's article must be its texture's name, such as \"%s\". Leaving it out."):format(example), article)
        return nil
    end

    return article
end

--- Checks a newspaper's keys, warning about each one left out.
---@param owner string The resource that set it.
---@param document table The newspaper.
---@return table? newspaper The newspaper's keys, read; nil when its paper or
--- edition doesn't exist.
local function readNewspaper(owner, document)
    local paper = document.paper or "nh"
    local edition = document.edition or 1
    if not PAPERS[paper] then
        warn(owner, 'A newspaper\'s paper must be "bl", "nh" or "sd", so it doesn\'t show.', paper)
        return nil
    end

    if not isWhole(edition, 1, EDITIONS) then
        warn(owner, ("A newspaper's edition must be a whole number from 1 to %d, so it doesn't show."):format(EDITIONS), edition)
        return nil
    end

    local alternate = document.alternate == true
    if alternate and edition ~= 1 then
        warn(owner, "Only edition 1 has a second printing. Showing the first.", edition)
        alternate = false
    end

    local given = type(document.articles) == "table" and document.articles or {}
    if #given > #ARTICLES then
        warn(owner, ("A newspaper has %d dynamic articles at most. Leaving out the rest."):format(#ARTICLES), #given)
    end

    local articles = {}
    for index = 1, #ARTICLES do
        articles[index] = readArticle(owner, given[index], "D_RBRAN")
    end

    return {
        kind = "newspaper",
        paper = paper,
        edition = edition,
        alternate = alternate,
        articles = articles,
        fishing = readArticle(owner, document.fishing, "FISHING_PERCH"),
        flip = document.flip == true,
    }
end

--- Reads one text of a poster's section.
---@param owner string The resource that set it.
---@param key string The section's key, for the warning.
---@param value any The text; false, nil or "" leaves the field empty.
---@return any? text
local function readPosterText(owner, key, value)
    if value == nil or value == false or value == "" then return nil end
    if not Text.IsText(value) then
        warn(owner, ("A poster's %s text must be a string, number or text value. Leaving it empty."):format(key), value)
        return nil
    end

    return value
end

--- Reads a poster section: a list of texts in field order, or one text.
---@param owner string The resource that set it.
---@param key string The section's key.
---@param value any The texts.
---@param kinds string[] The section's fields' kinds, which say how many it has.
---@return any[] texts By field number; holes are empty fields.
local function readPosterSection(owner, key, value, kinds)
    if value == nil or value == false then return {} end
    if Text.IsText(value) then
        value = { value }
    end
    if type(value) ~= "table" then
        warn(owner, ("A poster's %s must be a text or a list of texts. Leaving it out."):format(key), value)
        return {}
    end

    for index in pairs(value) do
        if not isWhole(index, 1, #kinds) then
            warn(owner, ("This poster has %d %s texts, so '%s' does nothing."):format(#kinds, key, tostring(index)), index)
        end
    end

    local texts = {}
    for index = 1, #kinds do
        texts[index] = readPosterText(owner, key, value[index])
    end

    return texts
end

--- Checks a poster's keys, warning about each one left out.
---@param owner string The resource that set it.
---@param document table The poster.
---@return table? poster The poster's keys, read; nil when it names no poster.
local function readPoster(owner, document)
    local definition = POSTERS[document.poster]
    if not definition then
        warn(owner, "A poster's poster must be one of chaingang, deadoralive, capture, lightning, blueprints or general, so it doesn't show.", document.poster)
        return nil
    end

    local poster = { kind = "poster", poster = document.poster, definition = definition }
    for _, section in ipairs(POSTER_SECTIONS) do
        poster[section.key] = readPosterSection(owner, section.key, document[section.key], definition[section.key])
    end

    local suspect = document.suspect
    if suspect ~= nil and suspect ~= false and type(suspect) ~= "string" then
        warn(owner, "A poster's suspect must be a texture's name. Leaving it empty.", suspect)
        suspect = nil
    end

    poster.suspect = suspect or ""
    return poster
end

--- Checks a document and warns about what it leaves out.
---@param owner string The resource that opens it.
---@param document table The document.
---@return table? read The document as it is drawn; nil when it can't show.
local function readDocument(owner, document)
    local keys = KEYS[document.kind]
    if not keys then
        warn(owner, 'A document\'s kind must be "journal", "newspaper" or "poster", so it doesn\'t open.', document.kind)
        return nil
    end

    for key in pairs(document) do
        if key ~= "kind" and not keys[key] then
            warn(owner, ("A %s doesn't show '%s', so it does nothing."):format(document.kind, tostring(key)), key)
        end
    end

    if document.kind == "journal" then return readJournal(owner, document) end
    if document.kind == "poster" then return readPoster(owner, document) end
    return readNewspaper(owner, document)
end

-- ===================================================================
-- Writing a Document
-- ===================================================================

--- Gets the texture of each digit of a gang take total. The thousands digit of a
--- total over 999 has the comma.
---@param take integer The total.
---@return string[] textures
local function getDigitTextures(take)
    local digits = tostring(take)
    local textures = {}
    for index = 1, #digits do
        local digit = tonumber(digits:sub(index, index))
        local comma = #digits > 3 and index == #digits - 3
        textures[index] = (comma and DIGIT_COMMA_TEXTURE or DIGIT_TEXTURE):format(digit)
    end

    return textures
end

--- Writes one picture place: shown with its texture and place, or hidden.
---@param path string The place's container.
---@param image table? The picture.
local function writeImage(path, image)
    local writer = Bind.CreateWriter(path)
    writer:WriteBool("Visible", image ~= nil)
    writer:WriteHash("Txd", image and image.texture or 0)
    writer:WriteInt("Top", image and image.top or 0)
    writer:WriteInt("Left", image and image.left or 0)
    writer:WriteInt("Width", image and image.width or 1)
    writer:WriteInt("Height", image and image.height or 1)
end

--- Writes one gang take row: each digit where the journal places it.
---@param base string The row's container.
---@param row integer The row's number, from 0.
---@param take table? The row; one without a total leaves its digits empty.
local function writeTake(base, row, take)
    local place = TAKE_PLACES[row] or TAKE_PLACE_DEFAULT
    local textures = take and take.total and getDigitTextures(take.total) or {}
    for digit = 0, TAKE_DIGITS - 1 do
        local writer = Bind.CreateWriter(("%s.Image%d"):format(base, digit))
        local texture = textures[digit + 1]
        local nudge = digit > place[4] and place[3] or place[2]
        writer:WriteBool("Visible", texture ~= nil)
        writer:WriteHash("Txd", texture or 0)
        writer:WriteInt("Top", 75 + row * 52 + place[1])
        writer:WriteInt("Left", 572 + digit * 16 + nudge)
        writer:WriteInt("Width", math.floor(17 * place[5] + 0.5))
        writer:WriteInt("Height", math.floor(30 * place[6] + 0.5))
    end
end

--- Writes one sheet: its pictures and gang take rows.
---@param side string "top" or "bottom".
---@param sheet table The sheet, as read.
local function writeSheet(side, sheet)
    local base = SHEETS[side]
    for index = 1, IMAGE_COUNT do
        writeImage(("%s.Image%d"):format(base, index - 1), sheet.images[index])
    end

    for index = 1, TAKE_COUNT do
        writeTake(("%s.GangTakeTotal%d"):format(base, index - 1), index - 1, sheet.takes[index])
    end
end

--- Gets the sheet the journal shows on top: the toggled one while it is shown.
---@param document table The journal, as read.
---@return table sheet
local function getTop(document)
    if document.toggle and document.toggle.shown then return document.toggle.sheet end
    return document.top
end

--- Writes a journal: both sheets' pictures and gang take rows.
---@param document table The journal, as read.
local function writeJournal(document)
    writeSheet("top", getTop(document))
    writeSheet("bottom", document.bottom)
end

--- Writes one newspaper article: its texture, the paper's prefix and its name, and
--- whether it shows.
---@param name string The article's container.
---@param prefix string The paper's texture prefix.
---@param article string? The article's name; nil hides it.
local function writeArticle(name, prefix, article)
    local writer = Bind.CreateWriter(NEWSPAPER .. "." .. name)
    if article then
        writer:WriteRaw("Texture", prefix .. article)
    end

    writer:WriteBool("Visible", article ~= nil)
end

--- Writes a newspaper's dynamic and fishing articles.
---@param document table The newspaper, as read.
local function writeNewspaper(document)
    local prefix = PAPERS[document.paper]
    for index, name in ipairs(ARTICLES) do
        writeArticle(name, prefix, document.articles[index])
    end

    writeArticle(FISHING, prefix, document.fishing)
end

--- Writes a poster's texts and suspect picture to its datastore root, an empty
--- field for a text left out.
---@param document table The poster, as read.
local function writePoster(document)
    local writer = Bind.CreateWriter(document.definition.root)
    for _, section in ipairs(POSTER_SECTIONS) do
        for index, kind in ipairs(document.definition[section.key]) do
            local field = section.field .. (index - 1)
            local text = document[section.key][index]
            if kind == "raw" then
                writer:WriteRaw(field, text ~= nil and Text.ToString(text) or "")
            else
                writer:WriteLabel(field, text)
            end
        end
    end

    writer:WriteRaw(POSTER_SUSPECT, document.suspect)
end

--- Gets the screen a scene draws: a newspaper edition's, or a poster's.
---@param document table The newspaper or poster, as read.
---@return string|integer screen A name, or the hash of an unnamed screen.
local function getScreen(document)
    if document.kind == "poster" then return document.definition.screen end
    return EDITION_SCREEN:format(document.paper, document.edition, document.alternate and "_b" or "")
end

--- Gets the texture dictionaries a document draws, to load before it shows: a
--- journal picture's or digit's own. A newspaper's or poster's scene loads its
--- screen's own.
---@param document table The document, as read.
---@return table<string, true> dicts
local function getDicts(document)
    local dicts = {}
    if document.kind ~= "journal" then return dicts end

    local sheets = { document.top, document.bottom }
    for _, sheet in ipairs(document.pages or {}) do
        sheets[#sheets + 1] = sheet
    end

    if document.toggle then
        sheets[#sheets + 1] = document.toggle.sheet
    end

    for _, sheet in ipairs(sheets) do
        for index = 1, IMAGE_COUNT do
            local image = sheet.images[index]
            if image then
                dicts[image.texture] = true
            end
        end

        for index = 1, TAKE_COUNT do
            local take = sheet.takes[index]
            for _, texture in ipairs(take and take.total and getDigitTextures(take.total) or {}) do
                dicts[texture] = true
            end
        end
    end

    return dicts
end

--- Releases a newspaper's edition scene, when the held item changes or is put
--- away.
---@param current table The document on screen.
local function releaseScene(current)
    if not current.scene then return end

    Citizen.InvokeNative(0xF1E6979C0B779985, Citizen.PointerValueIntInitialized(current.scene)) -- _0xF1E6979C0B779985
    current.scene = nil
    current.screen = nil
end

--- Points a scene's movie view at the prop's model, every frame until it is set:
--- a newspaper's while the player inspects, a poster's at once.
---@param current table The document on screen.
local function linkScene(current)
    if not current.scene or current.linked then return end

    local inspecting = Util.IsTrue(IsPedRunningInspectionTask(PlayerPedId()))
    local view = Citizen.InvokeNative(0xBE1067CD1C9570F6, current.scene, Citizen.ResultAsInteger()) -- UI_GET_SCENE_UIOBJECT
    if not view or view == 0 then return end

    Citizen.InvokeNative(0x51DE09A2196BD951, view, current.kind == "poster" and current.targetModel or NEWSPAPER_MODEL) -- UI_MOVIEVIEW_SET_RENDER_TARGET
    current.linked = inspecting or current.kind == "poster"
end

--- Requests a newspaper edition's scene, the screen's movie view that draws the
--- page and articles, replacing another edition's.
---@param current table The document on screen.
local function showEdition(current)
    local screen = getScreen(current.document)
    if current.screen ~= screen then
        releaseScene(current)
        local hash = math.type(screen) == "integer" and screen or Util.GetHash(screen)
        current.scene = Citizen.InvokeNative(0xB6857100F8FD433C, hash, SCENE_REQUEST, Citizen.ResultAsInteger()) -- UI_REQUEST_SCENE
        current.screen = screen
        current.linked = false
    end

    linkScene(current)
end

--- Removes the containers a document wrote, leaving the translation overlay's
--- rows that share their roots.
---@param kind string The document's kind.
---@param root string? A poster's datastore root.
local function removeFields(kind, root)
    if kind == "poster" then
        if root then
            Bind.Remove(root)
        end
        return
    end

    if kind == "journal" then
        for _, base in pairs(SHEETS) do
            Bind.Remove(base)
        end

        return
    end

    for _, name in ipairs(ARTICLES) do
        Bind.Remove(NEWSPAPER .. "." .. name)
    end

    Bind.Remove(NEWSPAPER .. "." .. FISHING)
end

--- Writes the document, and shows a newspaper's edition once its prop is there.
---@param current table The document on screen.
local function draw(current)
    local document = current.document
    if document.kind == "journal" then
        writeJournal(document)
        return
    end

    if document.kind == "poster" then
        if not current.object then return end

        if current.root and (current.root ~= document.definition.root or current.posterName ~= document.poster) then
            Bind.Remove(current.root)
        end

        current.root = document.definition.root
        current.posterName = document.poster
        writePoster(document)
        showEdition(current)
        return
    end

    -- Written fresh once the prop is held, just before the edition's scene is
    -- requested, as doc_newspaper func_40 and func_187 write them
    if not current.object then return end

    removeFields("newspaper")
    writeNewspaper(document)
    showEdition(current)
end

-- ===================================================================
-- Opening and Closing
-- ===================================================================

--- Gets the inventory item a document is held as: the journal, or the
--- newspaper's edition in its paper.
---@param document table The document, as read.
---@return integer item
local function getItem(document)
    if document.kind == "journal" then return JOURNAL_ITEM end
    return Util.GetHash(NEWSPAPER_ITEM:format(document.edition, ITEM_SUFFIXES[document.paper]))
end

--- Asks for a document's assets: the journal's flow block and its pictures, and
--- the model of a newspaper the player holds without a prop of the caller's.
---@param current table The document on screen.
local function request(current)
    if current.kind == "journal" then
        current.block = Flow.Request(JOURNAL_FLOW)
    elseif current.hold and not current.entity then
        current.model = NEWSPAPER_MODEL
        RequestModel(NEWSPAPER_MODEL, false)
    end

    for dict in pairs(getDicts(current.document)) do
        current.dicts[dict] = true
    end

    for dict in pairs(current.dicts) do
        Bind.IsDictReady(dict)
    end
end

--- Checks whether a document's assets have loaded.
---@param current table The document on screen.
---@return boolean
local function isLoaded(current)
    if current.block and not Flow.IsLoaded(current.block) then return false end
    if current.model and not Util.IsTrue(HasModelLoaded(current.model)) then return false end

    for dict in pairs(current.dicts) do
        if Bind.DoesDictExist(dict) and not Bind.IsDictReady(dict) then return false end
    end

    return true
end

--- Registers a render target and links it to its model, unless it already is.
---@param current table The document on screen.
---@param target string The render target's name.
---@param model integer The model it draws on.
local function linkTarget(current, target, model)
    if Util.IsTrue(IsNamedRendertargetRegistered(target)) then return end

    RegisterNamedRendertarget(target, false)
    LinkNamedRendertarget(model)
    current.renderTarget = target
end

--- Links the journal's render target to its model and enters its flow block.
---@param current table The document on screen.
---@return boolean entered
local function enterJournal(current)
    linkTarget(current, JOURNAL_TARGET, JOURNAL_MODEL)
    if not UiStateMachine.EnterFlowBlock(current.block, JOURNAL_ENTRY) then return false end
    if not Flow.StateMachineExists(JOURNAL_MACHINE) then
        current.machine = Flow.CreateStateMachine(JOURNAL_MACHINE, current.block)
    end

    return true
end

--- Makes the newspaper's prop at the player's feet, before holding it.
---@param current table The document on screen.
---@param ped integer The player's ped.
---@return integer? object Nil when it could not be made.
local function makeProp(current, ped)
    local coords = GetEntityCoords(ped)
    local object = CreateObject(current.model, coords.x, coords.y, coords.z, true, false, false, false, true)
    if not object or object == 0 then
        Util.Warn("The newspaper's prop could not be made, so the game's item is taken out instead.", {
            { "Resource", current.owner },
        })
        return nil
    end

    current.made = object
    return object
end

--- Has the player take the document out: the game's prop through the item's
--- interaction, or the newspaper's or the caller's prop held in the base pose.
---@param current table The document on screen.
local function takeOut(current)
    local ped = PlayerPedId()
    local hold = HOLDS[current.kind]
    local item = getItem(current.document)
    local prop = current.entity or (current.model and makeProp(current, ped))
    if prop then
        Citizen.InvokeNative(0x72F52AA2D2B172CC, ped, item, prop, PRIMARY_ITEM, hold.base, 1, 0, -1.0) -- _TASK_ITEM_INTERACTION_2
    else
        StartTaskItemInteraction(ped, item, hold.open, 1, 0, -1.0)
    end

    current.startedAt = GetSystemTime()
end

--- Creates a press prompt in the item interaction's group, so it shows beside
--- the interaction's own prompts while the player holds the document.
---@param control string The control's name.
---@param text string The prompt's game text label.
---@return integer prompt
local function createPrompt(control, text)
    local prompt = Prompts.Create(control, Text.GetGameText(text), { press = true })
    UiPrompt.SetGroup(prompt, PROMPT_GROUP, 0)
    return prompt
end

--- Ends the document on screen: takes its prompt, flow block and fields down,
--- takes it out of the player's hands when it is still there, and tells its
--- owner why it closed.
---@param reason string Why it closed.
local function finish(reason)
    local current = Document.current
    if not current then return end

    Document.current = nil
    if current.hold and current.startedAt and Util.IsTrue(IsPedRunningTaskItemInteraction(PlayerPedId())) then
        ClearPedTasks(PlayerPedId(), true, false)
    end

    if current.made and Util.IsTrue(DoesEntityExist(current.made)) then
        DeleteEntity(current.made)
    end

    if current.model then
        SetModelAsNoLongerNeeded(current.model)
    end

    if current.flippable then
        SetPedBlackboardBool(PlayerPedId(), FLIP_FLAG, false, -1)
    end

    Prompts.Delete(current.prompt)
    Prompts.Delete(current.togglePrompt)
    Prompts.Delete(current.readPrompt)
    releaseScene(current)
    if current.renderTarget and Util.IsTrue(IsNamedRendertargetRegistered(current.renderTarget)) then
        ReleaseNamedRendertarget(current.renderTarget)
    end

    Flow.Release(current, JOURNAL_MACHINE)
    for dict in pairs(current.dicts) do
        SetStreamedTxdAsNoLongerNeeded(dict)
    end

    removeFields(current.kind, current.root)
    Util.Trace("A document closed:", { { "Owner", current.owner }, { "Reason", reason } })

    if current.onClose then
        Util.CallOwned(current.owner, "A document", "onClose", current.onClose, {
            reason = reason,
            shown = current.shown == true,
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

--- Keeps the journal's toggle prompt in step with its toggle: made, removed, or
--- its text changed to show or hide the toggled sheet.
---@param current table The document on screen.
local function syncTogglePrompt(current)
    local toggle = current.document.toggle
    if not toggle then
        Prompts.Delete(current.togglePrompt)
        current.togglePrompt = nil
        current.toggleText = nil
        return
    end

    local text = toggle.texts[toggle.shown and 2 or 1]
    if not current.togglePrompt then
        current.togglePrompt = createPrompt(TOGGLE, text)
    elseif current.toggleText ~= text then
        Prompts.SetText(current.togglePrompt, Text.GetGameText(text))
    end

    current.toggleText = text
end

--- Swaps the journal's top sheet for its toggled one, or back, on the toggle's
--- control, as the story's journal shows and hides its gang takes or bank debt.
---@param current table The document on screen.
local function readToggle(current)
    local toggle = current.document.toggle
    if toggle and not current.turn and isJustPressed(TOGGLE) then
        toggle.shown = not toggle.shown
        current.given.toggle.shown = toggle.shown
        writeSheet("top", getTop(current.document))
    end

    syncTogglePrompt(current)
end

--- Turns the journal's pages as its interaction does: a turn's anim event writes
--- the new page under the turning one, and its end writes it on both sheets.
--- Each frame blocks the turns past either end, and every chapter turn.
---@param current table The document on screen.
local function turnPages(current)
    local document = current.document
    local pages = document.pages
    local ped = PlayerPedId()
    SetControlContext(4, JOURNAL_CONTEXT)
    for _, name in ipairs(BLOCK_CHAPTERS) do
        SetPedBlackboardBool(ped, name, true, 1)
    end

    local locked = current.turn ~= nil or (document.toggle ~= nil and document.toggle.shown)
    local page = document.page or 1
    local count = pages and #pages or 1
    if locked or page >= count then
        SetPedBlackboardBool(ped, BLOCK_PAGE_NEXT, true, 1)
    end

    if locked or page <= 1 then
        SetPedBlackboardBool(ped, BLOCK_PAGE_PREV, true, 1)
    end

    if not pages then return end

    if current.turn then
        if not Util.IsTrue(HasAnimEventFired(ped, TURN_END)) then return end

        document.page = current.turn
        document.top = pages[current.turn]
        document.bottom = pages[current.turn]
        current.given.page = current.turn
        current.turn = nil
        writeJournal(document)
    elseif page < count and Util.IsTrue(HasAnimEventFired(ped, TURN_NEXT)) then
        -- Turning forward shows the next page under the leaf
        current.turn = page + 1
        writeSheet("bottom", pages[page + 1])
    elseif page > 1 and Util.IsTrue(HasAnimEventFired(ped, TURN_PREV)) then
        -- Turning back lays the previous page on top first
        current.turn = page - 1
        writeSheet("top", pages[page - 1])
    end
end

--- Shows a newspaper's Read prompt while it rests on a side and no translation
--- overlay is up, and tells its owner when the player presses it. The game's
--- Read sound plays on the press and again as the overlay it opened closes.
---@param current table The document on screen.
---@param overlay boolean Whether the translation overlay runs.
---@param overlaid boolean Whether it ran last frame.
local function runReadPrompt(current, overlay, overlaid)
    if current.reading and overlaid and not overlay then
        current.reading = false
        Prompts.PlaySound(READ_SOUND)
    end

    local shown = current.side ~= nil and not overlay and not overlaid
    if shown and not current.readPrompt then
        current.readPrompt = createPrompt(READ, READ_TEXT)
    elseif not shown and current.readPrompt then
        Prompts.Delete(current.readPrompt)
        current.readPrompt = nil
    end

    if shown and isJustPressed(READ) then
        current.reading = true
        Prompts.PlaySound(READ_SOUND)
        Util.CallOwned(current.owner, "A document", "onRead", current.onRead, {
            side = current.side,
        })
    end
end

--- Keeps a held newspaper in step with its interaction: lets it flip while the
--- newspaper's flip is set, and notes the side up, nil while it turns over.
---@param current table The document on screen.
---@param ped integer The player's ped.
local function followNewspaper(current, ped)
    local flippable = current.document.flip and not current.closeReason
    if flippable ~= (current.flippable == true) then
        SetPedBlackboardBool(ped, FLIP_FLAG, flippable, -1)
        current.flippable = flippable
    end

    current.side = SIDES[Util.ToUnsigned(GetItemInteractionState(ped))]
end

--- Reads the reader's controls and interrupts: blocks moving, and closes on Back
--- or an interrupt. Back that closes the translation overlay over the document
--- leaves the document.
---@param current table The document on screen.
local function readControls(current)
    local reason = current.watch and Interrupts.Check(current.watch)
    if reason then
        current.closeReason = reason
        if current.notify then
            Interrupts.ShowReason(reason, Config.notifyDurationMs)
        end

        return
    end

    for _, name in ipairs(BLOCKED) do
        DisableControlAction(0, Util.GetHash(name), true)
    end

    local overlay = App.IsRunning(OVERLAY)
    local overlaid = current.overlaid == true
    current.overlaid = overlay
    if not overlay and not overlaid and isJustPressed(BACK) then
        current.closeReason = "player"
        return
    end

    if current.onRead and current.held then
        runReadPrompt(current, overlay, overlaid)
    end

    if current.kind == "journal" and current.shown then
        readToggle(current)
        turnPages(current)
    end
end

--- Notices the held prop once the interaction runs, puts the newspaper's edition
--- on it, and starts the Back prompt of a document the player reads.
---@param current table The document on screen.
---@param ped integer The player's ped.
local function findHeld(current, ped)
    current.held = true
    if current.read and not current.prompt and not current.closeReason then
        -- Made after the interaction's own, as the group shows only the first
        -- prompt on a control
        current.prompt = createPrompt(BACK, BACK_TEXT)
    end

    if current.object then return end

    local object = current.entity or current.made or GetItemInteractionEntityFromPed(ped, PRIMARY_ITEM)
    if not object or object == 0 then return end

    current.object = object
    current.shown = true
    draw(current)
    Util.Trace("A document shows:", { { "Owner", current.owner }, { "Kind", current.kind } })
end

--- Runs one frame of a held document: follows the interaction, and puts the
--- document away once it closes, waiting for the put-away to end.
---@param current table The document on screen.
---@return boolean open
local function runHeld(current)
    local ped = PlayerPedId()
    if Util.IsTrue(IsPedRunningTaskItemInteraction(ped)) then
        findHeld(current, ped)
        if current.kind == "newspaper" then
            followNewspaper(current, ped)
        end
    elseif current.held then
        -- The interaction ended: put away by us, or by the player or the game
        finish(current.closeReason or "player")
        return false
    elseif GetSystemTime() - current.startedAt > Config.showTimeoutMs then
        if not current.closeReason then
            Util.Warn("The player didn't take the document out in time, so it doesn't show.", {
                { "Resource", current.owner },
                { "Kind", current.kind },
            })
        end

        finish(current.closeReason or "error")
        return false
    end

    if current.read and not current.closeReason then
        readControls(current)
    end

    if not current.closeReason then return true end
    if not current.held then
        finish(current.closeReason)
        return false
    end

    if not current.awaySince then
        current.awaySince = GetSystemTime()
        Prompts.Delete(current.prompt)
        Prompts.Delete(current.togglePrompt)
        Prompts.Delete(current.readPrompt)
        current.prompt = nil
        current.togglePrompt = nil
        current.readPrompt = nil
        Citizen.InvokeNative(0xB35370D5353995CB, ped, HOLDS[current.kind].away, AWAY_BLEND) -- _SET_ITEM_INTERACTION_STATE
    elseif GetSystemTime() - current.awaySince > Config.putAwayTimeoutMs then
        ClearPedTasks(ped, true, false)
    end

    return true
end

--- Runs one frame of the document on screen, ending it once it closes.
---@param current table The document on screen.
---@return boolean open
local function runFrame(current)
    linkScene(current)
    if current.hold then return runHeld(current) end

    if current.read and not current.closeReason then
        readControls(current)
    end

    if current.closeReason then
        finish(current.closeReason)
        return false
    end

    return true
end

--- Shows a document: loads its assets, writes it, and has the player take it out
--- or draws it on the caller's prop, then runs it every frame until it closes.
--- Runs in its own thread.
---@param current table The document being opened.
local function run(current)
    request(current)
    local loaded = Util.WaitFor(function()
        return Document.current ~= current or current.closeReason ~= nil or isLoaded(current)
    end, Config.loadTimeoutMs)
    if Document.current ~= current then return end

    if current.closeReason then
        finish(current.closeReason)
        return
    end

    if not loaded then
        Util.Warn("A document's assets did not load in time, so it doesn't show.", {
            { "Resource", current.owner },
            { "Kind", current.kind },
        })
        finish("error")
        return
    end

    if not current.hold then
        current.object = current.entity
    end

    draw(current)
    if current.kind == "journal" and not enterJournal(current) then
        Util.Warn("The journal's flow block could not be entered, so it doesn't show.", {
            { "Resource", current.owner },
        })
        finish("error")
        return
    end

    if current.hold then
        takeOut(current)
    else
        current.shown = true
        Util.Trace("A document shows:", { { "Owner", current.owner }, { "Kind", current.kind } })
    end

    while Document.current == current and runFrame(current) do
        Wait(0)
    end
end

--- Opens a document in the player's hands, or on the caller's prop.
---@param owner string The resource that opens it.
---@param document table The document: kind, then its kind's keys.
---@param options table entity (a prop of the owner's to draw on), read,
--- interrupts, onClose and onRead (a newspaper's Read prompt, gets { side }).
---@return integer? id The document's id; nil when it doesn't open.
---@return string? reason "busy", "disabled", "bad document", "bad place" or an
--- interrupt's reason.
function Document.Open(owner, document, options)
    if Document.current then return nil, "busy" end

    local entity = nil
    if options.entity ~= nil then
        entity = math.tointeger(options.entity)
        if not entity or not Util.IsTrue(DoesEntityExist(entity)) then return nil, "bad place" end
    end

    local read = readDocument(owner, document)
    if not read then return nil, "bad document" end

    -- A poster is on a prop of the caller's in the world: nobody holds or reads it
    local targetModel = nil
    if read.kind == "poster" then
        if not entity then return nil, "bad place" end

        targetModel = Util.ToUnsigned(GetEntityModel(entity))
        if not POSTER_MODELS[targetModel] then
            warn(owner, "A poster must be drawn on a poster prop (p_cs_wantedalive01x), so it doesn't open.", targetModel)
            return nil, "bad place"
        end
    end

    local reading = options.read ~= false and read.kind ~= "poster"
    local watch = nil
    if reading then
        local reason
        watch, reason = Interrupts.Start(options.interrupts, Config.notifyDurationMs)
        if not watch then return nil, reason end
    end

    Document.serial = Document.serial + 1
    local current = {
        id = Document.serial,
        owner = owner,
        kind = read.kind,
        document = read,
        targetModel = targetModel,
        given = Util.Copy(document),
        entity = entity,
        hold = reading or entity == nil,
        read = reading,
        notify = reading and options.interrupts ~= false,
        watch = watch,
        onClose = options.onClose,
        onRead = reading and read.kind == "newspaper" and options.onRead or nil,
        dicts = {},
        machine = false,
    }
    Document.current = current
    Util.Trace("A document opens:", { { "Owner", owner }, { "Kind", read.kind } })

    CreateThread(function()
        run(current)
    end)

    return current.id, nil
end

--- Changes keys of the document on screen and draws it again, once its new
--- pictures have loaded. Its kind can't change.
---@param id integer The document's id.
---@param patch table Keys of its kind; each replaces the document's.
---@return boolean ok False when that document isn't on screen.
function Document.Update(id, patch)
    local current = Document.current
    if not current or current.id ~= id then return false end

    local given = Util.Copy(current.given)
    for key, value in pairs(patch) do
        if key ~= "kind" then
            given[key] = value
        end
    end

    local read = readDocument(current.owner, given)
    if not read then return false end

    current.given = given
    current.document = read
    current.turn = nil
    local dicts = getDicts(read)
    for dict in pairs(dicts) do
        current.dicts[dict] = true
    end

    -- A document still loading waits for the new pictures and draws them once
    if not current.shown then return true end

    CreateThread(function()
        Bind.WaitForDicts(dicts, Config.loadTimeoutMs)
        if Document.current ~= current or current.document ~= read then return end

        draw(current)
    end)

    return true
end

--- Gets one key of the document on screen, as it was set.
---@param id integer The document's id.
---@param key string kind, side (a held newspaper's side up: "front", "back", or
--- nil while it turns over), or a key of its kind.
---@return any value Nil when that document isn't on screen.
function Document.Get(id, key)
    local current = Document.current
    if not current or current.id ~= id then return nil end
    if key == "kind" then return current.kind end
    if key == "side" then return current.side end
    return Util.Copy(current.given[key])
end

--- Gets the prop the document on screen is drawn on.
---@param id integer The document's id.
---@return integer? object Nil until the player holds it, or when that document
--- isn't on screen.
function Document.GetObject(id)
    local current = Document.current
    if not current or current.id ~= id then return nil end
    return current.object
end

--- Closes the document on screen.
---@param id integer? The document's id; any when nil.
---@param reason string? Why: "script" by default.
---@return boolean closing False when that document isn't on screen.
function Document.Close(id, reason)
    local current = Document.current
    if not current or (id ~= nil and current.id ~= id) then return false end

    current.closeReason = current.closeReason or reason or "script"
    return true
end

--- Closes the document on screen at once, as when the resource stops and no frame
--- follows.
---@param reason string Why it closed.
function Document.CloseNow(reason)
    finish(reason)
end

-- Close a document the player reads when any resource turns the suite's UIs off,
-- and tell the player why
Interrupts.OnDisable = function(text)
    local current = Document.current
    if not current or not current.read then return end

    Document.Close(current.id, "disabled")
    if current.notify then
        Interrupts.Notify(text or Interrupts.GetReasonText("now"), Config.notifyDurationMs)
    end
end
