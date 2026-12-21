-- The example's settings: a treasure hunt and Red Dead Online's legendary animal
-- map, shown with native-huntmap. native-huntmap only shows the areas: which ones
-- are marked, and what each one shows, are this example's, as the game's own
-- script decides them from what the player has unlocked

local Config = {
    -- How many areas a treasure hunt marks
    treasureAreas = 3,

    -- Whether the player is told what a command marked, at the top left
    notify = true,

    -- How long that notice stays
    notifyDurationMs = 4000,
}
ExampleHuntMap.Config = Config
