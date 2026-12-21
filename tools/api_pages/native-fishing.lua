-- The API reference pages of native-fishing. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "fishing",
    pages = {
        {
            file = "client.md",
            title = "NativeFishing (Client)",
            source = "resources/native-fishing/client/api.lua",
            intro = {
                "The global `NativeFishing` table that `@native-fishing/client/api.lua` defines in your",
                "resource's client side, and the fish info card's handle that `NativeFishing.GetCard()`",
                "returns. Its keys are on [The Fish Card](/fishing/card/card).",
            },
            tables = {
                { name = "NativeFishing", call = "NativeFishing.", separator = "." },
                { name = "Card", call = "card:", separator = ":", heading = "Card" },
            },
        },
    },
}
