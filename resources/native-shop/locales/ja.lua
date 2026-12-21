-- Japanese texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "このメニューを開けませんでした。",
        actionFailed = "問題が発生しました。",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "キャンセルしました。",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "答えを選ぶ",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "現金を使う",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "有効にする",
        disable = "無効にする",
        required = "値を入力してください。",
        number = "数値を入力してください。",
        integer = "整数を入力してください。",
        coords = "座標を x, y, z の形式で入力してください。",
        between = "{min}から{max}までの数値を入力してください。",
        atLeast = "{min}以上を入力してください。",
        atMost = "{max}以下を入力してください。",
        type = "入力",
        typeOption = "選択肢の名前か番号を入力してください。",
        noOption = "「{text}」に一致する選択肢はありません。",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "このリストは読み込み中です。準備ができ次第、ここに表示されます。",
            tooltip = "お待ちください",
        },
        empty = {
            label = "空",
            description = "現在このリストには何もありません。",
            tooltip = "表示する項目なし",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "検索",
        clear = "クリア",
        description = "入力した文字に一致する{name}だけを表示します。",
        active = "「{search}」に一致する{name}を表示しています。検索をクリアするとすべて表示されます。",
        tooltip = "{name}を検索",
        items = "項目",
        noResults = {
            label = "該当なし",
            description = "「{search}」に一致する{name}はありません。文字数を減らすか、検索をクリアしてください。",
            tooltip = "一致する{name}はありません",
        },
    },

    sort = {
        label = "並べ替え",
        direction = "順序",
        clear = "クリア",
        standard = "標準",
        relevance = "関連度",
        ascending = "昇順",
        descending = "降順",
        description = "{name}をいつもの順で表示します。変更すると別の項目で並べ替えます。",
        relevanceDescription = "「{search}」に最も一致するものを先に表示します。変更すると{name}を別の項目で並べ替えます。",
        active = "{name}を{sort}（{order}）で表示しています。並べ替えをクリアすると元に戻ります。",
        tooltip = "{name}の並び順を選ぶ",
    },

    filter = {
        label = "フィルター",
        clear = "クリア",
        description = "すべての{name}を表示します。変更すると一部だけを表示します。",
        active = "{filter}だけを表示しています。フィルターをクリアするとすべての{name}を表示します。",
        tooltip = "表示する{name}を選ぶ",
        noResults = {
            description = "{filter}に該当する{name}はありません。別のフィルターを選ぶか、クリアしてください。",
            searchDescription = "{filter}の{name}に「{search}」と一致するものはありません。文字数を減らすか、検索かフィルターをクリアしてください。",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "メニューの設定",
        general = {
            label = "一般",
            description = "すべてのメニューの設定：言語、単位、操作。",
        },
        resource = {
            description = "このリソースのメニューの設定。",
        },
        source = {
            player = "{value}（自分で選択）",
            server = "{value}（サーバーの設定）",
            game = "{value}（ゲームの設定）",
        },
        language = {
            label = "言語",
            description = "メニュー独自のテキストの言語です。ゲームのテキストはゲームの言語のままです。",
            game = "{value}（ゲームの言語）",
            gameLabel = "ゲームの言語",
            gameDescription = "ゲームで設定された言語に従います。",
            pickDescription = "メニュー独自のテキストをこの言語で表示します。",
        },
        units = {
            label = "単位",
            description = "距離、速度、重さ、温度、時刻の単位です。",
            default = "デフォルト",
            picked = "{total}件中{count}件を選択",
            metric = "メートル法",
            imperial = "ヤード・ポンド法",
            hours24 = "24時間",
            hours12 = "12時間",
            measurements = {
                label = "距離と速度",
                description = "メートル、キロメートル、km/h、またはフィート、マイル、mph。",
            },
            weight = {
                label = "重さ",
                description = "キログラムまたはポンド。",
            },
            temperature = {
                label = "温度",
                description = "摂氏または華氏。",
            },
            clock = {
                label = "時計",
                description = "24時間制または12時間制の時刻。",
            },
        },
        holdToClose = {
            label = "長押しで閉じる",
            description = "戻るを長押しすると、どこからでもメニュー全体が閉じます。一部のメニューではオフになります。オフでも、戻るが使えない場所では機能します。",
        },
    },
}
