-- The API reference pages of native-death. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "death",
    pages = {
        {
            file = "client.md",
            title = "NativeDeath (Client)",
            source = "resources/native-death/client/api.lua",
            intro = {
                "The global `NativeDeath` table that `@native-death/client/api.lua` defines in your resource's",
                "client side, the screen's handle that `NativeDeath.GetScreen()` returns and the prompts' that",
                "`NativeDeath.GetPrompt(name)` returns. Their keys are on [The Screen](/death/screen/screen) and",
                "[The Prompts](/death/screen/prompts).",
            },
            tables = {
                { name = "NativeDeath", call = "NativeDeath.", separator = "." },
                { name = "Screen", call = "screen:", separator = ":", heading = "Screen" },
                { name = "Prompt", call = "prompt:", separator = ":", heading = "Prompt" },
            },
        },
    },
}
