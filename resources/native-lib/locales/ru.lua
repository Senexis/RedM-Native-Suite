-- Russian texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "Сейчас это недоступно.",
        notReady = "Это еще не готово. Попробуйте чуть позже.",
        damage = "Это недоступно, пока вы получаете урон.",
        dead = "Это недоступно, пока вы мертвы.",
        combat = "Это недоступно во время боя.",
        turret = "Это недоступно за стационарным оружием.",
        mounted = "Это недоступно верхом.",
        inspecting = "Это недоступно, пока вы что-то осматриваете.",
        carrying = "Это недоступно, пока вы что-то несете.",
        melee = "Это недоступно во время драки.",
        restrained = "Это недоступно, пока вы связаны.",
        vehicle = "Это недоступно, пока вы садитесь в транспорт.",
        crouching = "Это недоступно в приседе.",
        cover = "Это недоступно в укрытии.",
        looting = "Это недоступно во время обыска.",
        scenario = "Это недоступно, пока вы заняты.",
        water = "Это недоступно на глубокой воде.",
        moving = "Это недоступно во время падения, подъема или плавания.",
        horse = "Это недоступно, пока вы ухаживаете за лошадью.",
        spectating = "Это недоступно в режиме наблюдения.",
        idle = "Закрыто из-за бездействия.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "Сервер не ответил. Попробуйте еще раз.",
        tooSoon = "Подождите {time}, прежде чем пробовать снова.",
        failed = "Что-то пошло не так.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "Эта ячейка заблокирована.",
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
        feet = "фт",
        meters = "м",
        kilometers = "км",
        miles = "ми",
        pounds = "фнт",
        kilograms = "кг",
        mph = "миль/ч",
        kph = "км/ч",
        celsius = "{value} °C",
        fahrenheit = "{value} °F",
        clock = {
            hours24 = "{hours}:{minutes}",
            am = "{hours}:{minutes} AM",
            pm = "{hours}:{minutes} PM",
        },
        duration = {
            days = {
                one = "{count} день",
                few = "{count} дня",
                many = "{count} дней",
                other = "{count} дня",
            },
            hours = "{count} ч",
            minutes = "{count} мин",
            seconds = "{count} с",
            pair = "{first} {second}",
        },
        ago = {
            now = "только что",
            days = {
                one = "{count} день назад",
                few = "{count} дня назад",
                many = "{count} дней назад",
                other = "{count} дня назад",
            },
            hours = "{count} ч назад",
            minutes = "{count} мин назад",
        },
    },
}
