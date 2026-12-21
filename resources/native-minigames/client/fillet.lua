-- The five finger fillet prop screen: the six key icons the game's flow draws on
-- a p_fivefingerfillet_rt prop, built as the game's fillet script builds its
-- FiveFingerFillet container. One prop screen is open at a time, for the
-- resource that opened it. Each icon is a handle, icon<n>, with the keys name,
-- visible and pulsing; only the owner sets keys, every resource reads them

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local OwnedKeys <const> = NativeLib.OwnedKeys
local Screen <const> = NativeMinigames.Screen

-- The datastore container the flow reads, and how many icons it has
local ROOT <const> = "FiveFingerFillet"
local ICON_COUNT <const> = 6

-- The prop the flow draws on
local MODEL <const> = `p_fivefingerfillet_rt`
local MODEL_MASK <const> = 0xFFFFFFFF

---@class MinigamesFillet
---@field session table? The open prop screen: { entity, owner, icons }, where
--- icons holds each icon's owned keys.
local Fillet = {
    ICON_COUNT = ICON_COUNT,
}
NativeMinigames.Fillet = Fillet

--- Checks an input name, such as "INPUT_MINIGAME_FFF_A".
---@param value any
---@return boolean ok
---@return string want
local function checkInputName(value)
    return type(value) == "string" and value ~= "", 'an input name such as "INPUT_MINIGAME_FFF_A"'
end

-- The keys of an icon: the field each writes, its kind, its check and its
-- default. An icon shows nothing until visible is set
local KEYS <const> = {
    name = {
        field = "IconName",
        kind = "raw",
        check = checkInputName,
        default = "INPUT_MINIGAME_FFF_A",
    },
    visible = {
        field = "IconVisible",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
    pulsing = {
        field = "IconPulsing",
        kind = "bool",
        check = OwnedKeys.CheckBoolean,
        default = false,
    },
}

--- Gets the path of an icon's container.
---@param index integer The icon, from 1.
---@return string path
local function getPath(index)
    return ("%s.Icon%d"):format(ROOT, index)
end

--- Checks whether an icon index is one of the screen's.
---@param index any
---@return boolean
local function isIcon(index)
    return math.type(index) == "integer" and index >= 1 and index <= ICON_COUNT
end

--- Writes one key of an icon to its field.
---@param index integer The icon, from 1.
---@param key string The key.
local function write(index, key)
    local definition = KEYS[key]
    Bind.Set(("%s.%s"):format(getPath(index), definition.field), definition.kind, Fillet.Get(index, key))
end

--- Writes every key of an icon.
---@param index integer The icon, from 1.
local function writeIcon(index)
    for key in pairs(KEYS) do
        write(index, key)
    end
end

--- Checks whether an entity is a fillet prop.
---@param entity any
---@return boolean ok
---@return string? problem
local function checkEntity(entity)
    if math.type(entity) ~= "integer" or not DoesEntityExist(entity) then
        return false, "the entity doesn't exist"
    end

    if GetEntityModel(entity) & MODEL_MASK ~= MODEL & MODEL_MASK then
        return false, "the entity isn't a p_fivefingerfillet_rt"
    end

    return true
end

--- Gets an icon's key as it shows: the one the owner set, or its default.
---@param index integer The icon, from 1.
---@param key string The key.
---@return any value Nil for an icon or key the screen doesn't have.
function Fillet.Get(index, key)
    local session = Fillet.session
    if not session or not isIcon(index) then return nil end

    return session.icons[index]:Get(key)
end

--- Opens the prop screen on a prop, in place of the one the same resource had
--- open: builds the container and enters the flow.
---@param entity integer The p_fivefingerfillet_rt prop.
---@param resource string The resource that opens it.
---@return boolean ok
---@return string? problem
function Fillet.Open(entity, resource)
    local ok, problem = checkEntity(entity)
    if not ok then return false, problem end

    if Fillet.session and Fillet.session.owner ~= resource then
        return false, ("the prop screen is open for '%s'"):format(Fillet.session.owner)
    end

    if Fillet.session then
        Fillet.Close()
    end

    local icons = {}
    for index = 1, ICON_COUNT do
        icons[index] = OwnedKeys.New(KEYS, ("icon %d"):format(index))
    end

    Fillet.session = { entity = entity, owner = resource, icons = icons }
    for index = 1, ICON_COUNT do
        Bind.GetContainer(getPath(index))
        writeIcon(index)
    end

    Screen.ShowFillet()
    Util.Trace("A fillet prop screen opened:", {
        { "Entity", entity },
        { "Resource", resource },
    })
    return true
end

--- Closes the prop screen: its flow goes off the prop and its container is
--- removed.
function Fillet.Close()
    if not Fillet.session then return end

    Screen.HideFillet()
    Bind.Remove(ROOT)
    Fillet.session = nil
end

--- Sets one key of an icon, checking it, and writes it at once.
---@param index integer The icon, from 1.
---@param key string The key.
---@param value any The value; nil gives it back to its default.
---@param resource string The resource that sets it.
---@return boolean ok
---@return string? problem
function Fillet.Set(index, key, value, resource)
    local session = Fillet.session
    if not session then return false, "no prop screen is open" end
    if session.owner ~= resource then
        return false, ("the prop screen is open for '%s'"):format(session.owner)
    end

    if not isIcon(index) then
        return false, ("icon should be a whole number from 1 to %d"):format(ICON_COUNT)
    end

    local ok, problem = session.icons[index]:Set(key, value, resource)
    if not ok then return false, problem end

    write(index, key)
    return true
end

--- Closes the prop screen when the resource that opened it stops.
---@param resource string The resource.
function Fillet.Forget(resource)
    if Fillet.session and Fillet.session.owner == resource then
        Fillet.Close()
    end
end
