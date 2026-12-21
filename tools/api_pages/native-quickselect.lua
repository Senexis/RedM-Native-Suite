-- The API reference pages of native-quickselect. tools/gen_api_docs.lua reads
-- this

return {
    -- The resource's folder in docs/site/
    path = "quickselect",
    pages = {
        {
            file = "client.md",
            title = "NativeQuickSelect (Client)",
            source = "resources/native-quickselect/client/api.lua",
            intro = {
                "The global `NativeQuickSelect` table that `@native-quickselect/client/api.lua` defines in your",
                "resource's client side.",
            },
            tables = {
                { name = "NativeQuickSelect", call = "NativeQuickSelect.", separator = "." },
            },
        },
    },
}
