-- The kinds of card a blip can have: each is one of the map's card templates
-- (map_card_*), which its Template attribute names. Every one shows a title, a
-- subtitle, a picture and a body; RawSubtitle and RawBody say whether its subtitle
-- and body show the string itself (RawText) instead of a label key, and Prompt
-- whether it has the job prompt and the stickers

local Enum <const> = NativeLib.Enum

local CardTypes = Enum.New({
    "mission",
    "town",
    "job",
    "player",
    "playlist",
})
NativeMap.CardTypes = CardTypes

CardTypes:AddAttribute("Template", {
    mission = "map_card_mission",
    town = "map_card_town",
    job = "map_card_mp_mission",
    player = "map_card_player",
    playlist = "map_card_mp_playlist",
})

CardTypes:AddAttribute("RawSubtitle", {
    mission = false,
    town = false,
    job = true,
    player = true,
    playlist = false,
})

CardTypes:AddAttribute("RawBody", {
    mission = false,
    town = false,
    job = true,
    player = false,
    playlist = false,
})

CardTypes:AddAttribute("Prompt", {
    mission = false,
    town = false,
    job = false,
    player = false,
    playlist = true,
})
