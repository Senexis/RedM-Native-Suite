-- The example's settings: how it plays the emotes the wheel uses, whether it hands
-- them to the game's own slot buttons, how the people around answer them, and gun
-- spinning. The native-emotes resource does none of this: it shows the wheel and
-- sends its events

local Config = {
    -- How kit emotes play when an emote doesn't say: "auto" (the upper body while the
    -- player moves or rides, so they keep walking; the whole body while they stand,
    -- until they move off), "upperBody", "upperBodyLoop" or "fullBody"
    playback = "auto",

    -- Put each slot's shown kit emote in the player's inventory (under EMOTE_ITEM, in
    -- its slot, as Red Dead Online's server does for the emotes a player owns) and
    -- equip it, so the game plays it from the slot's button itself, also with the
    -- wheel shut. False plays every emote from the use event instead
    gameButtons = true,

    -- Keep each player's favorites, gun spinning tricks and unequipped emotes in their
    -- storage, so they last between sessions
    remember = true,

    -- Gun spinning, as in Red Dead Online: with a gun that can be spun in hand, the
    -- game's own spin controls play the tricks of the equipped twirl kit (one gun, the
    -- left holster's, or two guns when dual is on). tricks gives each of the four
    -- trick slots a trick: 0 Reverse Spin, 1 Spin Up, 2 Reverse Spin Up, 3
    -- Alternating Flips, 4 Shoulder Toss, 5 Figure Eight, -1 none
    gunSpinning = {
        enabled = true,
        dual = true,
        tricks = { 0, 1, 2, 3 },
    },

    -- How the people around answer an emote: the one the player is locked on to, or
    -- the nearest one in front within radius meters, looks at the player for lookMs
    -- and answers as the emote's kind (a greet, a taunt, a threat, praise, something
    -- jolly or odd); a ped answers again only after cooldownMs. Met again within
    -- escalateWithinMs (0: never), a ped's answers escalate, until it leaves (leave =
    -- false keeps it there). threats weighs how a ped takes a threat, picked once per
    -- ped: scared off, cursing back (then fighting), or a fist fight at once; brawl =
    -- false never starts a fight
    reactions = {
        enabled = true,
        radius = 10.0,
        lookMs = 3000,
        cooldownMs = 2500,
        escalateWithinMs = 30000,
        leave = true,
        threats = { scared = 50, curse = 30, brawl = 20 },
        brawl = true,
    },
}
ExampleEmotes.Config = Config
