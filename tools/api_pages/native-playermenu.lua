-- The API reference pages of native-playermenu. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "playermenu",
    pages = {
        {
            file = "client.md",
            title = "NativePlayerMenu (Client)",
            source = "resources/native-playermenu/client/api.lua",
            intro = {
                "The global `NativePlayerMenu` table that `@native-playermenu/client/api.lua` defines in your",
                "resource's client side, and the page handles that `NativePlayerMenu.GetPage(id)` returns. Their",
                "keys are on [The Root Page](/playermenu/menu/root), [The Camp Pages](/playermenu/menu/camp) and",
                "[Online Options & Jobs](/playermenu/menu/options).",
            },
            tables = {
                { name = "NativePlayerMenu", call = "NativePlayerMenu.", separator = "." },
                { name = "Page", call = "page:", separator = ":", heading = "Page" },
            },
        },
    },
}
