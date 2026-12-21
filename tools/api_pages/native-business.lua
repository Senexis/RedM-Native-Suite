-- The API reference pages of native-business. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "business",
    source = "resources/native-business/client/api.lua",
    pages = {
        {
            file = "native-business.md",
            title = "NativeBusiness",
            intro = {
                "The global `NativeBusiness` table that `@native-business/client/api.lua` defines in your",
                "resource, the board that `NativeBusiness.Show` gives back and the menu that",
                "`NativeBusiness.OpenTrader` gives back. Once a board is hidden or replaced, or a menu",
                "closed, its methods do nothing and return `false`.",
            },
            tables = {
                {
                    name = "NativeBusiness",
                    call = "NativeBusiness.",
                    separator = ".",
                    heading = "NativeBusiness",
                },
                { name = "Board", call = "board:", separator = ":", heading = "Board" },
                { name = "Menu", call = "menu:", separator = ":", heading = "Trader Menu" },
            },
        },
    },
}
