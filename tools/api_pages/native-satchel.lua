-- The API reference pages of native-satchel. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "satchel",
    pages = {
        {
            file = "client.md",
            title = "NativeSatchel (Client)",
            source = "resources/native-satchel/client/api.lua",
            intro = {
                "The global `NativeSatchel` table that `@native-satchel/client/api.lua` defines in your resource's",
                "client side.",
            },
            tables = { { name = "NativeSatchel", call = "NativeSatchel.", separator = "." } },
        },
        {
            file = "server.md",
            title = "NativeSatchel (Server)",
            source = "resources/native-satchel/server/api.lua",
            intro = {
                "The global `NativeSatchel` table that `@native-satchel/server/api.lua` defines in your resource's",
                "server side.",
            },
            tables = { { name = "NativeSatchel", call = "NativeSatchel.", separator = "." } },
        },
    },
}
