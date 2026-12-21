-- The API reference pages of native-emotes. tools/gen_api_docs.lua reads this

return {
    -- The resource's folder in docs/site/
    path = "emotes",
    source = "resources/native-emotes/client/api.lua",
    pages = {
        {
            file = "native-emotes.md",
            title = "NativeEmotes",
            intro = {
                "The global `NativeEmotes` table that `@native-emotes/client/api.lua` defines in your resource,",
                "and the handles of the emotes `NativeEmotes.AddEmote` gives back, the wheel and its slots. Every",
                'key has its own setter and getter: `emote:SetFavorite(true)` is `emote:Set("favorite", true)`. The',
                "keys are on [Emotes](/emotes/wheel/emotes) and [The Wheel & Slots](/emotes/wheel/slots).",
            },
            tables = {
                {
                    name = "NativeEmotes",
                    call = "NativeEmotes.",
                    separator = ".",
                    heading = "NativeEmotes",
                },
                { name = "Emote", call = "emote:", separator = ":", heading = "Emote" },
                { name = "Wheel", call = "wheel:", separator = ":", heading = "Wheel" },
                { name = "Slot", call = "slot:", separator = ":", heading = "Slot" },
            },
        },
    },
}
