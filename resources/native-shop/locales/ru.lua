-- Russian texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "Не удалось открыть это меню.",
        actionFailed = "Что-то пошло не так.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "Отменено.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "Выберите ответ",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "Использовать наличные",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "Включить",
        disable = "Выключить",
        required = "Введите значение.",
        number = "Введите число.",
        integer = "Введите целое число.",
        coords = "Введите координаты в виде x, y, z.",
        between = "Введите число от {min} до {max}.",
        atLeast = "Введите {min} или больше.",
        atMost = "Введите {max} или меньше.",
        type = "Ввести",
        typeOption = "Введите название или номер варианта.",
        noOption = "Нет варианта, подходящего под «{text}».",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "Этот список ещё загружается. Его строки появятся здесь, как только будут готовы.",
            tooltip = "Подождите",
        },
        empty = {
            label = "Пусто",
            description = "Сейчас в этом списке ничего нет.",
            tooltip = "Нечего показать",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "Поиск",
        clear = "Сбросить",
        description = "Поиск: {name}. Показывается только то, что совпадает с введенным текстом.",
        active = "Поиск: {name}. Показано то, что совпадает с «{search}». Сбросьте поиск, чтобы увидеть все.",
        tooltip = "Поиск: {name}",
        items = "элементы",
        noResults = {
            label = "Нет результатов",
            description = "Поиск: {name}. Ничего не совпадает с «{search}». Введите меньше букв или сбросьте поиск.",
            tooltip = "Нет результатов: {name}",
        },
    },

    sort = {
        label = "Сортировка",
        direction = "Порядок",
        clear = "Сбросить",
        standard = "Стандарт",
        relevance = "Релевантность",
        ascending = "По возрастанию",
        descending = "По убыванию",
        description = "Сортировка: {name}. Обычный порядок. Измените, чтобы сортировать иначе.",
        relevanceDescription = "Сортировка: {name}. Сначала лучшие совпадения с «{search}». Измените, чтобы сортировать иначе.",
        active = "Сортировка: {name}. По: {sort} ({order}). Сбросьте сортировку, чтобы отменить ее.",
        tooltip = "Порядок: {name}",
    },

    filter = {
        label = "Фильтр",
        clear = "Сбросить",
        description = "Фильтр: {name}. Показывается всё. Измените, чтобы показать только часть.",
        active = "Фильтр: {name}. Показывается только: {filter}. Сбросьте фильтр, чтобы показать всё.",
        tooltip = "Фильтр: {name}",
        noResults = {
            description = "Фильтр: {name}. Ничего не подходит под: {filter}. Выберите другой фильтр или сбросьте его.",
            searchDescription = "Фильтр: {name}. В «{filter}» ничего не совпадает с «{search}». Введите меньше букв или сбросьте поиск или фильтр.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "Ваши настройки меню",
        general = {
            label = "Общие",
            description = "Настройки всех меню: язык, единицы и управление.",
        },
        resource = {
            description = "Настройки меню этого ресурса.",
        },
        source = {
            player = "{value}: ваш выбор",
            server = "{value}: настройка сервера",
            game = "{value}: из настроек игры",
        },
        language = {
            label = "Язык",
            description = "Язык собственных текстов меню. Тексты игры остаются на языке игры.",
            game = "{value}: язык игры",
            gameLabel = "Язык игры",
            gameDescription = "Следует языку, выбранному в игре.",
            pickDescription = "Показывает собственные тексты меню на этом языке.",
            names = {
                ja = "Японский",
                ko = "Корейский",
                ["zh-Hans"] = "Китайский (упрощённый)",
                ["zh-Hant"] = "Китайский (традиционный)",
            },
        },
        units = {
            label = "Единицы",
            description = "Единицы расстояний, скоростей, веса, температуры и времени суток.",
            default = "По умолчанию",
            picked = "Выбрано: {count} из {total}",
            metric = "Метрические",
            imperial = "Имперские",
            hours24 = "24 часа",
            hours12 = "12 часов",
            measurements = {
                label = "Расстояния и скорости",
                description = "Метры, километры и км/ч или футы, мили и mph.",
            },
            weight = {
                label = "Вес",
                description = "Килограммы или фунты.",
            },
            temperature = {
                label = "Температура",
                description = "Градусы Цельсия или Фаренгейта.",
            },
            clock = {
                label = "Часы",
                description = "Время суток в 24- или 12-часовом формате.",
            },
        },
        holdToClose = {
            label = "Удерживать для закрытия",
            description = "Удержание «Назад» закрывает всё меню из любого места. Некоторые меню это отключают. Даже если выключено, работает там, где «Назад» недоступно.",
        },
    },
}
