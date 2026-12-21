-- German texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "Dieses Menü konnte nicht geöffnet werden.",
        actionFailed = "Etwas ist schiefgelaufen.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "Abgebrochen.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "Wähle eine Antwort",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "Bargeld verwenden",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "Aktivieren",
        disable = "Deaktivieren",
        required = "Gib einen Wert ein.",
        number = "Gib eine Zahl ein.",
        integer = "Gib eine ganze Zahl ein.",
        coords = "Gib Koordinaten als x, y, z ein.",
        between = "Gib eine Zahl von {min} bis {max} ein.",
        atLeast = "Gib {min} oder mehr ein.",
        atMost = "Gib {max} oder weniger ein.",
        type = "Eingeben",
        typeOption = "Gib den Namen oder die Nummer einer Option ein.",
        noOption = "Keine Option passt zu „{text}“.",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "Diese Liste wird noch geladen. Ihre Einträge erscheinen hier, sobald sie bereit sind.",
            tooltip = "Bitte warten",
        },
        empty = {
            label = "Leer",
            description = "Diese Liste ist gerade leer.",
            tooltip = "Nichts anzuzeigen",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "Suche",
        clear = "Leeren",
        description = "Zeigt nur die {name}, die zum eingegebenen Text passen.",
        active = "Es werden die {name} gezeigt, die zu „{search}“ passen. Leere die Suche, um alle zu zeigen.",
        tooltip = "Tippe, um {name} zu finden",
        items = "Einträge",
        noResults = {
            label = "Keine Treffer",
            description = "Keine {name} passen zu „{search}“. Versuche weniger Buchstaben oder leere die Suche.",
            tooltip = "Keine passenden {name}",
        },
    },

    sort = {
        label = "Sortieren",
        direction = "Richtung",
        clear = "Leeren",
        standard = "Standard",
        relevance = "Relevanz",
        ascending = "Aufsteigend",
        descending = "Absteigend",
        description = "Zeigt die {name} in ihrer üblichen Reihenfolge. Ändere sie, um nach etwas anderem zu sortieren.",
        relevanceDescription = "Zeigt die besten Treffer für „{search}“ zuerst. Ändere es, um die {name} nach etwas anderem zu sortieren.",
        active = "Zeigt die {name} nach {sort} ({order}). Leere die Sortierung, um sie aufzuheben.",
        tooltip = "Wähle die Reihenfolge der {name}",
    },

    filter = {
        label = "Filter",
        clear = "Leeren",
        description = "Zeigt alle {name}. Ändere es, um nur einige davon zu zeigen.",
        active = "Zeigt nur {filter}. Leere den Filter, um alle {name} zu zeigen.",
        tooltip = "Wähle, welche {name} gezeigt werden",
        noResults = {
            description = "Unter {filter} gibt es keine {name}. Wähle einen anderen Filter oder leere ihn.",
            searchDescription = "Keine {name} unter {filter} passen zu „{search}“. Versuche weniger Buchstaben oder leere die Suche oder den Filter.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "Deine Menüeinstellungen",
        general = {
            label = "Allgemein",
            description = "Die Einstellungen aller Menüs: Sprache, Einheiten und Steuerung.",
        },
        resource = {
            description = "Die Einstellungen der Menüs dieser Ressource.",
        },
        source = {
            player = "{value}, deine Wahl",
            server = "{value}, Servereinstellung",
            game = "{value}, aus deinen Spieleinstellungen",
        },
        language = {
            label = "Sprache",
            description = "Die Sprache der eigenen Texte der Menüs. Die Texte des Spiels bleiben in der Sprache des Spiels.",
            game = "{value}, die Sprache des Spiels",
            gameLabel = "Spielsprache",
            gameDescription = "Folgt der im Spiel eingestellten Sprache.",
            pickDescription = "Zeigt die eigenen Texte der Menüs in dieser Sprache.",
            names = {
                ja = "Japanisch",
                ko = "Koreanisch",
                ["zh-Hans"] = "Chinesisch (vereinfacht)",
                ["zh-Hant"] = "Chinesisch (traditionell)",
            },
        },
        units = {
            label = "Einheiten",
            description = "Die Einheiten von Entfernungen, Geschwindigkeiten, Gewichten, Temperaturen und der Uhrzeit.",
            default = "Standard",
            picked = "{count} von {total} gewählt",
            metric = "Metrisch",
            imperial = "Imperial",
            hours24 = "24 Stunden",
            hours12 = "12 Stunden",
            measurements = {
                label = "Entfernungen & Geschwindigkeiten",
                description = "Meter, Kilometer und km/h, oder Fuß, Meilen und mph.",
            },
            weight = {
                label = "Gewicht",
                description = "Kilogramm oder Pfund.",
            },
            temperature = {
                label = "Temperatur",
                description = "Grad Celsius oder Fahrenheit.",
            },
            clock = {
                label = "Uhr",
                description = "Die Uhrzeit im 24- oder 12-Stunden-Format.",
            },
        },
        holdToClose = {
            label = "Zum Schließen halten",
            description = "Zurück halten schließt das ganze Menü von überall. Manche Menüs schalten das ab. Auch wenn es aus ist, wirkt es dort, wo Zurück nicht geht.",
        },
    },
}
