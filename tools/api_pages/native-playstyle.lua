-- The API reference pages of native-playstyle. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "playstyle",
    pages = {
        {
            file = "client.md",
            title = "NativePlaystyle (Client)",
            source = "resources/native-playstyle/client/api.lua",
            intro = {
                "The global `NativePlaystyle` table that `@native-playstyle/client/api.lua` defines in your resource's",
                "client side, and the passive icon's handle that `NativePlaystyle.GetIcon()` returns. The icon's keys",
                "are on [The Passive Icon](/playstyle/playstyle/icon).",
            },
            tables = {
                { name = "NativePlaystyle", call = "NativePlaystyle.", separator = "." },
                { name = "Icon", call = "icon:", separator = ":", heading = "Icon" },
            },
        },
    },
}
