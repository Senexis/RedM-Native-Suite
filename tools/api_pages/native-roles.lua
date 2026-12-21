-- The API reference pages of native-roles. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "roles",
    pages = {
        {
            file = "client.md",
            title = "NativeRoles (Client)",
            source = "resources/native-roles/client/api.lua",
            intro = {
                "The global `NativeRoles` table that `@native-roles/client/api.lua` defines in your resource's",
                "client side.",
            },
            tables = { { name = "NativeRoles", call = "NativeRoles.", separator = "." } },
        },
        {
            file = "handles.md",
            title = "Role, Rank & Kit Item Handles",
            source = "resources/native-roles/client/api.lua",
            intro = {
                "The handles that `NativeRoles.AddRole`, `NativeRoles.GetRole`, `role:GetRank` and `role:GetKitItem`",
                "give you, and that events carry. Every key has its own setter and getter: `role:SetLocked(value)` is",
                '`role:Set("locked", value)` and `item:GetOwned()` is `item:Get("owned")`. The keys are on',
                "[Roles, Ranks & Kits](/roles/roles/roles).",
            },
            tables = {
                { name = "Role", call = "role:", separator = ":", heading = "Role" },
                { name = "Rank", call = "rank:", separator = ":", heading = "Rank" },
                { name = "Item", call = "item:", separator = ":", heading = "Kit Item" },
            },
        },
        {
            file = "server.md",
            title = "NativeRoles (Server)",
            source = "resources/native-roles/server/api.lua",
            intro = {
                "The global `NativeRoles` table that `@native-roles/server/api.lua` defines in your resource's",
                "server side.",
            },
            tables = { { name = "NativeRoles", call = "NativeRoles.", separator = "." } },
        },
    },
}
