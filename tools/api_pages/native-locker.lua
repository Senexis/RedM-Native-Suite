-- The API reference pages of native-locker. tools/gen_api_docs.lua reads
-- this

return {
    -- The resource's folder in docs/site/
    path = "locker",
    pages = {
        {
            file = "client.md",
            title = "NativeLocker (Client)",
            source = "resources/native-locker/client/api.lua",
            intro = {
                "The global `NativeLocker` table that `@native-locker/client/api.lua` defines in your",
                "resource's client side, and the weapon handles `NativeLocker.GetWeapon(id)` returns.",
            },
            tables = {
                { name = "NativeLocker", call = "NativeLocker.", separator = "." },
                { name = "Weapon", call = "weapon:", separator = ":", heading = "Weapon" },
            },
        },
        {
            file = "server.md",
            title = "NativeLocker (Server)",
            source = "resources/native-locker/server/api.lua",
            intro = {
                "The global `NativeLocker` table that `@native-locker/server/api.lua` defines in your",
                "resource's server side.",
            },
            tables = {
                { name = "NativeLocker", call = "NativeLocker.", separator = "." },
            },
        },
    },
}
