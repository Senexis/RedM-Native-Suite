-- The example's settings: the camera display as Red Dead Online's camera fills
-- it. native-camera only shows the lines; the roll, the photos taken and the
-- filter are this example's. Nothing here takes a photo or opens the game's camera

local Config = {
    -- How many photos the example's camera roll holds
    rollCapacity = 30,

    -- The filter intensity /camera filter uses when the command gives none, from 0
    -- to 100
    intensity = 100,
}
ExampleCamera.Config = Config
