-- The API reference pages of native-stats. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "stats",
    pages = {
        {
            file = "client.md",
            title = "NativeStats (Client)",
            source = "resources/native-stats/client/api.lua",
            intro = {
                "The global `NativeStats` table that `@native-stats/client/api.lua` defines in your resource's",
                "client side.",
            },
            tables = { { name = "NativeStats", call = "NativeStats.", separator = "." } },
        },
        {
            file = "server.md",
            title = "NativeStats (Server)",
            source = "resources/native-stats/server/api.lua",
            intro = {
                "The global `NativeStats` table that `@native-stats/server/api.lua` defines in your resource's",
                "server side.",
            },
            tables = { { name = "NativeStats", call = "NativeStats.", separator = "." } },
        },
    },
}
