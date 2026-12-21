-- The example's settings: a sample camp, online options and playlists on the
-- game's player menu. native-playermenu only shows the menu; the camp, the
-- options and what the rows do are this example's

local Config = {
    -- The camp's daily fee for each size, in dollars
    smallFee = 0.25,
    largeFee = 1.0,

    -- What moving the camp costs, in dollars
    locationPrice = 2.0,

    -- The camp locations: an id (its text in locales/en.lua) and its picture
    locations = {
        { id = "bigValley", image = { "menu_camp_textures", "camp_district_big_valley" } },
        { id = "heartlands", image = { "menu_camp_textures", "camp_district_heartlands" } },
        { id = "roanoke", image = { "menu_camp_textures", "camp_district_roanoke" } },
    },

    -- The playlists Jobs shows, and the ones it shows grayed out
    playlists = { "showdown", "race", "story", "onCall" },
    disabledPlaylists = { story = true },

    -- The players Players lists, with their rank; you show first, with yours
    players = {
        { id = "you", rank = 24 },
        { id = "sadie", name = "Sadie Adler", rank = 42, color = "COLOR_YELLOW" },
        { id = "charles", name = "Charles Smith", rank = 17 },
    },

    -- The posses nearby: an id (its name in locales/en.lua), its members (the
    -- players above) and whether you lead it. Joining one moves you into it
    posses = {
        { id = "riders", members = { "sadie", "charles" }, seats = 7 },
        { id = "drifters", members = { "charles" }, seats = 4 },
    },

    -- What forming a posse costs, in dollars
    posseFee = 2.0,

    -- What a moonshine shack costs, in dollars
    shackPrice = 25.0,

    -- What the legendary Free Roam mission costs, in Capitale
    legendaryCost = 15,

    -- The post office's letters: an id (its title and sender in locales/en.lua)
    -- and its picture; collecting one removes it
    letters = {
        { id = "sadie", image = { "inventory_items_mp", "folder_letters_cloud" } },
        { id = "charles", image = { "inventory_items_mp", "folder_letters_cloud" } },
        { id = "bank", image = { "inventory_items_mp", "folder_letters_cloud" } },
    },

    -- The invites: an id (its texts in locales/en.lua), its row's picture, the
    -- tabs it shows on (1 All, 2 Game Invites, 3 Posse Invites), who sent it
    -- (an id in locales/en.lua; it gives the row the profile prompt) and its
    -- details card's picture. An invite without a card has Select, not View
    invites = {
        {
            id = "race",
            image = { "blips_mp", "BLIP_MP_PLAYLIST_RACES" },
            tab = { 1, 2 },
            from = "sadie",
            details = { "menu_camp_textures", "camp_district_heartlands" },
        },
        {
            id = "posse",
            image = { "blips_mp", "BLIP_MP_BASE" },
            tab = { 1, 3 },
            from = "charles",
            details = { "menu_camp_textures", "camp_district_big_valley" },
        },
        { id = "bounty", image = { "blips_mp", "BLIP_MP_PREDATOR_HUNT_MASK" }, tab = { 1, 2 } },
    },

    -- The poker game's buy-in, in dollars
    pokerBuyIn = "10.00",

    -- The walk styles and gun spinning tricks the player can pick: an id and the
    -- game's text key for its name
    walkStyles = {
        { id = "default", label = "PLAYER_WALK_TYPES_DEFAULT" },
        { id = "casual", label = "PLAYER_WALK_TYPES_CASUAL" },
        { id = "gunslinger", label = "PLAYER_WALK_TYPES_GUNSLINGER" },
        { id = "refined", label = "PLAYER_WALK_TYPES_REFINED" },
        { id = "drunk", label = "PLAYER_WALK_TYPES_DRUNK" },
    },
    tricks = {
        { id = "reverseSpin", label = "KIT_EMOTE_TWIRL_GUN_VAR_A" },
        { id = "spinUp", label = "KIT_EMOTE_TWIRL_GUN_VAR_B" },
        { id = "reverseSpinUp", label = "KIT_EMOTE_TWIRL_GUN_VAR_C" },
        { id = "alternatingFlips", label = "KIT_EMOTE_TWIRL_GUN_VAR_D" },
    },

    -- The emotes of each emote type: an id, the kit emote (the game's name for
    -- it) and its picture in the game's multiwheel_emotes dictionary, as
    -- example-emotes gives them to the emote wheel
    emotes = {
        greets = {
            { id = "fancyBow", kit = "KIT_EMOTE_GREET_FANCY_BOW_1", image = "EMOTE_BOW" },
            {
                id = "flyingKiss",
                kit = "KIT_EMOTE_GREET_FLYING_KISS_1",
                image = "EMOTE_GREET_FLYING_KISS_1",
            },
            {
                id = "gentleWave",
                kit = "KIT_EMOTE_GREET_GENTLEWAVE_1",
                image = "EMOTE_GREET_GENTLEWAVE",
            },
        },
        taunts = {
            {
                id = "bestShot",
                kit = "KIT_EMOTE_TAUNT_BEST_SHOT_1",
                image = "EMOTE_TAUNT_BEST_SHOT_1",
            },
            { id = "chicken", kit = "KIT_EMOTE_TAUNT_CHICKEN_1", image = "EMOTE_TAUNT_CHICKEN" },
        },
        actions = {
            {
                id = "airBanjo",
                kit = "KIT_EMOTE_ACTION_AIR_BANJO_1",
                image = "EMOTE_ACTION_AIR_BANJO_1",
            },
            { id = "beckon", kit = "KIT_EMOTE_ACTION_BECKON_1", image = "EMOTE_ACTION_BECKON_1" },
        },
        reactions = {
            {
                id = "amazed",
                kit = "KIT_EMOTE_REACTION_AMAZED_1",
                image = "EMOTE_REACTION_AMAZED_1",
            },
            {
                id = "applause",
                kit = "KIT_EMOTE_REACTION_APPLAUSE_1",
                image = "EMOTE_REACTION_APPLAUSE",
            },
        },
    },
}
ExamplePlayermenu.Config = Config
