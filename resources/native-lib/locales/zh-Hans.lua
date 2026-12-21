-- Simplified Chinese texts, translated from en.lua; a missing text falls back to
-- English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "你现在无法使用此功能。",
        notReady = "尚未准备好。请稍后再试。",
        damage = "受到伤害时无法使用。",
        dead = "死亡时无法使用。",
        combat = "战斗中无法使用。",
        turret = "使用固定式枪械时无法使用。",
        mounted = "骑乘时无法使用。",
        inspecting = "检查物品时无法使用。",
        carrying = "携带物品时无法使用。",
        melee = "格斗时无法使用。",
        restrained = "被束缚时无法使用。",
        vehicle = "上载具时无法使用。",
        crouching = "蹲下时无法使用。",
        cover = "掩护时无法使用。",
        looting = "搜刮时无法使用。",
        scenario = "忙碌时无法使用。",
        water = "在深水中无法使用。",
        moving = "坠落、攀爬或游泳时无法使用。",
        horse = "照料马匹时无法使用。",
        spectating = "观战时无法使用。",
        idle = "由于长时间未操作，已关闭。",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "服务器没有响应。请再试一次。",
        tooSoon = "请等待{time}后再试。",
        failed = "出了点问题。",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "此栏位已锁定。",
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
        feet = "英尺",
        meters = "米",
        kilometers = "公里",
        miles = "英里",
        pounds = "磅",
        kilograms = "公斤",
        mph = "英里/小时",
        kph = "公里/小时",
        celsius = "{value} °C",
        fahrenheit = "{value} °F",
        clock = {
            hours24 = "{hours}:{minutes}",
            am = "上午{hours}:{minutes}",
            pm = "下午{hours}:{minutes}",
        },
        duration = {
            days = { other = "{count} 天" },
            hours = "{count} 小时",
            minutes = "{count} 分钟",
            seconds = "{count} 秒",
            pair = "{first} {second}",
        },
        ago = {
            now = "刚刚",
            days = { other = "{count} 天前" },
            hours = "{count} 小时前",
            minutes = "{count} 分钟前",
        },
    },
}
