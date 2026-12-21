-- The API reference pages of native-rank. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "rank",
    pages = {
        {
            file = "client.md",
            title = "NativeRank (Client)",
            source = "resources/native-rank/client/api.lua",
            intro = {
                "The global `NativeRank` table that `@native-rank/client/api.lua` defines in your resource's",
                "client side. See [The Bar's Keys](/rank/bar/values) for the keys the bar takes.",
            },
            tables = { { name = "NativeRank", call = "NativeRank.", separator = "." } },
        },
        {
            file = "server.md",
            title = "NativeRank (Server)",
            source = "resources/native-rank/server/api.lua",
            intro = {
                "The global `NativeRank` table that `@native-rank/server/api.lua` defines in your resource's",
                "server side. See [From the Server](/rank/bar/server).",
            },
            tables = { { name = "NativeRank", call = "NativeRank.", separator = "." } },
        },
    },
}
