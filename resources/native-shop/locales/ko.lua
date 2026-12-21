-- Korean texts, translated from en.lua; a missing text falls back to English

return {
    -- What the player is told when a menu can't open because its items builder failed,
    -- and the tooltip of a row whose action failed without saying why
    menus = {
        failed = "이 메뉴를 열 수 없습니다.",
        actionFailed = "문제가 발생했습니다.",
    },

    -- What a busy row or a busy menu shows on the row it was pressed on once the
    -- player canceled it, until its handler shows a result of its own
    busy = {
        canceled = "취소했습니다.",
    },

    -- The footer of the rows of NativeShop.Confirm and NativeShop.Ask when the
    -- caller gives none
    dialogs = {
        tooltip = "답변 선택",
    },

    -- Prices: the Toggle prompt that switches a price converted to gold back to cash
    -- (the game's own "Use Gold" switches it to gold)
    prices = {
        useCash = "현금 사용",
    },

    -- Value rows: what Select does on a toggle row, and why what was typed on an
    -- input row is not kept; min and max are the numbers the input allows. type is
    -- the prompt that opens the keyboard on a range or options row, typeOption the
    -- keyboard's description on options, and noOption why nothing was chosen; text
    -- is what the player typed
    values = {
        enable = "활성화",
        disable = "비활성화",
        required = "값을 입력하세요.",
        number = "숫자를 입력하세요.",
        integer = "정수를 입력하세요.",
        coords = "좌표를 x, y, z 형식으로 입력하세요.",
        between = "{min}에서 {max} 사이의 숫자를 입력하세요.",
        atLeast = "{min} 이상을 입력하세요.",
        atMost = "{max} 이하를 입력하세요.",
        type = "입력",
        typeOption = "옵션의 이름이나 번호를 입력하세요.",
        noOption = '"{text}"와(과) 일치하는 옵션이 없습니다.',
    },

    -- The rows a list shows in place of its items: Loading while they are on their
    -- way, and Empty when the open menu has none
    lists = {
        loading = {
            description = "이 목록을 아직 불러오는 중입니다. 준비되는 대로 여기에 표시됩니다.",
            tooltip = "잠시 기다려 주세요",
        },
        empty = {
            label = "비어 있음",
            description = "지금은 이 목록에 아무것도 없습니다.",
            tooltip = "표시할 항목 없음",
        },
    },

    -- The search a menu can have: its Search row, the prompt that clears it, and the
    -- row shown when nothing matches; name is what the menu searches, such as
    -- "players", and search is what the player typed
    search = {
        label = "검색",
        clear = "지우기",
        description = "입력한 글자와 일치하는 {name} 항목만 표시합니다.",
        active = "검색어 '{search}'에 일치하는 {name} 목록입니다. 검색을 지우면 모두 표시됩니다.",
        tooltip = "{name} 검색",
        items = "항목",
        noResults = {
            label = "결과 없음",
            description = "검색어 '{search}'에 일치하는 {name} 항목이 없습니다. 글자 수를 줄이거나 검색을 지우세요.",
            tooltip = "일치하는 {name} 없음",
        },
    },

    sort = {
        label = "정렬",
        direction = "방향",
        clear = "지우기",
        standard = "표준",
        relevance = "관련성",
        ascending = "오름차순",
        descending = "내림차순",
        description = "{name} 항목을 기본 순서로 표시합니다. 바꾸면 다른 기준으로 정렬합니다.",
        relevanceDescription = "검색어 '{search}'에 가장 잘 맞는 항목을 먼저 표시합니다. 바꾸면 {name} 항목을 다른 기준으로 정렬합니다.",
        active = "{name} 항목을 {sort} 기준({order})으로 표시합니다. 정렬을 지우면 되돌아갑니다.",
        tooltip = "{name} 정렬 순서 선택",
    },

    filter = {
        label = "필터",
        clear = "지우기",
        description = "{name} 항목을 모두 표시합니다. 바꾸면 일부만 표시합니다.",
        active = "{filter}만 표시하는 중입니다. 필터를 지우면 {name} 항목을 모두 표시합니다.",
        tooltip = "표시할 {name} 항목 선택",
        noResults = {
            description = "{filter}에 해당하는 {name} 항목이 없습니다. 다른 필터를 고르거나 필터를 지우세요.",
            searchDescription = "{filter}의 {name} 항목 중 '{search}'에 일치하는 항목이 없습니다. 글자 수를 줄이거나 검색 또는 필터를 지우세요.",
        },
    },

    -- The core's settings menu, where the player picks their own preferences. value
    -- is what a setting is now, such as "English" or "Metric"; count and total are
    -- how many units settings the player picked, of how many
    settings = {
        subtitle = "내 메뉴 환경설정",
        general = {
            label = "일반",
            description = "모든 메뉴의 설정: 언어, 단위, 조작.",
        },
        resource = {
            description = "이 리소스 메뉴의 설정.",
        },
        source = {
            player = "{value}, 직접 선택",
            server = "{value}, 서버 설정",
            game = "{value}, 게임 설정 기준",
        },
        language = {
            label = "언어",
            description = "메뉴 자체 텍스트의 언어입니다. 게임 텍스트는 게임 언어로 유지됩니다.",
            game = "{value}, 게임 언어",
            gameLabel = "게임 언어",
            gameDescription = "게임에 설정된 언어를 따릅니다.",
            pickDescription = "메뉴 자체 텍스트를 이 언어로 표시합니다.",
        },
        units = {
            label = "단위",
            description = "거리, 속도, 무게, 온도, 시각의 단위입니다.",
            default = "기본값",
            picked = "{total}개 중 {count}개 선택",
            metric = "미터법",
            imperial = "야드파운드법",
            hours24 = "24시간",
            hours12 = "12시간",
            measurements = {
                label = "거리 및 속도",
                description = "미터, 킬로미터, km/h 또는 피트, 마일, mph.",
            },
            weight = {
                label = "무게",
                description = "킬로그램 또는 파운드.",
            },
            temperature = {
                label = "온도",
                description = "섭씨 또는 화씨.",
            },
            clock = {
                label = "시계",
                description = "24시간제 또는 12시간제 시각.",
            },
        },
        holdToClose = {
            label = "길게 눌러 닫기",
            description = "뒤로를 길게 누르면 어디서든 메뉴 전체가 닫힙니다. 일부 메뉴는 이를 끕니다. 꺼져 있어도 뒤로를 쓸 수 없는 곳에서는 작동합니다.",
        },
    },
}
