-- The API reference pages of native-hud. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "hud",
    source = "resources/native-hud/client/api.lua",
    pages = {
        {
            file = "native-hud.md",
            title = "NativeHud",
            intro = {
                "The global `NativeHud` table that `@native-hud/client/api.lua` defines in your resource, the",
                "HUD that `NativeHud.Show` gives back, and the score stack and rows that `NativeHud.ShowStack`",
                "gives back. Once a HUD or stack is hidden or replaced, its methods do nothing and return `false`.",
                "The bait counter is a handle of its own, from `NativeHud.GetBaitCounter()`; its keys are on",
                "[Bait Counter](/hud/parts/bait-counter).",
            },
            tables = {
                { name = "NativeHud", call = "NativeHud.", separator = ".", heading = "NativeHud" },
                { name = "Hud", call = "hud:", separator = ":", heading = "HUD" },
                { name = "Stack", call = "stack:", separator = ":", heading = "Score Stack" },
                { name = "StackRow", call = "row:", separator = ":", heading = "Score Stack Row" },
                { name = "BaitCounter", call = "bait:", separator = ":", heading = "Bait Counter" },
            },
        },
    },
}
