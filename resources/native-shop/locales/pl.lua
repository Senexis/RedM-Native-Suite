-- Polish texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "Nie udało się otworzyć tego menu.",
        actionFailed = "Coś poszło nie tak.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "Anulowano.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "Wybierz odpowiedź",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "Użyj gotówki",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "Włącz",
        disable = "Wyłącz",
        required = "Wpisz wartość.",
        number = "Wpisz liczbę.",
        integer = "Wpisz liczbę całkowitą.",
        coords = "Wpisz współrzędne jako x, y, z.",
        between = "Wpisz liczbę od {min} do {max}.",
        atLeast = "Wpisz {min} lub więcej.",
        atMost = "Wpisz {max} lub mniej.",
        type = "Wpisz",
        typeOption = "Wpisz nazwę lub numer opcji.",
        noOption = "Żadna opcja nie pasuje do „{text}”.",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "Ta lista wciąż się wczytuje. Jej pozycje pojawią się tutaj, gdy tylko będą gotowe.",
            tooltip = "Proszę czekać",
        },
        empty = {
            label = "Pusto",
            description = "Na razie ta lista jest pusta.",
            tooltip = "Nic do pokazania",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "Szukaj",
        clear = "Wyczyść",
        description = "Wyszukiwanie: {name}. Pokazuje tylko pozycje pasujące do wpisanego tekstu.",
        active = "Wyszukiwanie: {name}. Pokazano pozycje pasujące do „{search}”. Wyczyść wyszukiwanie, aby zobaczyć wszystkie.",
        tooltip = "Wyszukiwanie: {name}",
        items = "pozycje",
        noResults = {
            label = "Brak wyników",
            description = "Wyszukiwanie: {name}. Nic nie pasuje do „{search}”. Wpisz mniej liter lub wyczyść wyszukiwanie.",
            tooltip = "Brak wyników: {name}",
        },
    },

    sort = {
        label = "Sortuj",
        direction = "Kierunek",
        clear = "Wyczyść",
        standard = "Standardowo",
        relevance = "Trafność",
        ascending = "Rosnąco",
        descending = "Malejąco",
        description = "Sortowanie: {name}. Pokazuje pozycje w zwykłej kolejności. Zmień, aby sortować inaczej.",
        relevanceDescription = "Sortowanie: {name}. Najpierw najlepiej pasujące do „{search}”. Zmień, aby sortować inaczej.",
        active = "Sortowanie: {name}. Według: {sort} ({order}). Wyczyść sortowanie, aby je cofnąć.",
        tooltip = "Kolejność: {name}",
    },

    filter = {
        label = "Filtr",
        clear = "Wyczyść",
        description = "Filtr: {name}. Pokazuje wszystkie pozycje. Zmień, aby pokazać tylko część.",
        active = "Filtr: {name}. Pokazuje tylko: {filter}. Wyczyść filtr, aby pokazać wszystko.",
        tooltip = "Filtr: {name}",
        noResults = {
            description = "Filtr: {name}. Nic nie pasuje do: {filter}. Wybierz inny filtr lub go wyczyść.",
            searchDescription = "Filtr: {name}. Nic w: {filter} nie pasuje do „{search}”. Wpisz mniej liter lub wyczyść wyszukiwanie albo filtr.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "Twoje ustawienia menu",
        general = {
            label = "Ogólne",
            description = "Ustawienia wszystkich menu: język, jednostki i sterowanie.",
        },
        resource = {
            description = "Ustawienia menu tego zasobu.",
        },
        source = {
            player = "{value}: twój wybór",
            server = "{value}: ustawienie serwera",
            game = "{value}: z ustawień gry",
        },
        language = {
            label = "Język",
            description = "Język własnych tekstów menu. Teksty gry pozostają w języku gry.",
            game = "{value}: język gry",
            gameLabel = "Język gry",
            gameDescription = "Zgodny z językiem ustawionym w grze.",
            pickDescription = "Wyświetla własne teksty menu w tym języku.",
            names = {
                ja = "Japoński",
                ko = "Koreański",
                ["zh-Hans"] = "Chiński (uproszczony)",
                ["zh-Hant"] = "Chiński (tradycyjny)",
            },
        },
        units = {
            label = "Jednostki",
            description = "Jednostki odległości, prędkości, wagi, temperatury i godziny.",
            default = "Domyślne",
            picked = "Wybrano: {count} z {total}",
            metric = "Metryczne",
            imperial = "Imperialne",
            hours24 = "24-godzinny",
            hours12 = "12-godzinny",
            measurements = {
                label = "Odległości i prędkości",
                description = "Metry, kilometry i km/h albo stopy, mile i mph.",
            },
            weight = {
                label = "Waga",
                description = "Kilogramy lub funty.",
            },
            temperature = {
                label = "Temperatura",
                description = "Stopnie Celsjusza lub Fahrenheita.",
            },
            clock = {
                label = "Zegar",
                description = "Godzina w formacie 24- lub 12-godzinnym.",
            },
        },
        holdToClose = {
            label = "Przytrzymaj, aby zamknąć",
            description = "Przytrzymanie Wstecz zamyka całe menu z dowolnego miejsca. Niektóre menu to wyłączają. Nawet wyłączone działa tam, gdzie Wstecz jest niedostępne.",
        },
    },
}
