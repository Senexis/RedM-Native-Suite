-- The example's settings: Red Dead Online's wanted display, played here as a show.
-- native-wanted only shows the messages; what they say and when they show are
-- this example's, as the game's own scripts decide them. Nothing here makes the
-- player wanted: the law, witnesses and bounty hunters are only shown

local Config = {
    -- The bounty the spotted message shows, in dollars, when /wanted spotted has
    -- none. 0 shows No Bounty
    bountyDollars = 12.5,

    -- The crime the messages name when a command has none: a key of crime in
    -- locales/en.lua
    crime = "murder",

    -- Whether the witness's message plays the game's Witness sound as it shows.
    -- The spotted message's Wanted_Spotted sound comes with its flash, which the
    -- HUD plays, so it plays either way
    playSounds = true,

    -- The bounty hunter warning's title and text, set as the example starts; false
    -- keeps the game's HUNTED and Bounty Hunters. The warning keeps the texts it
    -- first shows in a game session, so a change after that shows only on rejoin
    warningTitle = false,
    warningText = false,
}
ExampleWanted.Config = Config
