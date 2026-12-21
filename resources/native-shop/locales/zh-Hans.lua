-- Simplified Chinese texts, translated from en.lua; a missing text falls back to
-- English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "无法打开此菜单。",
        actionFailed = "出了点问题。",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "已取消。",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "选择一个答案",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "使用现金",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "启用",
        disable = "停用",
        required = "请输入一个值。",
        number = "请输入一个数字。",
        integer = "请输入一个整数。",
        coords = "请按 x, y, z 输入坐标。",
        between = "请输入 {min} 到 {max} 之间的数字。",
        atLeast = "请输入 {min} 或以上。",
        atMost = "请输入 {max} 或以下。",
        type = "输入",
        typeOption = "请输入选项的名称或编号。",
        noOption = "没有与“{text}”匹配的选项。",
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "此列表仍在加载。准备就绪后，其内容会显示在这里。",
            tooltip = "请稍候",
        },
        empty = {
            label = "空",
            description = "此列表目前为空。",
            tooltip = "没有可显示的内容",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "搜索",
        clear = "清除",
        description = "只显示与输入文字相符的{name}。",
        active = "正在显示与“{search}”相符的{name}。清除搜索即可显示全部。",
        tooltip = "搜索{name}",
        items = "项目",
        noResults = {
            label = "无结果",
            description = "没有与“{search}”相符的{name}。请减少字数，或清除搜索。",
            tooltip = "没有相符的{name}",
        },
    },

    sort = {
        label = "排序",
        direction = "方向",
        clear = "清除",
        standard = "标准",
        relevance = "相关度",
        ascending = "升序",
        descending = "降序",
        description = "按通常顺序列出{name}。更改即可按其他方式排序。",
        relevanceDescription = "优先列出与“{search}”最相符的结果。更改即可按其他方式为{name}排序。",
        active = "按{sort}（{order}）列出{name}。清除排序即可还原。",
        tooltip = "选择{name}的顺序",
    },

    filter = {
        label = "筛选",
        clear = "清除",
        description = "显示全部{name}。更改即可只显示其中一部分。",
        active = "只显示{filter}。清除筛选即可显示全部{name}。",
        tooltip = "选择要显示的{name}",
        noResults = {
            description = "没有属于{filter}的{name}。请选择其他筛选，或清除筛选。",
            searchDescription = "{filter}中没有与“{search}”相符的{name}。请减少字数，或清除搜索或筛选。",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "你的菜单偏好",
        general = {
            label = "常规",
            description = "所有菜单的设置：语言、单位和操作。",
        },
        resource = {
            description = "此资源菜单的设置。",
        },
        source = {
            player = "{value}，你的选择",
            server = "{value}，服务器设置",
            game = "{value}，来自你的游戏设置",
        },
        language = {
            label = "语言",
            description = "菜单自身文本的语言。游戏文本保持游戏语言。",
            game = "{value}，游戏语言",
            gameLabel = "游戏语言",
            gameDescription = "跟随游戏中设置的语言。",
            pickDescription = "以此语言显示菜单自身的文本。",
        },
        units = {
            label = "单位",
            description = "距离、速度、重量、温度和时间的单位。",
            default = "默认",
            picked = "已选择 {count}/{total}",
            metric = "公制",
            imperial = "英制",
            hours24 = "24 小时制",
            hours12 = "12 小时制",
            measurements = {
                label = "距离和速度",
                description = "米、千米和千米/时，或英尺、英里和英里/时。",
            },
            weight = {
                label = "重量",
                description = "千克或磅。",
            },
            temperature = {
                label = "温度",
                description = "摄氏度或华氏度。",
            },
            clock = {
                label = "时钟",
                description = "24 小时制或 12 小时制的时间。",
            },
        },
        holdToClose = {
            label = "按住关闭",
            description = "按住返回可在任意位置关闭整个菜单。某些菜单会关闭此功能。即使关闭，在无法使用返回的地方仍然有效。",
        },
    },
}
