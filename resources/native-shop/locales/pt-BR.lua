-- Brazilian Portuguese texts, translated from en.lua; a missing text falls back to
-- English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "Não foi possível abrir este menu.",
        actionFailed = "Algo deu errado.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "Cancelado.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "Escolher uma resposta",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "Usar dinheiro",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "Ativar",
        disable = "Desativar",
        required = "Digite um valor.",
        number = "Digite um número.",
        integer = "Digite um número inteiro.",
        coords = "Digite as coordenadas como x, y, z.",
        between = "Digite um número de {min} a {max}.",
        atLeast = "Digite {min} ou mais.",
        atMost = "Digite {max} ou menos.",
        type = "Digitar",
        typeOption = "Digite o nome ou o número de uma opção.",
        noOption = 'Nenhuma opção corresponde a "{text}".',
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "Esta lista ainda está carregando. Os itens aparecerão aqui assim que estiverem prontos.",
            tooltip = "Aguarde",
        },
        empty = {
            label = "Vazio",
            description = "Não há nada nesta lista no momento.",
            tooltip = "Nada para mostrar",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "Buscar",
        clear = "Limpar",
        description = "Filtra a lista de {name}: mostra só o que corresponde ao texto digitado.",
        active = "Lista de {name} filtrada por “{search}”. Limpe a busca para ver tudo.",
        tooltip = "Buscar na lista de {name}",
        items = "itens",
        noResults = {
            label = "Nenhum resultado",
            description = "Nada na lista de {name} corresponde a “{search}”. Tente menos letras ou limpe a busca.",
            tooltip = "Nenhuma correspondência na lista de {name}",
        },
    },

    sort = {
        label = "Ordenar",
        direction = "Direção",
        clear = "Limpar",
        standard = "Padrão",
        relevance = "Relevância",
        ascending = "Crescente",
        descending = "Decrescente",
        description = "Mostra a lista de {name} na ordem de sempre. Mude para ordenar por outra coisa.",
        relevanceDescription = "Mostra primeiro o que mais corresponde a “{search}”. Mude para ordenar a lista de {name} por outra coisa.",
        active = "Lista de {name} ordenada por {sort} ({order}). Limpe a ordenação para desfazer.",
        tooltip = "Escolher a ordem da lista de {name}",
    },

    filter = {
        label = "Filtro",
        clear = "Limpar",
        description = "Mostra toda a lista de {name}. Mude para mostrar só uma parte.",
        active = "Mostrando só: {filter}. Limpe o filtro para ver toda a lista de {name}.",
        tooltip = "Escolher o que mostrar da lista de {name}",
        noResults = {
            description = "Nada na lista de {name} entra em {filter}. Escolha outro filtro ou limpe-o.",
            searchDescription = "Nada na lista de {name} com {filter} corresponde a “{search}”. Tente menos letras ou limpe a busca ou o filtro.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "Suas preferências de menu",
        general = {
            label = "Geral",
            description = "As configurações de todos os menus: idioma, unidades e controles.",
        },
        resource = {
            description = "As configurações dos menus deste recurso.",
        },
        source = {
            player = "{value}, sua escolha",
            server = "{value}, configuração do servidor",
            game = "{value}, das suas configurações do jogo",
        },
        language = {
            label = "Idioma",
            description = "O idioma dos textos próprios dos menus. Os textos do jogo continuam no idioma do jogo.",
            game = "{value}, o idioma do jogo",
            gameLabel = "Idioma do jogo",
            gameDescription = "Segue o idioma definido no jogo.",
            pickDescription = "Mostra os textos próprios dos menus neste idioma.",
            names = {
                ja = "Japonês",
                ko = "Coreano",
                ["zh-Hans"] = "Chinês (simplificado)",
                ["zh-Hant"] = "Chinês (tradicional)",
            },
        },
        units = {
            label = "Unidades",
            description = "As unidades de distâncias, velocidades, pesos, temperaturas e da hora.",
            default = "Padrão",
            picked = "{count} de {total} escolhidas",
            metric = "Métrico",
            imperial = "Imperial",
            hours24 = "24 horas",
            hours12 = "12 horas",
            measurements = {
                label = "Distâncias e velocidades",
                description = "Metros, quilômetros e km/h, ou pés, milhas e mph.",
            },
            weight = {
                label = "Peso",
                description = "Quilogramas ou libras.",
            },
            temperature = {
                label = "Temperatura",
                description = "Graus Celsius ou Fahrenheit.",
            },
            clock = {
                label = "Relógio",
                description = "A hora no formato de 24 ou 12 horas.",
            },
        },
        holdToClose = {
            label = "Segurar para fechar",
            description = "Segurar Voltar fecha o menu inteiro de qualquer lugar. Alguns menus desativam isso. Mesmo desativado, funciona onde Voltar não pode ser usado.",
        },
    },
}
