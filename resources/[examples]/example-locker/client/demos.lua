-- The weapon locker example: /locker opens the game's weapon locker with a
-- sample set of guns and bows, moves the weapons the player asks for (the locker
-- moves nothing on its own) and prints every move to the F8 console. It plays
-- by two of the game's own rules the locker leaves to its user: the player's
-- weapons are put away while it is open, and the gun in the sidearm slot must
-- stay (it can't be stored, stowed or moved, only swapped for another). Its
-- options turn off the horse or the off-hand holster, start on the Equipped tab,
-- or have the server open it and decide each move. Only the public API is used:
-- NativeLocker from @native-locker/client/api.lua and the library's
-- Text for this resource's own texts

local Text <const> = NativeLib.Text

-- The sample weapons, kept here so the next open shows where each one was left
local weapons = {
    {
        id = "cattleman",
        weapon = "WEAPON_REVOLVER_CATTLEMAN",
        place = "equipped",
        slot = "sidearm",
    },
    { id = "schofield", weapon = "WEAPON_REVOLVER_SCHOFIELD", place = "locker" },
    { id = "volcanic", weapon = "WEAPON_PISTOL_VOLCANIC", place = "horse" },
    { id = "carbine", weapon = "WEAPON_REPEATER_CARBINE", place = "equipped", slot = "shoulder" },
    { id = "springfield", weapon = "WEAPON_RIFLE_SPRINGFIELD", place = "horse" },
    { id = "pump", weapon = "WEAPON_SHOTGUN_PUMP", place = "locker" },
    { id = "bow", weapon = "WEAPON_BOW", place = "equipped", slot = "back" },
    { id = "cattleman2", weapon = "WEAPON_REVOLVER_CATTLEMAN", place = "locker" },
}

-- A prompt the player can't use, as a weapon's own prompt state
local LOCKED <const> = { enabled = false }

-- The open locker's filter tab: the All tab has no count of the game's, so its
-- weapons say where they are in the footer
local tab = "all"

--- Checks whether a weapon is one-handed: a revolver or a pistol.
---@param weapon table
---@return boolean
local function isOneHanded(weapon)
    return weapon.weapon:find("^WEAPON_REVOLVER_") ~= nil or weapon.weapon:find("^WEAPON_PISTOL_") ~= nil
end

--- Applies the game's sidearm rule to the weapons and sets their footers. An
--- equipped one-handed gun says the player always needs a sidearm, else the All
--- tab says where the weapon is and the other tabs keep the game's count.
local function keepSidearm()
    for _, weapon in ipairs(weapons) do
        local equipped = weapon.place == "equipped"
        weapon.prompts = nil
        weapon.footer = nil
        if equipped and weapon.slot == "sidearm" then
            weapon.prompts = { toggle = LOCKED, option = LOCKED, store = LOCKED, stow = LOCKED }
        end

        if equipped and isOneHanded(weapon) then
            weapon.footer = NativeLocker.GetGameText("WL_FOOTER_ALWAYS_SIDEARMS")
        elseif tab == "all" then
            weapon.footer = Text.GetText("places." .. weapon.place)
        end
    end
end

--- Gets where a move put a weapon, as a short text.
---@param place string
---@param slot string?
---@return string
local function describe(place, slot)
    if slot then return ("%s (%s)"):format(place, slot) end
    return place
end

--- Counts the long arms (repeaters, rifles, shotguns) a list keeps out of the
--- locker.
---@return integer
local function countLongArmsOut()
    local count = 0
    for _, weapon in ipairs(weapons) do
        local long = weapon.id == "carbine" or weapon.id == "springfield" or weapon.id == "pump"
        if long and weapon.place ~= "locker" then
            count = count + 1
        end
    end

    return count
end

-- Answer each move: keep at least one long arm out of the locker, else move the
-- weapons as the game's plan says, print it, and keep it for the next open. The
-- locker moves nothing on its own
NativeLocker.AddEventHandler("move", function(event)
    local id = event.weapon.id
    local storing = event.action == "store" and (id == "carbine" or id == "springfield" or id == "pump")
    if storing and countLongArmsOut() <= 1 then
        print(Text.Translate("canceled"))
        event.Refuse(Text.Translate("keepLongArm"))
        return
    end

    NativeLocker.ApplyMoves(event.moves)
    for _, move in ipairs(event.moves) do
        print(Text.Translate("moved", {
            weapon = tostring(move.id),
            from = describe(move.from.place, move.from.slot),
            to = describe(move.place, move.slot),
        }))

        for _, weapon in ipairs(weapons) do
            if weapon.id == move.id then
                weapon.place = move.place
                weapon.slot = move.slot
            end
        end
    end

    -- The sidearm may have changed, so its prompts and footers do
    keepSidearm()
    NativeLocker.SetWeapons(weapons)
end)

-- The weapons' footers follow the filter tab
NativeLocker.AddEventHandler("tab", function(event)
    tab = event.tab
    keepSidearm()
    NativeLocker.SetWeapons(weapons)
end)

-- Put the player's weapons away while the locker is open, as the game does
NativeLocker.AddEventHandler("open", function()
    HolsterPedWeapons(PlayerPedId(), false, false, true, false)
end)

RegisterCommand("locker", function(_, arguments)
    local option = arguments[1]
    if option == "server" then
        TriggerServerEvent(ExampleLocker.NAME .. ":open")
        return
    end

    if option ~= nil and option ~= "nohorse" and option ~= "nooffhand" and option ~= "equipped" then
        print(Text.Translate("usage"))
        return
    end

    tab = option == "equipped" and "equipped" or "all"
    keepSidearm()
    CreateThread(function()
        local ok, reason = NativeLocker.Open({
            weapons = weapons,
            horse = option ~= "nohorse",
            offhand = option ~= "nooffhand",
            tab = tab,
        })

        if not ok then
            print(("The weapon locker didn't open: %s"):format(tostring(reason)))
        end
    end)
end, false)
