-- The example's settings: the store it stocks and what its goods cost. The goods
-- on the Valentine general store's shelves are the interior's entity sets, which
-- the game's shop script turns on; RedM runs no shop script, so the example does

local Config = {
    -- A point inside the store, to find its interior
    store = vector3(-322.5, 803.0, 118.0),

    -- The store's entity sets that hold its shelf goods, each with its dressing
    sets = {
        "_s_canbeans01x_group",
        "_s_canbeans01_dressing",
        "_s_crackers01x_group",
        "_s_crackers01x_dressing",
        "_s_biscuits01x_group",
        "_s_biscuits01x_dressing",
        "_s_canpeaches01x_group",
        "_s_canpeaches01x_dressing",
        "_s_cancorn01x_group",
        "_s_cancorn01x_dressing",
        "_p_bread06x_group",
        "_p_bread06x_dressing",
        "_p_tin_pomade01x_group",
        "_p_tin_pomade01x_dressing",
    },

    -- The goods and their prices in dollars
    items = {
        consumable_bread_roll = 0.25,
        consumable_biscuit_box = 0.75,
        consumable_crackers = 0.6,
        consumable_peaches_can = 0.9,
        consumable_sweet_corn_can = 0.8,
        consumable_baked_beans_can = 0.85,
        consumable_hair_grease = 2.0,
    },

    -- How much of the price /shelf sale takes off
    saleDiscount = 0.5,

    -- The ammo line /shelf ammo shows on the corn can's examine card
    ammo = {
        current = 12,
        max = 50,
    },
}
ExampleShelf.Config = Config
