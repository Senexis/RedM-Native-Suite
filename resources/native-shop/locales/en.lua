-- The core's own texts in English, the language every other file falls back to

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "This menu could not be opened.",
        actionFailed = "Something went wrong.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "Canceled.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "Choose an answer",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "Use Cash",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "Enable",
        disable = "Disable",
        required = "Enter a value.",
        number = "Enter a number.",
        integer = "Enter a whole number.",
        coords = "Enter coordinates as x, y, z.",
        between = "Enter a number from {min} to {max}.",
        atLeast = "Enter {min} or more.",
        atMost = "Enter {max} or less.",
        type = "Type",
        typeOption = "Type an option's name or its number.",
        noOption = "No option matches “{text}”.",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "This list is still loading. Its rows show here as soon as they are ready.",
            tooltip = "Please wait",
        },
        empty = {
            label = "Empty",
            description = "There is nothing in this list right now.",
            tooltip = "Nothing to show",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "Search",
        clear = "Clear",
        description = "Shows only the {name} that match the text you type.",
        active = "Showing the {name} that match “{search}”. Clear the search to show them all.",
        tooltip = "Type to find {name}",
        items = "items",
        noResults = {
            label = "No Results",
            description = "No {name} match “{search}”. Try fewer letters, or clear the search.",
            tooltip = "No matching {name}",
        },
    },

    -- The sort a menu can have: its Sort row, which steps through what the rows can be
    -- sorted by, with Standard (or Relevance while searching) first; name is what the
    -- menu sorts, sort the chosen choice and order its direction
    sort = {
        label = "Sort",
        direction = "Direction",
        clear = "Clear",
        standard = "Standard",
        relevance = "Relevance",
        ascending = "Ascending",
        descending = "Descending",
        description = "Lists the {name} in their usual order. Change it to sort them by something else.",
        relevanceDescription = "Lists the best matches for “{search}” first. Change it to sort the {name} by something else.",
        active = "Lists the {name} by {sort} ({order}). Clear the sort to undo it.",
        tooltip = "Choose the order of the {name}",
    },

    -- The filter a menu can have: its Filter row, which steps through which rows to
    -- show, with All (the game's own text) first; name is what the menu filters,
    -- filter the chosen choice and search what the player typed
    filter = {
        label = "Filter",
        clear = "Clear",
        description = "Shows all the {name}. Change it to show only some of them.",
        active = "Showing only {filter}. Clear the filter to show all the {name}.",
        tooltip = "Choose which {name} to show",
        noResults = {
            description = "No {name} show under {filter}. Choose another filter, or clear it.",
            searchDescription = "No {name} under {filter} match “{search}”. Try fewer letters, or clear the search or the filter.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "Your Menu Preferences",
        general = {
            label = "General",
            description = "The settings of every menu: language, units and controls.",
        },
        resource = {
            description = "The settings of this resource's own menus.",
        },
        source = {
            player = "{value}, your pick",
            server = "{value}, the server's setting",
            game = "{value}, from your game settings",
        },
        language = {
            label = "Language",
            description = "The language the menus' own texts show in. The game's own texts stay in the game's language.",
            game = "{value}, the game's language",
            gameLabel = "Game Language",
            gameDescription = "Follows the language the game is set to.",
            pickDescription = "Shows the menus' own texts in this language.",
            -- The Japanese, Korean and Chinese names, in Latin letters: the game's font
            -- has no letters for them unless the game itself is in one of those
            -- languages (the Japanese, Korean and Chinese files leave them out, so
            -- they read in English)
            names = {
                ja = "Japanese",
                ko = "Korean",
                ["zh-Hans"] = "Chinese (Simplified)",
                ["zh-Hant"] = "Chinese (Traditional)",
            },
        },
        units = {
            label = "Units",
            description = "The units of distances, speeds, weights, temperatures and the time of day.",
            default = "Default",
            picked = "{count} of {total} picked",
            metric = "Metric",
            imperial = "Imperial",
            hours24 = "24-Hour",
            hours12 = "12-Hour",
            measurements = {
                label = "Distances & Speeds",
                description = "Meters, kilometers and kph, or feet, miles and mph.",
            },
            weight = {
                label = "Weight",
                description = "Kilograms or pounds.",
            },
            temperature = {
                label = "Temperature",
                description = "Degrees Celsius or Fahrenheit.",
            },
            clock = {
                label = "Clock",
                description = "The time of day on the 24-hour or the 12-hour clock.",
            },
        },
        holdToClose = {
            label = "Hold to Close",
            description = "Holding Back closes the whole menu from anywhere. Some menus turn it off. Even when off, it works where Back can't be used.",
        },
    },
}
