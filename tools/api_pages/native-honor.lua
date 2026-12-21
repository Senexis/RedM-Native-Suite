-- The API reference pages of native-honor. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "honor",
    pages = {
        {
            file = "client.md",
            title = "NativeHonor (Client)",
            source = "resources/native-honor/client/api.lua",
            intro = {
                "The global `NativeHonor` table that `@native-honor/client/api.lua` defines in your resource's",
                "client side.",
            },
            tables = { { name = "NativeHonor", call = "NativeHonor.", separator = "." } },
        },
        {
            file = "server.md",
            title = "NativeHonor (Server)",
            source = "resources/native-honor/server/api.lua",
            intro = {
                "The global `NativeHonor` table that `@native-honor/server/api.lua` defines in your resource's",
                "server side.",
            },
            tables = { { name = "NativeHonor", call = "NativeHonor.", separator = "." } },
        },
    },
}
