-- The API reference pages of native-hub. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "hub",
    source = "resources/native-hub/client/api.lua",
    pages = {
        {
            file = "native-hub.md",
            title = "NativeHub",
            intro = {
                "The global `NativeHub` table that `@native-hub/client/api.lua` defines in your resource, the",
                "rewards tile's handle that `NativeHub.GetTile` gives back and the coupon handles that",
                "`NativeHub.AddCoupon` gives back. Every key has its own setter and getter:",
                '`coupon:SetName(value)` is `coupon:Set("name", value)`. The keys are on',
                "[The Hub & Rewards Tile](/hub/pages/hub) and [Coupons](/hub/pages/coupons).",
            },
            tables = {
                { name = "NativeHub", call = "NativeHub.", separator = ".", heading = "NativeHub" },
                { name = "Tile", call = "tile:", separator = ":", heading = "Rewards Tile" },
                { name = "Coupon", call = "coupon:", separator = ":", heading = "Coupon" },
            },
        },
    },
}
