-- Native Rewards client API, loaded in any resource with:
--     client_script "@native-rewards/client/api.lua"
-- It defines the global NativeRewards in that resource. The app shows one pass:
-- its season page of ranks, each with one free and two VIP rewards, and the VIP
-- pages, plus the pause menu's Progress tile. Each is a handle with a setter for
-- every field the game's UI reads; nothing is worked out from anything else. What
-- the player does (claim a reward, buy ranks, buy the VIP track) arrives as an
-- event with the handles, and changes nothing until a handler sets it, so XP,
-- ranks, dates, money and saving are your own. Call Open from a thread: it waits
-- for the page's pictures

if NativeRewards and NativeRewards.__clientApi then return end

-- The resource we talk to
local CORE <const> = "native-rewards"

-- The events: the app's, and "start", which this API raises when native-rewards
-- starts again
local EVENTS <const> = {
    open = true,
    close = true,
    focus = true,
    page = true,
    info = true,
    claim = true,
    skip = true,
    buyVip = true,
    start = true,
}

NativeRewards = { __clientApi = true }

-- The suite's library, for the helpers every suite API shares: loaded into this
-- resource unless it loads it itself
if not NativeLib then
    local source = LoadResourceFile("native-lib", "client/init.lua")
    if not source then
        -- native-lib is started without its files on this client: dep_guard.lua reports
        -- that
        if GetResourceState("native-lib") == "started" and GetNumResourceMetadata("native-lib", "client_script") == 0 then
            return
        end

        error(("[NativeRewards] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeRewards",
    namespace = NativeRewards,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setKey <const> = helpers.SetThroughCore
local registerWithCore <const> = helpers.Register

-- Our event listeners; "start" is raised here, not by native-rewards
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    localEvents = { start = true },
    listening = "name",
    unknownMessage = "The rewards app has no event by this name. Not listening.",
})

--- Marks a text the game already has, by its text key, for any text of the pass,
--- a rank, a reward or the tile.
---@param key string The game's text key.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeRewards.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Opening
-- ===================================================================

--- Opens the rewards app on the pass as it is set now. Call it from a thread: it
--- waits for the page's pictures.
---@param options table? page ("vip", "buy" or "info"), rank and interrupts.
---@return boolean ok
---@return string? reason Why it didn't open: "open", "disabled", "unknownPage",
--- "noPass", "busy", "stopped" or an interrupt's name.
function NativeRewards.Open(options)
    if not isRunning() then return false, "stopped" end
    return getCore():Open(options)
end

--- Closes the rewards app.
function NativeRewards.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether the rewards app is open.
---@return boolean
function NativeRewards.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Turns native-rewards' debug printing on or off, as the native_rewards_debug
--- convar does.
---@param on boolean
function NativeRewards.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- The Pass
-- ===================================================================

local Pass = {}
local Rank = {}
local Reward = {}
local Tile = {}
local PassMetatable = { __index = createDynamicIndex(Pass) }
local RankMetatable = { __index = createDynamicIndex(Rank) }
local RewardMetatable = { __index = createDynamicIndex(Reward) }
local TileMetatable = { __index = createDynamicIndex(Tile) }

-- The handles of the pass and the tile, which never change
local passHandle = setmetatable({ __nativeRewardsPass = true }, PassMetatable)
local tileHandle = setmetatable({ __nativeRewardsTile = true }, TileMetatable)

--- Gets the handle of one of the pass's ranks.
---@param number integer The rank.
---@return table rank
local function getRankHandle(number)
    return setmetatable({ __nativeRewardsRank = true, number = number }, RankMetatable)
end

--- Gets the handle of one of a rank's rewards.
---@param number integer The rank.
---@param track string "free" or "vip".
---@param slot integer 1 for the free reward; 1 or 2 for a VIP one.
---@return table reward
local function getRewardHandle(number, track, slot)
    return setmetatable({
        __nativeRewardsReward = true,
        rank = number,
        track = track,
        slot = slot,
    }, RewardMetatable)
end

--- Sets the pass the app shows, in place of the one before. It goes away when this
--- resource stops.
---@param definition table Any pass key, and ranks (see Passes).
---@return table? pass The pass's handle; nil when the definition was refused.
function NativeRewards.SetPass(definition)
    if not isRunning() then return nil end
    if not setKey("SetPass", {}, definition) then return nil end
    return passHandle
end

--- Gets the pass's handle.
---@return table? pass Nil while no pass is set.
function NativeRewards.GetPass()
    if not isRunning() or not getCore():HasPass() then return nil end
    return passHandle
end

--- Clears the pass. The app can't open until one is set again.
---@return boolean cleared Whether one was set.
function NativeRewards.ClearPass()
    return isRunning() and getCore():ClearPass() == true
end

--- Sets one key of the pass, or several from a table. Same as pass:Set<Key>(value),
--- such as SetVip, SetTitle, SetTotalText, SetBuyEnabled or SetRankCount.
---@param key string|table The pass key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Pass:Set(key, value)
    if type(key) == "table" then
        setEach(self, key)
        return true
    end

    return setKey("SetPassKey", { { "Key", key } }, key, value)
end

--- Changes several keys of the pass at once.
---@param patch table Key -> new value.
function Pass:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the pass. Same as pass:Get<Key>().
---@param key string The pass key.
---@return any value
function Pass:Get(key)
    if not isRunning() then return nil end
    return getCore():GetPassKey(key)
end

--- Gets the handle of one of the pass's ranks.
---@param number integer The rank, from 1 to the end of the last page of five.
---@return table? rank Nil when the pass has no such rank.
function Pass:GetRank(number)
    if not isRunning() or math.type(number) ~= "integer" then return nil end
    if number < 1 or number > getCore():GetRankCount() then return nil end
    return getRankHandle(number)
end

--- Shows the toast for a rank the player reached, in the pass's color. Its prompt
--- opens the season page on that rank.
---@param number integer The rank.
---@param options table? text, in place of the game's.
---@return boolean shown
function Pass:ShowRankUp(number, options)
    return isRunning() and getCore():ShowRankUp(number, options) == true
end

--- Shows the toast for a pass that just started, in the pass's color.
---@param options table? text, and page (the VIP page its prompt opens).
---@return boolean shown
function Pass:ShowNewPass(options)
    return isRunning() and getCore():ShowNewPass(options) == true
end

--- Clears the pass, as NativeRewards.ClearPass does.
---@return boolean cleared
function Pass:Remove()
    return NativeRewards.ClearPass()
end

--- Sets one key of the rank, or several from a table. Same as
--- rank:Set<Key>(value), such as SetRulerText or SetProgress.
---@param key string|table The rank key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Rank:Set(key, value)
    if type(key) == "table" then
        setEach(self, key)
        return true
    end

    return setKey("SetRankKey", {
        { "Rank", self.number },
        { "Key", key },
    }, self.number, key, value)
end

--- Changes several keys of the rank at once.
---@param patch table Key -> new value.
function Rank:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the rank. Same as rank:Get<Key>().
---@param key string The rank key.
---@return any value
function Rank:Get(key)
    if not isRunning() then return nil end
    return getCore():GetRankKey(self.number, key)
end

--- Gets the handle of one of the rank's rewards.
---@param track string "free" or "vip".
---@param slot integer? The VIP reward's number, 1 (the default) or 2.
---@return table? reward Nil for a track or slot the rank doesn't have.
function Rank:GetReward(track, slot)
    if track == "free" then return getRewardHandle(self.number, "free", 1) end
    if track ~= "vip" then return nil end

    slot = slot or 1
    if slot ~= 1 and slot ~= 2 then return nil end
    return getRewardHandle(self.number, "vip", slot)
end

--- Gets the pass's handle.
---@return table pass
function Rank:GetPass()
    return passHandle
end

--- Sets one key of the reward, or several from a table. Same as
--- reward:Set<Key>(value), such as SetOwned or SetPrompt ("claim", "skip",
--- "buyVip" or false).
---@param key string|table The reward key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Reward:Set(key, value)
    if type(key) == "table" then
        setEach(self, key)
        return true
    end

    return setKey("SetRewardKey", {
        { "Rank", self.rank },
        { "Reward", ("%s %d"):format(self.track, self.slot) },
        { "Key", key },
    }, self.rank, self.track, self.slot, key, value)
end

--- Changes several keys of the reward at once.
---@param patch table Key -> new value.
function Reward:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the reward. Same as reward:Get<Key>().
---@param key string The reward key.
---@return any value
function Reward:Get(key)
    if not isRunning() then return nil end
    return getCore():GetRewardKey(self.rank, self.track, self.slot, key)
end

--- Gets the handle of the reward's rank.
---@return table rank
function Reward:GetRank()
    return getRankHandle(self.rank)
end

--- Gets the pass's handle.
---@return table pass
function Reward:GetPass()
    return passHandle
end

-- ===================================================================
-- The Progress Tile
-- ===================================================================

--- Gets the handle of the pause menu's Progress tile, which opens the app when it
--- is enabled. It is restored when this resource stops, if it set it last.
---@return table tile
function NativeRewards.GetTile()
    return tileHandle
end

--- Sets one key of the tile, or several from a table. Same as
--- tile:Set<Key>(value), such as SetImage, SetEnabled or SetTooltip.
---@param key string|table The tile key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Tile:Set(key, value)
    if type(key) == "table" then
        setEach(self, key)
        return true
    end

    return setKey("SetTileKey", { { "Tile", key } }, key, value)
end

--- Changes several keys of the tile at once.
---@param patch table Key -> new value.
function Tile:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the tile. Same as tile:Get<Key>().
---@param key string The tile key.
---@return any value
function Tile:Get(key)
    if not isRunning() then return nil end
    return getCore():GetTileKey(key)
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "open", "close", "focus", "page", "info", "claim", "skip",
--- "buyVip" or "start" (native-rewards restarted: set your pass again). An
--- action's event changes nothing itself: set what changed, or call
--- event:Refuse(text).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event, in a thread of its own.
---@return fun() off Stops listening.
function NativeRewards.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

--- Completes an event from native-rewards with handles.
---@param event table The event: rank as a number, track and slot of a reward.
---@return table completed The event the handler gets.
local function completeEvent(event)
    local completed = {}
    for key, value in pairs(event or {}) do
        completed[key] = value
    end

    completed.pass = passHandle
    if event.rank then
        completed.rank = getRankHandle(event.rank)
        if event.track then
            completed.reward = getRewardHandle(event.rank, event.track, event.slot or 1)
        end
    end

    completed.track = nil
    completed.slot = nil
    local serial = event.serial
    completed.serial = nil
    completed.Refuse = function(_, text)
        if serial and isRunning() then
            getCore():Refuse(serial, text)
        end
    end

    return completed
end

--- Runs what native-rewards asks of this resource.
---@param message table { call = "event", name, event }.
local function dispatch(message)
    if message.call ~= "event" then return nil end
    listeners.RunAfter(message.name, completeEvent(message.event))
    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-rewards and tells it which events we listen to, as
--- after it restarted.
---@return boolean registered Whether it registered now.
local function register()
    return registerWithCore(dispatch, listeners.ResendListening)
end

AddEventHandler("onClientResourceStart", function(resource)
    if resource == CORE and register() then
        listeners.RunAfter("start", {})
    end
end)

register()
