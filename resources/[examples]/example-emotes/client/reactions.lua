-- How the people around the player answer an emote the player used: the one the
-- player is locked on to, or the nearest one in front, looks at the player and
-- answers in their own voice, with the speech lines the game uses for people
-- meeting a player. Each emote reacts as
-- its kind (the emote's reaction, else its slot's): a greet, a taunt, a threat,
-- praise, something jolly, something odd, or a look. The same person, met with
-- emote after emote, warms up, then tires of it: greets get familiar, taunts get
-- angrier, and in the end they walk off. A threat scares a person off, gets cursed
-- back, or starts a fist fight, picked once per person. A player holding a gun
-- scares them, and a scared person runs far and stays away

local Config <const> = ExampleEmotes.Config

local Peds <const> = ExampleEmotes.Peds
local Util <const> = NativeLib.Util

---@class Reactions
---@field peds table<integer, table> Each ped that answered: level (how far it
--- escalated) and answeredAt.
---@field last table? The last answer: ped, kind, level and line (nil when it only
--- looked).
local Reactions = {
    peds = {},
    last = nil,
}
ExampleEmotes.Reactions = Reactions

-- The speech params of a raised voice, for the angry and frightened lines
local SHOUTED <const> = "SPEECH_PARAMS_BEAT_SHOUTED_CLEAR"

-- Each kind's answers, one per time in a row the same ped is met with it. Each
-- tries its lines in order (a voice lacks some), may turn the ped to face the
-- player, raise its voice, or send it off
local TIERS <const> = {
    greet = {
        { lines = { "GREET_GENERAL_STRANGER", "GREET_GENERAL" } },
        { lines = { "GREET_GENERAL_FAMILIAR", "HOWS_IT_GOING", "GREET_GENERAL" } },
        { lines = { "PLAYER_ACTING_WEIRD", "WHATS_YOUR_PROBLEM" }, turn = true },
        { lines = { "CUT_THAT_OUT", "GET_AWAY_FROM_ME" }, leave = "walk" },
    },
    taunt = {
        {
            lines = {
                "GENERIC_INSULT_MED_NEUTRAL",
                "TAUNT_GEN_NEUTRAL",
                "GENERIC_INSULT_HIGH_NEUTRAL",
            },
            turn = true,
        },
        {
            lines = {
                "GENERIC_INSULT_HIGH_NEUTRAL",
                "WHATS_YOUR_PROBLEM",
                "GENERIC_ANGRY_REACTION",
            },
            turn = true,
        },
        {
            lines = { "FINAL_WARNING", "GENERIC_ANGRY_SHOUT", "GENERIC_CURSE_MED" },
            turn = true,
            shout = true,
        },
        { lines = { "GENERIC_CURSE_HIGH", "THEYLL_REGRET_THAT" }, shout = true, leave = "walk" },
    },
    praise = {
        { lines = { "GENERIC_THANKS", "GENERIC_YES" } },
        { lines = { "GENERIC_YES", "GENERIC_THANKS" } },
        { lines = { "PLAYER_ACTING_WEIRD", "DISMISSIVE_REACT" } },
        { lines = { "CUT_THAT_OUT", "DISMISSIVE_REACT" }, leave = "walk" },
    },
    jolly = {
        { lines = { "GENERIC_CHEER_ON", "GENERIC_CHEER", "GREET_POS" } },
        { lines = { "GENERIC_CHEER", "GENERIC_CHEER_ON", "GENERIC_YES" } },
        { lines = { "GENERIC_MOCK", "TEASE", "PLAYER_ACTING_WEIRD" } },
        { lines = { "DISMISSIVE_REACT", "CUT_THAT_OUT" }, leave = "walk" },
    },
    weird = {
        { lines = { "PLAYER_LOOKING_WEIRD", "PLAYER_ACTING_WEIRD", "TEASE" } },
        {
            lines = { "WHATS_YOUR_PROBLEM", "DISMISSIVE_REACT", "PLAYER_ACTING_WEIRD" },
            turn = true,
        },
        { lines = { "CUT_THAT_OUT", "GENERIC_ANGRY_REACTION" }, leave = "walk" },
    },
    look = {
        { lines = {} },
        { lines = {} },
        { lines = { "PLAYER_ACTING_WEIRD", "WHATS_YOUR_PROBLEM" } },
        { lines = { "CUT_THAT_OUT", "DISMISSIVE_REACT" }, leave = "walk" },
    },
    -- Anything but a threat, from a player holding a gun
    armed = {
        { lines = { "PLAYER_WEAPON_EQUIPPED", "DONT_BE_STUPID" } },
        { lines = { "GET_AWAY_FROM_ME", "GENERIC_FRIGHTENED_MED" }, shout = true },
        { lines = { "IM_OUTTA_HERE", "GENERIC_FRIGHTENED_HIGH" }, shout = true, leave = "run" },
    },
}

-- How a ped takes a threat, picked once per ped (Config.reactions.threats weighs
-- them): scared (backs down, then runs), cursing back (and fighting at the end, as
-- a brawler would), or squaring up for a fist fight. Each warns before it fights:
-- a player who walks away then is left alone
local THREATS <const> = {
    scared = {
        { lines = { "DONT_WANT_TROUBLE", "GENERIC_FRIGHTENED_MED", "DONT_BE_STUPID" } },
        {
            lines = { "GET_AWAY_FROM_ME", "GENERIC_FRIGHTENED_HIGH", "GENERIC_AFRAID_REACTION" },
            shout = true,
            leave = "run",
        },
    },
    curse = {
        {
            lines = { "INSULT_RESPONSE", "GENERIC_CURSE_MED", "GENERIC_INSULT_HIGH_NEUTRAL" },
            turn = true,
            shout = true,
        },
        {
            lines = { "FINAL_WARNING", "GENERIC_CURSE_HIGH", "THEYLL_REGRET_THAT" },
            turn = true,
            shout = true,
        },
        {
            lines = { "FIGHT_RESPONSE", "GENERIC_ANGRY_SHOUT", "GENERIC_CURSE_HIGH" },
            shout = true,
            brawl = true,
        },
    },
    -- Squares up first: the player's last chance to walk away
    brawl = {
        {
            lines = { "FINAL_WARNING", "PLAYER_GOADS_FIGHT", "DONT_BE_STUPID" },
            turn = true,
            shout = true,
        },
        {
            lines = { "FIGHT_RESPONSE", "PLAYER_GOADS_FIGHT", "GENERIC_ANGRY_SHOUT" },
            shout = true,
            brawl = true,
        },
    },
}

-- What a ped falls back on when it can't fight: the player holds a gun, or the ped
-- isn't the world's own
local NO_BRAWL <const> = {
    { lines = { "GOOD_RIDDANCE", "GENERIC_CURSE_HIGH", "GET_LOST" }, shout = true, leave = "walk" },
}

-- How a threat is taken when Config.reactions.threats doesn't say, and the order
-- they're weighed in
local DEFAULT_THREATS <const> = { scared = 50, curse = 30, brawl = 20 }
local THREAT_ORDER <const> = { "scared", "curse", "brawl" }

-- The kind of each category's emotes, unless the emote says otherwise (its
-- reaction)
local CATEGORY_REACTIONS <const> = {
    actions = "look",
    taunts = "taunt",
    reactions = "look",
    greets = "greet",
}

--- Gets how an emote is answered.
---@param reaction string|false|nil The emote's reaction: a kind, false for nobody,
--- nil as its category.
---@param category string Its category.
---@return string? kind "greet", "taunt", "threat", "praise", "jolly", "weird" or
--- "look"; nil for none.
function Reactions.Get(reaction, category)
    if reaction == false then return nil end
    if type(reaction) == "string" then return reaction end
    return CATEGORY_REACTIONS[category]
end

--- Gets how far a ped's answers have escalated, counting this one: 1 the first
--- time, one more each time it's met again within the escalation window.
---@param state table? The ped's state, nil when it hasn't answered lately.
---@param tiers table[] The kind's answers.
---@param now integer The game time.
---@param config table Config.reactions.
---@return integer level
local function getLevel(state, tiers, now, config)
    local windowMs = config.escalateWithinMs or 0
    if not state or windowMs <= 0 or now - state.answeredAt > windowMs then return 1 end
    return math.min(state.level + 1, #tiers)
end

--- Picks how a ped takes a threat, by Config.reactions.threats' weights.
---@param config table Config.reactions.
---@return string outcome "scared", "curse" or "brawl".
local function pickThreat(config)
    local weights = config.threats or DEFAULT_THREATS
    local total = 0
    for _, outcome in ipairs(THREAT_ORDER) do
        total = total + math.max(weights[outcome] or 0, 0)
    end

    if total <= 0 then return "scared" end

    local roll = math.random() * total
    for _, outcome in ipairs(THREAT_ORDER) do
        roll = roll - math.max(weights[outcome] or 0, 0)
        if roll < 0 then return outcome end
    end

    return "scared"
end

--- Forgets peds that answered longer ago than the cooldown and escalation window,
--- or are gone. A ped that fled or is fighting stays remembered while around.
---@param now integer The game time.
---@param config table Config.reactions.
local function forget(now, config)
    local keepMs = math.max(config.cooldownMs or 0, config.escalateWithinMs or 0)
    for ped, state in pairs(Reactions.peds) do
        local done = state.fled or state.fighting
        if (not done and now - state.answeredAt > keepMs) or (done and not Util.IsTrue(DoesEntityExist(ped))) then
            Reactions.peds[ped] = nil
        end
    end
end

--- Makes the ped the player addresses answer an emote they just used.
---@param reaction string|false|nil The emote's reaction: a kind, false for nobody,
--- nil as its category.
---@param category string Its category.
---@return integer? ped The ped that answered.
function Reactions.Answer(reaction, category)
    local config = Config.reactions or {}
    if config.enabled == false then return nil end

    local kind = Reactions.Get(reaction, category)
    if not kind or not (TIERS[kind] or kind == "threat") then return nil end

    local player = PlayerPedId()
    local ped = Peds.GetAddressed(config.radius or 10.0)
    if not ped then return nil end

    -- A ped answers once in a while, not to every emote in a row
    local now = GetGameTimer()
    forget(now, config)

    local state = Reactions.peds[ped]
    if state and (state.fled or state.fighting) then return nil end
    if state and now - state.answeredAt < (config.cooldownMs or 0) then return nil end

    -- A gun in the player's hand frightens more than any gesture
    local armed = Peds.IsArmed(player)
    if kind ~= "threat" and armed then
        kind = kind == "taunt" and "threat" or "armed"
    end

    -- A threat is taken one way by each ped, picked the first time; with a gun in the
    -- player's hand nobody squares up to them
    local outcome = nil
    local tiers = TIERS[kind]
    if kind == "threat" then
        if armed then
            outcome = "scared"
        else
            outcome = (state and state.outcome) or pickThreat(config)
        end
        tiers = THREATS[outcome]
    end

    local level = getLevel(state, tiers, now, config)
    local tier = tiers[level]
    if tier.brawl and (armed or config.brawl == false or not Peds.IsAmbient(ped)) then
        tier = NO_BRAWL[1]
    end

    state = { level = level, answeredAt = now, outcome = outcome }
    Reactions.peds[ped] = state

    Peds.LookAt(ped, player, config.lookMs or 3000)
    if tier.turn then
        Peds.TurnTo(ped, player)
    end

    local line = nil
    if #tier.lines > 0 then
        line = Peds.SayAny(ped, tier.lines, {
            listener = player,
            params = tier.shout and SHOUTED or nil,
        })
    end

    if tier.brawl then
        Peds.Brawl(ped, player)
        state.fighting = true
    elseif tier.leave and config.leave ~= false then
        Peds.Leave(ped, player, { fleeing = tier.leave == "run" })
        state.fled = tier.leave == "run"
    end

    Reactions.last = {
        ped = ped,
        kind = kind,
        outcome = outcome,
        level = level,
        line = line,
        brawl = tier.brawl == true,
    }
    return ped
end
