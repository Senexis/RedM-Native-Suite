-- The game's emote wheel: loading its flow block and state machine, writing its
-- databinding, reading its UI events and turning them into events, and opening and
-- closing it. The wheel's scene, prompts, sounds and pointer are the game's own;
-- we only feed it. Nothing here plays or equips an emote on its own: a resource
-- does that from the use event, with the helpers at the end when it wants the
-- game's inventory and equipping

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Flow <const> = NativeLib.Flow
local UiEvents <const> = NativeLib.UiEvents
local GameEvents <const> = NativeLib.GameEvents
local Bind <const> = NativeLib.Bind
local Interrupts <const> = NativeLib.Interrupts
local Consumers <const> = NativeLib.Consumers
local Inventory <const> = NativeLib.Inventory
local Slots <const> = NativeEmotes.Slots
local Categories <const> = NativeEmotes.Categories
local Emotes <const> = NativeEmotes.Emotes
local Checks <const> = NativeEmotes.Checks
local Config <const> = NativeEmotes.Config

-- The wheel's flow block (emotes_menu_onfoot_main, known by hash only) and the
-- state machine the game creates on it
local FLOW_BLOCK <const> = -374324888
local STATE_MACHINE <const> = 255164800

-- How long the flow block may take to load, as the game's script allows
local LOAD_TIMEOUT_MS <const> = 180000

-- How long the pictures of the shown emotes may take to load before the wheel
-- opens
local DICT_TIMEOUT_MS <const> = 2000

-- How long closing keeps asking the state machine to go idle while it is still
-- moving
local CLOSE_TIMEOUT_MS <const> = 1000

-- The UI event channel of the wheel's prompts and slots
local CHANNEL <const> = `EMOTES_CHANNEL`

-- The wheel's UI events and their hash parameters, unsigned as NativeLib.UiEvents
-- reads them
local UI <const> = {
    ITEM_FOCUSED = Util.ToUnsigned(`ITEM_FOCUSED`),
    ITEM_UNFOCUSED = Util.ToUnsigned(`ITEM_UNFOCUSED`),
    ITEM_SELECTED = Util.ToUnsigned(`ITEM_SELECTED`),
    EMOTES_MENU_SLOT = Util.ToUnsigned(`EMOTES_MENU_SLOT`),
    EMOTE_SLOT_CYCLE_NEXT_REQUEST = Util.ToUnsigned(`EMOTE_SLOT_CYCLE_NEXT_REQUEST`),
    EMOTE_SLOT_FAVORITED = Util.ToUnsigned(`EMOTE_SLOT_FAVORITED`),
    EMOTE_MANAGE_REQUEST = Util.ToUnsigned(`EMOTE_MANAGE_REQUEST`),
}

-- The prompt type of the game's emote prompt (PP_EMOTE_WHEEL, the Emote Wheel
-- entry of the lock-on emote list), in EVENT_PLAYER_PROMPT_TRIGGERED's first
-- field. The game's short_update script reads it and sets the flag
-- net_main_offline opens on
local EMOTE_PROMPT_TYPE <const> = 55

-- How many 8-byte fields EVENT_PLAYER_PROMPT_TRIGGERED has
local PROMPT_EVENT_FIELDS <const> = 10

-- The control the player holds to keep the wheel open
local HOLD_CONTROL <const> = `INPUT_INTERACT_LOCKON`

-- The control that closes a wheel opened without the hold control held
local CANCEL_CONTROL <const> = `INPUT_FRONTEND_CANCEL`

-- The databinding root the wheel's scene reads
local ROOT <const> = "gesturewheel"
local CENTER <const> = ROOT .. ".center_display_slot"

-- The picture an empty slot shows
local EMPTY_DICT <const> = "multiwheel_emotes"
local EMPTY_IMAGE <const> = ""

-- The game's "Empty" text, which the center shows for an empty slot
local EMPTY_TEXT <const> = -1970317535

-- The dictionaries the wheel's flow block streams itself
local BLOCK_DICTS <const> = {
    multiwheel_emotes = true,
    hud_textures = true,
    generic_textures = true,
    hud_radial_menu = true,
    menu_textures = true,
    inventory_items = true,
}

---@class Wheel
---@field block integer? The flow block's handle, nil before it was requested.
---@field machine boolean Whether we created the state machine, so we destroy it on
--- unload.
---@field isReady boolean Whether the wheel loaded and can open.
---@field isOpening boolean Whether the wheel waits for its pictures before it
--- shows.
---@field isOpen boolean Whether the wheel is on screen.
---@field isHeld boolean Whether it opened with the hold control held, so letting
--- go closes it.
---@field focused string? The focused slot's category.
---@field equipped table<string, integer> The kit emote Wheel.Equip equipped for
--- each slot, by category.
---@field equippedPed integer? The ped they were equipped on.
---@field owned table<integer, DataView> The emotes Wheel.AddToInventory put in
--- this ped's inventory, by hash, with their GUIDs.
---@field ownedPed integer? The ped they were put in the inventory of.
---@field emoteItem DataView? The GUID of the inventory's EMOTE_ITEM, the parent of
--- every emote.
---@field startPromptWatch fun()? Starts the loop that opens the wheel on the
--- game's prompt.
---@field startOpenLoop fun()? Starts the loop that runs while the wheel is open.
local Wheel = {
    block = nil,
    machine = false,
    isReady = false,
    isOpening = false,
    isOpen = false,
    isHeld = false,
    focused = nil,
    equipped = {},
    equippedPed = nil,
    owned = {},
    ownedPed = nil,
    emoteItem = nil,
}
NativeEmotes.Wheel = Wheel

--- Gets the game's text for a key, as a string.
---@param key string The text key.
---@return string text
local function getGameString(key)
    return Text.ToString(Text.GetGameText(key))
end

--- Checks whether an emote can be used now.
---@param record EmoteRecord? The emote.
---@return boolean
local function isUsable(record)
    return record ~= nil and not record.disabled
end

-- ===================================================================
-- Drawing
-- ===================================================================

--- Gets the keys of a slot the wheel shows.
---@param category string? The slot's category.
---@return table keys Empty for none.
local function getSlotKeys(category)
    return category and Slots.slots[category].values or {}
end

--- Picks a key that was set, or what the wheel shows without it.
---@param value any The key, nil when unset.
---@param default any What the wheel shows without it.
---@return any
local function pick(value, default)
    if value == nil then return default end
    return value
end

--- Writes one slot's fields.
---@param category string The slot's category.
local function drawSlot(category)
    local path = ROOT .. ".slot" .. Categories[category]
    local keys = getSlotKeys(category)
    local record, _, count = Emotes.GetShown(category)
    local image = record and record.image
    if not record then
        image = keys.emptyImage
    end

    Bind.Set(path .. ".main_dictionary", "raw", image and image[1] or EMPTY_DICT)
    Bind.Set(path .. ".main_image", "hash", image and image[2] or EMPTY_IMAGE)
    Bind.Set(path .. ".favoredIcon_Visible", "bool", Emotes.IsFavorite(record))
    Bind.Set(path .. ".slotCyclerVisible", "bool", pick(keys.cycler, Wheel.focused == category and count > 1))
    Bind.Set(path .. ".sampleButtonVisible", "bool", record ~= nil and pick(record.sample, isUsable(record)))
end

--- Gets the text the center shows for the focused slot's name.
---@param category string? The focused slot's category.
---@param keys table The slot's keys.
---@return string text
local function getSlotName(category, keys)
    if keys.name ~= nil then return Text.ToString(keys.name) end
    if category then return Categories:GetText(Categories[category]) end
    return ""
end

--- Writes the center: the focused slot's category, emote name and counter.
local function drawCenter()
    local category = Wheel.focused
    local keys = getSlotKeys(category)
    local record = nil
    local index = 0
    local count = 0
    if category then
        record, index, count = Emotes.GetShown(category)
    end

    Bind.Set(CENTER .. ".focusedSlotName", "raw", getSlotName(category, keys))
    if record then
        Bind.Set(CENTER .. ".focusedPrimaryItemName", "label", Bind.GetLabel(Emotes.GetLabel(record)))
    elseif keys.emptyLabel ~= nil then
        Bind.Set(CENTER .. ".focusedPrimaryItemName", "label", Bind.GetLabel(keys.emptyLabel))
    else
        Bind.Set(CENTER .. ".focusedPrimaryItemName", "hash", EMPTY_TEXT)
    end

    local counter = Text.FillNumbered(getGameString("ENTRY_COUNTER"), index, count)
    if keys.counter ~= nil then
        counter = Text.ToString(keys.counter)
    end

    Bind.Set(CENTER .. ".focusedEntryCount", "raw", counter)
    Bind.Set(CENTER .. ".focusedPrimaryItemVisible", "bool", pick(keys.labelVisible, record ~= nil))
    Bind.Set(CENTER .. ".focusedEntryCountVisible", "bool", pick(keys.counterVisible, record ~= nil))
end

--- Gets the line under the wheel: the focused emote's description, or the game's
--- hint.
---@return string text
local function getBottomText()
    if Wheel.focused then
        local record = Emotes.GetShown(Wheel.focused)
        if not record then
            local emptyText = getSlotKeys(Wheel.focused).emptyText
            if emptyText ~= nil then return Text.ToString(emptyText) end
            return getGameString("QUICK_INFO_NO_EMOTE_IN_SLOT")
        end

        local description = Emotes.GetDescription(record)
        return description ~= nil and Text.ToString(description) or ""
    end

    if Slots.wheel:Get("hint") ~= nil then return Text.ToString(Slots.wheel:Get("hint")) end
    if not Emotes.HasAny() then return getGameString("QUICK_INFO_NO_EMOTES_IN_ANY") end
    return getGameString("QUICK_INFO_FOCUS_AN_EMOTE")
end

--- Gets the hash the Favor prompt shows for an emote: its favoriteText, or the
--- game's Favor or Unfavor.
---@param record EmoteRecord? The focused emote.
---@return integer hash
local function getFavoriteText(record)
    local text = record and record.favoriteText
    if text == nil then
        return Emotes.IsFavorite(record) and `IB_EMOTE_UNFAVOR` or `IB_EMOTE_FAVOR`
    end
    if type(text) == "number" then return text end
    return joaat(Bind.GetLabel(text))
end

--- Writes every field of the wheel. Only fields that changed reach the game.
function Wheel.Draw()
    local record = nil
    if Wheel.focused then
        record = Emotes.GetShown(Wheel.focused)
    end

    local canFavorite = record ~= nil and record.favoritable ~= false

    -- On unless set off: a disabled Manage prompt sends an event and a sound every
    -- frame it's held
    Bind.Set(ROOT .. ".canOpenManageEmotes", "bool", Slots.wheel:Get("manage") ~= false)
    Bind.Set(ROOT .. ".canFavorite", "bool", canFavorite)
    Bind.Set(ROOT .. ".selectBehaviorFavorite_Visible", "bool", record ~= nil and pick(record.favoriteVisible, canFavorite))
    Bind.Set(ROOT .. ".selectBehaviorFavorite_Text", "hash", getFavoriteText(record))
    Bind.Set(ROOT .. ".bottom_info_text", "raw", getBottomText())

    for _, category in pairs(Categories:GetCases()) do
        drawSlot(category)
    end

    drawCenter()
end

-- ===================================================================
-- Loading
-- ===================================================================

--- Loads the wheel's flow block, writes its databinding and creates its state
--- machine, as the game's script does. Runs in a thread.
---@return boolean ok
function Wheel.Load()
    Wheel.block = Flow.Request(FLOW_BLOCK)
    if not Wheel.block or Wheel.block == 0 then
        Util.Error("The emote wheel's flow block can't be requested. The wheel won't open.")
        return false
    end

    if not Util.WaitFor(function()
        return Flow.IsLoaded(Wheel.block)
    end, LOAD_TIMEOUT_MS) then
        Util.Error("The emote wheel's flow block didn't load. The wheel won't open.")
        return false
    end

    -- Write the fields before the scene reads them, then enter the block and create
    -- its state machine, unless the game has one on it already
    Wheel.Draw()
    local created = false
    if not Util.WaitFor(function()
        local entered
        entered, created = Flow.Enter(Wheel.block, 0, STATE_MACHINE)
        return entered
    end, LOAD_TIMEOUT_MS) then
        Util.Error("The emote wheel's flow block can't be entered. The wheel won't open.")
        return false
    end

    Wheel.machine = created
    Emotes.ResetShown()

    Wheel.isReady = true
    Util.Trace("The emote wheel is ready.")
    return true
end

--- Takes the wheel off the game: closes it, removes its databinding, destroys its
--- state machine and releases its flow block.
function Wheel.Unload()
    if Wheel.isOpen then
        Wheel.Close("stopped")
    end

    Bind.Remove(ROOT)
    Flow.Release(Wheel, STATE_MACHINE)
    Wheel.UnequipAll()

    Wheel.isReady = false
end

-- ===================================================================
-- Opening & Closing
-- ===================================================================

--- Gets the texture dictionaries the shown emotes need that the flow block doesn't
--- stream.
---@return table<string, true> dicts The dictionaries' names, as keys.
local function getNeededDicts()
    local dicts = {}
    for _, category in pairs(Categories:GetCases()) do
        local record = Emotes.GetShown(category)
        local dict = record and record.image and record.image[1]
        if dict and not BLOCK_DICTS[dict:lower()] then
            dicts[dict] = true
        end
    end

    return dicts
end

--- Shows the wheel once the shown emotes' pictures loaded.
---@param isHeld boolean Whether it opened with the hold control held.
---@param dicts table<string, true>? The dictionaries to load first, as keys.
local function show(isHeld, dicts)
    if dicts then
        local missing = Bind.WaitForDicts(dicts, DICT_TIMEOUT_MS)
        if #missing > 0 then
            Util.Warn("Some emote pictures didn't load in time. Opening without them:", {
                { "Dictionaries", table.concat(missing, ", ") },
            })
        end

        -- A close while the pictures loaded keeps it closed
        if not Wheel.isOpening then return end
    end

    Wheel.Draw()
    Wheel.isOpening = false
    if not Flow.RequestTransition(STATE_MACHINE, `enter_flow`) then
        Util.Trace("The emote wheel doesn't open:", { { "Reason", "busy" } })
        return
    end

    Wheel.isOpen = true
    Wheel.isHeld = isHeld
    Checks.StartWatch()
    Wheel.startOpenLoop()
    Consumers.Emit(nil, "open", { held = isHeld })
end

--- Opens the wheel, unless something keeps it closed. When some shown emote's
--- pictures need to load first, it shows once they did, in a thread of its own.
---@param fromPrompt boolean? Whether the game's emote prompt opened it.
---@return boolean ok
---@return string reason "open", "loading", "busy" (the wheel's scene is still
--- moving), "canceled", or the check that keeps it closed.
function Wheel.Open(fromPrompt)
    if Wheel.isOpen or Wheel.isOpening then return true, "open" end

    local reason
    if not Wheel.isReady then
        reason = "loading"
    elseif not Flow.CanRequestTransition(STATE_MACHINE) then
        reason = "busy"
    else
        reason = Checks.GetReason()
    end

    if reason then
        Util.Trace("The emote wheel doesn't open:", { { "Reason", reason } })
        return false, reason
    end

    local isHeld = fromPrompt == true or Util.IsTrue(IsControlPressed(0, HOLD_CONTROL)) or Util.IsTrue(IsDisabledControlPressed(0, HOLD_CONTROL))
    if not Consumers.Check(nil, "open", { held = isHeld }) then
        Util.Trace("The emote wheel doesn't open:", { { "Reason", "canceled" } })
        return false, "canceled"
    end

    -- Start every slot on its favorite, then show it
    Emotes.ResetShown()
    Wheel.focused = nil
    local dicts = getNeededDicts()
    if next(dicts) == nil then
        show(isHeld, nil)
    else
        Wheel.isOpening = true
        CreateThread(function()
            show(isHeld, dicts)
        end)
    end

    return true, "open"
end

--- Closes the wheel.
---@param reason string Why: "released", "canceled", "used", "manage",
--- "interrupted", "closed" or "stopped".
---@param interrupt string? The check that closed it, for "interrupted".
function Wheel.Close(reason, interrupt)
    Wheel.isOpening = false
    if not Wheel.isOpen then return end

    -- The state machine refuses while it is still moving to a state, so keep asking a
    -- moment, unless the wheel opens again meanwhile
    if not Flow.RequestTransition(STATE_MACHINE, `idle`) then
        CreateThread(function()
            Util.WaitFor(function()
                return Wheel.isOpen or Flow.RequestTransition(STATE_MACHINE, `idle`)
            end, CLOSE_TIMEOUT_MS)
        end)
    end

    Wheel.isOpen = false
    Checks.StopWatch()
    Wheel.isHeld = false
    Wheel.focused = nil
    Consumers.Emit(nil, "close", { reason = reason, interrupt = interrupt })
    if Wheel.startPromptWatch then
        Wheel.startPromptWatch()
    end
end

-- ===================================================================
-- Using & Favorites
-- ===================================================================

--- Gets the reference to an emote events carry: { resource, id }.
---@param record EmoteRecord? The emote.
---@return table? emote
local function getReference(record)
    return record and { record.resource, record.id } or nil
end

--- Uses a slot's shown emote: runs its handler, then tells the listeners. Using
--- plays nothing: the listeners play it, unless the game plays it itself (a slot
--- button's kit emote that Wheel.Equip equipped, as the event's equipped says).
---@param category string The slot's category.
---@param by string "release" or "button".
---@return boolean used
function Wheel.Use(category, by)
    local record = Emotes.GetShown(category)
    if not isUsable(record) then return false end

    local event = {
        category = category,
        emote = getReference(record),
        kit = record.emote,
        by = by,
        open = Wheel.isOpen,
        equipped = by == "button" and record.emote ~= nil and Wheel.IsEquipped(category, record.emote),
    }
    if not Consumers.Check(record.resource, "use", event) then return false end

    if record.hasHandler then
        NativeEmotes.Bridge.RunUse(record, event)
    end

    Consumers.Emit(record.resource, "use", event)
    return true
end

--- Tells the listeners the Favor prompt was pressed on the focused slot's emote.
--- Nothing changes until a listener sets the emote's favorite key.
local function sendFavorite()
    local category = Wheel.focused
    local record = category and Emotes.GetShown(category)
    if not record or record.favoritable == false then return end

    Consumers.Emit(record.resource, "favorite", {
        category = category,
        emote = getReference(record),
        favorite = not Emotes.IsFavorite(record),
    })
end

-- ===================================================================
-- Input
-- ===================================================================

--- Handles one event from the wheel's channel.
---@param event table The UI event: event, intParam, hash.
local function onUiEvent(event)
    -- Happens when a slot gains focus
    if event.event == UI.ITEM_FOCUSED and event.hash == UI.EMOTES_MENU_SLOT then
        Wheel.focused = Categories:GetName(event.intParam)
        Wheel.Draw()
        local record = Wheel.focused and Emotes.GetShown(Wheel.focused)
        Consumers.Emit(record and record.resource, "focus", {
            category = Wheel.focused,
            emote = getReference(record),
        })

    -- Happens when no slot is focused (the pointer is in the center or the gutter)
    elseif event.event == UI.ITEM_UNFOCUSED then
        Wheel.focused = nil
        Wheel.Draw()
        Consumers.Emit(nil, "focus", {})

    -- Happens when the focused slot's cycle prompt is pressed
    elseif event.event == UI.ITEM_SELECTED and event.hash == UI.EMOTE_SLOT_CYCLE_NEXT_REQUEST then
        local category = Wheel.focused
        if not category or not Emotes.Cycle(category) then return end

        Wheel.Draw()
        local record, index, count = Emotes.GetShown(category)
        if not record then return end

        Consumers.Emit(record.resource, "cycle", {
            category = category,
            emote = getReference(record),
            kit = record.emote,
            index = index,
            count = count,
        })

    -- Happens when the Favor prompt is pressed
    elseif event.event == UI.ITEM_SELECTED and event.hash == UI.EMOTE_SLOT_FAVORITED then
        sendFavorite()

    -- Happens when the Manage prompt is pressed
    elseif event.event == UI.ITEM_SELECTED and event.hash == UI.EMOTE_MANAGE_REQUEST then
        if Slots.wheel:Get("manage") == false then return end

        Wheel.Close("manage")
        Consumers.Emit(nil, "manage", {})
    end
end

--- Checks whether a control was pressed this frame, enabled or not.
---@param control integer The control's hash.
---@return boolean
local function isJustPressed(control)
    return Util.IsTrue(IsControlJustPressed(0, control)) or Util.IsTrue(IsDisabledControlJustPressed(0, control))
end

--- Checks whether a control is up, enabled or not.
---@param control integer The control's hash.
---@return boolean
local function isReleased(control)
    return not Util.IsTrue(IsControlPressed(0, control)) and not Util.IsTrue(IsDisabledControlPressed(0, control))
end

--- Runs one frame of the open wheel: its UI events, the rules, then the player's
--- controls.
local function runOpenFrame()
    UiEvents.Drain(CHANNEL, onUiEvent)
    if not Wheel.isOpen then return end

    local reason = Checks.GetInterrupt()
    if reason then
        Wheel.Close("interrupted", reason)
        return
    end

    -- Use a slot with its button, focused or not
    for value, category in pairs(Categories:GetCases()) do
        if isJustPressed(Categories:GetControl(value)) then
            if Wheel.Use(category, "button") then
                Wheel.Close("used")
            end

            return
        end
    end

    -- Close on letting go of the hold control, using the focused slot first
    if Wheel.isHeld then
        if isReleased(HOLD_CONTROL) then
            if Config.useOnRelease and Wheel.focused then
                Wheel.Use(Wheel.focused, "release")
            end

            Wheel.Close("released")
        end
    elseif isJustPressed(CANCEL_CONTROL) then
        Wheel.Close("canceled")
    end
end

--- Runs one frame of the closed wheel: opens it when the game's emote prompt fired,
--- and uses a slot's emote when its button is pressed, as the game's slot buttons
--- work with the wheel shut.
local function runClosedFrame()
    if Config.openOnGamePrompt then
        GameEvents.ForEach(0, `EVENT_PLAYER_PROMPT_TRIGGERED`, PROMPT_EVENT_FIELDS, function(view)
            local promptType = view:GetInt32(0)
            Util.Trace("The game's prompt fired:", { { "Type", promptType } })
            if promptType ~= EMOTE_PROMPT_TYPE or Wheel.isOpen then return end

            Wheel.Open(true)
        end)
    end

    if Wheel.isOpen or Wheel.isOpening then return end

    for value, category in pairs(Categories:GetCases()) do
        if isJustPressed(Categories:GetControl(value)) and Checks.GetReason() == nil then
            Wheel.Use(category, "button")
            return
        end
    end
end

-- ===================================================================
-- Inventory & Equipping
-- ===================================================================

-- Helpers a resource calls when it wants the game's own slot buttons: the game
-- equips and plays only the kit emotes in the player's inventory, and plays a slot
-- button's equipped one itself. Nothing calls them by default

--- Forgets the inventory items and equipped emotes of a ped that is gone (a spawn,
--- a model change), since the new one has none.
local function forgetOldPed()
    local ped = PlayerPedId()
    if Wheel.ownedPed ~= ped then
        Wheel.owned = {}
        Wheel.emoteItem = nil
        Wheel.ownedPed = ped
    end

    if Wheel.equippedPed ~= ped then
        Wheel.equipped = {}
        Wheel.equippedPed = ped
    end
end

--- Gets the inventory's EMOTE_ITEM, the parent of every emote, adding it once per
--- ped.
---@return DataView guid
local function getEmoteItem()
    if not Wheel.emoteItem then
        Wheel.emoteItem = Inventory.Add(Inventory.GetCharacter(), "EMOTE_ITEM", "SLOTID_EMOTE_ITEM")
    end

    return Wheel.emoteItem
end

--- Puts a kit emote in the player's inventory where the game's wheel looks for it
--- (CHARACTER > EMOTE_ITEM > the emote in its slot), once per ped, as Red Dead
--- Online's server does for the emotes a player owns.
---@param emote integer The kit emote's hash, unsigned.
---@param slot string|integer The inventory slot id, such as "SLOTID_EMOTE_GREET".
---@return boolean added False when the game didn't take it (it may have it
--- already, as after a restart).
function Wheel.AddToInventory(emote, slot)
    forgetOldPed()
    if Wheel.owned[emote] then return true end

    local guid, added = Inventory.Add(getEmoteItem(), emote, slot)
    if not added then
        Util.Trace(("The game didn't take kit emote %d into the inventory."):format(emote))
    end

    Wheel.owned[emote] = guid
    Inventory.Equip(guid, true)
    return added
end

--- Equips a kit emote for a slot's emote type, as the game's wheel equips each
--- slot's shown emote; the slot's button then plays it, with the wheel open or
--- shut. The game equips only kit emotes in the inventory (Wheel.AddToInventory).
---@param category string The slot's category.
---@param emote integer? The kit emote's hash, unsigned; nil or 0 for none.
---@return boolean ok False when the game won't equip it.
function Wheel.Equip(category, emote)
    forgetOldPed()
    emote = emote or 0
    local ok = true

    -- Ask the game first, as its wheel does: it equips none the player can't use
    if emote ~= 0 and not Util.IsTrue(Citizen.InvokeNative(0xE1D356F5A66D0FFA, emote, Citizen.ResultAsInteger())) then -- _0xE1D356F5A66D0FFA
        Util.Trace(("The game won't equip kit emote %d."):format(emote))
        emote = 0
        ok = false
    end

    Citizen.InvokeNative(0xBB6EA5D59E926095, Categories:GetEmoteType(Categories[category]), emote) -- _0xBB6EA5D59E926095
    Wheel.equipped[category] = emote ~= 0 and emote or nil
    return ok
end

--- Checks whether Wheel.Equip equipped a kit emote for a slot, on this ped.
---@param category string The slot's category.
---@param emote integer The kit emote's hash, unsigned.
---@return boolean
function Wheel.IsEquipped(category, emote)
    return Wheel.equippedPed == PlayerPedId() and Wheel.equipped[category] == emote
end

--- Equips nothing for the slots Wheel.Equip equipped, as when native-emotes stops.
function Wheel.UnequipAll()
    for category in pairs(Wheel.equipped) do
        Citizen.InvokeNative(0xBB6EA5D59E926095, Categories:GetEmoteType(Categories[category]), 0) -- _0xBB6EA5D59E926095
    end

    Wheel.equipped = {}
end

-- ===================================================================
-- Start
-- ===================================================================

Wheel.startOpenLoop = Util.CreateLoop("emote wheel", function()
    return Wheel.isOpen
end, runOpenFrame)

Wheel.startPromptWatch = Util.CreateLoop("emote prompt", function()
    return Wheel.isReady and not Wheel.isOpen and not Wheel.isOpening
end, runClosedFrame)

CreateThread(function()
    if Wheel.Load() then
        Wheel.startPromptWatch()
    end
end)

-- Close when any resource turns the suite's UIs off
Interrupts.OnDisable = function()
    Wheel.Close("interrupted", "disabled")
end

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    Wheel.Unload()
end)
