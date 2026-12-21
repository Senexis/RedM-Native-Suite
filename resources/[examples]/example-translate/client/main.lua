-- The translation overlay example: /translate_example opens a letter in the game's
-- translation overlay, and /translate_example catalog, journal or newspaper
-- opens the same overlay's other page layouts; /translate_example update opens the
-- letter and changes it while it is open. /translate_example minigame [deck] opens
-- the poker hands with a card set from 1 to 9 (or a texture dictionary's name),
-- and /translate_example decks shows every card set in turn. Back closes it. Only
-- the public API is used: NativeTranslate from
-- @native-translate/client/api.lua

-- The pages, by the name the command takes
local PAGES <const> = {
    -- The generic page: a heading, body rows, a centered sign-off and a struck-through
    -- line
    letter = {
        layout = "generic",
        rows = {
            { text = "A Letter From Home", style = "header" },
            "Dear Arthur,",
            false,
            "The farm is doing well, and the new calf is strong. Your mother asks after you every Sunday.",
            { text = "Come home before winter.", strike = "Come home soon." },
            false,
            { text = "Your brother, John", style = "center" },
        },
    },

    -- The catalog's page: brand, name and price, each with its divider, then the text
    catalog = {
        layout = "catalog",
        rows = {
            { text = "Bailey's", style = "subHeader" },
            { text = "Canned Beans", style = "header", divider = true },
            { text = "$0.75", style = "subHeader", divider = true },
            "A hearty tin of beans in sauce.",
            "Restores a little health and stamina.",
        },
    },

    -- The journal's page
    journal = {
        layout = "journal",
        rows = {
            { text = "Tuesday", style = "header", divider = true },
            "Rode into Valentine at dawn. The town is mud and noise, but the coffee was hot.",
            "Met a man at the saloon who swore he knew where the old mine was.",
        },
    },

    -- The newspaper's page: a heading, sub-headings and paragraphs
    newspaper = {
        layout = "newspaper",
        heading = "THE NEW HANOVER GAZETTE",
        subheadings = { "Bank Robbed in Broad Daylight" },
        body = {
            "Outlaws struck the Valentine bank at noon on Tuesday, leaving with the contents of the vault.",
            "The sheriff asks anyone with word of the gang to come forward.",
            { text = "Continued on page two.", style = "center" },
        },
    },

    -- The poker hands: the game's own text and cards, drawn from a card set
    minigame = {
        layout = "minigame",
        deck = 1,
    },
}

-- The rows the letter changes to in /translate_example update
local LATER_ROWS <const> = {
    { text = "A Letter From Home", style = "header" },
    "Dear Arthur,",
    false,
    "The calf took sick last night. Come quick.",
    false,
    { text = "Your brother, John", style = "center" },
}

-- How long the letter shows before it changes, in ms
local UPDATE_AFTER_MS <const> = 3000

-- The game's card sets, and how long each shows in /translate_example decks, in ms
local DECKS <const> = 9
local DECK_EVERY_MS <const> = 2000

RegisterCommand("translate_example", function(_, arguments)
    local name = arguments[1] or "letter"
    local update = name == "update"
    if update then
        name = "letter"
    end

    local decks = name == "decks"
    if decks then
        name = "minigame"
    end

    local page = PAGES[name]
    if not page then
        print("/translate_example [letter, catalog, journal, newspaper, update, minigame [deck], decks]")
        return
    end

    -- The minigame page takes a card set by number or a texture dictionary by name
    if name == "minigame" and arguments[2] then
        page = {
            layout = "minigame",
            deck = math.tointeger(tonumber(arguments[2])) or arguments[2],
        }
    end

    local opened, failure = NativeTranslate.Open(page, {
        onClose = function(event)
            print(("[ExampleTranslate] The %s closed: %s"):format(name, event.reason))
        end,
    })
    if not opened then
        print(("[ExampleTranslate] The %s did not open: %s"):format(name, tostring(failure)))
        return
    end

    if update then
        CreateThread(function()
            Wait(UPDATE_AFTER_MS)
            if opened:IsOpen() then
                opened:SetRows(LATER_ROWS)
                print(("[ExampleTranslate] The letter changed, now %d rows"):format(#opened:GetRows()))
            end
        end)
    end

    if decks then
        CreateThread(function()
            for deck = 2, DECKS do
                Wait(DECK_EVERY_MS)
                if not opened:IsOpen() then return end

                opened:SetDeck(deck)
                print(("[ExampleTranslate] The cards are now card set %d"):format(opened:GetDeck()))
            end
        end)
    end
end, false)
