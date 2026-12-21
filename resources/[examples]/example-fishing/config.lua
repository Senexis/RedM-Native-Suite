-- The example's settings: the fish info card for a catch, filled the way Red Dead
-- Online fills it. native-fishing only shows the card; the fish, its weight and
-- when the card goes are this example's. Nothing here catches a fish or gives one

local Config = {
    -- The fish /fish catches when the command names none, or false for a random
    -- one: a key of client/fish.lua
    fish = false,

    -- How many decimals the weight shows
    weightDecimals = 1,

    -- The controls of the Keep and Throw Back prompts: E and F on a keyboard, the
    -- keys fishing_core's own fishing controls use. Those controls only work while
    -- the player is fishing, so the prompts don't show with them outside it
    controls = {
        keep = "INPUT_CONTEXT_Y",
        release = "INPUT_CONTEXT_B",
    },
}
ExampleFishing.Config = Config
