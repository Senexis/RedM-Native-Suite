-- Gun spinning, as Red Dead Online sets it up: the game spins a gun itself once
-- the player has a twirl kit equipped and a trick in each of its four trick slots.
-- Which kit depends on the guns in hand: one gun, a gun from the left holster, or
-- two guns. The kits go in the inventory first (NativeEmotes.AddToInventory), as
-- the game only uses the ones a player owns

local Util <const> = NativeLib.Util
local Config <const> = ExampleEmotes.Config

---@class GunSpins
---@field kit integer The twirl kit equipped now (0 for none).
---@field ped integer? The ped it was equipped on.
---@field owned table<integer, boolean> The twirl kits put in this ped's inventory.
---@field tricks integer[]? The player's trick for each slot, nil for
--- Config.gunSpinning.tricks.
---@field off boolean Whether the player turned gun spinning off.
local GunSpins = {
    kit = 0,
    ped = nil,
    owned = {},
    tricks = nil,
    off = false,
}
ExampleEmotes.GunSpins = GunSpins

-- Where the player's tricks, and whether they turned gun spinning off, are kept in
-- their storage
local TRICKS_KVP <const> = "example_emotes:spin_tricks"
local OFF_KVP <const> = "example_emotes:spin_off"

-- The twirl kits (KIT_EMOTE_TWIRL_*)
local KIT_ONE_GUN <const> = `KIT_EMOTE_TWIRL_GUN`
local KIT_LEFT_HOLSTER <const> = `KIT_EMOTE_TWIRL_GUN_LEFT_HOLSTER`
local KIT_TWO_GUNS <const> = `KIT_EMOTE_TWIRL_GUN_DUAL`

-- How many trick slots a kit has, and how many tricks there are (the game's Gun
-- Spinning menu: Reverse Spin, Spin Up, Reverse Spin Up, Alternating Flips,
-- Shoulder Toss, Figure Eight)
local TRICK_SLOTS <const> = 4
local TRICK_COUNT <const> = 6

-- How often the guns in hand are looked at, in ms
local CHECK_EVERY_MS <const> = 500

-- The hands GET_CURRENT_PED_WEAPON reads (attach points), and the one the left
-- holster is
local RIGHT_HAND <const> = 0
local LEFT_HAND <const> = 1
local LEFT_HOLSTER_ATTACH <const> = 3

--- Gets the gun in a hand, when it can be spun.
---@param ped integer The player's ped.
---@param hand integer The attach point.
---@return boolean canSpin
local function canSpinHand(ped, hand)
    local _, weapon = GetCurrentPedWeapon(ped, true, hand, true)
    if not weapon or weapon == 0 then return false end
    return Util.IsTrue(Citizen.InvokeNative(0x6554ECCE226F2A2A, weapon, Citizen.ResultAsInteger())) -- _GET_CAN_TWIRL_WEAPON
end

--- Gets the twirl kit the guns in hand call for, as the game picks it.
---@param ped integer The player's ped.
---@return integer kit 0 when nothing in hand can be spun.
function GunSpins.GetKit(ped)
    local config = Config.gunSpinning or {}
    if config.enabled == false or GunSpins.off then return 0 end

    local right = canSpinHand(ped, RIGHT_HAND)
    if not right then return 0 end

    local attach = Citizen.InvokeNative(0xCAD4FE9398820D24, ped, RIGHT_HAND, Citizen.ResultAsInteger()) -- _GET_WEAPON_ATTACH_POINT
    if attach == LEFT_HOLSTER_ATTACH then return KIT_LEFT_HOLSTER end
    if config.dual ~= false and canSpinHand(ped, LEFT_HAND) then return KIT_TWO_GUNS end
    return KIT_ONE_GUN
end

--- Puts a twirl kit in the player's inventory, under EMOTE_ITEM, once per ped.
---@param kit integer The twirl kit.
local function giveKit(kit)
    if GunSpins.owned[kit] then return end

    NativeEmotes.AddToInventory(kit, "SLOTID_EMOTE_TWIRL_GUN")
    GunSpins.owned[kit] = true
end

--- Equips a twirl kit and its tricks: Config.gunSpinning.tricks gives the trick of
--- each slot (0 to 5), the game's own order when left out.
---@param ped integer The player's ped.
---@param kit integer The twirl kit, 0 for none.
function GunSpins.Equip(ped, kit)
    if kit ~= 0 then
        giveKit(kit)
    end

    SetActiveGunSpinningEquipKitEmoteTwirl(ped, kit)
    if kit ~= 0 then
        local tricks = GunSpins.GetTricks()
        for slot = 0, TRICK_SLOTS - 1 do
            local trick = tricks[slot + 1] or slot
            local spin = -1
            if trick >= 0 and trick < TRICK_COUNT then
                spin = Citizen.InvokeNative(0xF4601C1203B1A78D, kit, trick, Citizen.ResultAsInteger()) -- _GET_WEAPON_GUN_SPINNING_WEAPON_EMOTE_TRICK_TYPE_HASH
            end

            SetActiveGunSpinningKitEmoteTwirl(ped, slot, spin)
        end
    end

    GunSpins.kit = kit
    GunSpins.ped = ped
end

--- Looks at the guns in hand, and equips the kit they call for when it changes or
--- the ped is new.
function GunSpins.Update()
    local ped = PlayerPedId()
    if ped ~= GunSpins.ped then
        GunSpins.owned = {}
        GunSpins.kit = -1
    end

    local kit = GunSpins.GetKit(ped)
    if kit ~= GunSpins.kit then
        Util.Trace(("Gun spinning kit: %d."):format(kit))
        GunSpins.Equip(ped, kit)
    end
end

--- Gets the trick of each slot: the player's, else Config.gunSpinning.tricks, else
--- the game's order.
---@return integer[] tricks Four tricks, 0 to 5, or -1 for none.
function GunSpins.GetTricks()
    local source = GunSpins.tricks or (Config.gunSpinning or {}).tricks or {}
    local tricks = {}
    for slot = 1, TRICK_SLOTS do
        tricks[slot] = source[slot] or (slot - 1)
    end

    return tricks
end

--- Checks whether a list is four tricks.
---@param tricks any
---@return boolean
function GunSpins.AreTricks(tricks)
    if type(tricks) ~= "table" or #tricks ~= TRICK_SLOTS then return false end
    for _, trick in ipairs(tricks) do
        if math.type(trick) ~= "integer" or trick < -1 or trick >= TRICK_COUNT then return false end
    end

    return true
end

--- Sets the player's trick for each slot, keeps them in their storage and equips
--- them at once; nil goes back to the config's.
---@param tricks integer[]? Four tricks, 0 to 5, or -1 for none.
---@return boolean ok
function GunSpins.SetTricks(tricks)
    if tricks ~= nil and not GunSpins.AreTricks(tricks) then return false end

    GunSpins.tricks = tricks
    if Config.remember then
        SetResourceKvp(TRICKS_KVP, tricks and json.encode(tricks) or "")
    end

    if GunSpins.ped and GunSpins.kit ~= 0 and GunSpins.kit ~= -1 then
        GunSpins.Equip(GunSpins.ped, GunSpins.kit)
    end

    return true
end

--- Turns gun spinning on or off for the player, kept in their storage; the kit
--- comes off, or back on, at once.
---@param on boolean
function GunSpins.SetEnabled(on)
    GunSpins.off = not on
    if Config.remember then
        SetResourceKvp(OFF_KVP, GunSpins.off and "1" or "")
    end

    GunSpins.Update()
end

--- Checks whether the player has gun spinning on.
---@return boolean
function GunSpins.IsEnabled()
    return not GunSpins.off
end

--- Reads the tricks, and whether gun spinning is off, kept in the player's storage.
function GunSpins.LoadTricks()
    if not Config.remember then return end

    GunSpins.off = GetResourceKvpString(OFF_KVP) == "1"

    local stored = GetResourceKvpString(TRICKS_KVP)
    if not stored or stored == "" then return end

    local ok, tricks = pcall(json.decode, stored)
    if ok and GunSpins.AreTricks(tricks) then
        GunSpins.tricks = tricks
    end
end

--- Takes the kit off, as when the example stops.
function GunSpins.Unequip()
    if GunSpins.ped and GunSpins.kit ~= 0 then
        SetActiveGunSpinningEquipKitEmoteTwirl(GunSpins.ped, 0)
    end

    GunSpins.kit = 0
    GunSpins.ped = nil
end

-- With native-emotes there to take the kits into the inventory, look at the guns
-- in hand every half second
CreateThread(function()
    GunSpins.LoadTricks()
    while true do
        if GetResourceState("native-emotes") == "started" then
            GunSpins.Update()
        end

        Wait(CHECK_EVERY_MS)
    end
end)

AddEventHandler("onResourceStop", function(resource)
    if resource ~= GetCurrentResourceName() then return end

    GunSpins.Unequip()
end)
