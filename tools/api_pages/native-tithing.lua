-- The API reference pages of native-tithing. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "tithing",
    source = "resources/native-tithing/client/api.lua",
    pages = {
        {
            file = "native-tithing.md",
            title = "NativeTithing",
            intro = {
                "The global `NativeTithing` table that `@native-tithing/client/api.lua` defines in your resource,",
                "and the panel that `NativeTithing.Show` gives back. Once a panel is hidden or replaced, its",
                "methods do nothing and return `false`.",
            },
            tables = {
                {
                    name = "NativeTithing",
                    call = "NativeTithing.",
                    separator = ".",
                    heading = "NativeTithing",
                },
                { name = "TithingPanel", call = "panel:", separator = ":", heading = "Panel" },
            },
        },
    },
}
