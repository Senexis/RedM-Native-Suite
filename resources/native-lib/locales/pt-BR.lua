-- Brazilian Portuguese texts, translated from en.lua; a missing text falls back to
-- English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "Você não pode usar isto agora.",
        notReady = "Isto ainda não está pronto. Tente novamente em um instante.",
        damage = "Você não pode usar isto enquanto sofre dano.",
        dead = "Você não pode usar isto enquanto está morto.",
        combat = "Você não pode usar isto em combate.",
        turret = "Você não pode usar isto em uma arma fixa.",
        mounted = "Você não pode usar isto enquanto cavalga.",
        inspecting = "Você não pode usar isto enquanto examina algo.",
        carrying = "Você não pode usar isto enquanto carrega algo.",
        melee = "Você não pode usar isto enquanto briga.",
        restrained = "Você não pode usar isto enquanto está amarrado.",
        vehicle = "Você não pode usar isto enquanto entra em um veículo.",
        crouching = "Você não pode usar isto agachado.",
        cover = "Você não pode usar isto enquanto está protegido.",
        looting = "Você não pode usar isto enquanto saqueia.",
        scenario = "Você não pode usar isto enquanto está ocupado.",
        water = "Você não pode usar isto em águas profundas.",
        moving = "Você não pode usar isto enquanto cai, escala ou nada.",
        horse = "Você não pode usar isto enquanto cuida de um cavalo.",
        spectating = "Você não pode usar isto enquanto observa um jogador.",
        idle = "Fechado por inatividade.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "O servidor não respondeu. Tente novamente.",
        tooSoon = "Aguarde {time} antes de tentar novamente.",
        failed = "Algo deu errado.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "Este espaço está bloqueado.",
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
            days = { one = "{count} dia", other = "{count} dias" },
            hours = "{count} h",
            minutes = "{count} min",
            seconds = "{count} s",
            pair = "{first} {second}",
        },
        ago = {
            now = "agora mesmo",
            days = { one = "há {count} dia", other = "há {count} dias" },
            hours = "há {count} h",
            minutes = "há {count} min",
        },
    },
}
