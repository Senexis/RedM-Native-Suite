-- The API reference pages of native-documents. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "documents",
    source = "resources/native-documents/client/api.lua",
    pages = {
        {
            file = "native-documents.md",
            title = "NativeDocuments",
            intro = {
                "The global `NativeDocuments` table that `@native-documents/client/api.lua` defines in your",
                "resource, and the document handle that `NativeDocuments.Open` returns.",
            },
            tables = {
                {
                    name = "NativeDocuments",
                    call = "NativeDocuments.",
                    separator = ".",
                    heading = "NativeDocuments",
                },
                { name = "Document", call = "document:", separator = ":", heading = "Document" },
            },
        },
    },
}
