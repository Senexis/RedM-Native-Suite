-- The API reference pages of native-location. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "location",
    pages = {
        {
            file = "client.md",
            title = "NativeLocation (Client)",
            source = "resources/native-location/client/api.lua",
            intro = {
                "The global `NativeLocation` table that `@native-location/client/api.lua` defines in your resource's",
                "client side, and the location bar's handle that `NativeLocation.GetBar()` returns. The bar's keys",
                "are on [The Location Bar](/location/bar/bar).",
            },
            tables = {
                { name = "NativeLocation", call = "NativeLocation.", separator = "." },
                { name = "Bar", call = "bar:", separator = ":", heading = "Bar" },
            },
        },
    },
}
