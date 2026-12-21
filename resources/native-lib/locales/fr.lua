-- French texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "Vous ne pouvez pas utiliser ceci pour le moment.",
        notReady = "Ceci n'est pas encore prêt. Réessayez dans un instant.",
        damage = "Vous ne pouvez pas utiliser ceci en subissant des dégâts.",
        dead = "Vous ne pouvez pas utiliser ceci en étant mort.",
        combat = "Vous ne pouvez pas utiliser ceci pendant un combat.",
        turret = "Vous ne pouvez pas utiliser ceci sur une arme fixe.",
        mounted = "Vous ne pouvez pas utiliser ceci à cheval.",
        inspecting = "Vous ne pouvez pas utiliser ceci en examinant quelque chose.",
        carrying = "Vous ne pouvez pas utiliser ceci en portant quelque chose.",
        melee = "Vous ne pouvez pas utiliser ceci pendant une bagarre.",
        restrained = "Vous ne pouvez pas utiliser ceci en étant ligoté.",
        vehicle = "Vous ne pouvez pas utiliser ceci en montant dans un véhicule.",
        crouching = "Vous ne pouvez pas utiliser ceci accroupi.",
        cover = "Vous ne pouvez pas utiliser ceci à couvert.",
        looting = "Vous ne pouvez pas utiliser ceci pendant une fouille.",
        scenario = "Vous ne pouvez pas utiliser ceci en étant occupé.",
        water = "Vous ne pouvez pas utiliser ceci en eau profonde.",
        moving = "Vous ne pouvez pas utiliser ceci en tombant, en grimpant ou en nageant.",
        horse = "Vous ne pouvez pas utiliser ceci en vous occupant d'un cheval.",
        spectating = "Vous ne pouvez pas utiliser ceci en observant un joueur.",
        idle = "Fermé pour cause d'inactivité.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "Le serveur n'a pas répondu. Réessayez.",
        tooSoon = "Attendez {time} avant de réessayer.",
        failed = "Une erreur s'est produite.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "Cet emplacement est verrouillé.",
    },

    -- The formats (NativeLib.Format): the decimal mark and thousands
    -- separator, a number with its unit, the unit names (our own, so they follow
    -- the language the player picks, not the game's), temperatures, the 24-hour
    -- and 12-hour clock, and the parts of a length of time, each with its count; a
    -- table of one and other is the text's plural forms
    format = {
        decimal = ",",
        thousands = " ",
        unit = "{value} {unit}",
        feet = "ft",
        meters = "m",
        kilometers = "km",
        miles = "mi",
        pounds = "lb",
        kilograms = "kg",
        mph = "mph",
        kph = "km/h",
        celsius = "{value} °C",
        fahrenheit = "{value} °F",
        clock = {
            hours24 = "{hours}:{minutes}",
            am = "{hours}:{minutes} AM",
            pm = "{hours}:{minutes} PM",
        },
        duration = {
            days = { one = "{count} jour", other = "{count} jours" },
            hours = "{count} h",
            minutes = "{count} min",
            seconds = "{count} s",
            pair = "{first} {second}",
        },
        ago = {
            now = "à l’instant",
            days = { one = "il y a {count} jour", other = "il y a {count} jours" },
            hours = "il y a {count} h",
            minutes = "il y a {count} min",
        },
    },
}
