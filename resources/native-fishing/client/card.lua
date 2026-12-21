-- The fish info card: the card the game shows while the player holds a fish just
-- caught, with its weight and name over its description. The UI reads it from
-- the InfoBox datastore container (descriptions/info_box, the shop browsing
-- flow's info card). The last resource to set a key wins. The card is shown as
-- Red Dead Online's fishing_core script does: write the container, then enter
-- the shop browsing flow block's info card with the fishing state machine.
-- native-shop's menus and cards and native-catalog's item panel use the same
-- container and flow block: while one of them is up, or another resource holds
-- the library's InfoBox hold, ours steps back (held) and comes back after

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Flow <const> = NativeLib.Flow
local Text <const> = NativeLib.Text
local OwnedKeys <const> = NativeLib.OwnedKeys
local Screens <const> = NativeLib.Screens
local Holds <const> = NativeLib.Holds
local App <const> = NativeLib.App
local Config <const> = NativeFishing.Config

-- The container the card reads
local ROOT <const> = "InfoBox"

-- The flow block, its info card entry point and the state machine fishing_core
-- uses for the card. The state machine's name isn't known
local FLOW_BLOCK <const> = `SHOP_BROWSING_MAIN_FLOW`
local ENTRY <const> = `INFO_CARD_ENTRY_POINT`
local STATE_MACHINE <const> = -1295789154

-- The error the worker prints when the card's flow fails
local FLOW_FAILED <const> = "The card's flow failed:"

-- The library's hold on the card, which native-shop's cards take
local HOLD <const> = "InfoBox"

-- Each key: its field, its kind, how it's checked and its default
local KEYS <const> = {
    visible = {
        field = "isVisible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = true,
    },
    title = { field = "itemLabel", kind = "raw", check = OwnedKeys.CheckText, default = "" },
    text = { field = "itemDescription", kind = "label", check = OwnedKeys.CheckText, default = "" },
}

-- The key names, for the problem texts
local KEY_NAMES <const> = "visible, title and text"

---@class Card
---@field keys NativeLibOwnedKeysInstance The keys resources set.
---@field wanted boolean Whether a resource asked for the card to show.
---@field shownBy string? The resource that last showed the card.
---@field shown boolean Whether the card is on screen.
---@field block integer? The flow block's handle while it is requested.
---@field machine boolean Whether we created the state machine.
---@field busy boolean Whether the worker thread runs.
---@field heldBy string? What holds the card while it is wanted: another resource
--- (its InfoBox hold), or a UI app or state machine of Config.yieldTo.
---@field freeSince integer? When the card was last seen free while held, so it
--- comes back Config.resumeDelayMs after.
---@field watching boolean Whether the hold watch thread runs.
local Card = {
    keys = OwnedKeys.New(KEYS, "the card", KEY_NAMES),
    wanted = false,
    shownBy = nil,
    shown = false,
    block = nil,
    machine = false,
    busy = false,
    heldBy = nil,
    freeSince = nil,
    watching = false,
}
NativeFishing.Card = Card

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
    if definition.kind == "label" then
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

--- Puts the card on screen: writes a fresh container, then loads the flow block and
--- enters its info card with the state machine.
---@return boolean shown
local function enter()
    -- Write the card first, so it has its values when the scene comes in
    Bind.Remove(ROOT)
    Bind.GetContainer(ROOT)
    writeAll()

    Card.block = Card.block or Flow.Request(FLOW_BLOCK)
    local loaded = Util.WaitFor(function()
        return not Card.ShouldShow() or Flow.IsLoaded(Card.block)
    end, Config.flowTimeoutMs)

    -- Something took the card while the flow block loaded
    if not Card.ShouldShow() then return false end

    if not loaded then
        Util.Warn("The card's flow block didn't load in time, so the card doesn't show:", {
            { "Flow block", "shop_browsing_main_flow" },
            { "Waited", Config.flowTimeoutMs .. " ms" },
        })
        return false
    end

    local entered, created = Flow.Enter(Card.block, ENTRY, STATE_MACHINE)
    if not entered then
        Util.Warn("The game refused to enter the info card, so the card doesn't show.")
        return false
    end

    Card.machine = created
    if not created then
        Util.Warn("The card's state machine already ran, so the game's own card may be up. Showing ours anyway.")
    end

    return true
end

--- Takes the card off screen: destroys the state machine, lets the flow block go
--- and removes the container, as fishing_core does.
local function leave()
    Flow.Release(Card, STATE_MACHINE)
    Bind.Remove(ROOT)
    Card.shown = false
end

--- Checks whether the card should be on screen: a resource asked for it and
--- nothing holds it.
---@return boolean
function Card.ShouldShow()
    return Card.wanted and Card.heldBy == nil
end

--- Puts the card on screen, and gives it up when that fails.
local function tryShow()
    local shown = enter()
    Card.shown = shown
    if shown then return end

    -- Only a card that failed is given up; a held one comes back later
    if Card.ShouldShow() then
        Card.wanted = false
    end

    leave()
end

--- Moves the card toward what was asked for until it is there.
local function work()
    while Card.shown ~= Card.ShouldShow() do
        if Card.ShouldShow() then
            tryShow()
        else
            leave()
        end
    end
end

--- Gets what holds the card now: another resource's InfoBox hold, else a UI app or
--- state machine of Config.yieldTo that runs.
---@return string? holder Nil while nothing holds it.
local function findHolder()
    local resource = Holds.GetHolder(HOLD)
    if resource then return resource end

    for _, app in ipairs(Config.yieldTo.apps or {}) do
        if App.IsRunning(app) then return "app " .. tostring(app) end
    end

    for _, machine in ipairs(Config.yieldTo.stateMachines or {}) do
        if Flow.StateMachineExists(machine) then
            return ("state machine 0x%08X"):format(machine & 0xFFFFFFFF)
        end
    end

    return nil
end

--- Takes the card off screen at once for what holds it, keeping it wanted. It
--- goes before the holder's own card goes up when the holder took the InfoBox hold.
---@param holder string What holds it.
local function yield(holder)
    local was = Card.heldBy
    Card.heldBy = holder
    Card.freeSince = nil
    if was == holder then return end

    Util.Trace("Something else took the card. It comes back once that is done.", {
        { "Held by", holder },
        { "Was on screen", Card.shown },
    })
    -- Only leave the flow: the container may be the holder's now, which writes its own
    if Card.shown then
        Flow.Release(Card, STATE_MACHINE)
        Card.shown = false
    end

    Screens.StartWork(Card, work, FLOW_FAILED)
end

--- Checks what holds the card, while it is wanted: steps back when something
--- takes it, and comes back once it was free for Config.resumeDelayMs.
local function checkHold()
    local holder = findHolder()
    if holder then
        yield(holder)
        return
    end

    if not Card.heldBy then return end

    local now = GetGameTimer()
    Card.freeSince = Card.freeSince or now
    if now - Card.freeSince < Config.resumeDelayMs then return end

    Util.Trace("The card is free again. Showing it.", { { "Was held by", Card.heldBy } })
    Card.heldBy = nil
    Card.freeSince = nil
    Screens.StartWork(Card, work, FLOW_FAILED)
end

--- Starts the hold watch unless it runs. It stops once the card isn't wanted.
local function startWatch()
    if Card.watching then return end

    Card.watching = true
    CreateThread(function()
        while Card.wanted do
            local ok, reason = pcall(checkHold)
            if not ok then
                Util.Error("The card's hold check failed:", { tostring(reason) })
            end

            Wait(Config.holdCheckMs)
        end

        Card.heldBy = nil
        Card.freeSince = nil
        Card.watching = false
    end)
end

-- Another resource that takes the InfoBox hold gets the card before its own
-- goes up: this runs before its Take returns
Holds.Watch(HOLD, function(holder)
    if holder and Card.wanted then
        yield(holder)
    end
end)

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
    Card.heldBy = Card.heldBy or findHolder()
    startWatch()
    Screens.StartWork(Card, work, FLOW_FAILED)
end

--- Hides the card and lets its flow block go.
function Card.Hide()
    Card.wanted = false
    Card.shownBy = nil
    Screens.StartWork(Card, work, FLOW_FAILED)
end

--- Checks whether the card is on screen, or on its way there. A card something
--- else holds isn't (see Card.GetHolder).
---@return boolean
function Card.IsShown()
    return Card.ShouldShow()
end

--- Gets what holds the card while a resource wants it shown.
---@return string? holder A resource, "app <name>" or "state machine 0x...";
--- nil while nothing holds it.
function Card.GetHolder()
    if not Card.wanted then return nil end
    return Card.heldBy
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
    Card.heldBy = nil
    leave()
end

-- The texts follow the player's language
AddEventHandler("native-lib:languageChanged", function()
    if Card.shown then
        writeAll()
    end
end)
