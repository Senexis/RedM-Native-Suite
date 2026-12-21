-- The locker's weapons and the game's rules for them: which guns and bows show and
-- in what order, the two slots each can be equipped to, which prompts each row
-- offers, and where every weapon ends up after a move. Nothing here writes the
-- datastore or talks to other resources

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local ItemDatabase <const> = NativeLib.ItemDatabase

---@class Weapons
local Weapons = {}
NativeLocker.Weapons = Weapons

-- Where a weapon can be, and the filter tabs, in the game's order
Weapons.PLACES = { "locker", "horse", "equipped" }
Weapons.TABS = { "all", "locker", "horse", "equipped" }

-- The two slots of each kind of weapon, the first first: one-handed guns go in the
-- holsters, long arms and bows on the shoulder and the back
Weapons.SLOTS = {
    oneHanded = { "sidearm", "offhand" },
    twoHanded = { "shoulder", "back" },
    bow = { "shoulder", "back" },
}

-- The game's attach point for each kind's slots: a bow's shoulder and back are its
-- own, so a bow and a rifle can both be on the shoulder
local ATTACH_POINTS <const> = {
    oneHanded = { sidearm = 2, offhand = 3 },
    twoHanded = { shoulder = 10, back = 9 },
    bow = { shoulder = 8, back = 7 },
}

-- The order the game lists weapons in: by category, then as the inventory has them
local CATEGORIES <const> = { "pistol", "revolver", "shotgun", "repeater", "rifle", "bow", "other" }
local CATEGORY_ORDER <const> = {}
for index, name in ipairs(CATEGORIES) do
    CATEGORY_ORDER[name] = index
end

-- The stats the bars show, and the item database's name for each
local STATS <const> = {
    damage = "power",
    range = "range",
    accuracy = "accuracy",
    fireRate = "fireRate",
    reload = "reload",
}
Weapons.STATS = { "damage", "range", "accuracy", "fireRate", "reload" }

local PLACE_SET <const> = { locker = true, horse = true, equipped = true }

--- Gets a weapon's kind and category, as the game's locker sorts it, or nil for
--- anything that isn't a gun or a bow (the game's locker leaves those out).
---@param weapon integer The weapon's hash.
---@return string? kind "oneHanded", "twoHanded" or "bow".
---@return string? category
function Weapons.Classify(weapon)
    if not Util.IsTrue(IsWeaponValid(weapon)) then return nil end

    local bow = Util.IsTrue(IsWeaponBow(weapon))
    if not bow and not Util.IsTrue(IsWeaponAGun(weapon)) then return nil end

    local kind
    if bow then
        kind = "bow"
    elseif Util.IsTrue(IsWeaponTwoHanded(weapon)) then
        kind = "twoHanded"
    elseif Util.IsTrue(IsWeaponOneHanded(weapon)) then
        kind = "oneHanded"
    else
        return nil
    end

    local category = "other"
    if Util.IsTrue(IsWeaponPistol(weapon)) then
        category = "pistol"
    elseif Util.IsTrue(IsWeaponRevolver(weapon)) then
        category = "revolver"
    elseif Util.IsTrue(IsWeaponShotgun(weapon)) then
        category = "shotgun"
    elseif Util.IsTrue(IsWeaponRepeater(weapon)) then
        category = "repeater"
    elseif Util.IsTrue(IsWeaponRifle(weapon)) then
        category = "rifle"
    elseif bow then
        category = "bow"
    end

    return kind, category
end

--- Gets the attach point a slot is for a kind of weapon.
---@param kind string The weapon's kind.
---@param slot string The slot.
---@return integer? point
function Weapons.GetAttachPoint(kind, slot)
    return ATTACH_POINTS[kind] and ATTACH_POINTS[kind][slot]
end

--- Gets the stats a weapon's bars show: its own, else the item database's.
---@param given table? The weapon's own stats.
---@param info table|false The item database's data.
---@return table stats damage, range, accuracy, fireRate, reload, each 0 to 100.
local function getStats(given, info)
    local base = info and info.weaponStats or {}
    local stats = {}
    for name, dbName in pairs(STATS) do
        local value = type(given) == "table" and tonumber(given[name]) or base[dbName]
        stats[name] = Util.Clamp(math.floor((value or 0) + 0.5), 0, 100)
    end

    return stats
end

--- Turns a resource's weapon into the locker's record, or nil (with the reason)
--- when the locker can't show it.
---@param weapon table The weapon: id, weapon, label, place, slot, stats, mark,
--- color, prompts, placeIcon, footer.
---@param index integer Its place in the list, its id when it gives none.
---@return table? record
---@return string? problem
function Weapons.Read(weapon, index)
    if type(weapon) ~= "table" then return nil, "not a table" end

    local hash = weapon.weapon
    if type(hash) == "string" then
        hash = joaat(hash)
    end

    if math.type(hash) ~= "integer" then return nil, "no weapon" end

    local kind, category = Weapons.Classify(hash)
    if not kind then return nil, "not a gun or a bow" end

    local info = ItemDatabase.Lookup(hash)
    local label = weapon.label
    if label == nil then
        label = info and info.label or tostring(weapon.weapon)
    end

    local place = weapon.place
    if not PLACE_SET[place] then
        place = "locker"
    end

    local slot = weapon.slot
    if place ~= "equipped" or not Weapons.GetAttachPoint(kind, slot) then
        slot = nil
    end

    local id = weapon.id
    if id == nil then
        id = index
    end

    return {
        id = id,
        weapon = Util.ToUnsigned(hash),
        label = label,
        place = place,
        slot = slot,
        stats = getStats(weapon.stats, info),
        mark = weapon.mark,
        color = type(weapon.color) == "string" and weapon.color or nil,
        prompts = type(weapon.prompts) == "table" and Util.Copy(weapon.prompts) or nil,
        placeIcon = type(weapon.placeIcon) == "string" and weapon.placeIcon or nil,
        footer = weapon.footer,
        kind = kind,
        category = category,
        order = index,
    }
end

--- Checks whether a value is a place.
---@param place any
---@return boolean
function Weapons.IsPlace(place)
    return PLACE_SET[place] == true
end

--- Finds the weapon equipped at an attach point.
---@param records table[] The locker's weapons.
---@param point integer The attach point.
---@param except table? A weapon to skip.
---@return table? record
function Weapons.FindAt(records, point, except)
    for _, record in ipairs(records) do
        if record ~= except and record.place == "equipped" and Weapons.GetAttachPoint(record.kind, record.slot) == point then
            return record
        end
    end

    return nil
end

--- Counts the one-handed guns, which the off-hand slot needs two of.
---@param records table[]
---@return integer
local function countOneHanded(records)
    local count = 0
    for _, record in ipairs(records) do
        if record.kind == "oneHanded" then
            count = count + 1
        end
    end

    return count
end

--- Checks whether a slot shows its prompt in a locker: the off-hand slot only with
--- the holster and two or more one-handed guns, as the game's locker offers it.
---@param rules table The locker's rules: offhand and horse.
---@param records table[]
---@param slot string
---@return boolean
function Weapons.IsSlotOffered(rules, records, slot)
    if slot ~= "offhand" then return true end
    return rules.offhand == true and countOneHanded(records) >= 2
end

--- Finds the first slot of a weapon's kind that no other weapon holds and that the
--- locker offers.
---@param rules table
---@param records table[]
---@param record table
---@param taken table<string, boolean> The attach points already held.
---@return string? slot
local function findFreeSlot(rules, records, record, taken)
    for _, slot in ipairs(Weapons.SLOTS[record.kind]) do
        local attachPoint = Weapons.GetAttachPoint(record.kind, slot)
        if not taken[attachPoint] and Weapons.IsSlotOffered(rules, records, slot) then
            return slot
        end
    end

    return nil
end

--- Settles one equipped weapon: it keeps its slot when that is free; otherwise it
--- takes another free slot, else goes on the horse (or in the locker when the
--- horse is off). Marks the attach point it ends on as taken.
---@param rules table
---@param records table[]
---@param record table
---@param taken table<string, boolean> The attach points already held.
---@return table? moved { record, from } when the weapon had to move.
local function settleRecord(rules, records, record, taken)
    local attachPoint = record.slot and Weapons.GetAttachPoint(record.kind, record.slot)
    local moved = nil

    -- Find it a new place when it has no slot or another weapon holds its slot
    if not attachPoint or taken[attachPoint] then
        moved = { record, record.slot }
        record.slot = findFreeSlot(rules, records, record, taken)
        if not record.slot then
            record.place = rules.horse and "horse" or "locker"
        end
    end

    if record.slot then
        taken[Weapons.GetAttachPoint(record.kind, record.slot)] = true
    end

    return moved
end

--- Puts every equipped weapon in a slot of its own: one with no slot, or whose slot
--- another already holds, takes its other slot when that is free and offered, else
--- goes on the horse (or in the locker when the horse is off).
---@param rules table
---@param records table[]
---@return table[] moved The weapons that had to move: { record, from }.
function Weapons.Settle(rules, records)
    local taken = {}
    local moved = {}
    for _, record in ipairs(records) do
        local entry = record.place == "equipped" and settleRecord(rules, records, record, taken)
        if entry then
            moved[#moved + 1] = entry
        end
    end

    return moved
end

--- Sorts the weapons as the game lists them: by category, then in the order given.
---@param records table[]
function Weapons.Sort(records)
    table.sort(records, function(left, right)
        local leftOrder = CATEGORY_ORDER[left.category]
        local rightOrder = CATEGORY_ORDER[right.category]
        if leftOrder ~= rightOrder then return leftOrder < rightOrder end
        return left.order < right.order
    end)
end

--- Gets the mark a weapon's row shows when the player has more than one of it, as
--- the game marks copies with a club and a diamond: its own mark key, else the
--- first copy's club and the second's diamond.
---@param records table[]
---@param record table
---@return string? mark "club" or "diamond".
function Weapons.GetMark(records, record)
    if record.mark == "club" or record.mark == "diamond" then return record.mark end
    if record.mark == false then return nil end

    local seen = 0
    local total = 0
    for _, other in ipairs(records) do
        if other.weapon == record.weapon then
            total = total + 1
            if other.order <= record.order then
                seen = seen + 1
            end
        end
    end

    if total < 2 then return nil end
    if seen == 1 then return "club" end
    if seen == 2 then return "diamond" end
    return nil
end

--- Gets the weapons a tab shows.
---@param records table[]
---@param tab string
---@return table[] rows
function Weapons.GetRows(records, tab)
    if tab == "all" then return records end

    local rows = {}
    for _, record in ipairs(records) do
        if record.place == tab then
            rows[#rows + 1] = record
        end
    end

    return rows
end

--- Gets what a row's four prompts offer, as the game's locker works them out.
---@param rules table
---@param records table[]
---@param record table
---@return table prompts { equip = { { slot, visible, enabled } x2 }, store =
--- enabled, stow = enabled }.
function Weapons.GetPrompts(rules, records, record)
    local equip = {}
    for index, slot in ipairs(Weapons.SLOTS[record.kind]) do
        local here = record.place == "equipped" and record.slot == slot
        equip[index] = {
            slot = slot,
            visible = Weapons.IsSlotOffered(rules, records, slot),
            enabled = not here,
        }
    end

    local prompts = {
        equip = equip,
        store = record.place ~= "locker",
        stow = record.place ~= "horse" and rules.horse == true,
        storeVisible = true,
        stowVisible = rules.horse == true,
    }

    -- A state the weapon sets itself wins over the game's rules above
    local own = record.prompts or {}
    for index, name in ipairs({ "toggle", "option" }) do
        local state = own[name]
        if type(state) == "table" and equip[index] then
            if state.visible ~= nil then
                equip[index].visible = state.visible == true
            end

            if state.enabled ~= nil then
                equip[index].enabled = state.enabled == true
            end
        end
    end

    for _, name in ipairs({ "store", "stow" }) do
        local state = own[name]
        if type(state) == "table" then
            if state.visible ~= nil then
                prompts[name .. "Visible"] = state.visible == true
            end

            if state.enabled ~= nil then
                prompts[name] = state.enabled == true
            end
        end
    end

    return prompts
end

--- Checks whether a move is one the row's prompts offer now.
---@param rules table
---@param records table[]
---@param record table
---@param action string "equip", "store" or "stow".
---@param slot string? The slot, for equip.
---@return boolean
function Weapons.CanMove(rules, records, record, action, slot)
    local prompts = Weapons.GetPrompts(rules, records, record)
    if action == "store" then return prompts.store end
    if action == "stow" then return prompts.stow end
    if action ~= "equip" then return false end

    for _, prompt in ipairs(prompts.equip) do
        if prompt.slot == slot then return prompt.visible and prompt.enabled end
    end

    return false
end

--- Works out where every weapon goes for a move: the weapon itself, and for an
--- equip the one in that slot, which takes the moving weapon's old slot when it
--- fits, else the weapon's other slot when that is free, else goes on the horse (or
--- in the locker when the horse is off).
---@param rules table
---@param records table[]
---@param record table
---@param action string "equip", "store" or "stow".
---@param slot string? The slot, for equip.
---@return table[] moves { id, place, slot, from = { place, slot } } for each
--- weapon that moves.
function Weapons.PlanMove(rules, records, record, action, slot)
    --- Creates the move of a weapon to a place.
    ---@param target table The weapon's record.
    ---@param place string Where it goes.
    ---@param toSlot string? The slot, for equip.
    ---@return table move
    local function move(target, place, toSlot)
        return {
            id = target.id,
            place = place,
            slot = toSlot,
            from = { place = target.place, slot = target.slot },
        }
    end

    if action == "store" then return { move(record, "locker") } end
    if action == "stow" then return { move(record, "horse") } end

    local moves = { move(record, "equipped", slot) }
    local occupant = Weapons.FindAt(records, Weapons.GetAttachPoint(record.kind, slot), record)
    if not occupant then return moves end

    local oldSlot = record.place == "equipped" and record.slot or nil
    if oldSlot and Weapons.GetAttachPoint(occupant.kind, oldSlot) then
        moves[2] = move(occupant, "equipped", oldSlot)
        return moves
    end

    local slots = Weapons.SLOTS[record.kind]
    local second = slots[2]
    if slot == slots[1] and Weapons.IsSlotOffered(rules, records, second) and not Weapons.FindAt(records, Weapons.GetAttachPoint(occupant.kind, second) or -1, record) then
        moves[2] = move(occupant, "equipped", second)
        return moves
    end

    moves[2] = move(occupant, rules.horse and "horse" or "locker")
    return moves
end

--- Applies a move's plan to the weapons.
---@param records table[]
---@param moves table[] As Weapons.PlanMove gives them.
function Weapons.Apply(records, moves)
    for _, planned in ipairs(moves) do
        for _, record in ipairs(records) do
            if record.id == planned.id then
                record.place = planned.place
                record.slot = planned.place == "equipped" and planned.slot or nil
            end
        end
    end
end

--- Finds a weapon by id.
---@param records table[]
---@param id any
---@return table? record
function Weapons.Find(records, id)
    for _, record in ipairs(records) do
        if record.id == id then return record end
    end

    return nil
end

--- Gets a weapon as resources get it back: id, weapon (its hash), label, place,
--- slot, stats, mark, color, prompts, placeIcon, footer.
---@param record table
---@return table weapon
function Weapons.Export(record)
    return {
        id = record.id,
        weapon = record.weapon,
        label = Text.IsTextValue(record.label) and record.label or Text.ToString(record.label),
        place = record.place,
        slot = record.slot,
        stats = Util.Copy(record.stats),
        mark = record.mark,
        color = record.color,
        prompts = Util.Copy(record.prompts),
        placeIcon = record.placeIcon,
        footer = record.footer,
    }
end
