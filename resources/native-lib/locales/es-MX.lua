-- Mexican Spanish texts, translated from en.lua; a missing text falls back to
-- English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "No puedes usar esto en este momento.",
        notReady = "Esto todavía no está listo. Vuelve a intentarlo en un momento.",
        damage = "No puedes usar esto mientras recibes daño.",
        dead = "No puedes usar esto estando muerto.",
        combat = "No puedes usar esto en combate.",
        turret = "No puedes usar esto en un arma montada.",
        mounted = "No puedes usar esto mientras cabalgas.",
        inspecting = "No puedes usar esto mientras examinas algo.",
        carrying = "No puedes usar esto mientras cargas algo.",
        melee = "No puedes usar esto mientras peleas.",
        restrained = "No puedes usar esto mientras estás amarrado.",
        vehicle = "No puedes usar esto mientras te subes a un vehículo.",
        crouching = "No puedes usar esto agachado.",
        cover = "No puedes usar esto mientras te cubres.",
        looting = "No puedes usar esto mientras saqueas.",
        scenario = "No puedes usar esto mientras estás ocupado.",
        water = "No puedes usar esto en aguas profundas.",
        moving = "No puedes usar esto mientras caes, escalas o nadas.",
        horse = "No puedes usar esto mientras cuidas a un caballo.",
        spectating = "No puedes usar esto mientras observas a un jugador.",
        idle = "Se cerró por inactividad.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "El servidor no respondió. Vuelve a intentarlo.",
        tooSoon = "Espera {time} antes de volver a intentarlo.",
        failed = "Algo salió mal.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "Este espacio está bloqueado.",
    },

    -- The formats (NativeLib.Format): the decimal mark and thousands
    -- separator, a number with its unit, the unit names (our own, so they follow
    -- the language the player picks, not the game's), temperatures, the 24-hour
    -- and 12-hour clock, and the parts of a length of time, each with its count; a
    -- table of one and other is the text's plural forms
    format = {
        decimal = ".",
        thousands = ",",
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
            am = "{hours}:{minutes} a. m.",
            pm = "{hours}:{minutes} p. m.",
        },
        duration = {
            days = { one = "{count} día", other = "{count} días" },
            hours = "{count} h",
            minutes = "{count} min",
            seconds = "{count} s",
            pair = "{first} {second}",
        },
        ago = {
            now = "justo ahora",
            days = { one = "hace {count} día", other = "hace {count} días" },
            hours = "hace {count} h",
            minutes = "hace {count} min",
        },
    },
}
