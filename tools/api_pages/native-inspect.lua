-- The API reference pages of native-inspect. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "inspect",
    pages = {
        {
            file = "client.md",
            title = "NativeInspect (Client)",
            source = "resources/native-inspect/client/api.lua",
            intro = {
                "The global `NativeInspect` table that `@native-inspect/client/api.lua` defines in your",
                "resource's client side, and the weapon inspect card's handle that `NativeInspect.GetCard()`",
                "returns. Its keys are on [The Inspect Card](/inspect/card/card).",
            },
            tables = {
                { name = "NativeInspect", call = "NativeInspect.", separator = "." },
                { name = "Card", call = "card:", separator = ":", heading = "Card" },
            },
        },
    },
}
