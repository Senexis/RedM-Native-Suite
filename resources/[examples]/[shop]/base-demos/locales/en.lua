-- The demos' own texts: the Texts & Formats demo's, and the counts other demos
-- show (plural forms). The other demos write their texts in place

return {
    -- The Texts & Formats menu: its title and subtitle come from textKey = "texts"
    texts = {
        title = "TEXTS & FORMATS",
        subtitle = "By Convention",

        -- A row whose label, description and tooltip all come from its textKey
        beans = {
            label = "Canned Beans",
            description = 'Its label, description and tooltip come from textKey = "texts.beans": nothing else is set on the row',
            tooltip = "Three texts, one key",
        },

        -- A row that sets its own tooltip over the one under its textKey
        coffee = {
            label = "Coffee",
            description = "Its textKey gives the label and description, and the row sets its own tooltip, which wins",
            tooltip = "Never shown",
        },

        -- A row whose texts fill their placeholders from textValues
        stock = {
            label = "Stock",
            description = "{count} cans on the shelf: the row gives the count in textValues, and its texts fill their placeholders from it",
            tooltip = "Placeholders from textValues",
        },

        -- A count picked by its plural form, with zero for none
        cans = {
            label = "Plural Forms",
            description = "Select adds a can and Option clears them; the text picks the form for the count",
            count = {
                zero = "No Cans",
                one = "{count} Can",
                other = "{count} Cans",
            },
            tooltip = {
                zero = "Nothing on the shelf",
                one = "{count} can on the shelf",
                other = "{count} cans on the shelf",
            },
            add = "Add",
            clear = "Clear",
        },
    },

    -- Navigation > Open: how often Run a Function ran
    navigation = {
        runs = {
            one = "Ran {count} time",
            other = "Ran {count} times",
        },
    },

    -- Events > Before: what the block row tells a shop that tries to open
    events = {
        blocked = {
            one = "Shops are blocked for {count} more second",
            other = "Shops are blocked for {count} more seconds",
        },
    },

    -- Lists & Data: counts in the Auto Search, Live & Bound and Built Lists demos
    lists = {
        goods = {
            one = "{count} good",
            other = "{count} goods",
        },
        gold = {
            one = "{count} Gold Bar",
            other = "{count} Gold Bars",
        },
        outlaws = {
            zero = "No Outlaws",
            one = "{count} Outlaw",
            other = "{count} Outlaws",
        },
        entry = "Added at {time} of game time.",
        weighs = "{kinds}. Weighs {weight}.",
        refresh = "The builder also runs every {time} while this menu shows, and stops once you leave it.",
        title = "BY HAND ({count})",
        onScreen = "On screen for {time}",
        cooldown = "You can use this again in {time}",
    },

    -- Checks & Results: the Beans row's tooltip
    checks = {
        beans = "{price} a can",

        -- The Crates row: the crate it packs out of how many, and how many it packed
        crate = "{count} of {total}",
        packed = {
            zero = "No crates packed",
            one = "{count} crate packed",
            other = "{count} crates packed",
        },
    },
}
