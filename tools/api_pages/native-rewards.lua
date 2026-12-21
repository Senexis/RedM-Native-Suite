-- The API reference pages of native-rewards. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "rewards",
    pages = {
        {
            file = "client.md",
            title = "NativeRewards (Client)",
            source = "resources/native-rewards/client/api.lua",
            intro = {
                "The global `NativeRewards` table that `@native-rewards/client/api.lua` defines in your resource's",
                "client side.",
            },
            tables = { { name = "NativeRewards", call = "NativeRewards.", separator = "." } },
        },
        {
            file = "handles.md",
            title = "Pass, Rank, Reward & Tile Handles",
            source = "resources/native-rewards/client/api.lua",
            intro = {
                "The handles that `NativeRewards.SetPass`, `NativeRewards.GetPass`, `pass:GetRank`, `rank:GetReward`",
                "and `NativeRewards.GetTile` give you, and that events carry. Every key has its own setter and getter:",
                '`reward:SetOwned(value)` is `reward:Set("owned", value)`, `reward:Set({ owned = true })` sets',
                'several, and `pass:GetVip()` is `pass:Get("vip")`. The keys are on [The Pass](/rewards/pass/passes).',
            },
            tables = {
                { name = "Pass", call = "pass:", separator = ":", heading = "Pass" },
                { name = "Rank", call = "rank:", separator = ":", heading = "Rank" },
                { name = "Reward", call = "reward:", separator = ":", heading = "Reward" },
                { name = "Tile", call = "tile:", separator = ":", heading = "Progress Tile" },
            },
        },
        {
            file = "server.md",
            title = "NativeRewards (Server)",
            source = "resources/native-rewards/server/api.lua",
            intro = {
                "The global `NativeRewards` table that `@native-rewards/server/api.lua` defines in your resource's",
                "server side.",
            },
            tables = { { name = "NativeRewards", call = "NativeRewards.", separator = "." } },
        },
    },
}
