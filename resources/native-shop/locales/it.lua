-- Italian texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "Impossibile aprire questo menu.",
        actionFailed = "Si è verificato un errore.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "Annullato.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "Scegli una risposta",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "Usa contanti",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "Attiva",
        disable = "Disattiva",
        required = "Inserisci un valore.",
        number = "Inserisci un numero.",
        integer = "Inserisci un numero intero.",
        coords = "Inserisci le coordinate come x, y, z.",
        between = "Inserisci un numero da {min} a {max}.",
        atLeast = "Inserisci {min} o più.",
        atMost = "Inserisci {max} o meno.",
        type = "Digita",
        typeOption = "Digita il nome o il numero di un'opzione.",
        noOption = 'Nessuna opzione corrisponde a "{text}".',
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "Questo elenco è ancora in caricamento. Le sue voci appariranno qui appena saranno pronte.",
            tooltip = "Attendi",
        },
        empty = {
            label = "Vuoto",
            description = "Al momento questo elenco è vuoto.",
            tooltip = "Niente da mostrare",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "Cerca",
        clear = "Cancella",
        description = "Filtra l'elenco di {name}: mostra solo ciò che corrisponde al testo inserito.",
        active = "Elenco di {name} filtrato per «{search}». Cancella la ricerca per vederlo tutto.",
        tooltip = "Cerca nell'elenco di {name}",
        items = "elementi",
        noResults = {
            label = "Nessun risultato",
            description = "Nulla nell'elenco di {name} corrisponde a «{search}». Prova con meno lettere o cancella la ricerca.",
            tooltip = "Nessuna corrispondenza nell'elenco di {name}",
        },
    },

    sort = {
        label = "Ordina",
        direction = "Direzione",
        clear = "Cancella",
        standard = "Standard",
        relevance = "Pertinenza",
        ascending = "Crescente",
        descending = "Decrescente",
        description = "Mostra l'elenco di {name} nel solito ordine. Cambialo per ordinarlo in altro modo.",
        relevanceDescription = "Mostra prima i risultati migliori per «{search}». Cambialo per ordinare l'elenco di {name} in altro modo.",
        active = "Elenco di {name} ordinato per {sort} ({order}). Cancella l'ordinamento per annullarlo.",
        tooltip = "Scegli l'ordine dell'elenco di {name}",
    },

    filter = {
        label = "Filtro",
        clear = "Cancella",
        description = "Mostra tutto l'elenco di {name}. Cambialo per mostrarne solo una parte.",
        active = "Mostra solo: {filter}. Cancella il filtro per mostrare tutto l'elenco di {name}.",
        tooltip = "Scegli cosa mostrare nell'elenco di {name}",
        noResults = {
            description = "Nulla nell'elenco di {name} rientra in {filter}. Scegli un altro filtro o cancellalo.",
            searchDescription = "Nulla nell'elenco di {name} con {filter} corrisponde a «{search}». Prova con meno lettere o cancella la ricerca o il filtro.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "Le tue preferenze dei menu",
        general = {
            label = "Generale",
            description = "Le impostazioni di tutti i menu: lingua, unità e comandi.",
        },
        resource = {
            description = "Le impostazioni dei menu di questa risorsa.",
        },
        source = {
            player = "{value}, scelta tua",
            server = "{value}, impostazione del server",
            game = "{value}, dalle impostazioni di gioco",
        },
        language = {
            label = "Lingua",
            description = "La lingua dei testi propri dei menu. I testi del gioco restano nella lingua del gioco.",
            game = "{value}, la lingua del gioco",
            gameLabel = "Lingua del gioco",
            gameDescription = "Segue la lingua impostata nel gioco.",
            pickDescription = "Mostra i testi propri dei menu in questa lingua.",
            names = {
                ja = "Giapponese",
                ko = "Coreano",
                ["zh-Hans"] = "Cinese (semplificato)",
                ["zh-Hant"] = "Cinese (tradizionale)",
            },
        },
        units = {
            label = "Unità",
            description = "Le unità di distanze, velocità, pesi, temperature e dell'ora.",
            default = "Predefinito",
            picked = "{count} di {total} scelte",
            metric = "Metrico",
            imperial = "Imperiale",
            hours24 = "24 ore",
            hours12 = "12 ore",
            measurements = {
                label = "Distanze & velocità",
                description = "Metri, chilometri e km/h, oppure piedi, miglia e mph.",
            },
            weight = {
                label = "Peso",
                description = "Chilogrammi o libbre.",
            },
            temperature = {
                label = "Temperatura",
                description = "Gradi Celsius o Fahrenheit.",
            },
            clock = {
                label = "Orologio",
                description = "L'ora nel formato 24 ore o 12 ore.",
            },
        },
        holdToClose = {
            label = "Tieni premuto per chiudere",
            description = "Tenere premuto Indietro chiude tutto il menu da qualsiasi punto. Alcuni menu lo disattivano. Anche se disattivato, funziona dove Indietro non è disponibile.",
        },
    },
}
