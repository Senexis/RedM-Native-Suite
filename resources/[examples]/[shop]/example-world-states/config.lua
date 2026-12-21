-- The world states menu's settings, read by both its client and its server side

local Config = {}
ExampleWorldStates.Config = Config

-- The chat command that opens the menu
Config.command = "world_states"

-- The ace permission needed to change a world state; anyone may look
-- Give it with `add_ace group.admin worldstates allow`
Config.permission = "worldstates"

-- How often one player may change the world: at most count changes every perMs
-- ms; more are refused with how long to wait
Config.rateLimit = { count = 20, perMs = 10000 }

-- How many game calls the client makes in one frame while it applies changes
Config.operationsPerFrame = 40

-- How often the client checks the interiors of its entity sets, in ms
Config.interiorCheckMs = 1000

-- The most results a search lists
Config.searchMaxResults = 50

-- Lists by kind or script with more world states than this open by place
Config.listSplitAt = 30

-- The Map Pieces lists: how many pieces a page lists, and how many the Nearby
-- list shows at most (within Config.inspectorDistance)
Config.piecesPerPage = 100
Config.piecesNearby = 60

-- How far from the player the inspector outlines and marks things, in meters
Config.inspectorDistance = 80.0

-- What Unlock Buildings opens: the world states that close a building, each
-- with its values that keep it closed and the value the game opens it with.
-- Only an entry at one of its closed values changes, so a building that isn't
-- there in the world mode or as the other world states have it stays away.
-- Every entry of the categories listed opens too: toggles go off, options to
-- their first
Config.unlockBuildings = {
    categories = { "lockdowns" },
    entries = {
        -- The Valentine bank's curtains, drawn at night
        { id = "valentine_bank_shutters_closed", closed = { true }, open = false },
        { id = "valentine_genstore_active", closed = { false }, open = true },
        { id = "valentine_butcher_active", closed = { false }, open = true },
        { id = "valentine_magic_lantern_door", closed = { false }, open = true },

        -- The Saint Denis doctor's office, as the online world closes it and
        -- as story mode opens it
        { id = "online_no_doctors_office", closed = { true }, open = false },
        { id = "story_std_doctors_office", closed = { false }, open = true },

        -- The Strawberry doctor: the online world's version is closed
        { id = "mp_strawberry_dr_milo", closed = { true }, open = false },

        -- The Saint Denis art exhibit: Default and Cancelled to Open
        { id = "online_art_exhibit_closed", closed = { true }, open = false },
        { id = "story_nbx_art_exhibit_cancelled", closed = { 1, 2 }, open = 3 },

        { id = "online_annesburg_settlers_house_closed", closed = { true }, open = false },
        { id = "story_annes_settlers_closed_off", closed = { true }, open = false },
        { id = "online_lone_mule_stead_cellar_closed", closed = { true }, open = false },
        { id = "story_lone_mule_cellar_doors_open", closed = { false }, open = true },
        { id = "story_serial_killer_cabin_open", closed = { false }, open = true },

        -- Fort Wallace's gates: Locked to Unlocked
        { id = "mp_fort_wallace_doors", closed = { 1 }, open = 3 },
    },
}

-- How long the screen fades out and in around a teleport, in ms
Config.teleportFadeMs = 500

-- How long a teleport waits at most for the ground to load, in ms: it lands as
-- soon as the collision there has loaded
Config.teleportWaitMs = 10000

-- The places the main menu lists, in this order: towns, then districts. A world
-- state goes under the place the game's map zones put its location in, as town
-- (zone type 1) first, then district (zone type 10); an entry's own `place`
-- wins. World states with no location go under Everywhere
Config.places = {
    { label = "Valentine", zones = { `valentine` } },
    { label = "Saint Denis", zones = { `StDenis` } },
    { label = "Rhodes", zones = { `Rhodes` } },
    { label = "Blackwater", zones = { `Blackwater` } },
    { label = "Strawberry", zones = { `Strawberry` } },
    { label = "Annesburg", zones = { `Annesburg` } },
    { label = "Van Horn", zones = { `VANHORN` } },
    { label = "Emerald Ranch", zones = { `Emerald` } },
    { label = "Lagras", zones = { `lagras` } },
    { label = "Armadillo", zones = { `Armadillo` } },
    { label = "Tumbleweed", zones = { `Tumbleweed` } },
    { label = "Wapiti", zones = { `wapiti` } },
    { label = "Manzanita Post", zones = { `Manzanita` } },
    { label = "Beecher's Hope", zones = { `BeechersHope` } },
    { label = "Braithwaite Manor", zones = { `Braithwaite` } },
    { label = "Caliga Hall", zones = { `Caliga` } },
    { label = "Butcher Creek", zones = { `Butcher` } },
    { label = "Cornwall Kerosene & Tar", zones = { `cornwall` } },
    { label = "Manicato", zones = { `Manicato` } },
    { label = "Sisika Penitentiary", zones = { `Siska` } },
    { label = "Fort Wallace", zones = { `Wallace` } },
    {
        label = "Aguasdulces",
        zones = { `AguasdulcesFarm`, `AguasdulcesRuins`, `AguasdulcesVilla` },
    },
    { label = "Bayou Nwa", zones = { `BayouNwa` } },
    { label = "Bluewater Marsh", zones = { `BluewaterMarsh` } },
    { label = "Scarlett Meadows", zones = { `scarlettMeadows` } },
    { label = "Heartlands", zones = { `Heartlands` } },
    { label = "Roanoke Ridge", zones = { `roanoke` } },
    { label = "Cumberland Forest", zones = { `Cumberland` } },
    { label = "Grizzlies East", zones = { `GrizzliesEast` } },
    { label = "Grizzlies West", zones = { `GrizzliesWest` } },
    { label = "Big Valley", zones = { `bigvalley` } },
    { label = "Great Plains", zones = { `greatPlains` } },
    { label = "Tall Trees", zones = { `TallTrees` } },
    { label = "Hennigan's Stead", zones = { `HennigansStead` } },
    { label = "Cholla Springs", zones = { `ChollaSprings` } },
    { label = "Gaptooth Ridge", zones = { `GaptoothRidge` } },
    { label = "Rio Bravo", zones = { `RioBravo` } },
    { label = "Diez Coronas", zones = { `DiezCoronas` } },
    { label = "Perdido", zones = { `Perdido` } },
    { label = "Punta Orgullo", zones = { `PuntaOrgullo` } },
    { label = "Guarma", zones = { `GuarmaD` } },
}

-- The kinds of world state, which each row's details name, in the order List By
-- Type lists them; their names and descriptions are in locales/, under categories
Config.categories = {
    "online",
    "story",
    "lockdowns",
    "doors",
    "towns",
    "volumes",
    "homesteads",
    "hideouts",
    "camps",
    "treasure",
    "shows",
    "boats",
    "other",
    "scripts",
}
