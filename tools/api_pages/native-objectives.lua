-- The API reference pages of native-objectives. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "objectives",
    source = "resources/native-objectives/client/api.lua",
    pages = {
        {
            file = "native-objectives.md",
            title = "NativeObjectives",
            intro = {
                "The global `NativeObjectives` table that `@native-objectives/client/api.lua` defines in your",
                "resource, and the objective that `NativeObjectives.Show` gives back. Once an objective is hidden",
                "or replaced, its methods do nothing and return `false`.",
            },
            tables = {
                {
                    name = "NativeObjectives",
                    call = "NativeObjectives.",
                    separator = ".",
                    heading = "NativeObjectives",
                },
                { name = "Objective", call = "objective:", separator = ":", heading = "Objective" },
            },
        },
    },
}
