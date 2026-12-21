-- The example's settings: a bounty board at Valentine's sheriff office, filled
-- with posters of its own. native-bounties only shows the board and
-- its prompts; which bounties hang on it and what taking one does are this
-- example's

local Config = {
    -- The command that hangs every bounty again or turns a bounty in
    command = "bounties_example",

    -- The board: the map piece that has it, and where it stands,
    -- beside the sheriff's office in Valentine
    boardImap = "MP007_VALENTINE_BOUNTYBOARD",
    boardPosition = vector3(-272.5, 805.19, 120.16),

    -- The board's three poster props, one for each slot, and where they stand
    -- on this board. The board's scene draws all three posters on
    -- one texture, and each model shows its own part of it: slot 1 shows on the
    -- 01x model, slot 2 on 02x and slot 3 on 03x.
    -- A poster's front faces the model's +Y, so it faces out from the board with
    -- its heading turned 180 degrees from the board's (9.7). When the map has no
    -- prop within posterSearchM of a place, the example stands one there
    posters = {
        {
            model = "mp005_p_mp_bountyposter01x",
            position = vector3(-272.8902, 805.1876, 119.816),
            headingDeg = 189.0,
        },
        {
            model = "mp005_p_mp_bountyposter02x",
            position = vector3(-272.4916, 805.2509, 119.8172),
            headingDeg = 189.0,
        },
        {
            model = "mp005_p_mp_bountyposter03x",
            position = vector3(-272.1002, 805.3176, 119.8167),
            headingDeg = 189.0,
        },
    },
    posterSearchM = 0.5,

    -- How near the player must be for the board to show, and to use it
    showDistanceM = 40.0,
    useDistanceM = 2.5,

    -- How often the example checks the player's distance while away from the board
    checkIntervalMs = 500,

    -- How long the example's notices show
    noticeMs = 4000,
}
ExampleBounties.Config = Config
