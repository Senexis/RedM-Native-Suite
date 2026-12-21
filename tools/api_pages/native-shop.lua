-- The API reference pages of native-shop: which tables of its api.lua files go on
-- each page, and how a call is written there. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "shop",
    -- The file a page reads unless it names its own source
    source = "resources/native-shop/client/api.lua",
    pages = {
        {
            file = "native-shop.md",
            title = "NativeShop",
            intro = {
                "The global `NativeShop` table that `@native-shop/client/api.lua` defines in your resource.",
                "Everything else is reached through the handles its functions return.",
            },
            tables = { { name = "NativeShop", call = "NativeShop.", separator = "." } },
        },
        {
            file = "menu.md",
            title = "Menu & Item Handles",
            intro = {
                "The handles that `NativeShop.CreateMenu`, `NativeShop.GetMenu`, `menu:GetItem` and events give you.",
                "Besides the methods below, every key has its own setter and getter: `menu:SetTitle(value)` is",
                '`menu:Set("title", value)` and `item:GetPrice()` is `item:Get("price")`. See',
                "[API basics](/shop/guide/basics#setters-and-getters).",
            },
            tables = {
                { name = "Menu", call = "menu:", separator = ":", heading = "Menu" },
                { name = "Item", call = "item:", separator = ":", heading = "Item" },
            },
        },
        {
            file = "store.md",
            title = "Stores",
            intro = {
                "The methods of the stores that `NativeShop.CreateStore` gives you, besides reading and writing",
                "them as tables. See [Bound Rows](/shop/menus/bound).",
            },
            tables = { { name = "Store", call = "store:", separator = ":", heading = "Store" } },
        },
        {
            file = "server.md",
            title = "NativeShop (Server)",
            source = "resources/native-shop/server/api.lua",
            intro = {
                "The global `NativeShop` table that `@native-shop/server/api.lua` defines in your resource's server",
                "side, for [server actions](/shop/menus/server-actions) and [server menus](/shop/menus/server-menus).",
            },
            tables = { { name = "NativeShop", call = "NativeShop.", separator = "." } },
        },
    },
}
