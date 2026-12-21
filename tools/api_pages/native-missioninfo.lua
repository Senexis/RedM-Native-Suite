-- The API reference pages of native-missioninfo. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "missioninfo",
    pages = {
        {
            file = "client.md",
            title = "NativeMissionInfo (Client)",
            source = "resources/native-missioninfo/client/api.lua",
            intro = {
                "The global `NativeMissionInfo` table that `@native-missioninfo/client/api.lua` defines in your",
                "resource's client side, and the screen's handle that `NativeMissionInfo.GetScreen()` returns. Its",
                "keys are on [The Mission Menu](/missioninfo/screen/menu) and [The Lobby Panel](/missioninfo/screen/lobby).",
            },
            tables = {
                { name = "NativeMissionInfo", call = "NativeMissionInfo.", separator = "." },
                { name = "Screen", call = "screen:", separator = ":", heading = "Screen" },
            },
        },
    },
}
