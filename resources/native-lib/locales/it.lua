-- Italian texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "Non puoi usarlo adesso.",
        notReady = "Non è ancora pronto. Riprova tra un momento.",
        damage = "Non puoi usarlo mentre subisci danni.",
        dead = "Non puoi usarlo da morto.",
        combat = "Non puoi usarlo durante un combattimento.",
        turret = "Non puoi usarlo su un'arma fissa.",
        mounted = "Non puoi usarlo mentre cavalchi.",
        inspecting = "Non puoi usarlo mentre esamini qualcosa.",
        carrying = "Non puoi usarlo mentre trasporti qualcosa.",
        melee = "Non puoi usarlo mentre combatti corpo a corpo.",
        restrained = "Non puoi usarlo mentre sei legato.",
        vehicle = "Non puoi usarlo mentre sali su un veicolo.",
        crouching = "Non puoi usarlo mentre sei accovacciato.",
        cover = "Non puoi usarlo mentre sei al riparo.",
        looting = "Non puoi usarlo mentre perquisisci.",
        scenario = "Non puoi usarlo mentre sei impegnato.",
        water = "Non puoi usarlo in acque profonde.",
        moving = "Non puoi usarlo mentre cadi, ti arrampichi o nuoti.",
        horse = "Non puoi usarlo mentre ti prendi cura di un cavallo.",
        spectating = "Non puoi usarlo mentre osservi un giocatore.",
        idle = "Chiuso per inattività.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "Il server non ha risposto. Riprova.",
        tooSoon = "Attendi {time} prima di riprovare.",
        failed = "Si è verificato un errore.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "Questo spazio è bloccato.",
    },

    -- The formats (NativeLib.Format): the decimal mark and thousands
    -- separator, a number with its unit, the unit names (our own, so they follow
    -- the language the player picks, not the game's), temperatures, the 24-hour
    -- and 12-hour clock, and the parts of a length of time, each with its count; a
    -- table of one and other is the text's plural forms
    format = {
        decimal = ",",
        thousands = ".",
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
            days = { one = "{count} giorno", other = "{count} giorni" },
            hours = "{count} h",
            minutes = "{count} min",
            seconds = "{count} s",
            pair = "{first} {second}",
        },
        ago = {
            now = "proprio ora",
            days = { one = "{count} giorno fa", other = "{count} giorni fa" },
            hours = "{count} h fa",
            minutes = "{count} min fa",
        },
    },
}
