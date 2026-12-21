-- The API reference pages of native-wanted. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "wanted",
    pages = {
        {
            file = "client.md",
            title = "NativeWanted (Client)",
            source = "resources/native-wanted/client/api.lua",
            intro = {
                "The global `NativeWanted` table that `@native-wanted/client/api.lua` defines in your resource's",
                "client side, the law messages' handles that `NativeWanted.GetMessage(index)` returns and the bounty",
                "hunter warning's that `NativeWanted.GetWarning()` returns and the bounty line's that",
                "`NativeWanted.GetBounty()` returns. Their keys are on [The Law Messages](/wanted/display/messages),",
                "[The Bounty Hunter Warning](/wanted/display/warning) and [The Bounty Line](/wanted/display/bounty).",
            },
            tables = {
                { name = "NativeWanted", call = "NativeWanted.", separator = "." },
                { name = "Message", call = "message:", separator = ":", heading = "Message" },
                { name = "Warning", call = "warning:", separator = ":", heading = "Warning" },
                { name = "Bounty", call = "bounty:", separator = ":", heading = "Bounty Line" },
            },
        },
    },
}
