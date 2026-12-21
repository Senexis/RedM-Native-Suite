-- Japanese texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a UI won't open, or closes, and why
    interrupts = {
        now = "今は使用できません。",
        notReady = "まだ準備ができていません。少し待ってからもう一度お試しください。",
        damage = "ダメージを受けている間は使用できません。",
        dead = "死亡中は使用できません。",
        combat = "戦闘中は使用できません。",
        turret = "据え付け銃を使用中は使用できません。",
        mounted = "騎乗中は使用できません。",
        inspecting = "何かを調べている間は使用できません。",
        carrying = "何かを運んでいる間は使用できません。",
        melee = "格闘中は使用できません。",
        restrained = "拘束中は使用できません。",
        vehicle = "乗り物に乗り込む間は使用できません。",
        crouching = "しゃがんでいる間は使用できません。",
        cover = "カバー中は使用できません。",
        looting = "物色中は使用できません。",
        scenario = "取り込み中は使用できません。",
        water = "深い水の中では使用できません。",
        moving = "落下中、登っている間、泳いでいる間は使用できません。",
        horse = "馬の世話をしている間は使用できません。",
        spectating = "観戦中は使用できません。",
        idle = "操作がなかったため、閉じました。",
    },

    -- What a server request says when the server doesn't answer it in time, refuses it
    -- for coming too soon after the last ones (time is how long to wait, such as "5
    -- s"), or when its callback is missing or fails
    requests = {
        noAnswer = "サーバーから応答がありませんでした。もう一度お試しください。",
        tooSoon = "{time}待ってからもう一度お試しください。",
        failed = "問題が発生しました。",
    },

    -- What a locked slot says, such as one past a satchel's capacity
    slots = {
        locked = "このスロットはロックされています。",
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
        feet = "フィート",
        meters = "m",
        kilometers = "km",
        miles = "マイル",
        pounds = "lb",
        kilograms = "kg",
        mph = "マイル/時",
        kph = "km/h",
        celsius = "{value} °C",
        fahrenheit = "{value} °F",
        clock = {
            hours24 = "{hours}:{minutes}",
            am = "午前{hours}:{minutes}",
            pm = "午後{hours}:{minutes}",
        },
        duration = {
            days = { other = "{count}日" },
            hours = "{count}時間",
            minutes = "{count}分",
            seconds = "{count}秒",
            pair = "{first}{second}",
        },
        ago = {
            now = "たった今",
            days = { other = "{count}日前" },
            hours = "{count}時間前",
            minutes = "{count}分前",
        },
    },
}
