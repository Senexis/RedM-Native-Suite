-- The wheel's four slots, in the game's order (slot 0 at the top, then clockwise),
-- with what the game ties to each: the category's text, its inventory slot id, the
-- emote type its kit emotes play as (eEmoteType) and the control on the slot

local Enum <const> = NativeLib.Enum

local Categories = Enum.New({
    actions = 0,
    taunts = 1,
    reactions = 2,
    greets = 3,
})
NativeEmotes.Categories = Categories

Categories:AddAttribute("Text", {
    [Categories.actions] = "EMOTE_CATEGORY_NAME_ACTIONS",
    [Categories.taunts] = "EMOTE_CATEGORY_NAME_ANTAGONIZE",
    [Categories.reactions] = "EMOTE_CATEGORY_NAME_REACTIONS",
    [Categories.greets] = "EMOTE_CATEGORY_NAME_GREET",
})

Categories:AddAttribute("SlotId", {
    [Categories.actions] = `SLOTID_EMOTE_ACTION`,
    [Categories.taunts] = `SLOTID_EMOTE_TAUNT`,
    [Categories.reactions] = `SLOTID_EMOTE_REACT`,
    [Categories.greets] = `SLOTID_EMOTE_GREET`,
})

Categories:AddAttribute("EmoteType", {
    [Categories.actions] = 1, -- EMOTE_TYPE_ACTION
    [Categories.taunts] = 2, -- EMOTE_TYPE_TAUNT
    [Categories.reactions] = 0, -- EMOTE_TYPE_REACT
    [Categories.greets] = 3, -- EMOTE_TYPE_GREET
})

Categories:AddAttribute("Control", {
    [Categories.actions] = `INPUT_EMOTE_DANCE`,
    [Categories.taunts] = `INPUT_EMOTE_TAUNT`,
    [Categories.reactions] = `INPUT_EMOTE_COMM`,
    [Categories.greets] = `INPUT_EMOTE_GREET`,
})
