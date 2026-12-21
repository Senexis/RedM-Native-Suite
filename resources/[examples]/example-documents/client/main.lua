-- The documents example: /documents_example puts the journal in the player's
-- hands, open on the gang's take page with the bank debt page on its toggle, and
-- /documents_example newspaper [paper] [edition] a newspaper. /documents_example
-- pages lays three pages to turn. /documents_example takes and editions change the
-- open document through its handle every few seconds, and /documents_example prop
-- has the player hold the newspaper without reading it: Back does nothing and it
-- goes after a while. /documents_example poster [kind] spawns a wanted poster prop
-- in front of the player, draws each kind of poster on it in turn (or the one
-- named) and deletes the prop. /documents_example read holds a newspaper the
-- player can flip and read: Read opens the translation overlay on the articles of
-- the side up, paged with Previous and Next Article. Back puts a document away.
-- Only the public APIs are used: NativeDocuments from
-- @native-documents/client/api.lua and NativeTranslate from
-- @native-translate/client/api.lua

-- The gang take page as the story's journal writes it: each row's label (the
-- job's name and share, drawn in) and the gang's savings so far, in the game's
-- order and amounts. The first row is the camp's opening line, with no total
local TAKES <const> = {
    { label = "journal_gt_winter_4" },
    { label = "journal_gt_home_rob", total = 150 },
    { label = "journal_gt_odriscoll_2", total = 450 },
    { label = "journal_gt_mudtown_3b", total = 1200 },
    { label = "journal_gt_utopia_2", total = 1800 },
    { label = "journal_gt_braithwaites_1", total = 2800 },
    { label = "journal_gt_braithwaites_2", total = 3225 },
    { label = "journal_gt_grays_2", total = 3575 },
    { label = "journal_gt_coach_rob_rsc", total = 3950 },
    { label = "journal_gt_cornwall_1", total = 4400 },
    { label = "journal_gt_mob_2", total = 4625 },
    { label = "journal_gt_industry_3", total = 7625 },
}

-- The sketches on the right page: pictures by their texture (each its own
-- dictionary) and place on the sheet
local BADGER <const> = {
    { texture = "journal_animal_badger_jn", top = 120, left = 820, width = 520, height = 380 },
    { texture = "journal_animal_badger_ar", top = 540, left = 820, width = 520, height = 360 },
}
local ARMADILLO <const> = {
    { texture = "journal_animal_armadillo_jn", top = 160, left = 100, width = 520, height = 380 },
    { texture = "journal_animal_badger_ar", top = 160, left = 860, width = 480, height = 360 },
}

-- The take spread: the take page with its key icon on the left, the badger on
-- the right
local TAKE_SHEET <const> = { images = BADGER, takes = TAKES, takesIcon = true }

-- The bank debt spread: the epilogue's debt ledger on the left page
local DEBT_SHEET <const> = {
    images = BADGER,
    debt = { body = "journal_beechers_debt_a_4", page = "left" },
}

-- The journal: the take spread, its toggle showing the debt spread as the game's
-- "Show Bank Debt" does, and the armadillo spread on the bottom sheet
local JOURNAL <const> = {
    kind = "journal",
    top = TAKE_SHEET,
    bottom = { images = ARMADILLO },
    toggle = { sheet = DEBT_SHEET, prompt = "debt" },
}

-- The journal /documents_example pages lays: three spreads the player turns
-- through, opening on the first
local PAGED_JOURNAL <const> = {
    kind = "journal",
    pages = { TAKE_SHEET, DEBT_SHEET, { images = ARMADILLO } },
}

-- The gang take row /documents_example takes prints
local PRINTED_TAKE <const> = 2

-- The newspaper's sample: The New Hanover Gazette's first edition, two dynamic
-- articles and a fishing article
local NEWSPAPER <const> = {
    kind = "newspaper",
    paper = "nh",
    edition = 1,
    articles = { "D_RBRAN", "D_CACR01" },
    fishing = "FISHING_PERCH",
}

-- The articles /documents_example read shows in the translation overlay, by the
-- side of the paper up: the front's two dynamic articles and its fishing column,
-- and the back's notices
local READ_ARTICLES <const> = {
    front = {
        {
            heading = "BANK ROBBED IN BROAD DAYLIGHT",
            subheadings = { "Masked Men Flee Toward the Heartlands" },
            body = {
                "Three masked riders held up the bank on Tuesday morning and made off with the contents of its safe.",
                "The sheriff has formed a posse and asks any citizen who saw the men to come forward.",
            },
        },
        {
            heading = "COACH ROBBED ON THE ROAD NORTH",
            subheadings = { "Passengers Unharmed" },
            body = {
                "A stagecoach bound for the north was stopped by armed men, who took the strongbox and the mail.",
            },
        },
        {
            heading = "ON FISHING: THE PERCH",
            body = {
                "Small, easy to catch and tasty, the perch rewards any angler with a worm and a little patience.",
            },
        },
    },
    back = {
        {
            heading = "NOTICES",
            subheadings = { "Horses, Tack and Feed" },
            body = {
                "A fine Morgan mare for sale, gentle and sound. Ask at the livery.",
                "Wanted: a hand for the spring drive. Fair wages paid.",
            },
        },
    },
}

-- The wanted posters /documents_example poster draws, in order: each fills every
-- text the kind has. The chain gang poster is verified in game, the rest are
-- not; a Text field's plain string goes through a label made with AddTextEntry
local POSTERS <const> = {
    {
        kind = "chaingang",
        header = "WANTED",
        headline = { "ARTHUR MORGAN", "FOR ESCAPING A CHAIN GANG" },
        footer = {
            "REWARD $500",
            "Last seen near Valentine",
            "Armed and dangerous",
            "Inquire at the sheriff's office",
        },
        suspect = "wanted_arthur_morgan",
    },
    {
        kind = "deadoralive",
        header = { "WANTED", "DEAD OR ALIVE" },
        headline = { "DUTCH VAN DER LINDE", "FOR ROBBERY AND MURDER" },
        footer = { "REWARD", "Inquire at the sheriff's office", "$1000" },
    },
    {
        kind = "capture",
        header = "WANTED",
        headline = { "JOHN MARSTON", "FOR ROBBERY" },
        footer = {
            "$300",
            "Taken alive",
            "Armed and dangerous",
            "Inquire at the sheriff's office",
        },
    },
    {
        kind = "lightning",
        header = "WANTED",
        headline = { "THE RIDE THE LIGHTNING GANG", "FOR ROBBERY" },
        footer = {
            "REWARD $200",
            "Last seen near Blackwater",
            "Armed",
            "Inquire at the sheriff's office",
        },
    },
    {
        kind = "blueprints",
        header = "NOTICE",
        headline = { "THE MARSTON BUILDING PLAN", "FOR THE NEW BANK" },
        footer = { "REWARD $100", "Seen in Blackwater", "Unguarded", "Inquire at the bank" },
    },
    {
        kind = "general",
        header = "NOTICE",
        headline = { "SWEEP THE STREETS", "BY ORDER OF THE TOWN" },
        footer = { "REWARD $50", "Inquire at the town hall" },
    },
}

-- The poster prop, how far in front of the player it stands, how long each poster
-- shows in ms, how long the model may take to load in ms, and how often that is
-- checked in ms
local POSTER_MODEL <const> = `p_cs_wantedalive01x`
local POSTER_DISTANCE <const> = 1.5
local POSTER_FOR_MS <const> = 8000
local POSTER_LOAD_MS <const> = 5000
local POSTER_POLL_MS <const> = 50

-- How often /documents_example takes and editions change the document, in ms,
-- what each change adds to the gang take totals, and the editions there are
local CHANGE_EVERY_MS <const> = 2000

-- How often /documents_example pages looks at the page the journal is open on,
-- in ms
local PAGE_CHECK_MS <const> = 250
local TAKE_STEP <const> = 125
local EDITIONS <const> = 14

-- How long /documents_example prop leaves the newspaper in the player's hands,
-- in ms
local PROP_FOR_MS <const> = 10000

--- Opens a document in the player's hands, printing why it closed or didn't open.
---@param name string The sample's name, for the console.
---@param document table The document.
---@param read boolean? False to hold it without Back and interrupts.
---@return table|false document The document's handle.
local function open(name, document, read)
    local opened, failure = NativeDocuments.Open(document, {
        read = read,
        onClose = function(event)
            print(("[ExampleDocuments] The %s closed: %s"):format(name, event.reason))
        end,
    })
    if not opened then
        print(("[ExampleDocuments] The %s did not open: %s"):format(name, tostring(failure)))
    end

    return opened
end

--- Adds to every gang take total of the journal's top sheet every few seconds,
--- while it is open.
---@param opened table The journal's handle.
local function raiseTakes(opened)
    CreateThread(function()
        while true do
            Wait(CHANGE_EVERY_MS)
            if not opened:IsOpen() then return end

            local top = opened:GetTop()
            for _, take in pairs(top.takes) do
                if take.total then
                    take.total = take.total + TAKE_STEP
                end
            end

            opened:SetTop(top)
            print(("[ExampleDocuments] The savings after the second job are now %d"):format(opened:GetTop().takes[PRINTED_TAKE].total))
        end
    end)
end

--- Prints the page the paged journal is open on whenever the player turns it.
---@param opened table The journal's handle.
local function followPages(opened)
    CreateThread(function()
        local page = opened:GetPage()
        while opened:IsOpen() do
            Wait(PAGE_CHECK_MS)
            local now = opened:GetPage()
            if now and now ~= page then
                page = now
                print(("[ExampleDocuments] The journal is open on page %d"):format(page))
            end
        end
    end)
end

--- Turns the newspaper to its next edition every few seconds, up to the last.
---@param opened table The newspaper's handle.
local function turnEditions(opened)
    CreateThread(function()
        for edition = 2, EDITIONS do
            Wait(CHANGE_EVERY_MS)
            if not opened:IsOpen() then return end

            opened:SetEdition(edition)
            print(("[ExampleDocuments] The newspaper is now edition %d"):format(opened:GetEdition()))
        end
    end)
end

--- Opens the translation overlay on the articles of the newspaper's side up.
--- The overlay is ours to close with the paper: the game's reader goes when the
--- paper does.
---@param event table The Read prompt's event: side.
---@param paper table The paper's state: closed, page.
local function readArticles(event, paper)
    -- The paper put away before the overlay opened would leave it up on its own
    if paper.closed then return end

    local page, reason = NativeTranslate.Open({
        layout = "newspaper",
        articles = READ_ARTICLES[event.side],
    }, {
        onClose = function(closed)
            print(("[ExampleDocuments] The articles closed: %s"):format(closed.reason))
        end,
    })
    if page then
        paper.page = page
        print(("[ExampleDocuments] Reading the %s of the newspaper"):format(event.side))
    else
        print(("[ExampleDocuments] The articles did not open: %s"):format(tostring(reason)))
    end
end

--- Holds a newspaper the player can flip over and read: Read opens the
--- translation overlay on the articles of the side up, and closing it returns to
--- the paper.
local function readNewspaper()
    local paper = { closed = false }
    local opened, failure = NativeDocuments.Open({
        kind = "newspaper",
        paper = NEWSPAPER.paper,
        edition = NEWSPAPER.edition,
        articles = NEWSPAPER.articles,
        fishing = NEWSPAPER.fishing,
        flip = true,
    }, {
        onRead = function(event)
            readArticles(event, paper)
        end,
        onClose = function(event)
            paper.closed = true
            if paper.page and paper.page:IsOpen() then
                paper.page:Close()
            end

            print(("[ExampleDocuments] The newspaper closed: %s"):format(event.reason))
        end,
    })
    if not opened then
        print(("[ExampleDocuments] The newspaper did not open: %s"):format(tostring(failure)))
    end
end

--- Gets the newspaper /documents_example newspaper names: the sample's, with the
--- paper and edition given.
---@param paper string? The paper.
---@param edition string? The edition's number.
---@return table newspaper
local function getNewspaper(paper, edition)
    return {
        kind = "newspaper",
        paper = paper or NEWSPAPER.paper,
        edition = math.tointeger(tonumber(edition)) or NEWSPAPER.edition,
        articles = NEWSPAPER.articles,
        fishing = NEWSPAPER.fishing,
    }
end

-- The poster prop on show, deleted when the resource stops
local posterProp = nil

AddEventHandler("onResourceStop", function(resource)
    if resource == GetCurrentResourceName() and posterProp then
        DeleteEntity(posterProp)
        posterProp = nil
    end
end)

--- Makes the poster prop in front of the player, facing them.
---@return integer? prop Nil when its model did not load.
local function makePosterProp()
    RequestModel(POSTER_MODEL, false)
    local waited = 0
    while not HasModelLoaded(POSTER_MODEL) do
        if waited >= POSTER_LOAD_MS then return nil end

        Wait(POSTER_POLL_MS)
        waited = waited + POSTER_POLL_MS
    end

    local ped = PlayerPedId()
    local coords = GetOffsetFromEntityInWorldCoords(ped, 0.0, POSTER_DISTANCE, 0.0)
    local prop = CreateObject(POSTER_MODEL, coords.x, coords.y, coords.z, false, false, false, false, true)
    SetEntityHeading(prop, GetEntityHeading(ped) + 180.0)
    FreezeEntityPosition(prop, true)
    posterProp = prop
    return prop
end

--- Gets the document a poster sample draws.
---@param poster table The sample.
---@return table document
local function getPoster(poster)
    return {
        kind = "poster",
        poster = poster.kind,
        header = poster.header,
        headline = poster.headline,
        footer = poster.footer,
        suspect = poster.suspect or false,
    }
end

--- Draws the wanted posters on a prop in front of the player, each one for a
--- while through the document's handle, then deletes the prop.
---@param kind string? The one poster to draw; every kind in turn when nil.
local function showPosters(kind)
    local posters = {}
    for _, poster in ipairs(POSTERS) do
        if kind == nil or poster.kind == kind then
            posters[#posters + 1] = poster
        end
    end

    if #posters == 0 then
        print("/documents_example poster [chaingang, deadoralive, capture, lightning, blueprints, general]")
        return
    end

    CreateThread(function()
        local prop = makePosterProp()
        if not prop then
            print("[ExampleDocuments] The poster prop did not load")
            return
        end

        local opened, failure = NativeDocuments.Open(getPoster(posters[1]), {
            entity = prop,
            onClose = function(event)
                print(("[ExampleDocuments] The poster closed: %s"):format(event.reason))
            end,
        })
        if not opened then
            print(("[ExampleDocuments] The poster did not open: %s"):format(tostring(failure)))
        end

        for index = 1, opened and #posters or 0 do
            if index > 1 then
                opened:Update(getPoster(posters[index]))
            end

            print(("[ExampleDocuments] The %s poster is on the prop"):format(posters[index].kind))
            Wait(POSTER_FOR_MS)
            if not opened:IsOpen() then
                break
            end
        end

        if opened then
            opened:Close()
        end
        DeleteEntity(prop)
        posterProp = nil
        SetModelAsNoLongerNeeded(POSTER_MODEL)
    end)
end

RegisterCommand("documents_example", function(_, arguments)
    local name = arguments[1] or "journal"
    if name == "journal" then
        open(name, JOURNAL)
    elseif name == "newspaper" then
        open(name, getNewspaper(arguments[2], arguments[3]))
    elseif name == "pages" then
        local opened = open("journal", PAGED_JOURNAL)
        if opened then
            followPages(opened)
        end
    elseif name == "takes" then
        local opened = open("journal", JOURNAL)
        if opened then
            raiseTakes(opened)
        end
    elseif name == "editions" then
        local opened = open("newspaper", NEWSPAPER)
        if opened then
            turnEditions(opened)
        end
    elseif name == "read" then
        readNewspaper()
    elseif name == "poster" then
        showPosters(arguments[2])
    elseif name == "prop" then
        local opened = open("newspaper", NEWSPAPER, false)
        if opened then
            CreateThread(function()
                Wait(PROP_FOR_MS)
                opened:Close()
            end)
        end
    else
        print("/documents_example [journal, newspaper [paper] [edition], pages, takes, editions, prop, read, poster [kind]]")
    end
end, false)
