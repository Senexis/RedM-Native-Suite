-- The example's settings

local Config = {
    -- Opens the satchel: "/satchel_example horse", "stash" and "shop" open the other
    -- inventories, "foldertest" puts test prompts on the Keys folder's tile, "reset"
    -- gives every item back
    command = "satchel_example",

    -- The satchel's extra prompt slot of the stash's Take and Store: "extra1" (Z on
    -- a keyboard) or "extra2" (X)
    moveSlot = "extra1",

    -- The extra prompt slot of Favorite and Unfavorite on the player's items; the
    -- other slot while Take and Store are in this one
    favoriteSlot = "extra2",

    -- How long a refused Take or Store shows its notice
    noticeMs = 3000,
}
ExampleSatchel.Config = Config
