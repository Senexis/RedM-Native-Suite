-- The API reference pages of native-bounties. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "bounties",
    pages = {
        {
            file = "client.md",
            title = "NativeBounties (Client)",
            source = "resources/native-bounties/client/api.lua",
            intro = {
                "The global `NativeBounties` table that `@native-bounties/client/api.lua` defines in your",
                "resource's client side, and the posters' handles that `NativeBounties.GetPoster(slot)`,",
                "`NativeBounties.GetLegendaryPoster(slot)` and `NativeBounties.GetAdvert()` return. Their keys",
                "are on [The Posters](/bounties/board/posters), the prompts on",
                "[Browsing the Board](/bounties/board/browsing).",
            },
            tables = {
                { name = "NativeBounties", call = "NativeBounties.", separator = "." },
                { name = "Poster", call = "poster:", separator = ":", heading = "Poster" },
            },
        },
    },
}
