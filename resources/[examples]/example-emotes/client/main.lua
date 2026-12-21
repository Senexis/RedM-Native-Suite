-- An emote wheel with every Red Dead Online kit emote in its slot (the dances in
-- Actions, where the game puts them), and one emote of our own. Hold the game's
-- emote control to open the wheel, point at a slot, cycle through its emotes with
-- the slot's prompt, and let go to play the one shown. native-emotes only shows
-- the wheel and sends its events: this example plays each emote it uses, hands
-- each slot's shown kit emote to the game (the inventory and the equip native) so
-- the slot buttons play it as the game does, makes the people around answer
-- (reactions.lua), keeps the player's favorites, and spins guns (spins.lua). Kit
-- emotes take their names and descriptions from the game; "Sit Down" has an onUse
-- handler instead, so it can do anything. The wheel's Manage prompt opens a
-- native-shop menu (manage.lua) laid out as the game's: each slot's emotes to
-- equip (put in the wheel) and favor, and the gun spinning tricks

local Util <const> = NativeLib.Util
local Config <const> = ExampleEmotes.Config
local Reactions <const> = ExampleEmotes.Reactions

-- Every kit emote of Red Dead Online's catalog, by slot, as { id, the kit emote,
-- its picture in the game's multiwheel_emotes dictionary, how the people around
-- take it (its reaction: "greet", "taunt", "threat", "praise", "jolly", "weird" or
-- "look") }. Gun twirls are left out: they have their own wheel, not a slot
local KIT_EMOTES <const> = {
    actions = {
        { "air_banjo", "KIT_EMOTE_ACTION_AIR_BANJO_1", "EMOTE_ACTION_AIR_BANJO_1", "jolly" },
        { "beckon", "KIT_EMOTE_ACTION_BECKON_1", "EMOTE_ACTION_BECKON_1", "greet" },
        {
            "biting_gold_coin",
            "KIT_EMOTE_ACTION_BITING_GOLD_COIN_1",
            "EMOTE_ACTION_BITING_GOLD_COIN_1",
            "look",
        },
        { "blow_kiss", "KIT_EMOTE_ACTION_BLOW_KISS_1", "EMOTE_ACTION_BLOW_KISS", "greet" },
        { "boast", "KIT_EMOTE_ACTION_BOAST_1", "EMOTE_ACTION_BOAST", "jolly" },
        {
            "check_pocket_watch",
            "KIT_EMOTE_ACTION_CHECK_POCKET_WATCH_1",
            "EMOTE_ACTION_CHECK_POCKET_WATCH_1",
            "look",
        },
        { "coin_flip", "KIT_EMOTE_ACTION_COIN_FLIP_1", "EMOTE_ACTION_COIN_FLIP", "look" },
        { "fist_pump", "KIT_EMOTE_ACTION_FIST_PUMP_1", "EMOTE_ACTION_FIST_PUMP", "jolly" },
        { "flex", "KIT_EMOTE_ACTION_FLEX_1", "EMOTE_ACTION_FLEX", "taunt" },
        { "follow_me", "KIT_EMOTE_ACTION_FOLLOW_ME_1", "EMOTE_ACTION_FOLLOW_ME", "greet" },
        { "hissyfit", "KIT_EMOTE_ACTION_HISSYFIT_1", "EMOTE_ACTION_HISSYFIT", "weird" },
        { "howl", "KIT_EMOTE_ACTION_HOWL_1", "EMOTE_ACTION_HOWL", "weird" },
        {
            "hypnosis_pocket_watch",
            "KIT_EMOTE_ACTION_HYPNOSIS_POCKET_WATCH_1",
            "EMOTE_ACTION_HYPNOSIS_POCKET_WATCH_1",
            "weird",
        },
        { "idea", "KIT_EMOTE_ACTION_IDEA_1", "EMOTE_ACTION_IDEA_1", "look" },
        { "dance_awkward_a", "KIT_EMOTE_DANCE_AWKWARD_A_1", "EMOTE_DANCE_AWKWARD_A", "jolly" },
        { "dance_carefree_a", "KIT_EMOTE_DANCE_CAREFREE_A_1", "EMOTE_DANCE_CAREFREE_A", "jolly" },
        { "dance_carefree_b", "KIT_EMOTE_DANCE_CAREFREE_B_1", "EMOTE_DANCE_CAREFREE_B", "jolly" },
        {
            "dance_confident_a",
            "KIT_EMOTE_DANCE_CONFIDENT_A_1",
            "EMOTE_DANCE_CONFIDENT_A",
            "jolly",
        },
        {
            "dance_confident_b",
            "KIT_EMOTE_DANCE_CONFIDENT_B_1",
            "EMOTE_DANCE_CONFIDENT_B",
            "jolly",
        },
        { "dance_drunk_a", "KIT_EMOTE_DANCE_DRUNK_A_1", "EMOTE_DANCE_DRUNK_A", "jolly" },
        { "dance_drunk_b", "KIT_EMOTE_DANCE_DRUNK_B_1", "EMOTE_DANCE_DRUNK_B", "jolly" },
        { "dance_formal_a", "KIT_EMOTE_DANCE_FORMAL_A_1", "EMOTE_DANCE_FORMAL_A", "jolly" },
        { "dance_graceful_a", "KIT_EMOTE_DANCE_GRACEFUL_A_1", "EMOTE_DANCE_GRACEFUL_A", "jolly" },
        { "dance_old_a", "KIT_EMOTE_DANCE_OLD_A_1", "EMOTE_DANCE_OLD_A", "jolly" },
        { "dance_wild_a", "KIT_EMOTE_DANCE_WILD_A_1", "EMOTE_DANCE_WILD_A", "jolly" },
        { "dance_wild_b", "KIT_EMOTE_DANCE_WILD_B_1", "EMOTE_DANCE_WILD_B", "jolly" },
        { "lets_craft", "KIT_EMOTE_ACTION_LETS_CRAFT_1", "EMOTE_LETS_GO_CRAFTING", "greet" },
        { "lets_fish", "KIT_EMOTE_ACTION_LETS_FISH_1", "EMOTE_LETS_GO_FISHING", "greet" },
        { "lets_go", "KIT_EMOTE_ACTION_LETS_GO_1", "EMOTE_ACTION_LETS_GO", "greet" },
        {
            "lets_play_cards",
            "KIT_EMOTE_ACTION_LETS_PLAY_CARDS_1",
            "EMOTE_LETS_GO_PLAY_CARDS",
            "greet",
        },
        { "listen", "KIT_EMOTE_ACTION_LISTEN_1", "EMOTE_ACTION_LISTEN_1", "look" },
        { "look_distance", "KIT_EMOTE_ACTION_LOOK_DISTANCE_1", "EMOTE_LOOK_TO_DISTANCE", "look" },
        { "look_yonder", "KIT_EMOTE_ACTION_LOOK_YONDER_1", "EMOTE_ACTION_LOOK_YONDER", "look" },
        { "newthreads", "KIT_EMOTE_ACTION_NEWTHREADS_1", "EMOTE_ACTION_NEWTHREADS", "jolly" },
        { "point", "KIT_EMOTE_ACTION_POINT_1", "EMOTE_ACTION_POINT", "look" },
        { "posse_up", "KIT_EMOTE_ACTION_POSSE_UP_1", "EMOTE_ACTION_POSSE_UP", "greet" },
        { "prayer", "KIT_EMOTE_ACTION_PRAYER_1", "EMOTE_ACTION_PRAYER_1", "look" },
        { "prospector_jig", "KIT_EMOTE_ACTION_PROSPECTOR_JIG_1", "EMOTE_PROSPECTOR_JIG", "jolly" },
        {
            "rock_paper_scissors",
            "KIT_EMOTE_ACTION_ROCK_PAPER_SCISSORS_1",
            "EMOTE_ACTION_ROCK_PAPER_SCISSORS_1",
            "jolly",
        },
        { "scheme", "KIT_EMOTE_ACTION_SCHEME_1", "EMOTE_ACTION_SCHEME", "weird" },
        { "shoothip", "KIT_EMOTE_ACTION_SHOOTHIP_1", "EMOTE_FINGERSHOOT", "threat" },
        {
            "skyward_shooting",
            "KIT_EMOTE_ACTION_SKYWARD_SHOOTING_1",
            "EMOTE_ACTION_SKYWARD_SHOOTING",
            "threat",
        },
        { "smoke_cigar", "KIT_EMOTE_ACTION_SMOKE_CIGAR_1", "EMOTE_ACTION_SMOKE_CIGAR", "look" },
        {
            "smoke_cigarette",
            "KIT_EMOTE_ACTION_SMOKE_CIGARETTE_1",
            "EMOTE_ACTION_SMOKE_CIGARETTE",
            "look",
        },
        { "snot_rocket", "KIT_EMOTE_ACTION_SNOT_ROCKET_1", "EMOTE_ACTION_SNOT_ROCKET_1", "weird" },
        {
            "spin_and_aim",
            "KIT_EMOTE_ACTION_SPIN_AND_AIM_1",
            "EMOTE_ACTION_SPIN_AND_AIM_1",
            "threat",
        },
        { "spit", "KIT_EMOTE_ACTION_SPIT_1", "EMOTE_ACTION_SPIT", "weird" },
        { "spooky", "KIT_EMOTE_ACTION_SPOOKY_1", "EMOTE_ACTION_SPOOKY_1", "weird" },
        { "stop_here", "KIT_EMOTE_ACTION_STOP_HERE_1", "EMOTE_ACTION_STOP_HERE", "look" },
        { "take_notes", "KIT_EMOTE_ACTION_TAKE_NOTES_1", "EMOTE_ACTION_TAKE_NOTES_1", "look" },
        {
            "wet_your_whistle",
            "KIT_EMOTE_ACTION_WET_YOUR_WHISTLE_1",
            "EMOTE_ACTION_DRINKING_COWBOY_1",
            "jolly",
        },
    },
    taunts = {
        { "best_shot", "KIT_EMOTE_TAUNT_BEST_SHOT_1", "EMOTE_TAUNT_BEST_SHOT_1", "threat" },
        { "boohoo", "KIT_EMOTE_TAUNT_BOOHOO_1", "EMOTE_BOO_HOO", "taunt" },
        { "chicken", "KIT_EMOTE_TAUNT_CHICKEN_1", "EMOTE_TAUNT_CHICKEN", "taunt" },
        { "cock_snook", "KIT_EMOTE_TAUNT_COCK_SNOOK_1", "EMOTE_TAUNT_COCK_SNOOK_1", "taunt" },
        {
            "cougar_snarl",
            "KIT_EMOTE_TAUNT_COUGAR_SNARL_1",
            "EMOTE_TAUNT_COUGAR_SNARL_1",
            "threat",
        },
        { "cruising_bruising", "KIT_EMOTE_TAUNT_CRUISING_BRUISING_1", "EMOTE_THREATEN", "threat" },
        { "cuckoo", "KIT_EMOTE_TAUNT_CUCKOO_1", "EMOTE_TAUNT_CUCKOO_1", "taunt" },
        { "fiddlehead", "KIT_EMOTE_TAUNT_FIDDLEHEAD_1", "EMOTE_TAUNT_FIDDLEHEAD_1", "taunt" },
        {
            "finger_slinger",
            "KIT_EMOTE_TAUNT_FINGER_SLINGER_1",
            "EMOTE_TAUNT_FINGER_SLINGER_1",
            "taunt",
        },
        { "flip_off", "KIT_EMOTE_TAUNT_FLIP_OFF_1", "EMOTE_TAUNT_FLIP_OFF", "taunt" },
        { "frighten", "KIT_EMOTE_TAUNT_FRIGHTEN_1", "EMOTE_TAUNT_FRIGHTEN_1", "threat" },
        {
            "gorilla_chest",
            "KIT_EMOTE_TAUNT_GORILLA_CHEST_1",
            "EMOTE_TAUNT_GORILLA_CHEST_1",
            "threat",
        },
        {
            "im_watching_you",
            "KIT_EMOTE_TAUNT_IM_WATCHING_YOU_1",
            "EMOTE_TAUNT_IM_WATCHING_YOU",
            "threat",
        },
        {
            "insignificant",
            "KIT_EMOTE_TAUNT_INSIGNIFICANT_1",
            "EMOTE_TAUNT_INSIGNIFICANT_1",
            "taunt",
        },
        { "provoke", "KIT_EMOTE_TAUNT_PROVOKE_1", "EMOTE_TAUNT_PROVOKE", "taunt" },
        { "ripper", "KIT_EMOTE_TAUNT_RIPPER_1", "EMOTE_TAUNT_RIPPER_1", "threat" },
        { "throat_slit", "KIT_EMOTE_TAUNT_THROAT_SLIT_1", "EMOTE_TAUNT_THROAT_SLIT", "threat" },
        { "up_yours", "KIT_EMOTE_TAUNT_UP_YOURS_1", "EMOTE_TAUNT_UP_YOURS", "taunt" },
        { "versus", "KIT_EMOTE_TAUNT_VERSUS_1", "EMOTE_TAUNT_VERSUS", "threat" },
        { "war_cry", "KIT_EMOTE_TAUNT_WAR_CRY_1", "EMOTE_TAUNT_WAR_CRY", "threat" },
        { "youstink", "KIT_EMOTE_TAUNT_YOUSTINK_1", "EMOTE_TAUNT_YOU_STINK", "taunt" },
    },
    reactions = {
        { "amazed", "KIT_EMOTE_REACTION_AMAZED_1", "EMOTE_REACTION_AMAZED_1", "praise" },
        { "applause", "KIT_EMOTE_REACTION_APPLAUSE_1", "EMOTE_REACTION_APPLAUSE", "praise" },
        { "begmercy", "KIT_EMOTE_REACTION_BEGMERCY_1", "EMOTE_REACTION_BEGMERCY", "look" },
        { "clap_along", "KIT_EMOTE_REACTION_CLAP_ALONG_1", "EMOTE_REACTION_CLAP_ALONG", "jolly" },
        { "facepalm", "KIT_EMOTE_REACTION_FACEPALM_1", "EMOTE_REACTION_FACEPALM_1", "look" },
        { "hangover", "KIT_EMOTE_REACTION_HANGOVER_1", "EMOTE_REACTION_HANGOVER", "weird" },
        {
            "how_dare_you",
            "KIT_EMOTE_REACTION_HOW_DARE_YOU_1",
            "EMOTE_REACTION_HOW_DARE_YOU",
            "taunt",
        },
        { "hurl", "KIT_EMOTE_REACTION_HURL_1", "EMOTE_GONNA_HURL", "weird" },
        {
            "hush_your_mouth",
            "KIT_EMOTE_REACTION_HUSH_YOUR_MOUTH_1",
            "EMOTE_REACTION_HUSH_YOUR_MOUTH",
            "taunt",
        },
        {
            "jovial_laugh",
            "KIT_EMOTE_REACTION_JOVIAL_LAUGH_1",
            "EMOTE_REACTION_JOVIAL_LAUGH",
            "jolly",
        },
        { "nod_head", "KIT_EMOTE_REACTION_NOD_HEAD_1", "EMOTE_REACTION_NOD_HEAD", "praise" },
        { "phew", "KIT_EMOTE_REACTION_PHEW_1", "EMOTE_REACTION_PHEW_1", "look" },
        {
            "pointlaugh",
            "KIT_EMOTE_REACTION_POINTLAUGH_1",
            "EMOTE_REACTION_POINT_AND_LAUGH",
            "taunt",
        },
        { "scared", "KIT_EMOTE_REACTION_SCARED_1", "EMOTE_REACTION_SCARED_1", "look" },
        { "shakehead", "KIT_EMOTE_REACTION_SHAKEHEAD_1", "EMOTE_REACTION_SHAKE_HEAD", "look" },
        { "shot", "KIT_EMOTE_REACTION_SHOT_1", "EMOTE_REACTION_IM_SHOT", "weird" },
        { "shrug", "KIT_EMOTE_REACTION_SHRUG_1", "EMOTE_REACTION_SHRUG_1", "look" },
        { "shuffle", "KIT_EMOTE_REACTION_SHUFFLE_1", "EMOTE_ACTION_NOD_SHUFFLE", "jolly" },
        { "slow_clap", "KIT_EMOTE_REACTION_SLOW_CLAP_1", "EMOTE_REACTION_SLOW_CLAP", "taunt" },
        { "sniffing", "KIT_EMOTE_REACTION_SNIFFING_1", "EMOTE_REACTION_SNIFFING_1", "weird" },
        { "sob", "KIT_EMOTE_REACTION_SOB_1", "EMOTE_SOB", "weird" },
        { "surrender", "KIT_EMOTE_REACTION_SURRENDER_1", "EMOTE_REACTION_SURRENDER", "look" },
        { "thanks", "KIT_EMOTE_REACTION_THANKS_1", "EMOTE_REACTION_THANKS_1", "praise" },
        { "this_guy", "KIT_EMOTE_REACTION_THIS_GUY_1", "EMOTE_REACTION_THIS_GUY_1", "taunt" },
        { "thumbsdown", "KIT_EMOTE_REACTION_THUMBSDOWN_1", "EMOTE_REACTION_THUMBSDOWN", "taunt" },
        { "wag_finger", "KIT_EMOTE_REACTION_WAG_FINGER_1", "EMOTE_REACTION_WAG_FINGER_1", "taunt" },
        { "who_me", "KIT_EMOTE_REACTION_WHO_ME_1", "EMOTE_WHO_ME", "look" },
        { "yeehaw", "KIT_EMOTE_REACTION_YEEHAW_1", "EMOTE_REACTION_YEEHAW", "jolly" },
    },
    greets = {
        { "fancy_bow", "KIT_EMOTE_GREET_FANCY_BOW_1", "EMOTE_BOW", "greet" },
        { "flying_kiss", "KIT_EMOTE_GREET_FLYING_KISS_1", "EMOTE_GREET_FLYING_KISS_1", "greet" },
        { "gentlewave", "KIT_EMOTE_GREET_GENTLEWAVE_1", "EMOTE_GREET_GENTLEWAVE", "greet" },
        {
            "get_over_here",
            "KIT_EMOTE_GREET_GET_OVER_HERE_1",
            "EMOTE_GREET_GET_OVER_HERE",
            "greet",
        },
        { "glad", "KIT_EMOTE_GREET_GLAD_1", "EMOTE_GLAD_TO_SEE_YOU", "greet" },
        { "hand_shake", "KIT_EMOTE_GREET_HAND_SHAKE_1", "EMOTE_GREET_HAND_SHAKE_1", "greet" },
        { "hat_flick", "KIT_EMOTE_GREET_HAT_FLICK_1", "EMOTE_GREET_HAT_FLICK", "greet" },
        { "hat_tip", "KIT_EMOTE_GREET_HAT_TIP_1", "EMOTE_GREET_TIP_HAT", "greet" },
        { "hey_you", "KIT_EMOTE_GREET_HEY_YOU_1", "EMOTE_GREET_HEY_YOU", "greet" },
        { "outpour", "KIT_EMOTE_GREET_OUTPOUR_1", "EMOTE_GREET_OUTPOUR_1", "greet" },
        {
            "respectful_bow",
            "KIT_EMOTE_GREET_RESPECTFUL_BOW_1",
            "EMOTE_GREET_RESPECTFUL_BOW",
            "greet",
        },
        {
            "rough_housing",
            "KIT_EMOTE_GREET_ROUGH_HOUSING_1",
            "EMOTE_GREET_ROUGH_HOUSING_1",
            "greet",
        },
        { "seven", "KIT_EMOTE_GREET_SEVEN_1", "EMOTE_GREET_SEVEN", "greet" },
        { "subtle_wave", "KIT_EMOTE_GREET_SUBTLE_WAVE_1", "EMOTE_GREET_SUBTLE_WAVE", "greet" },
        { "tada", "KIT_EMOTE_GREET_TADA_1", "EMOTE_GREET_TADA", "greet" },
        { "thumbsup", "KIT_EMOTE_GREET_THUMBSUP_1", "EMOTE_GREET_THUMBS_UP", "greet" },
        { "tough", "KIT_EMOTE_GREET_TOUGH_1", "EMOTE_TOUGH_GUY", "greet" },
        { "wavenear", "KIT_EMOTE_GREET_WAVENEAR_1", "EMOTE_GREET", "greet" },
    },
}

-- The slots, in the wheel's order
local CATEGORIES <const> = { "actions", "taunts", "reactions", "greets" }

-- The emote type each slot's kit emotes play as (eEmoteType)
local EMOTE_TYPES <const> = {
    actions = 1, -- EMOTE_TYPE_ACTION
    taunts = 2, -- EMOTE_TYPE_TAUNT
    reactions = 0, -- EMOTE_TYPE_REACT
    greets = 3, -- EMOTE_TYPE_GREET
}

-- The playback modes kit emotes can play with (eEmotePlaybackMode)
local PLAYBACK_MODES <const> = {
    upperBody = 0,
    upperBodyLoop = 1,
    fullBody = 2,
}

-- How fast the player moves, in m/s, before "auto" plays an emote on the upper
-- body only
local MOVING_SPEED <const> = 0.5

-- How often the example looks for a new ped (a spawn, a model change), which has
-- nothing equipped, in ms
local PED_CHECK_MS <const> = 1000

-- The scenario our own emote starts, and how long it lasts (-1 until the player
-- moves)
local SIT_SCENARIO <const> = `WORLD_HUMAN_SIT_GROUND`
local SIT_DURATION_MS <const> = -1

-- Where the player's choices are kept in their storage: the emotes they took out
-- of the wheel, and each slot's favorite
local UNEQUIPPED_KVP <const> = "example_emotes:unequipped"
local FAVORITES_KVP <const> = "example_emotes:favorites"

---@class ExampleEmotes
---@field definitions table[] Every emote this example has, in the order they are
--- added.
---@field unequipped table<string, boolean> The emotes the player took out of the
--- wheel, by id.
---@field favorites table<string, string> Each slot's favorite, by category: the
--- emote's id.
---@field ped integer? The ped the slots' kit emotes were last equipped on.
ExampleEmotes.definitions = {}
ExampleEmotes.unequipped = {}
ExampleEmotes.favorites = {}
ExampleEmotes.ped = nil

for _, category in ipairs(CATEGORIES) do
    for _, kit in ipairs(KIT_EMOTES[category]) do
        ExampleEmotes.definitions[#ExampleEmotes.definitions + 1] = {
            id = kit[1],
            category = category,
            emote = kit[2],
            image = { "multiwheel_emotes", kit[3] },
            reaction = kit[4],
        }
    end
end

ExampleEmotes.definitions[#ExampleEmotes.definitions + 1] = {
    id = "sit",
    category = "actions",
    label = "Sit Down",
    description = "Sit on the ground until you move.",
    image = { "multiwheel_emotes", "EMOTE_ACTION_LISTEN_1" },
    reaction = false,
    onUse = function()
        TaskStartScenarioInPlaceHash(PlayerPedId(), SIT_SCENARIO, SIT_DURATION_MS, true, 0, -1.0, false)
    end,
}

--- Gets one of the example's emote definitions.
---@param id string The emote's id.
---@return table? definition
function ExampleEmotes.GetDefinition(id)
    for _, definition in ipairs(ExampleEmotes.definitions) do
        if definition.id == id then return definition end
    end

    return nil
end

--- Gets the keys the wheel takes from a definition: all but the example's own
--- (reaction, playback), with the player's favorite.
---@param definition table The emote's definition.
---@return table keys
local function getWheelKeys(definition)
    local keys = {}
    for key, value in pairs(definition) do
        if key ~= "reaction" and key ~= "playback" then
            keys[key] = value
        end
    end

    keys.favorite = ExampleEmotes.favorites[definition.category] == definition.id
    return keys
end

-- ===================================================================
-- Playing
-- ===================================================================

--- Gets the game's playback mode for an emote. "auto" plays on the upper body
--- while the player moves or rides, else on the whole body.
---@param playback string? "auto", "upperBody", "upperBodyLoop" or "fullBody";
--- Config.playback when nil.
---@return integer mode
local function getPlaybackMode(playback)
    playback = playback or Config.playback
    if playback == "auto" then
        local ped = PlayerPedId()
        local moving = GetEntitySpeed(ped) > MOVING_SPEED or Util.IsTrue(IsPedOnMount(ped))
        return moving and PLAYBACK_MODES.upperBody or PLAYBACK_MODES.fullBody
    end

    return PLAYBACK_MODES[playback] or PLAYBACK_MODES.fullBody
end

--- Plays a kit emote on the player. Upper body emotes play as a secondary task;
--- a whole body one breaks out when the player moves off.
---@param kit integer The kit emote's hash.
---@param category string Its slot, for the emote type it plays as.
---@param playback string? "auto", "upperBody", "upperBodyLoop" or "fullBody".
function ExampleEmotes.Play(kit, category, playback)
    local mode = getPlaybackMode(playback)
    local upperBody = mode ~= PLAYBACK_MODES.fullBody
    TaskPlayEmoteWithHash(PlayerPedId(), EMOTE_TYPES[category], mode, kit, upperBody, not upperBody, false, false, false)
end

-- ===================================================================
-- The Game's Slot Buttons
-- ===================================================================

--- Puts each slot's shown kit emote in the player's inventory and equips it, so
--- the slot's button plays it, as the game's wheel does.
function ExampleEmotes.EquipShown()
    if not Config.gameButtons then return end

    for _, category in ipairs(CATEGORIES) do
        local _, kit, usable = NativeEmotes.GetShown(category)
        if kit and usable then
            NativeEmotes.AddToInventory(kit, category)
            NativeEmotes.Equip(category, kit)
        else
            NativeEmotes.Equip(category, nil)
        end
    end

    ExampleEmotes.ped = PlayerPedId()
end

-- ===================================================================
-- Favorites & Equipping
-- ===================================================================

--- Keeps the player's choices in their storage.
local function save()
    if not Config.remember then return end

    local ids = {}
    for id in pairs(ExampleEmotes.unequipped) do
        ids[#ids + 1] = id
    end

    table.sort(ids)
    SetResourceKvp(UNEQUIPPED_KVP, table.concat(ids, ","))

    local favorites = {}
    for _, category in ipairs(CATEGORIES) do
        if ExampleEmotes.favorites[category] then
            favorites[#favorites + 1] = category .. "=" .. ExampleEmotes.favorites[category]
        end
    end

    SetResourceKvp(FAVORITES_KVP, table.concat(favorites, ","))
end

--- Gets the id of a slot's favorite.
---@param category string The slot's category.
---@return string? id
function ExampleEmotes.GetFavorite(category)
    return ExampleEmotes.favorites[category]
end

--- Makes one of the example's emotes its slot's favorite (the one the wheel starts
--- on), or clears the slot's favorite, and keeps it in the player's storage.
---@param category string The slot's category.
---@param id string? The emote's id; nil clears it.
function ExampleEmotes.SetFavorite(category, id)
    local previous = ExampleEmotes.favorites[category]
    ExampleEmotes.favorites[category] = id
    if previous and previous ~= id and NativeEmotes.GetEmote(previous) then
        NativeEmotes.GetEmote(previous):SetFavorite(false)
    end

    if id and NativeEmotes.GetEmote(id) then
        NativeEmotes.GetEmote(id):SetFavorite(true)
    end

    save()
    ExampleEmotes.EquipShown()
end

--- Checks whether one of the example's emotes is in the wheel.
---@param id string The emote's id.
---@return boolean
function ExampleEmotes.IsEquipped(id)
    return not ExampleEmotes.unequipped[id]
end

--- Puts one of the example's emotes in the wheel (equips it), or takes it out, and
--- keeps the choice in the player's storage. Taking out the favorite unfavors it.
---@param id string The emote's id.
---@param equipped boolean Whether it is in the wheel.
function ExampleEmotes.SetEquipped(id, equipped)
    local definition = ExampleEmotes.GetDefinition(id)
    local emote = NativeEmotes.GetEmote(id)
    if equipped and not emote then
        NativeEmotes.AddEmote(getWheelKeys(definition))
    elseif not equipped and emote then
        if ExampleEmotes.favorites[definition.category] == id then
            ExampleEmotes.favorites[definition.category] = nil
        end

        emote:Remove()
    end

    ExampleEmotes.unequipped[id] = (not equipped) or nil
    save()
    ExampleEmotes.EquipShown()
end

-- The player's choices from last time
if Config.remember then
    for id in (GetResourceKvpString(UNEQUIPPED_KVP) or ""):gmatch("[^,]+") do
        ExampleEmotes.unequipped[id] = true
    end

    for category, id in (GetResourceKvpString(FAVORITES_KVP) or ""):gmatch("(%a+)=([^,]+)") do
        ExampleEmotes.favorites[category] = id
    end
end

local equipped = {}
for _, definition in ipairs(ExampleEmotes.definitions) do
    if ExampleEmotes.IsEquipped(definition.id) then
        equipped[#equipped + 1] = getWheelKeys(definition)
    end
end

NativeEmotes.AddEmotes(equipped)

-- ===================================================================
-- The Wheel's Events
-- ===================================================================

-- Using an emote plays it, unless the game plays it from the slot's button itself,
-- and the person the player addresses answers
NativeEmotes.AddEventHandler("use", function(event)
    local definition = ExampleEmotes.GetDefinition(event.emote.id)
    if not definition then return end

    if event.kit and not event.equipped then
        ExampleEmotes.Play(event.kit, event.category, definition.playback)
    end

    Reactions.Answer(definition.reaction, event.category)
end)

-- The Favor prompt makes the emote the slot's favorite, or clears it
NativeEmotes.AddEventHandler("favorite", function(event)
    ExampleEmotes.SetFavorite(event.category, event.favorite and event.emote.id or nil)
end)

-- The game's wheel equips each slot's shown emote whenever it changes: on opening
-- (each slot starts on its favorite), cycling and closing
for _, name in ipairs({ "open", "cycle", "close" }) do
    NativeEmotes.AddEventHandler(name, ExampleEmotes.EquipShown)
end

-- Hand the slots to the game whenever native-emotes starts
NativeEmotes.AddEventHandler("start", ExampleEmotes.EquipShown)

-- A new ped (a spawn, a model change) has nothing equipped
CreateThread(function()
    ExampleEmotes.EquipShown()
    while true do
        Wait(PED_CHECK_MS)
        if Config.gameButtons and ExampleEmotes.ped ~= PlayerPedId() and GetResourceState("native-emotes") == "started" then
            ExampleEmotes.EquipShown()
        end
    end
end)
