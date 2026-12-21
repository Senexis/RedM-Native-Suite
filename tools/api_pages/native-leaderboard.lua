-- The API reference pages of native-leaderboard. tools/gen_api_docs.lua reads
-- this

return {
    -- The resource's folder in docs/site/
    path = "leaderboard",
    source = "resources/native-leaderboard/client/api.lua",
    pages = {
        {
            file = "native-leaderboard.md",
            title = "NativeLeaderboard",
            intro = {
                "The global `NativeLeaderboard` table that `@native-leaderboard/client/api.lua` defines in your",
                "resource, and the board that `NativeLeaderboard.Create` gives back. Once a board is replaced or",
                "removed, its methods do nothing and return `false`.",
            },
            tables = {
                {
                    name = "NativeLeaderboard",
                    call = "NativeLeaderboard.",
                    separator = ".",
                    heading = "NativeLeaderboard",
                },
                { name = "Board", call = "board:", separator = ":", heading = "Board" },
            },
        },
    },
}
