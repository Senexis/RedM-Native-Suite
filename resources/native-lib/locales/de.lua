-- German texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "Das kannst du gerade nicht benutzen.",
        notReady = "Das ist noch nicht bereit. Versuch es gleich noch einmal.",
        damage = "Du kannst das nicht benutzen, während du Schaden nimmst.",
        dead = "Tot kannst du das nicht benutzen.",
        combat = "Im Kampf kannst du das nicht benutzen.",
        turret = "An einem Geschütz kannst du das nicht benutzen.",
        mounted = "Beim Reiten kannst du das nicht benutzen.",
        inspecting = "Du kannst das nicht benutzen, während du etwas untersuchst.",
        carrying = "Du kannst das nicht benutzen, während du etwas trägst.",
        melee = "Im Nahkampf kannst du das nicht benutzen.",
        restrained = "Gefesselt kannst du das nicht benutzen.",
        vehicle = "Beim Einsteigen kannst du das nicht benutzen.",
        crouching = "In der Hocke kannst du das nicht benutzen.",
        cover = "In Deckung kannst du das nicht benutzen.",
        looting = "Beim Plündern kannst du das nicht benutzen.",
        scenario = "Du kannst das nicht benutzen, während du beschäftigt bist.",
        water = "In tiefem Wasser kannst du das nicht benutzen.",
        moving = "Beim Fallen, Klettern oder Schwimmen kannst du das nicht benutzen.",
        horse = "Du kannst das nicht benutzen, während du ein Pferd pflegst.",
        spectating = "Du kannst das nicht benutzen, während du zuschaust.",
        idle = "Wegen Untätigkeit geschlossen.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "Der Server hat nicht geantwortet. Versuch es noch einmal.",
        tooSoon = "Warte {time}, bevor du es noch einmal versuchst.",
        failed = "Etwas ist schiefgelaufen.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "Dieser Platz ist gesperrt.",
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
            days = { one = "{count} Tag", other = "{count} Tage" },
            hours = "{count} Std.",
            minutes = "{count} Min.",
            seconds = "{count} Sek.",
            pair = "{first} {second}",
        },
        ago = {
            now = "gerade eben",
            days = { one = "vor {count} Tag", other = "vor {count} Tagen" },
            hours = "vor {count} Std.",
            minutes = "vor {count} Min.",
        },
    },
}
