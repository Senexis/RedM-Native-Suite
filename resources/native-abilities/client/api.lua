-- Native Abilities client API, loaded in any resource with:
--     client_script "@native-abilities/client/api.lua"
-- It defines the global NativeAbilities in that resource. The app shows cards and
-- loadout slots, each a handle with a setter for every property the game's UI
-- reads; nothing is worked out from anything else. What the player does (buy,
-- upgrade, equip, unequip) arrives as an event with the handles, and changes
-- nothing until a handler sets it, so buying, saving and ranks are your own

if NativeAbilities and NativeAbilities.__clientApi then return end

-- The resource we talk to
local CORE <const> = "native-abilities"

-- The events: the app's, and "start", which this API raises when native-abilities
-- starts again
local EVENTS <const> = {
    open = true,
    close = true,
    focus = true,
    category = true,
    buy = true,
    upgrade = true,
    equip = true,
    unequip = true,
    start = true,
}

NativeAbilities = { __clientApi = true }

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

        error(("[NativeAbilities] native-lib isn't installed or isn't started before %s."):format(GetCurrentResourceName()), 0)
    end

    load(source, "@@native-lib/client/init.lua", "t")()
end

local ApiHelpers <const> = NativeLib.ApiHelpers
local helpers <const> = ApiHelpers.Create({
    core = CORE,
    logName = "NativeAbilities",
    namespace = NativeAbilities,
})
local getCore <const> = helpers.GetCore
local isRunning <const> = helpers.IsRunning
local createDynamicIndex <const> = ApiHelpers.CreateDynamicIndex
local setEach <const> = helpers.SetEach
local setKey <const> = helpers.SetThroughCore
local registerWithCore <const> = helpers.Register

-- Our event listeners; "start" is raised here, not by native-abilities
local listeners <const> = helpers.CreateListeners({
    events = EVENTS,
    localEvents = { start = true },
    listening = "name",
    unknownMessage = "The abilities app has no event by this name. Not listening.",
})

--- Marks a text the game already has, by its text key, for any text of a card or
--- slot.
---@param key string The game's text key.
---@return table text A game text, as NativeLib.Text.GetGameText makes it.
function NativeAbilities.GetGameText(key)
    return { __nativeGameText = key }
end

-- ===================================================================
-- Opening
-- ===================================================================

--- Opens the abilities app on the cards and slots as they are set now.
---@param options table? remote (another player's name) and interrupts.
---@return boolean ok
---@return string? reason Why it didn't open, such as "open" or "busy".
function NativeAbilities.Open(options)
    if not isRunning() then return false, "stopped" end
    return getCore():Open(options)
end

--- Closes the abilities app.
function NativeAbilities.Close()
    if isRunning() then
        getCore():Close()
    end
end

--- Checks whether the abilities app is open.
---@return boolean
function NativeAbilities.IsOpen()
    return isRunning() and getCore():IsOpen() == true
end

--- Turns native-abilities' debug printing on or off, as the native_abilities_debug
--- convar does.
---@param on boolean
function NativeAbilities.SetDebug(on)
    if isRunning() then
        getCore():SetDebug(on == true)
    end
end

-- ===================================================================
-- Cards
-- ===================================================================

local Card = {}
local Tier = {}
local Slot = {}
local CardMetatable = { __index = createDynamicIndex(Card) }
local TierMetatable = { __index = createDynamicIndex(Tier) }
local SlotMetatable = { __index = createDynamicIndex(Slot) }

--- Gets the handle of a card.
---@param id string The card's id.
---@return table card
local function getCardHandle(id)
    return setmetatable({ __nativeAbilityCard = true, id = id }, CardMetatable)
end

--- Gets the handle of a card's tier.
---@param id string The card's id.
---@param number integer The tier's number.
---@return table tier
local function getTierHandle(id, number)
    return setmetatable({ __nativeAbilityTier = true, card = id, number = number }, TierMetatable)
end

--- Gets the handle of a loadout slot.
---@param number integer The slot's number.
---@return table slot
local function getSlotHandle(number)
    return setmetatable({ __nativeAbilitySlot = true, number = number }, SlotMetatable)
end

--- Adds a card, or replaces the one with its id. The page shows at most 35.
---@param definition table id, category, label, image, tiers and any card key.
---@return table? card The card's handle; nil when the definition was refused.
function NativeAbilities.AddCard(definition)
    if not isRunning() then return nil end
    if not setKey("AddCard", {
        { "Card", type(definition) == "table" and definition.id },
    }, definition) then
        return nil
    end

    return getCardHandle(definition.id)
end

--- Gets a card's handle.
---@param id string The card's id, such as "paint_it_black".
---@return table? card Nil when there is no such card.
function NativeAbilities.GetCard(id)
    if not isRunning() or not getCore():HasCard(id) then return nil end
    return getCardHandle(id)
end

--- Gets every card's handle, in browsing order.
---@return table[] cards
function NativeAbilities.GetCards()
    local cards = {}
    if not isRunning() then return cards end

    for _, id in ipairs(getCore():GetCardIds()) do
        cards[#cards + 1] = getCardHandle(id)
    end

    return cards
end

--- Gets a loadout slot's handle: 1 is the Dead Eye card's, 2-4 hold passive cards.
---@param number integer The slot's number, 1-4.
---@return table? slot Nil for a slot that doesn't exist.
function NativeAbilities.GetSlot(number)
    if math.type(number) ~= "integer" or number < 1 or number > 4 then return nil end
    return getSlotHandle(number)
end

--- Puts every card and slot back on the defaults: the cards and prices the
--- resource starts with, nothing owned or locked, and every slot empty.
function NativeAbilities.Reset()
    if isRunning() then
        getCore():Reset()
    end
end

--- Sets one key of the card, or several from a table. Same as
--- card:Set<Key>(value), such as SetOwned or SetTier.
---@param key string|table The card key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Card:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey("SetCardKey", { { "Card", self.id }, { "Key", key } }, self.id, key, value)
end

--- Changes several keys of the card at once.
---@param patch table Key -> new value.
function Card:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the card. Same as card:Get<Key>().
---@param key string The card key.
---@return any value
function Card:Get(key)
    if not isRunning() then return nil end
    return getCore():GetCardKey(self.id, key)
end

--- Gets the handle of one of the card's tiers.
---@param number integer The tier's number, 1-3.
---@return table? tier Nil when the card has no such tier.
function Card:GetTier(number)
    if not isRunning() or math.type(number) ~= "integer" then return nil end
    if number < 1 or number > getCore():GetTierCount(self.id) then return nil end
    return getTierHandle(self.id, number)
end

--- Gets the slot the card is in.
---@return table? slot Nil when it is in none.
function Card:GetSlot()
    if not isRunning() then return nil end

    for number = 1, 4 do
        if getCore():GetSlotKey(number, "card") == self.id then return getSlotHandle(number) end
    end
end

--- Removes the card, out of its slot too.
---@return boolean removed
function Card:Remove()
    return isRunning() and getCore():RemoveCard(self.id) == true
end

--- Sets one key of the tier. Same as tier:Set<Key>(value): SetPrice,
--- SetDescription, SetReady, SetAffordable and SetNote.
---@param key string|table The tier key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Tier:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    return setKey("SetTierKey", {
        { "Card", self.card },
        { "Tier", self.number },
        { "Key", key },
    }, self.card, self.number, key, value)
end

--- Changes several keys of the tier at once.
---@param patch table Key -> new value.
function Tier:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the tier. Same as tier:Get<Key>().
---@param key string The tier key.
---@return any value
function Tier:Get(key)
    if not isRunning() then return nil end
    return getCore():GetTierKey(self.card, self.number, key)
end

--- Gets the handle of the tier's card.
---@return table card
function Tier:GetCard()
    return getCardHandle(self.card)
end

--- Sets one key of the slot. Same as slot:Set<Key>(value): SetCard (a card handle,
--- its id, or false to empty it), SetLocked, SetRank, SetTitle and SetFooter.
---@param key string|table The slot key, or a table of key -> new value.
---@param value any Its new value.
---@return boolean ok
function Slot:Set(key, value)
    if type(key) == "table" then return setEach(self, key) end
    if key == "card" and type(value) == "table" and value.__nativeAbilityCard then
        value = value.id
    end

    return setKey("SetSlotKey", {
        { "Slot", self.number },
        { "Key", key },
    }, self.number, key, value)
end

--- Changes several keys of the slot at once.
---@param patch table Key -> new value.
function Slot:Update(patch)
    setEach(self, patch)
end

--- Gets one key of the slot. Same as slot:Get<Key>(); slot:GetCard() gives the
--- card's handle.
---@param key string The slot key.
---@return any value
function Slot:Get(key)
    if not isRunning() then return nil end

    local value = getCore():GetSlotKey(self.number, key)
    if key == "card" then return value and getCardHandle(value) or nil end

    return value
end

-- ===================================================================
-- Events
-- ===================================================================

--- Listens to an event: "open", "close", "focus", "category", "buy", "upgrade",
--- "equip", "unequip" or "start" (native-abilities restarted: set your cards and
--- slots again). An action's event changes nothing itself: set what changed, or
--- call event:Refuse(text).
---@param name string The event's name.
---@param handler fun(event: table) Gets the event, in a thread of its own.
---@return fun() off Stops listening.
function NativeAbilities.AddEventHandler(name, handler)
    local off = listeners.Add(name, handler)
    return off
end

--- Completes an event from native-abilities with handles.
---@param event table The event: card and slot as ids, tier as a number.
---@return table completed The event the handler gets.
local function completeEvent(event)
    local completed = {}
    for key, value in pairs(event or {}) do
        completed[key] = value
    end

    if event.card then
        completed.card = getCardHandle(event.card)
        if event.tier then
            completed.tier = getTierHandle(event.card, event.tier)
        end
    end

    if event.slot then
        completed.slot = getSlotHandle(event.slot)
    end

    local serial = event.serial
    completed.serial = nil
    completed.Refuse = function(_, text)
        if serial and isRunning() then
            getCore():Refuse(serial, text)
        end
    end

    return completed
end

--- Runs what native-abilities asks of this resource.
---@param message table { call = "event", name, event }.
local function dispatch(message)
    if message.call ~= "event" then return nil end
    listeners.RunAfter(message.name, completeEvent(message.event))
    return nil
end

-- ===================================================================
-- Start
-- ===================================================================

--- Registers with native-abilities and tells it which events we listen to, as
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
