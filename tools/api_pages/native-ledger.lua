-- The API reference pages of native-ledger. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "ledger",
    pages = {
        {
            file = "client.md",
            title = "NativeLedger (Client)",
            source = "resources/native-ledger/client/api.lua",
            intro = {
                "The global `NativeLedger` table that `@native-ledger/client/api.lua` defines in your resource's",
                "client side, the pages that `NativeLedger.GetPage(number)` returns and the handles of their parts.",
                "Their keys are on [The Pages](/ledger/display/pages).",
            },
            tables = {
                { name = "NativeLedger", call = "NativeLedger.", separator = "." },
                { name = "Page", call = "page:", separator = ":", heading = "Page" },
                { name = "Handle", call = "handle:", separator = ":", heading = "Handle" },
                {
                    name = "Contributions",
                    call = "contributions:",
                    separator = ":",
                    heading = "Contributions",
                },
                { name = "Upgrades", call = "upgrades:", separator = ":", heading = "Upgrades" },
            },
        },
    },
}
