-- The example's settings: the weapon inspect card for the weapon in the player's
-- hands, filled the way Red Dead Online fills it. native-inspect only shows the
-- card; the stats, the wear and the tip are this example's, read from the game.
-- Nothing here changes the weapon

local Config = {
    -- How much of a stat a fully dirty weapon loses, from 0 to 1: the bright fill
    -- shrinks by this share as the weapon gets dirty, and the red part shows what
    -- cleaning gives back
    wearEffect = 0.25,

    -- How long /inspect clean takes to show the weapon cleaned, as the game's
    -- clean prompt fills
    cleanMs = 3000,

    -- How far each stat bar's track runs. The game's track is the weapon's top
    -- value, which only its own inventory code reads; 100 shows the whole track
    statMax = 100,
}
ExampleInspect.Config = Config
