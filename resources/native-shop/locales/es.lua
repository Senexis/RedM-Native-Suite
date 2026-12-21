-- Spanish texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "No se ha podido abrir este menú.",
        actionFailed = "Algo ha salido mal.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "Cancelado.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "Elegir una respuesta",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "Usar efectivo",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "Activar",
        disable = "Desactivar",
        required = "Introduce un valor.",
        number = "Introduce un número.",
        integer = "Introduce un número entero.",
        coords = "Introduce coordenadas como x, y, z.",
        between = "Introduce un número de {min} a {max}.",
        atLeast = "Introduce {min} o más.",
        atMost = "Introduce {max} o menos.",
        type = "Escribir",
        typeOption = "Escribe el nombre o el número de una opción.",
        noOption = "Ninguna opción coincide con «{text}».",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "Esta lista aún se está cargando. Sus filas aparecerán aquí en cuanto estén listas.",
            tooltip = "Espera, por favor",
        },
        empty = {
            label = "Vacío",
            description = "Ahora mismo no hay nada en esta lista.",
            tooltip = "Nada que mostrar",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "Buscar",
        clear = "Borrar",
        description = "Filtra la lista de {name}: solo se muestra lo que coincide con el texto que escribas.",
        active = "Lista de {name} filtrada por «{search}». Borra la búsqueda para verla entera.",
        tooltip = "Buscar en la lista de {name}",
        items = "elementos",
        noResults = {
            label = "Sin resultados",
            description = "Nada en la lista de {name} coincide con «{search}». Prueba con menos letras o borra la búsqueda.",
            tooltip = "Sin coincidencias en la lista de {name}",
        },
    },

    sort = {
        label = "Ordenar",
        direction = "Sentido",
        clear = "Borrar",
        standard = "Estándar",
        relevance = "Relevancia",
        ascending = "Ascendente",
        descending = "Descendente",
        description = "Muestra la lista de {name} en su orden habitual. Cámbialo para ordenarla por otra cosa.",
        relevanceDescription = "Muestra primero lo que mejor coincide con «{search}». Cámbialo para ordenar la lista de {name} por otra cosa.",
        active = "Lista de {name} ordenada por {sort} ({order}). Borra el orden para deshacerlo.",
        tooltip = "Elegir el orden de la lista de {name}",
    },

    filter = {
        label = "Filtro",
        clear = "Borrar",
        description = "Muestra toda la lista de {name}. Cámbialo para mostrar solo una parte.",
        active = "Solo se muestra: {filter}. Borra el filtro para ver toda la lista de {name}.",
        tooltip = "Elegir qué mostrar de la lista de {name}",
        noResults = {
            description = "Nada en la lista de {name} entra en {filter}. Elige otro filtro o bórralo.",
            searchDescription = "Nada en la lista de {name} con {filter} coincide con «{search}». Prueba con menos letras o borra la búsqueda o el filtro.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "Tus preferencias de menú",
        general = {
            label = "General",
            description = "Los ajustes de todos los menús: idioma, unidades y controles.",
        },
        resource = {
            description = "Los ajustes de los menús de este recurso.",
        },
        source = {
            player = "{value}, tu elección",
            server = "{value}, ajuste del servidor",
            game = "{value}, según tus ajustes del juego",
        },
        language = {
            label = "Idioma",
            description = "El idioma de los textos propios de los menús. Los textos del juego siguen en el idioma del juego.",
            game = "{value}, el idioma del juego",
            gameLabel = "Idioma del juego",
            gameDescription = "Sigue el idioma configurado en el juego.",
            pickDescription = "Muestra los textos propios de los menús en este idioma.",
            names = {
                ja = "Japonés",
                ko = "Coreano",
                ["zh-Hans"] = "Chino (simplificado)",
                ["zh-Hant"] = "Chino (tradicional)",
            },
        },
        units = {
            label = "Unidades",
            description = "Las unidades de distancias, velocidades, pesos, temperaturas y la hora.",
            default = "Predeterminado",
            picked = "{count} de {total} elegidas",
            metric = "Métrico",
            imperial = "Imperial",
            hours24 = "24 horas",
            hours12 = "12 horas",
            measurements = {
                label = "Distancias y velocidades",
                description = "Metros, kilómetros y km/h, o pies, millas y mph.",
            },
            weight = {
                label = "Peso",
                description = "Kilogramos o libras.",
            },
            temperature = {
                label = "Temperatura",
                description = "Grados Celsius o Fahrenheit.",
            },
            clock = {
                label = "Reloj",
                description = "La hora en formato de 24 o 12 horas.",
            },
        },
        holdToClose = {
            label = "Mantener para cerrar",
            description = "Mantener Atrás cierra todo el menú desde cualquier lugar. Algunos menús lo desactivan. Aunque esté desactivado, funciona donde no se puede usar Atrás.",
        },
    },
}
