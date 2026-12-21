-- What the app shows: the pass a resource set, with its ranks and each rank's
-- three rewards (one free, two VIP), the pause menu's Progress tile, and the open
-- session (the page, the focus and the VIP page shown). Every property is set on
-- its own and goes to one thing the game's UI reads; none is worked out from
-- another, and nothing here decides what a player may do

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Records <const> = NativeLib.Records

---@class State
---@field pass table? The pass, nil while none is set.
---@field tile table The Progress tile's keys.
---@field tileOwner string? The resource that last set the tile.
---@field session table? The open session, nil while closed.
---@field page integer The season page's page, from 1.
---@field dirty boolean Whether the pass changed since the page was last written.
---@field tileDirty boolean Whether the tile changed since it was last written.
---@field sounds table<string, true> The sounds to play on the next frame.
local State = {
    pass = nil,
    tile = {},
    tileOwner = nil,
    session = nil,
    page = 1,
    dirty = false,
    tileDirty = false,
    sounds = {},
}
NativeRewards.State = State

-- The ranks one page of the season page shows, and the VIP rewards each rank has
State.COLUMNS = 5
State.VIP_SLOTS = 2

-- The app's entries by the page an open or a toast asks for: the VIP purchase
-- page (backing out goes to the season page), the purchase page alone, and the
-- pass's info page alone; the season page has none
State.ENTRIES = {
    vip = "rewards_vip_startpoint",
    buy = "rewards_vip",
    info = "rewards_vip_info",
}

-- The most ranks a pass may have
State.MAX_RANKS = 200

--- Checks that a value is a text the suite takes: a string, a number or a text
--- table.
---@param value any
---@return boolean
local function isText(value)
    return Text.IsText(value)
end

--- Checks that a value is a text, or false to clear it.
---@param value any
---@return boolean
local function isTextOrFalse(value)
    return value == false or isText(value)
end

--- Checks that a value is a boolean.
---@param value any
---@return boolean
local function isBoolean(value)
    return type(value) == "boolean"
end

--- Checks that a value is a number.
---@param value any
---@return boolean
local function isNumber(value)
    return type(value) == "number" and value == value
end

--- Checks that a value is an image: { dictionary, texture }.
---@param value any
---@return boolean
local function isImage(value)
    return type(value) == "table" and type(value[1]) == "string" and type(value[2]) == "string"
end

--- Checks that a value is an image, or false for none.
---@param value any
---@return boolean
local function isImageOrFalse(value)
    return value == false or isImage(value)
end

--- Checks that a value is one of the game's color names, such as "COLOR_VIP".
---@param value any
---@return boolean
local function isColor(value)
    return type(value) == "string" and value:match("^COLOR_[%u%d_]+$") ~= nil
end

-- The kinds of value the keys take, each with its check and what a wrong value
-- should be
local TEXT <const> = { check = isText, want = "a text" }
local TEXT_OR_FALSE <const> = { check = isTextOrFalse, want = "a text or false" }
local BOOLEAN <const> = { check = isBoolean, want = "a boolean" }
local NUMBER <const> = { check = isNumber, want = "a number" }
local IMAGE <const> = { check = isImage, want = "{ dictionary, texture }" }
local IMAGE_OR_FALSE <const> = { check = isImageOrFalse, want = "{ dictionary, texture } or false" }
local COLOR <const> = { check = isColor, want = 'one of the game\'s colors, such as "COLOR_VIP"' }

-- The keys of the pass
local PASS_KEYS <const> = {
    name = TEXT,
    vipName = TEXT,
    title = TEXT_OR_FALSE,
    moreInfo = TEXT_OR_FALSE,
    tooltip = TEXT,
    vip = BOOLEAN,
    rankCount = {
        check = function(value)
            return math.type(value) == "integer" and value >= 1 and value <= State.MAX_RANKS
        end,
        want = ("a whole number from 1 to %d"):format(State.MAX_RANKS),
    },
    tabs = { check = Records.IsTextList, want = "a list of texts or false" },
    rulerStartText = TEXT,
    rulerStartEnabled = BOOLEAN,
    totalText = TEXT,
    totalVisible = BOOLEAN,
    totalEnabled = BOOLEAN,
    ends = TEXT_OR_FALSE,
    purchaseTitle = TEXT_OR_FALSE,
    purchaseBody = TEXT_OR_FALSE,
    purchaseText = TEXT_OR_FALSE,
    welcomeTitle = TEXT_OR_FALSE,
    welcomeBody = TEXT_OR_FALSE,
    welcomeText = TEXT_OR_FALSE,
    infoTitle = TEXT_OR_FALSE,
    infoBody = TEXT_OR_FALSE,
    infoText = TEXT_OR_FALSE,
    purchaseImage = IMAGE,
    welcomeImage = IMAGE,
    infoImage = IMAGE,
    gradientImage = IMAGE,
    logoImage = IMAGE,
    buyText = TEXT_OR_FALSE,
    buyEnabled = BOOLEAN,
    color = COLOR,
    toastImage = IMAGE,
}

-- What the pass's keys start as: the game's VIP pass pictures, and texts that
-- name nothing a server decides
local PASS_DEFAULTS <const> = {
    name = "Rewards",
    vipName = "VIP Pass",
    title = false,
    moreInfo = false,
    tooltip = "",
    vip = false,
    rankCount = State.COLUMNS,
    tabs = false,
    rulerStartText = "0",
    rulerStartEnabled = true,
    totalText = "",
    totalVisible = true,
    totalEnabled = false,
    ends = false,
    purchaseTitle = false,
    purchaseBody = false,
    purchaseText = false,
    welcomeTitle = false,
    welcomeBody = false,
    welcomeText = false,
    infoTitle = false,
    infoBody = false,
    infoText = false,
    purchaseImage = {
        "vip_pass_pop_up_purchase_confirmation_bg",
        "vip_pass_pop_up_purchase_confirmation_bg",
    },
    welcomeImage = { "vip_pass_pop_up_welcome_bg", "vip_pass_pop_up_welcome_bg" },
    infoImage = { "vip_pass_pop_up_bg", "vip_pass_pop_up_bg" },
    gradientImage = { "vip_pass_pop_up", "vip_pass_pop_up_gradient" },
    logoImage = { "vip_pass_pop_up", "vip_pass_pop_up_header" },
    buyText = false,
    buyEnabled = true,
    color = "COLOR_WHITE",
    toastImage = { "toasts_mp_generic", "toast_mp_season_reward" },
}

-- The keys of a rank: the ruler above the rewards, the bar of its three rewards,
-- and the line under them while one of its rewards is focused
local RANK_KEYS <const> = {
    rulerText = TEXT_OR_FALSE,
    rulerEnabled = BOOLEAN,
    progress = NUMBER,
    progressMin = NUMBER,
    progressMax = NUMBER,
    progressText = TEXT,
    progressVisible = BOOLEAN,
    progressEnabled = BOOLEAN,
}

-- What a rank's keys start as
local RANK_DEFAULTS <const> = {
    rulerText = false,
    rulerEnabled = false,
    progress = 0,
    progressMin = 0,
    progressMax = 0,
    progressText = "",
    progressVisible = true,
    progressEnabled = false,
}

-- The prompts a reward can show
local PROMPTS <const> = { claim = true, skip = true, buyVip = true }

-- The keys of a reward: its slot, and what shows while it is focused
local REWARD_KEYS <const> = {
    label = TEXT_OR_FALSE,
    description = TEXT_OR_FALSE,
    tooltip = TEXT_OR_FALSE,
    icon = IMAGE_OR_FALSE,
    image = IMAGE_OR_FALSE,
    priceText = TEXT,
    priceColor = COLOR,
    priceLock = BOOLEAN,
    locked = BOOLEAN,
    owned = BOOLEAN,
    enabled = BOOLEAN,
    prompt = {
        check = function(value)
            return value == false or PROMPTS[value] == true
        end,
        want = '"claim", "skip", "buyVip" or false',
    },
    promptText = TEXT_OR_FALSE,
    promptEnabled = BOOLEAN,
}

-- What a reward's keys start as: an empty slot
local REWARD_DEFAULTS <const> = {
    label = false,
    description = false,
    tooltip = false,
    icon = false,
    image = false,
    priceText = "",
    priceColor = "COLOR_WHITE",
    priceLock = false,
    locked = false,
    owned = false,
    enabled = true,
    prompt = false,
    promptText = false,
    promptEnabled = true,
}

-- The keys of the pause menu's Progress tile
local TILE_KEYS <const> = {
    image = IMAGE,
    overlay = IMAGE_OR_FALSE,
    overlayVisible = BOOLEAN,
    vip = BOOLEAN,
    enabled = BOOLEAN,
    text = TEXT,
    color = COLOR,
    tooltip = TEXT,
}

-- What the tile's keys start as: closed, with the game's picture
local TILE_DEFAULTS <const> = {
    image = { "pm_tiles_progress_mp", "prog_mp_quickdraw_coming_soon" },
    overlay = false,
    overlayVisible = false,
    vip = false,
    enabled = false,
    text = "",
    color = "COLOR_WHITE",
    tooltip = "",
}

--- Gets the number of ranks the pass's page shows: its rank count, rounded up to a
--- full page, as the game's page always shows five.
---@param pass table The pass.
---@return integer count
function State.GetRankCount(pass)
    return math.ceil(pass.rankCount / State.COLUMNS) * State.COLUMNS
end

--- Gets the number of pages of the season page.
---@param pass table The pass.
---@return integer count
function State.GetPageCount(pass)
    return State.GetRankCount(pass) // State.COLUMNS
end

--- Gets the page a rank shows on.
---@param rank integer The rank, from 1.
---@return integer page From 1.
function State.GetPage(rank)
    return (math.max(rank, 1) - 1) // State.COLUMNS + 1
end

--- Makes a rank with its three empty rewards.
---@return table rank
local function createRank()
    local rank = Records.Create(RANK_DEFAULTS, {})
    rank.free = Records.Create(REWARD_DEFAULTS, {})
    rank.vip = {}
    for slot = 1, State.VIP_SLOTS do
        rank.vip[slot] = Records.Create(REWARD_DEFAULTS, {})
    end

    return rank
end

--- Makes sure the pass has a rank for every rank its page shows.
---@param pass table The pass.
local function fillRanks(pass)
    for rank = 1, State.GetRankCount(pass) do
        pass.ranks[rank] = pass.ranks[rank] or createRank()
    end
end

--- Gets one of a rank's rewards.
---@param rank table The rank.
---@param track string "free" or "vip".
---@param slot integer? The VIP reward's number, 1 or 2.
---@return table? reward
local function getSlot(rank, track, slot)
    if track == "free" then return rank.free end
    if track == "vip" then return rank.vip[slot or 1] end
end

--- Marks the page to be written again.
local function changed()
    State.dirty = true
end

--- Checks a rank's definition: rank keys, free (reward keys) and vip (a list of up
--- to two rewards' keys).
---@param keys any The rank's definition.
---@return string? problem
local function checkRank(keys)
    if type(keys) ~= "table" then return "isn't a table" end

    local problem = Records.Check(keys, RANK_KEYS, { free = true, vip = true })
    if problem then return problem end

    if keys.free ~= nil then
        if type(keys.free) ~= "table" then return "its free reward isn't a table" end
        problem = Records.Check(keys.free, REWARD_KEYS, {})
        if problem then return "its free reward: " .. problem end
    end

    if keys.vip ~= nil then
        if type(keys.vip) ~= "table" then return "its vip isn't a list of rewards" end
        for slot, reward in pairs(keys.vip) do
            if math.type(slot) ~= "integer" or slot < 1 or slot > State.VIP_SLOTS then
                return ("its vip has no reward %s: it has 1 and 2"):format(tostring(slot))
            end

            if type(reward) ~= "table" then
                return ("its vip reward %d isn't a table"):format(slot)
            end
            problem = Records.Check(reward, REWARD_KEYS, {})
            if problem then return ("its vip reward %d: %s"):format(slot, problem) end
        end
    end
end

--- Sets the pass, in place of the one before, from a definition: any pass key, and
--- ranks ([rank] = rank keys, free = reward keys, vip = { reward keys, reward keys
--- }).
---@param definition table The pass.
---@param owner string The resource that set it, which clears it when it stops.
---@return boolean ok
---@return string? problem What was wrong, when nothing was set.
function State.SetPass(definition, owner)
    if type(definition) ~= "table" then return false, "a pass is a table" end

    local problem = Records.Check(definition, PASS_KEYS, { ranks = true })
    if problem then return false, problem end
    if definition.ranks ~= nil and type(definition.ranks) ~= "table" then
        return false, "its ranks isn't a table of [rank] = { rank keys }"
    end

    local pass = Records.Create(PASS_DEFAULTS, definition)
    pass.owner = owner
    pass.ranks = {}
    fillRanks(pass)

    for number, keys in pairs(definition.ranks or {}) do
        if math.type(number) ~= "integer" or not pass.ranks[number] then
            return false, ("rank %s isn't one of its ranks"):format(tostring(number))
        end

        problem = checkRank(keys)
        if problem then return false, ("rank %d: %s"):format(number, problem) end

        local rank = Records.Create(RANK_DEFAULTS, keys)
        rank.free = Records.Create(REWARD_DEFAULTS, keys.free or {})
        rank.vip = {}
        for slot = 1, State.VIP_SLOTS do
            rank.vip[slot] = Records.Create(REWARD_DEFAULTS, keys.vip and keys.vip[slot] or {})
        end

        pass.ranks[number] = rank
    end

    State.pass = pass
    State.page = Util.Clamp(State.page, 1, State.GetPageCount(pass))
    changed()
    return true
end

--- Clears the pass.
---@return boolean cleared Whether one was set.
function State.ClearPass()
    if not State.pass then return false end

    State.pass = nil
    changed()
    return true
end

--- Clears the pass and the tile a resource set, as when it stopped.
---@param owner string The resource.
function State.ClearOwned(owner)
    if State.pass and State.pass.owner == owner then
        State.ClearPass()
    end

    if State.tileOwner == owner then
        State.tile = Records.Create(TILE_DEFAULTS, {})
        State.tileOwner = nil
        State.tileDirty = true
    end
end

--- Sets one key of the pass.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetPassKey(key, value)
    local pass = State.pass
    if not pass then return false, "no pass is set" end

    local hadVip = pass.vip
    local ok, problem = Records.Set(pass, PASS_KEYS, key, value)
    if not ok then return false, problem end

    if key == "rankCount" then
        fillRanks(pass)
        State.page = Util.Clamp(State.page, 1, State.GetPageCount(pass))
    elseif key == "vip" and value and not hadVip then
        NativeRewards.Events.OnVip()
    end

    changed()
    return true
end

--- Gets one key of the pass.
---@param key string The key.
---@return any value
function State.GetPassKey(key)
    if not State.pass or not PASS_KEYS[key] then return nil end
    return Util.Copy(State.pass[key])
end

--- Gets one of the pass's ranks.
---@param number integer The rank.
---@return table? rank
function State.GetRank(number)
    return State.pass and math.type(number) == "integer" and State.pass.ranks[number] or nil
end

--- Sets one key of a rank.
---@param number integer The rank.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetRankKey(number, key, value)
    local rank = State.GetRank(number)
    if not rank then return false, "the pass or the rank doesn't exist" end

    local wasReached = rank.rulerEnabled
    local ok, problem = Records.Set(rank, RANK_KEYS, key, value)
    if not ok then return false, problem end

    if key == "rulerEnabled" and value and not wasReached then
        NativeRewards.Events.OnReached()
    end

    changed()
    return true
end

--- Gets one key of a rank.
---@param number integer The rank.
---@param key string The key.
---@return any value
function State.GetRankKey(number, key)
    local rank = State.GetRank(number)
    if not rank or not RANK_KEYS[key] then return nil end
    return Util.Copy(rank[key])
end

--- Gets one of the pass's rewards.
---@param number integer The rank.
---@param track string "free" or "vip".
---@param slot integer? The VIP reward's number, 1 or 2.
---@return table? reward
function State.GetReward(number, track, slot)
    local rank = State.GetRank(number)
    return rank and getSlot(rank, track, slot) or nil
end

--- Sets one key of a reward.
---@param number integer The rank.
---@param track string "free" or "vip".
---@param slot integer The VIP reward's number, 1 or 2; 1 for the free one.
---@param key string The key.
---@param value any The value.
---@return boolean ok
---@return string? problem
function State.SetRewardKey(number, track, slot, key, value)
    local reward = State.GetReward(number, track, slot)
    if not reward then return false, "the pass or the reward doesn't exist" end

    local wasOwned = reward.owned
    local ok, problem = Records.Set(reward, REWARD_KEYS, key, value)
    if not ok then return false, problem end

    if key == "owned" and value and not wasOwned then
        NativeRewards.Events.OnOwned()
    end

    changed()
    return true
end

--- Gets one key of a reward.
---@param number integer The rank.
---@param track string "free" or "vip".
---@param slot integer The VIP reward's number, 1 or 2; 1 for the free one.
---@param key string The key.
---@return any value
function State.GetRewardKey(number, track, slot, key)
    local reward = State.GetReward(number, track, slot)
    if not reward or not REWARD_KEYS[key] then return nil end
    return Util.Copy(reward[key])
end

--- Sets one key of the tile.
---@param key string The key.
---@param value any The value.
---@param owner string The resource that set it, which resets the tile when it
--- stops.
---@return boolean ok
---@return string? problem
function State.SetTileKey(key, value, owner)
    local ok, problem = Records.Set(State.tile, TILE_KEYS, key, value)
    if ok then
        State.tileOwner = owner
        State.tileDirty = true
    end

    return ok, problem
end

--- Gets one key of the tile.
---@param key string The key.
---@return any value
function State.GetTileKey(key)
    if not TILE_KEYS[key] then return nil end
    return Util.Copy(State.tile[key])
end

--- Starts a session.
---@return table session
function State.Start()
    State.session = {
        focus = nil,
        warning = nil,
        infoPage = nil,
        serials = {},
    }

    return State.session
end

--- Ends the session.
function State.Stop()
    State.session = nil
end

State.tile = Records.Create(TILE_DEFAULTS, {})
