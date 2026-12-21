-- The API reference pages of native-lobby. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "lobby",
    pages = {
        {
            file = "client.md",
            title = "NativeLobby (Client)",
            source = "resources/native-lobby/client/api.lua",
            intro = {
                "The global `NativeLobby` table that `@native-lobby/client/api.lua` defines in your resource's",
                "client side, and the handles its `Get*` functions return: one for each row, prompt, timer, game",
                "option, player option, team, player, outfit, side page, loadout slot and side page row. Their keys",
                "are on [The Main Page](/lobby/menu/main), [Teams & Players](/lobby/menu/players),",
                "[Options & Outfits](/lobby/menu/options), [Stable & Inventory](/lobby/menu/stable),",
                "[Loadout & Purchases](/lobby/menu/loadout) and [Missions & Invites](/lobby/menu/missions).",
            },
            tables = {
                { name = "NativeLobby", call = "NativeLobby.", separator = "." },
                { name = "Handle", call = "handle:", separator = ":", heading = "Handle" },
            },
        },
    },
}
