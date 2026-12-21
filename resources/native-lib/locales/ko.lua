-- Korean texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "지금은 사용할 수 없습니다.",
        notReady = "아직 준비되지 않았습니다. 잠시 후 다시 시도하세요.",
        damage = "피해를 받는 동안에는 사용할 수 없습니다.",
        dead = "사망한 상태에서는 사용할 수 없습니다.",
        combat = "전투 중에는 사용할 수 없습니다.",
        turret = "거치식 총기에 있는 동안에는 사용할 수 없습니다.",
        mounted = "말을 타는 동안에는 사용할 수 없습니다.",
        inspecting = "무언가를 살펴보는 동안에는 사용할 수 없습니다.",
        carrying = "무언가를 들고 있는 동안에는 사용할 수 없습니다.",
        melee = "격투 중에는 사용할 수 없습니다.",
        restrained = "결박된 동안에는 사용할 수 없습니다.",
        vehicle = "탈것에 타는 동안에는 사용할 수 없습니다.",
        crouching = "웅크린 동안에는 사용할 수 없습니다.",
        cover = "엄폐 중에는 사용할 수 없습니다.",
        looting = "약탈 중에는 사용할 수 없습니다.",
        scenario = "다른 일을 하는 동안에는 사용할 수 없습니다.",
        water = "깊은 물에서는 사용할 수 없습니다.",
        moving = "떨어지거나, 오르거나, 수영하는 동안에는 사용할 수 없습니다.",
        horse = "말을 돌보는 동안에는 사용할 수 없습니다.",
        spectating = "관전 중에는 사용할 수 없습니다.",
        idle = "입력이 없어 닫혔습니다.",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "서버가 응답하지 않았습니다. 다시 시도하세요.",
        tooSoon = "{time} 후에 다시 시도하세요.",
        failed = "문제가 발생했습니다.",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "이 슬롯은 잠겨 있습니다.",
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
        feet = "피트",
        meters = "m",
        kilometers = "km",
        miles = "마일",
        pounds = "lb",
        kilograms = "kg",
        mph = "마일/시",
        kph = "km/h",
        celsius = "{value} °C",
        fahrenheit = "{value} °F",
        clock = {
            hours24 = "{hours}:{minutes}",
            am = "오전 {hours}:{minutes}",
            pm = "오후 {hours}:{minutes}",
        },
        duration = {
            days = { other = "{count}일" },
            hours = "{count}시간",
            minutes = "{count}분",
            seconds = "{count}초",
            pair = "{first} {second}",
        },
        ago = {
            now = "방금",
            days = { other = "{count}일 전" },
            hours = "{count}시간 전",
            minutes = "{count}분 전",
        },
    },
}
