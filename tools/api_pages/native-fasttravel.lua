-- The API reference pages of native-fasttravel. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "fasttravel",
    pages = {
        {
            file = "client.md",
            title = "NativeFastTravel (Client)",
            source = "resources/native-fasttravel/client/api.lua",
            intro = {
                "The global `NativeFastTravel` table that `@native-fasttravel/client/api.lua` defines in your",
                "resource's client side.",
            },
            tables = {
                { name = "NativeFastTravel", call = "NativeFastTravel.", separator = "." },
            },
        },
    },
}
