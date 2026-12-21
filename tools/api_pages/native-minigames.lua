-- The API reference pages of native-minigames. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "minigames",
    pages = {
        {
            file = "client.md",
            title = "NativeMinigames (Client)",
            source = "resources/native-minigames/client/api.lua",
            intro = {
                "The global `NativeMinigames` table that `@native-minigames/client/api.lua` defines in your",
                "resource's client side, the table's handle that `NativeMinigames.Open(game)` returns, and the",
                "handles of its seats, tokens, rows, timer and menu. Their keys are on",
                "[The Table](/minigames/hud/table), [The Seats](/minigames/hud/seats) and",
                "[The Totals, Timer & Menu](/minigames/hud/totals). The fillet prop screen's handle and",
                "its icons' are on [The Fillet Prop](/minigames/hud/fillet).",
            },
            tables = {
                { name = "NativeMinigames", call = "NativeMinigames.", separator = "." },
                { name = "Table", call = "tableHandle:", separator = ":", heading = "Table" },
                { name = "Seat", call = "seat:", separator = ":", heading = "Seat" },
                { name = "Part", call = "handle:", separator = ":", heading = "Every Handle" },
                {
                    name = "Fillet",
                    call = "screen:",
                    separator = ":",
                    heading = "Fillet Prop Screen",
                },
                { name = "Icon", call = "icon:", separator = ":", heading = "Fillet Prop Icon" },
            },
        },
    },
}
