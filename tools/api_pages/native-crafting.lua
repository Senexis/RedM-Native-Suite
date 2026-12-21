-- The API reference pages of native-crafting. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "crafting",
    pages = {
        {
            file = "client.md",
            title = "NativeCrafting (Client)",
            source = "resources/native-crafting/client/api.lua",
            intro = {
                "The global `NativeCrafting` table that `@native-crafting/client/api.lua` defines in your resource's",
                "client side, and the recipe and menu handles. See [Recipes](/crafting/menu/recipes) for the keys",
                "an open and a recipe take.",
            },
            tables = {
                { name = "NativeCrafting", call = "NativeCrafting.", separator = "." },
                { name = "Recipe", call = "recipe:", separator = ":", heading = "Recipe" },
                { name = "Menu", call = "menu:", separator = ":", heading = "Menu" },
            },
        },
        {
            file = "server.md",
            title = "NativeCrafting (Server)",
            source = "resources/native-crafting/server/api.lua",
            intro = {
                "The global `NativeCrafting` table that `@native-crafting/server/api.lua` defines in your resource's",
                "server side. A menu the server opens has no `onCraft`; see",
                "[A menu only to look at](/crafting/menu/crafting#a-menu-only-to-look-at).",
            },
            tables = { { name = "NativeCrafting", call = "NativeCrafting.", separator = "." } },
        },
    },
}
