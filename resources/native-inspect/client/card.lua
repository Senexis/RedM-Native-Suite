-- The weapon inspect card: the panel the game shows while the player looks over
-- a gun. The UI reads it from the ItemInspection datastore container
-- (sidemenus/player_weapon_inspect, in flow block pm_flow_weapon_inspect). Each
-- stat bar has a value (the bright fill), a maximum (the track) and a value in
-- perfect condition (the red wear part above the value); every bar runs from 0
-- to 100. The last resource to set a key wins. The card is shown as the game's
-- generic_weapon_item script does: write the container, then request the flow
-- block and enter it with its state machine

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Flow <const> = NativeLib.Flow
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local Screens <const> = NativeLib.Screens
local Config <const> = NativeInspect.Config

-- The container the card reads, and its stats container
local ROOT <const> = "ItemInspection"
local STATS_PATH <const> = ROOT .. ".stats"

-- The flow block and state machine the game's script uses for the card. The flow
-- block is entered at 0, as the script enters it; the state machine's name isn't
-- known
local FLOW_BLOCK <const> = `PM_FLOW_WEAPON_INSPECT`
local ENTRY <const> = 0
local STATE_MACHINE <const> = -813354801

-- The five stat bars, in the card's order. Each has a value, a maximum and a
-- value in perfect condition
local STATS <const> = { "damage", "range", "fireRate", "reloadTime", "accuracy" }

-- The error the worker prints when the card's flow fails
local FLOW_FAILED <const> = "The card's flow failed:"

-- The lowest and highest value of a bar, as the UI's meters run
local BAR_MIN <const> = 0
local BAR_MAX <const> = 100

--- Checks a bar's value.
---@param value any
---@return boolean ok
---@return string want
local function checkBar(value)
    return type(value) == "number" and value >= BAR_MIN and value <= BAR_MAX, "a number from 0 to 100"
end

-- Each key: its field, its kind ("stat" is a bar's number), how it's checked and
-- its default
local KEYS <const> = {
    visible = { field = "Visible", kind = "bool", check = OwnedKeys.CheckBoolean, default = true },
    title = { field = "itemLabel", kind = "label", check = OwnedKeys.CheckText, default = "" },
    tip = { field = "tipText", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    condition = { field = "stats.condition", kind = "stat", check = checkBar, default = 0 },
    conditionMax = { field = "stats.conditionMax", kind = "stat", check = checkBar, default = 0 },
}
for _, stat in ipairs(STATS) do
    KEYS[stat] = { field = "stats." .. stat, kind = "stat", check = checkBar, default = 0 }
    KEYS[stat .. "Max"] = {
        field = ("stats.%sMax"):format(stat),
        kind = "stat",
        check = checkBar,
        default = 0,
    }
    KEYS[stat .. "PerfectCondition"] = {
        field = ("stats.%sPerfectCondition"):format(stat),
        kind = "stat",
        check = checkBar,
        default = 0,
    }
end

-- The key names, for the problem texts
local KEY_NAMES <const> = "visible, title, tip, condition, conditionMax, and each of damage, range, fireRate, reloadTime and accuracy with its Max and PerfectCondition"

---@class Card
---@field keys NativeLibOwnedKeysInstance The keys resources set.
---@field wanted boolean Whether a resource asked for the card to show.
---@field shownBy string? The resource that last showed the card.
---@field shown boolean Whether the card is on screen.
---@field block integer? The flow block's handle while it is requested.
---@field machine boolean Whether we created the state machine.
---@field context boolean Whether we turned the HUD context on.
---@field busy boolean Whether the worker thread runs.
local Card = {
    keys = OwnedKeys.New(KEYS, "the card", KEY_NAMES),
    wanted = false,
    shownBy = nil,
    shown = false,
    block = nil,
    machine = false,
    context = false,
    busy = false,
}
NativeInspect.Card = Card

--- Checks whether a key is one of the card's.
---@param key any
---@return boolean
function Card.IsKey(key)
    return KEYS[key] ~= nil
end

--- Gets a key as it shows: the one a resource set, or its default.
---@param key string The key.
---@return any value
function Card.Get(key)
    return Card.keys:Get(key)
end

--- Writes one key to its field, as it shows.
---@param key string The key.
local function write(key)
    local definition = KEYS[key]
    local path = ROOT .. "." .. definition.field
    local value = Card.Get(key)
    if definition.kind == "stat" then
        Bind.Set(path, "float", value)
    elseif definition.kind == "label" then
        Bind.Set(path, "label", value ~= "" and Bind.GetLabel(value) or 0)
    elseif definition.kind == "raw" then
        Bind.Set(path, "raw", Text.ToString(value))
    else
        Bind.Set(path, definition.kind, value)
    end
end

--- Writes every key, as it shows.
local function writeAll()
    for key in pairs(KEYS) do
        write(key)
    end
end

--- Writes a fresh container with every key: one the game's own card left behind
--- goes first.
local function writeFresh()
    Bind.Remove(ROOT)
    Bind.GetContainer(STATS_PATH)
    writeAll()
end

--- Puts the card on screen: writes the container, then loads the flow block and
--- enters it with its state machine.
---@return boolean shown
local function enter()
    -- Write the card first, so it has its values when the scene comes in
    writeFresh()

    Card.block = Card.block or Flow.Request(FLOW_BLOCK)
    if not Util.WaitFor(function()
        return Flow.IsLoaded(Card.block)
    end, Config.flowTimeoutMs) then
        Util.Warn("The card's flow block didn't load in time, so the card doesn't show:", {
            { "Flow block", "pm_flow_weapon_inspect" },
            { "Waited", Config.flowTimeoutMs .. " ms" },
        })
        return false
    end

    local entered, created = Flow.Enter(Card.block, ENTRY, STATE_MACHINE)
    if not entered then
        Util.Warn("The game refused to enter the card's flow block, so the card doesn't show.")
        return false
    end

    Card.machine = created
    if not created then
        Util.Warn("The card's state machine already ran, so the game's own card may be up. Showing ours anyway.")
    end

    Screens.SetHudContext(Card, Config.hudContext, true)
    return true
end

--- Takes the card off screen: destroys the state machine, lets the flow block go
--- and removes the container, as the game's script does.
local function leave()
    Flow.Release(Card, STATE_MACHINE)
    Bind.Remove(ROOT)
    Screens.SetHudContext(Card, Config.hudContext, false)
    Card.shown = false
end

--- Puts the card on screen, and gives it up when that fails.
local function tryShow()
    local shown = enter()
    Card.shown = shown
    if shown then return end

    Card.wanted = false
    leave()
end

--- Moves the card toward what was asked for until it is there.
local function work()
    while Card.shown ~= Card.wanted do
        if Card.wanted then
            tryShow()
        else
            leave()
        end
    end
end

--- Sets one of the card's keys, checking it, and writes it at once while the card
--- shows.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Card.Set(key, value, resource)
    return Screens.SetKey(Card.keys, "A card key was set:", key, value, resource, Card.shown and write)
end

--- Shows the card, loading its flow block in a thread. It stays until a resource
--- hides it, or the resource that showed it stops.
---@param resource string The resource that shows it.
function Card.Show(resource)
    Card.wanted = true
    Card.shownBy = resource
    Screens.StartWork(Card, work, FLOW_FAILED)
end

--- Hides the card and lets its flow block go.
function Card.Hide()
    Card.wanted = false
    Card.shownBy = nil
    Screens.StartWork(Card, work, FLOW_FAILED)
end

--- Checks whether the card is on screen, or on its way there.
---@return boolean
function Card.IsShown()
    return Card.wanted
end

--- Gives back every key a resource set, and hides the card when it showed it.
---@param resource string The resource.
function Card.Forget(resource)
    Screens.ForgetKeys(Card.keys, resource, Card.shown and write)

    if Card.shownBy == resource then
        Card.Hide()
    end
end

--- Takes the card off screen at once, for when this resource stops.
function Card.Release()
    Card.wanted = false
    Card.shownBy = nil
    leave()
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    if Card.shown then
        writeAll()
    end
end)
