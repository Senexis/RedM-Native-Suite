-- Traditional Chinese texts, translated from en.lua; a missing text falls back to
-- English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "你現在無法使用此功能。",
        notReady = "尚未準備好。請稍後再試。",
        damage = "受到傷害時無法使用。",
        dead = "死亡時無法使用。",
        combat = "戰鬥中無法使用。",
        turret = "使用固定式槍械時無法使用。",
        mounted = "騎乘時無法使用。",
        inspecting = "檢查物品時無法使用。",
        carrying = "攜帶物品時無法使用。",
        melee = "格鬥時無法使用。",
        restrained = "被束縛時無法使用。",
        vehicle = "上載具時無法使用。",
        crouching = "蹲下時無法使用。",
        cover = "掩護時無法使用。",
        looting = "搜刮時無法使用。",
        scenario = "忙碌時無法使用。",
        water = "在深水中無法使用。",
        moving = "墜落、攀爬或游泳時無法使用。",
        horse = "照顧馬匹時無法使用。",
        spectating = "觀戰時無法使用。",
        idle = "由於長時間未操作，已關閉。",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "伺服器沒有回應。請再試一次。",
        tooSoon = "請等待{time}後再試。",
        failed = "出了點問題。",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "此欄位已鎖定。",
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
        meters = "公尺",
        kilometers = "公里",
        miles = "英里",
        pounds = "磅",
        kilograms = "公斤",
        mph = "英里/小時",
        kph = "公里/小時",
        celsius = "{value} °C",
        fahrenheit = "{value} °F",
        clock = {
            hours24 = "{hours}:{minutes}",
            am = "上午{hours}:{minutes}",
            pm = "下午{hours}:{minutes}",
        },
        duration = {
            days = { other = "{count} 天" },
            hours = "{count} 小時",
            minutes = "{count} 分鐘",
            seconds = "{count} 秒",
            pair = "{first} {second}",
        },
        ago = {
            now = "剛剛",
            days = { other = "{count} 天前" },
            hours = "{count} 小時前",
            minutes = "{count} 分鐘前",
        },
    },
}
