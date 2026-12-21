-- The shelves at work: each frame while an item or a mode is set, the store mode
-- goes to the player's ped, the game's prompt requests for added items are
-- answered and the player's shelf interactions become events. The game itself
-- runs the shelf: the look-at, the prompts, picking the item up, the examine card
-- (the SHOP_BROWSING app) and taking the prop off the shelf. The game keeps each
-- shelf prop's answer, so a change asks every prop again

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Details <const> = NativeLib.Details
local DataView <const> = NativeLib.DataView
local GameEvents <const> = NativeLib.GameEvents
local Consumers <const> = NativeLib.Consumers
local Items <const> = NativeShelf.Items

---@class Shelf
---@field busy boolean Whether the worker thread runs.
---@field written boolean Whether the examine card's container was written.
local Shelf = {
    busy = false,
    written = false,
}
NativeShelf.Shelf = Shelf

-- The container the examine card reads its ammo line and price footer from
local ROOT <const> = "ShelfItemInspection"

-- How many 8-byte fields the two events and the answer have
local REQUEST_FIELDS <const> = 2
local INTERACTION_FIELDS <const> = 10
local ANSWER_FIELDS <const> = 12

-- The answer's mode field: 1 is a plain shelf item, as the game's scripts answer
local ANSWER_MODE <const> = 1

-- An interaction's actions: taken from the shelf, taken from the examine card,
-- stolen and examined
local ACTION_TAKE <const> = 0
local ACTION_TAKE_EXAMINED <const> = 1
local ACTION_STEAL <const> = 2
local ACTION_EXAMINE <const> = 3

-- An interaction's stages: started, done, and put back after examining
local STAGE_START <const> = 0
local STAGE_DONE <const> = 1
local STAGE_PUT_BACK <const> = 2

--- Sends an event to the resources listening.
---@param name string The event's name.
---@param event table Its fields.
local function send(name, event)
    Util.Trace("A shelf event happened:", {
        { "Event", name },
        { "Item", Util.ToHex(event.item) },
    })
    Consumers.Emit(nil, name, event)
end

--- Answers the game's prompt request for a shelf prop whose item was added.
---@param view table The event's data: the prop and its item.
local function answer(view)
    local entity = view:GetInt32(0)
    local item = view:GetInt32(8)
    local flags, price = Items.BuildAnswer(Util.ToUnsigned(item))
    if not flags then return end

    -- The prop and the item back, the item the prompts name, the default cost and
    -- the price the prompts show, the flags and the mode
    local reply = DataView.ArrayBuffer(ANSWER_FIELDS * 8)
    reply:SetInt32(0, entity)
    reply:SetInt32(8, item)
    reply:SetInt32(16, item)
    reply:SetInt32(32, price)
    reply:SetInt32(40, price)
    reply:SetInt32(48, flags)
    reply:SetInt32(56, ANSWER_MODE)
    Citizen.InvokeNative(0xFD41D1D4350F6413, reply:Buffer()) -- _INVENTORY_HANDLE_ITEM_PROMPT_INFO_REQUEST
end

--- Writes the examine card's ammo line and price footer for an item, over what an
--- earlier card left.
---@param entry table The item.
function Shelf.WriteCard(entry)
    local keys = entry.keys
    Bind.Remove(ROOT)
    Shelf.written = true

    local writer = Bind.CreateWriter(ROOT)
    local ammo = keys:Get("ammo")
    writer:WriteBool("ammoVisible", ammo ~= false)
    if ammo then
        writer:WriteInt("ammoCurrent", math.floor(ammo.current))
        writer:WriteInt("ammoMax", math.floor(ammo.max))
        if ammo.image then
            writer:WriteRaw("ammoTextureDictionary", ammo.image[1])
            writer:WriteRaw("ammoTexture", ammo.image[2])
        end
    end

    -- No footer key shows the item's price, as the game's scripts write it
    local footer = keys:Get("footer")
    if footer == nil then
        local price = keys:Get("price")
        footer = keys:Get("gold") and { gold = price } or { cash = price }
    end

    Details.WritePrice(Bind.CreateWriter(ROOT .. ".price_details"), footer or nil)
end

--- Turns one of the player's shelf interactions into an event.
---@param view table The event's data: ped, prop, item, quantity, action, stage,
--- an unknown hash, whether it came from the examine card, and the scenario point.
local function interact(view)
    if view:GetInt32(0) ~= PlayerPedId() then return end

    local id = Util.ToUnsigned(view:GetInt32(16))
    local entry = Items.Get(id)
    if not entry then return end

    local action = view:GetInt32(32)
    local stage = view:GetInt32(40)
    local event = { item = id, entity = view:GetInt32(8) }
    if action == ACTION_EXAMINE and stage == STAGE_START then
        Shelf.WriteCard(entry)
        send("examine", event)
    elseif stage == STAGE_PUT_BACK then
        send("putBack", event)
    elseif stage == STAGE_DONE then
        event.quantity = view:GetInt32(24)
        event.examined = action == ACTION_TAKE_EXAMINED or view:GetInt32(56) == 1
        event.price = entry.keys:Get("price")
        event.gold = entry.keys:Get("gold")
        if action == ACTION_STEAL then
            send("steal", event)
        elseif action == ACTION_TAKE or action == ACTION_TAKE_EXAMINED then
            send(Items.mode == "buy" and "buy" or "take", event)
        end
    end
end

--- Asks the game for every shelf prop's prompts again.
local function refresh()
    Items.changed = false
    Citizen.InvokeNative(0x9B4E793B1CB6550A) -- _INVENTORY_REFRESH_ITEM_PROMPT_INFO
end

--- Runs the shelves each frame until no item or mode is left.
local function work()
    while Items.IsActive() do
        if Items.mode then
            -- The game clears the ped's store mode every frame, as its shop scripts
            -- set it every frame
            Citizen.InvokeNative(0x9E58207B194488AC, PlayerPedId(), Items.MODES[Items.mode]) -- _INVENTORY_SET_SHOP_MODE
        end

        if Items.changed then
            refresh()
        end

        GameEvents.ForEach(0, "EVENT_ITEM_PROMPT_INFO_REQUEST", REQUEST_FIELDS, answer)
        GameEvents.ForEach(0, "EVENT_OBJECT_INTERACTION", INTERACTION_FIELDS, interact)
        Wait(0)
    end

    -- The props drop the answers of the items that went
    refresh()
end

--- Starts the worker unless it runs.
function Shelf.Start()
    if Shelf.busy or not Items.IsActive() then return end

    Shelf.busy = true
    CreateThread(function()
        local ok, reason = pcall(work)
        if not ok then
            Util.Error("The shelves failed:", { tostring(reason) })
        end

        Shelf.busy = false
    end)
end

--- Lets the shelves go, for when this resource stops: the card's container goes
--- and the props drop their answers.
function Shelf.Release()
    if Shelf.written then
        Bind.Remove(ROOT)
        Shelf.written = false
    end

    Citizen.InvokeNative(0x9B4E793B1CB6550A) -- _INVENTORY_REFRESH_ITEM_PROMPT_INFO
end
