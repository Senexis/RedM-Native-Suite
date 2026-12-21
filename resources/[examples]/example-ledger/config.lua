-- The example's settings: a camp's ledger, as the story camps keep theirs, shown
-- with native-ledger. native-ledger only shows the pages: the camp's funds, who
-- gave what and what each upgrade costs are this example's, and so is buying one

local Config = {
    -- The camp's funds when the resource starts, in dollars
    startingFunds = 250,

    -- What /ledger donate gives when it names no amount, in dollars
    donationDollars = 25,

    -- How far in front of the player the book lies, in meters, and how high above
    -- the floor (the game's scene stands the player under a book this high)
    bookDistanceM = 0.9,
    bookHeightM = 1.066,

    -- The prop the book lies on, or false for none
    tableModel = "p_crate03x",
}
ExampleLedger.Config = Config
