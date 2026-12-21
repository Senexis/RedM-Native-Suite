-- The API reference pages of native-abilities. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "abilities",
    pages = {
        {
            file = "client.md",
            title = "NativeAbilities (Client)",
            source = "resources/native-abilities/client/api.lua",
            intro = {
                "The global `NativeAbilities` table that `@native-abilities/client/api.lua` defines in your resource's",
                "client side.",
            },
            tables = { { name = "NativeAbilities", call = "NativeAbilities.", separator = "." } },
        },
        {
            file = "handles.md",
            title = "Card, Tier & Slot Handles",
            source = "resources/native-abilities/client/api.lua",
            intro = {
                "The handles that `NativeAbilities.GetCard`, `NativeAbilities.GetSlot` and `card:GetTier` give you, and",
                "that events carry. Every key has its own setter and getter: `card:SetOwned(value)` is",
                '`card:Set("owned", value)` and `slot:GetLocked()` is `slot:Get("locked")`. The keys are on',
                "[Cards & Slots](/abilities/cards/cards).",
            },
            tables = {
                { name = "Card", call = "card:", separator = ":", heading = "Card" },
                { name = "Tier", call = "tier:", separator = ":", heading = "Tier" },
                { name = "Slot", call = "slot:", separator = ":", heading = "Slot" },
            },
        },
        {
            file = "server.md",
            title = "NativeAbilities (Server)",
            source = "resources/native-abilities/server/api.lua",
            intro = {
                "The global `NativeAbilities` table that `@native-abilities/server/api.lua` defines in your resource's",
                "server side.",
            },
            tables = { { name = "NativeAbilities", call = "NativeAbilities.", separator = "." } },
        },
    },
}
