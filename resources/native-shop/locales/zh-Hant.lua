-- Traditional Chinese texts, translated from en.lua; a missing text falls back to
-- English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "無法開啟此選單。",
        actionFailed = "出了點問題。",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "已取消。",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "選擇一個答案",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "使用現金",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "啟用",
        disable = "停用",
        required = "請輸入一個值。",
        number = "請輸入一個數字。",
        integer = "請輸入一個整數。",
        coords = "請按 x, y, z 輸入座標。",
        between = "請輸入 {min} 到 {max} 之間的數字。",
        atLeast = "請輸入 {min} 或以上。",
        atMost = "請輸入 {max} 或以下。",
        type = "輸入",
        typeOption = "請輸入選項的名稱或編號。",
        noOption = "沒有與「{text}」相符的選項。",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "此清單仍在載入。準備就緒後，其內容會顯示在這裡。",
            tooltip = "請稍候",
        },
        empty = {
            label = "空",
            description = "此清單目前為空。",
            tooltip = "沒有可顯示的內容",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "搜尋",
        clear = "清除",
        description = "只顯示與輸入文字相符的{name}。",
        active = "正在顯示與「{search}」相符的{name}。清除搜尋即可顯示全部。",
        tooltip = "搜尋{name}",
        items = "項目",
        noResults = {
            label = "無結果",
            description = "沒有與「{search}」相符的{name}。請減少字數，或清除搜尋。",
            tooltip = "沒有相符的{name}",
        },
    },

    sort = {
        label = "排序",
        direction = "方向",
        clear = "清除",
        standard = "標準",
        relevance = "相關度",
        ascending = "升冪",
        descending = "降冪",
        description = "依通常順序列出{name}。變更即可依其他方式排序。",
        relevanceDescription = "優先列出與「{search}」最相符的結果。變更即可依其他方式為{name}排序。",
        active = "依{sort}（{order}）列出{name}。清除排序即可還原。",
        tooltip = "選擇{name}的順序",
    },

    filter = {
        label = "篩選",
        clear = "清除",
        description = "顯示全部{name}。變更即可只顯示其中一部分。",
        active = "只顯示{filter}。清除篩選即可顯示全部{name}。",
        tooltip = "選擇要顯示的{name}",
        noResults = {
            description = "沒有屬於{filter}的{name}。請選擇其他篩選，或清除篩選。",
            searchDescription = "{filter}中沒有與「{search}」相符的{name}。請減少字數，或清除搜尋或篩選。",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "你的選單偏好",
        general = {
            label = "一般",
            description = "所有選單的設定：語言、單位和操作。",
        },
        resource = {
            description = "此資源選單的設定。",
        },
        source = {
            player = "{value}，你的選擇",
            server = "{value}，伺服器設定",
            game = "{value}，來自你的遊戲設定",
        },
        language = {
            label = "語言",
            description = "選單本身文字的語言。遊戲文字保持遊戲語言。",
            game = "{value}，遊戲語言",
            gameLabel = "遊戲語言",
            gameDescription = "跟隨遊戲中設定的語言。",
            pickDescription = "以此語言顯示選單本身的文字。",
        },
        units = {
            label = "單位",
            description = "距離、速度、重量、溫度和時間的單位。",
            default = "預設",
            picked = "已選擇 {count}/{total}",
            metric = "公制",
            imperial = "英制",
            hours24 = "24 小時制",
            hours12 = "12 小時制",
            measurements = {
                label = "距離和速度",
                description = "公尺、公里和公里/時，或英尺、英里和英里/時。",
            },
            weight = {
                label = "重量",
                description = "公斤或磅。",
            },
            temperature = {
                label = "溫度",
                description = "攝氏或華氏。",
            },
            clock = {
                label = "時鐘",
                description = "24 小時制或 12 小時制的時間。",
            },
        },
        holdToClose = {
            label = "按住關閉",
            description = "按住返回可在任何地方關閉整個選單。某些選單會關閉此功能。即使關閉，在無法使用返回的地方仍然有效。",
        },
    },
}
