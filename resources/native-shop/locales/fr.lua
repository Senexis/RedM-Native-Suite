-- French texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "Impossible d'ouvrir ce menu.",
        actionFailed = "Une erreur s'est produite.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "Annulé.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "Choisir une réponse",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "Utiliser l'argent",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "Activer",
        disable = "Désactiver",
        required = "Saisissez une valeur.",
        number = "Saisissez un nombre.",
        integer = "Saisissez un nombre entier.",
        coords = "Saisissez des coordonnées au format x, y, z.",
        between = "Saisissez un nombre de {min} à {max}.",
        atLeast = "Saisissez {min} ou plus.",
        atMost = "Saisissez {max} ou moins.",
        type = "Saisir",
        typeOption = "Saisissez le nom ou le numéro d'une option.",
        noOption = "Aucune option ne correspond à « {text} ».",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "Cette liste est en cours de chargement. Ses lignes s'afficheront ici dès qu'elles seront prêtes.",
            tooltip = "Veuillez patienter",
        },
        empty = {
            label = "Vide",
            description = "Cette liste est vide pour le moment.",
            tooltip = "Rien à afficher",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "Rechercher",
        clear = "Effacer",
        description = "N'affiche que les {name} qui correspondent au texte saisi.",
        active = "Affiche les {name} qui correspondent à « {search} ». Effacez la recherche pour tout afficher.",
        tooltip = "Rechercher parmi les {name}",
        items = "éléments",
        noResults = {
            label = "Aucun résultat",
            description = "Aucun résultat parmi les {name} pour « {search} ». Essayez moins de lettres ou effacez la recherche.",
            tooltip = "Aucun résultat parmi les {name}",
        },
    },

    sort = {
        label = "Trier",
        direction = "Sens",
        clear = "Effacer",
        standard = "Standard",
        relevance = "Pertinence",
        ascending = "Croissant",
        descending = "Décroissant",
        description = "Affiche les {name} dans leur ordre habituel. Changez-le pour les trier autrement.",
        relevanceDescription = "Affiche d'abord les meilleurs résultats pour « {search} ». Changez-le pour trier les {name} autrement.",
        active = "Affiche les {name} par {sort} ({order}). Effacez le tri pour l'annuler.",
        tooltip = "Choisir l'ordre des {name}",
    },

    filter = {
        label = "Filtre",
        clear = "Effacer",
        description = "Affiche tous les {name}. Changez-le pour n'en afficher qu'une partie.",
        active = "N'affiche que : {filter}. Effacez le filtre pour afficher tous les {name}.",
        tooltip = "Choisir les {name} à afficher",
        noResults = {
            description = "Aucun résultat parmi les {name} pour {filter}. Choisissez un autre filtre ou effacez-le.",
            searchDescription = "Aucun résultat parmi les {name} pour {filter} et « {search} ». Essayez moins de lettres ou effacez la recherche ou le filtre.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "Vos préférences de menu",
        general = {
            label = "Général",
            description = "Les réglages de tous les menus : langue, unités et commandes.",
        },
        resource = {
            description = "Les réglages des menus de cette ressource.",
        },
        source = {
            player = "{value}, votre choix",
            server = "{value}, réglage du serveur",
            game = "{value}, selon vos réglages du jeu",
        },
        language = {
            label = "Langue",
            description = "La langue des textes propres aux menus. Les textes du jeu restent dans la langue du jeu.",
            game = "{value}, la langue du jeu",
            gameLabel = "Langue du jeu",
            gameDescription = "Suit la langue choisie dans le jeu.",
            pickDescription = "Affiche les textes propres aux menus dans cette langue.",
            names = {
                ja = "Japonais",
                ko = "Coréen",
                ["zh-Hans"] = "Chinois (simplifié)",
                ["zh-Hant"] = "Chinois (traditionnel)",
            },
        },
        units = {
            label = "Unités",
            description = "Les unités des distances, vitesses, poids, températures et de l'heure.",
            default = "Par défaut",
            picked = "{count} sur {total} choisis",
            metric = "Métrique",
            imperial = "Impérial",
            hours24 = "24 heures",
            hours12 = "12 heures",
            measurements = {
                label = "Distances et vitesses",
                description = "Mètres, kilomètres et km/h, ou pieds, miles et mph.",
            },
            weight = {
                label = "Poids",
                description = "Kilogrammes ou livres.",
            },
            temperature = {
                label = "Température",
                description = "Degrés Celsius ou Fahrenheit.",
            },
            clock = {
                label = "Horloge",
                description = "L'heure au format 24 heures ou 12 heures.",
            },
        },
        holdToClose = {
            label = "Maintenir pour fermer",
            description = "Maintenir Retour ferme tout le menu depuis n'importe où. Certains menus le désactivent. Même désactivé, il fonctionne là où Retour est indisponible.",
        },
    },
}
