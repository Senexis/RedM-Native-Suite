-- The API reference pages of native-translate. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "translate",
    source = "resources/native-translate/client/api.lua",
    pages = {
        {
            file = "native-translate.md",
            title = "NativeTranslate",
            intro = {
                "The global `NativeTranslate` table that `@native-translate/client/api.lua` defines in your",
                "resource.",
            },
            tables = {
                {
                    name = "NativeTranslate",
                    call = "NativeTranslate.",
                    separator = ".",
                    heading = "NativeTranslate",
                },
            },
        },
    },
}
