-- The API reference pages of native-catalog. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "catalog",
    source = "resources/native-catalog/client/api.lua",
    pages = {
        {
            file = "native-catalog.md",
            title = "NativeCatalog",
            intro = {
                "The global `NativeCatalog` table that `@native-catalog/client/api.lua` defines in your resource.",
                "Its catalogs are reached through the handles `NativeCatalog.Create` and `NativeCatalog.Get` return.",
            },
            tables = { { name = "NativeCatalog", call = "NativeCatalog.", separator = "." } },
        },
        {
            file = "catalog.md",
            title = "Catalog Handles",
            intro = {
                "The handles that `NativeCatalog.Create`, `NativeCatalog.Get`, `catalog:GetSection`",
                "and `catalog:GetItem` give you. Every key has its own setter and getter:",
                '`catalog:SetTitle(value)` is `catalog:Set("title", value)` and `item:GetPrice()` is `item:Get("price")`.',
            },
            tables = {
                { name = "Catalog", call = "catalog:", separator = ":", heading = "Catalog" },
                {
                    name = "CatalogSection",
                    call = "section:",
                    separator = ":",
                    heading = "Section",
                },
                { name = "CatalogItem", call = "item:", separator = ":", heading = "Item" },
            },
        },
    },
}
