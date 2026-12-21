-- The API reference pages of native-huntmap. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "huntmap",
    pages = {
        {
            file = "client.md",
            title = "NativeHuntMap (Client)",
            source = "resources/native-huntmap/client/api.lua",
            intro = {
                "The global `NativeHuntMap` table that `@native-huntmap/client/api.lua` defines in your resource's",
                "client side, and the marked areas' handles that `NativeHuntMap.GetZone(index)` returns. Their keys",
                "are on [The Marked Areas](/huntmap/display/zones).",
            },
            tables = {
                { name = "NativeHuntMap", call = "NativeHuntMap.", separator = "." },
                { name = "Zone", call = "zone:", separator = ":", heading = "Zone" },
            },
        },
    },
}
