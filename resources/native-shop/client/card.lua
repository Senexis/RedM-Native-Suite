-- Info cards: the catalog's item cards under the InfoBox root, shown through the
-- catalog's own flow block and UI state machine. A card sits behind the shop, so
-- the shop hides while one shows and comes back when it closes
--
-- Other resources show the same card, so a card takes the library's InfoBox hold
-- while it shows: theirs steps back, and comes back once ours closes

local Bind <const> = NativeLib.Bind
local Util <const> = NativeLib.Util
local UiApps <const> = NativeLib.Natives.UiApps
local Holds <const> = NativeLib.Holds
local Details <const> = NativeShop.Details
local Nav <const> = NativeShop.Nav
local Config <const> = NativeShop.Config

---@class Card
---@field block integer? The flow block the card holds.
---@field machine boolean Whether the card's state machine is created.
---@field shown boolean Whether a card is on screen.
---@field owner string? The resource that showed the card.
---@field resumeShop boolean Whether the card hid the shop and brings it back on
--- close.
---@field serial integer Counts shows and closes, so a later one cancels a card
--- still loading.
local Card = {
    block = nil,
    machine = false,
    shown = false,
    owner = nil,
    resumeShop = false,
    serial = 0,
}
NativeShop.Card = Card

-- The catalog's UI state machine and flow block, which hold the card screens
local MACHINE <const> = 0xA872702B
local FLOW <const> = "shop_browsing_main_flow"

-- The library's hold on the card, which other resources' cards step back for
local HOLD <const> = "InfoBox"

--- Writes a card's title, text, tip and horse stats into the InfoBox container.
---@param definition table The card: title, text, tip, and horse { speed,
--- acceleration, coat, handling }.
local function writeCard(definition)
    local writer = Bind.CreateWriter("InfoBox")
    local horse = type(definition.horse) == "table" and definition.horse or nil
    writer:WriteBool("isVisible", true)
    writer:WriteRaw("itemLabel", Util.GetTextString(definition.title or ""))
    writer:WriteLabel("itemDescription", not horse and definition.text or nil)
    writer:WriteHash("itemTipText", 0)
    writer:WriteRaw("itemRawTipText", definition.tip ~= nil and Util.GetTextString(definition.tip) or "")
    writer:WriteBool("showHorseStats", horse ~= nil)

    -- Coat and handling are cleared on other cards
    if horse then
        Details.WriteBar(writer, "HorseSpeed", horse.speed)
        Details.WriteBar(writer, "HorseAcc", horse.acceleration)
    end

    writer:WriteLabel("HorseCoat", horse and horse.coat or nil)
    writer:WriteLabel("HorseHandling", horse and horse.handling or nil)
end

--- Destroys the card's state machine and releases its flow block, whichever are
--- held.
local function releaseFlow()
    Util.ReleaseFlow(Card, MACHINE)
end

--- Shows a card, replacing any card already shown and hiding the shop while it
--- shows. The work runs in a thread; a later show or close cancels one still
--- loading.
---@param definition table The card: title, text, tip, and horse { speed,
--- acceleration, coat, handling }.
function Card.Show(definition)
    Card.serial = Card.serial + 1
    local serial = Card.serial

    -- Take the card from any other resource that shows it, before the thread starts
    Holds.Take(HOLD, "card")
    CreateThread(function()
        if Card.shown then
            releaseFlow()
        end

        -- The shop's flow registers the bar template without the horse card's title
        -- key, and nothing tells when it lets go, so the card waits for the shop's app
        -- to stop, then Config.cardDelayMs more, or the bars have no titles
        if Nav.session and Nav.session.current then
            Util.Trace("Hiding the shop to show a card.")
            Card.resumeShop = true
            Nav.Hide()
            if not Util.WaitFor(function()
                return not UiApps.IsRunning(Util.APP)
            end, 2000) then
                Util.Warn("The shop did not close within 2 s for a card. Showing the card anyway.")
            end

            Util.Trace(("The shop's app stopped. Waiting %d ms to show the card."):format(Config.cardDelayMs))
            Wait(Config.cardDelayMs)
            if serial ~= Card.serial then
                Util.Trace("The card was replaced or closed while waiting. Dropping it.")
                return
            end
        end

        -- Load the shop's text block, which holds the card's own texts (bar titles)
        Util.LoadTextBlocks({ "shop" }, 2000)

        -- Write a fresh InfoBox, so a horse card's stats do not carry over to the next
        Bind.Remove("InfoBox")
        Bind.GetContainer("InfoBox")
        writeCard(definition)

        -- Load the flow block, giving up when a later show or close replaced this one
        local block = Util.RequestFlow(FLOW)
        local loaded = Util.WaitFor(function()
            return serial ~= Card.serial or Util.IsFlowLoaded(block)
        end, 5000)

        if serial ~= Card.serial then
            Util.ReleaseFlowBlock(block)
            return
        end

        if not loaded then
            Util.Warn(("Flow block '%s' did not load. Not showing the card."):format(FLOW))
            Holds.Give(HOLD, "card")
            return
        end

        -- Only the horse card's screen has the tip line, and it always shows its stats
        -- block whatever showHorseStats says, so a tip shows on horse cards only
        Card.block = block
        local entry = definition.horse and "horse_stats_info_card" or "info_card_entry_point"
        local _, created = Util.EnterFlow(block, joaat(entry), MACHINE)
        Card.machine = created
        Card.shown = true
        Util.Trace("Card shown.", { { "Entry Point", entry } })
    end)
end

--- Closes the card and brings back the shop it hid.
---@return boolean wasShown Whether a card was showing.
function Card.Close()
    -- A new serial cancels a card still loading
    Card.serial = Card.serial + 1
    local wasShown = Card.shown
    Card.shown = false
    Card.owner = nil
    releaseFlow()
    Bind.Set("InfoBox.isVisible", "bool", false)
    Holds.Give(HOLD, "card")

    Util.Trace("Closing the card.", {
        { "Was Shown", wasShown },
        { "Resume Shop", Card.resumeShop },
    })
    if Card.resumeShop then
        Card.resumeShop = false
        local ok, reason = Nav.Resume()
        Util.Trace("Bringing the shop back after the card.", {
            { "Result", ok and "ok" or reason },
        })
        if not ok and reason ~= "nothing hidden" and reason ~= "the menu is gone" then
            Util.Warn("Could not bring the shop back after the card. Leaving it closed.", {
                { "Reason", reason },
            })
        end
    end

    return wasShown
end

AddEventHandler("onResourceStop", function(name)
    if name == Util.RESOURCE then
        releaseFlow()
        Holds.Give(HOLD, "card")
    end
end)
