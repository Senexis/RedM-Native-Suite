-- The API reference pages of native-shelf. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "shelf",
    source = "resources/native-shelf/client/api.lua",
    pages = {
        {
            file = "native-shelf.md",
            title = "NativeShelf",
            intro = {
                "The global `NativeShelf` table that `@native-shelf/client/api.lua` defines in your resource,",
                "and the item handles that `NativeShelf.AddItem` gives back. Every key has its own setter and",
                'getter: `item:SetPrice(value)` is `item:Set("price", value)`. The keys are on',
                "[Items & the Store Mode](/shelf/pages/items).",
            },
            tables = {
                {
                    name = "NativeShelf",
                    call = "NativeShelf.",
                    separator = ".",
                    heading = "NativeShelf",
                },
                { name = "Item", call = "item:", separator = ":", heading = "Item" },
            },
        },
    },
}
