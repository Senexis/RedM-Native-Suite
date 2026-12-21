-- The library's own texts in English, the language every other file falls back to

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "You can't use this right now.",
        notReady = "This isn't ready yet. Try again in a moment.",
        damage = "You can't use this while taking damage.",
        dead = "You can't use this while dead.",
        combat = "You can't use this while in combat.",
        turret = "You can't use this while on a mounted gun.",
        mounted = "You can't use this while riding.",
        inspecting = "You can't use this while inspecting something.",
        carrying = "You can't use this while carrying something.",
        melee = "You can't use this while fighting.",
        restrained = "You can't use this while restrained.",
        vehicle = "You can't use this while getting into a vehicle.",
        crouching = "You can't use this while crouching.",
        cover = "You can't use this while in cover.",
        looting = "You can't use this while looting.",
        scenario = "You can't use this while busy.",
        water = "You can't use this while in deep water.",
        moving = "You can't use this while falling, climbing or swimming.",
        horse = "You can't use this while caring for a horse.",
        spectating = "You can't use this while spectating.",
        idle = "Closed because you were idle.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "The server didn't answer. Try again.",
        tooSoon = "Wait {time} before trying again.",
        failed = "Something went wrong.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "This slot is locked.",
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
        kph = "kph",
        celsius = "{value} °C",
        fahrenheit = "{value} °F",
        clock = {
            hours24 = "{hours}:{minutes}",
            am = "{hours}:{minutes} AM",
            pm = "{hours}:{minutes} PM",
        },
        duration = {
            days = { one = "{count} day", other = "{count} days" },
            hours = "{count} h",
            minutes = "{count} min",
            seconds = "{count} s",
            pair = "{first} {second}",
        },
        ago = {
            now = "just now",
            days = { one = "{count} day ago", other = "{count} days ago" },
            hours = "{count} h ago",
            minutes = "{count} min ago",
        },
    },
}
