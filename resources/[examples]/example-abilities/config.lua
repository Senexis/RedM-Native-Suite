-- The example's settings: its commands, and the rules this server's abilities
-- follow. The native-abilities resource knows none of this: it shows what the
-- example sets

local Config = {
    -- Opens the abilities app; "/abilities view <id>" opens another player's loadout
    command = "abilities",

    -- Changes a player's rank, XP, money and cards, to try every rule. Restricted:
    -- allow it with
    --   add_ace group.admin command.abilities_admin allow
    adminCommand = "abilities_admin",

    -- What a player's wallet holds the first time. The wallet is kept in memory and
    -- forgotten when the resource stops: a real server charges its own money instead
    startCash = 1000,
    startGold = 20,

    -- Each tier's price in dollars, and the XP a card needs at the tier before to
    -- upgrade to it, as Red Dead Online has them. "gold" prices (/abilities_admin
    -- gold) cost goldPrices bars
    tiers = {
        { cash = 50 },
        { cash = 350, xp = 2500 },
        { cash = 500, xp = 10000 },
    },
    goldPrices = { 5, 10, 15 },

    -- The rank each loadout slot needs: the Dead Eye slot, then the three passive
    -- slots
    slotRanks = { 0, 10, 20, 40 },

    -- Every card: the kind of slot it fits and the rank it needs, as Red Dead Online
    -- has them
    cards = {
        a_moment_to_recuperate = { kind = "active", rank = 2 },
        focus_fire = { kind = "active", rank = 2 },
        paint_it_black = { kind = "active", rank = 2 },
        slow_and_steady = { kind = "active", rank = 24 },
        quite_an_inspiration = { kind = "active", rank = 44 },
        slippery_bastard = { kind = "active", rank = 50 },
        gunslingers_choice = { kind = "passive", rank = 10 },
        horseman = { kind = "passive", rank = 10 },
        sharpshooter = { kind = "passive", rank = 10 },
        necessity_breeds = { kind = "passive", rank = 16 },
        landons_patience = { kind = "passive", rank = 18 },
        the_short_game = { kind = "passive", rank = 38 },
        hangman = { kind = "passive", rank = 42 },
        winning_streak = { kind = "passive", rank = 48 },
        come_back_stronger = { kind = "passive", rank = 10 },
        iron_lung = { kind = "passive", rank = 10 },
        kick_in_the_butt = { kind = "passive", rank = 10 },
        live_for_the_fight = { kind = "passive", rank = 10 },
        ride_like_the_wind = { kind = "passive", rank = 10 },
        peak_condition = { kind = "passive", rank = 14 },
        eye_for_an_eye = { kind = "passive", rank = 28 },
        strange_medicine = { kind = "passive", rank = 32 },
        cold_blooded = { kind = "passive", rank = 36 },
        the_gift_of_focus = { kind = "passive", rank = 40 },
        fool_me_once = { kind = "passive", rank = 10 },
        friends_for_life = { kind = "passive", rank = 10 },
        strength_in_numbers = { kind = "passive", rank = 10 },
        hunker_down = { kind = "passive", rank = 20 },
        to_fight_another_day = { kind = "passive", rank = 22 },
        the_unblinking_eye = { kind = "passive", rank = 26 },
        take_the_pain_away = { kind = "passive", rank = 34 },
        of_single_purpose = { kind = "passive", rank = 40 },
        never_without_one = { kind = "passive", rank = 46 },
    },
}
ExampleAbilities.Config = Config
