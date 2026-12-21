-- The API reference page of native-map. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "map",
    pages = {
        {
            file = "client.md",
            title = "NativeMap (Client)",
            source = "resources/native-map/client/api.lua",
            intro = {
                "The global `NativeMap` table that `@native-map/client/api.lua` defines in your resource's",
                "client side, and the card and zone handles.",
            },
            tables = {
                { name = "NativeMap", call = "NativeMap.", separator = "." },
                { name = "Card", call = "card:", separator = ":", heading = "Card" },
                { name = "Zone", call = "zone:", separator = ":", heading = "Zone" },
            },
        },
    },
}
