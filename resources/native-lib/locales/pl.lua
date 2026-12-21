-- Polish texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "Nie możesz teraz z tego korzystać.",
        notReady = "To jeszcze nie jest gotowe. Spróbuj ponownie za chwilę.",
        damage = "Nie możesz z tego korzystać, gdy otrzymujesz obrażenia.",
        dead = "Nie możesz z tego korzystać, gdy nie żyjesz.",
        combat = "Nie możesz z tego korzystać podczas walki.",
        turret = "Nie możesz z tego korzystać przy stacjonarnej broni.",
        mounted = "Nie możesz z tego korzystać podczas jazdy.",
        inspecting = "Nie możesz z tego korzystać, gdy coś oglądasz.",
        carrying = "Nie możesz z tego korzystać, gdy coś niesiesz.",
        melee = "Nie możesz z tego korzystać podczas bójki.",
        restrained = "Nie możesz z tego korzystać, gdy jesteś związany.",
        vehicle = "Nie możesz z tego korzystać podczas wsiadania do pojazdu.",
        crouching = "Nie możesz z tego korzystać w przykucnięciu.",
        cover = "Nie możesz z tego korzystać, gdy jesteś za osłoną.",
        looting = "Nie możesz z tego korzystać podczas przeszukiwania.",
        scenario = "Nie możesz z tego korzystać, gdy jesteś zajęty.",
        water = "Nie możesz z tego korzystać w głębokiej wodzie.",
        moving = "Nie możesz z tego korzystać podczas spadania, wspinaczki lub pływania.",
        horse = "Nie możesz z tego korzystać podczas opieki nad koniem.",
        spectating = "Nie możesz z tego korzystać podczas obserwowania.",
        idle = "Zamknięto z powodu braku aktywności.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "Serwer nie odpowiedział. Spróbuj ponownie.",
        tooSoon = "Odczekaj {time}, zanim spróbujesz ponownie.",
        failed = "Coś poszło nie tak.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "To miejsce jest zablokowane.",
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
            days = {
                one = "{count} dzień",
                few = "{count} dni",
                many = "{count} dni",
                other = "{count} dnia",
            },
            hours = "{count} godz.",
            minutes = "{count} min",
            seconds = "{count} s",
            pair = "{first} {second}",
        },
        ago = {
            now = "przed chwilą",
            days = {
                one = "{count} dzień temu",
                few = "{count} dni temu",
                many = "{count} dni temu",
                other = "{count} dnia temu",
            },
            hours = "{count} godz. temu",
            minutes = "{count} min temu",
        },
    },
}
