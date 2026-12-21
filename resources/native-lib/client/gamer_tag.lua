-- Gamer tags: the name, icons and health bar the game draws over a ped or any
-- entity. A tag has an id of this module's own that stays the same when the game
-- drops the tag, which it does silently, for example under the pause menu, and the
-- module re-creates it with its options, except while the target is dead, as the
-- game gives a dead ped no tag; it re-creates it once the target lives. The ids
-- are per resource, and a resource's tags are removed when it stops. The game has
-- 96 tag slots; the 97th create is refused.
--
-- Which entities get a tag, how far away and with which icons is the caller's
-- decision; the module only keeps the tags it was asked for alive

local Util <const> = NativeLib.Util
local Natives <const> = NativeLib.Natives.GamerTag

---@class NativeLibGamerTag
local GamerTag = {}
NativeLib.GamerTag = GamerTag

---@class NativeLibGamerTagOptions
---@field name string? The name line; needed when the tag is shown.
---@field level integer? The visibility level, 0 to 3 (see
--- NativeLib.Natives.GamerTag.VISIBILITY); 3 when the tag is shown.
---@field colour string|integer? The colour's name or hash.
---@field type string|integer? The tag type's name or hash.
---@field topIcon string|integer? The icon over the name.
---@field secondaryIcon string|integer|false? The icon beside the name; false
--- clears it.
---@field posseName string? The posse name line.
---@field bigText string? The big text line.
---@field revive boolean? Whether the tag may show the revive icon.
---@field clanTag string? The clan tag, at creation.

-- How often the tags are checked, as the game drops one without telling
local CHECK_MS <const> = 250

-- The level a tag shows at when it gives none
local DEFAULT_LEVEL <const> = Natives.VISIBILITY.COMPLEX

---@class NativeLibGamerTagState
---@field tags table<integer, table> Each tag: its target, whether it is an
--- entity's, its options and the game's handle.
---@field lastId integer The last id given.
local State = {
    tags = {},
    lastId = 0,
}

--- Checks whether any tag is kept.
---@return boolean
local function hasTags()
    return next(State.tags) ~= nil
end

--- Removes a tag's game tag when it still exists on the tag's own target; a slot
--- the game gave to another entity is only forgotten.
---@param tag table The tag.
local function removeHandle(tag)
    if tag.handle ~= 0 and Natives.IsActive(tag.handle) and Natives.IsActiveOnEntity(tag.handle, tag.target) then
        Natives.Remove(tag.handle)
    end

    tag.handle = 0
end

--- Applies the fields given to a tag's game tag. The level and the revive icon
--- clear the secondary icon in the game, so it is set last.
---@param tag table The tag.
---@param options NativeLibGamerTagOptions The fields to set.
local function apply(tag, options)
    local handle = tag.handle
    if options.name ~= nil then
        Natives.SetName(handle, options.name)
    end
    if options.type ~= nil then
        Natives.SetType(handle, options.type)
    end
    if options.topIcon ~= nil then
        Natives.SetTopIcon(handle, options.topIcon)
    end
    if options.colour ~= nil then
        Natives.SetColour(handle, options.colour)
    end
    if options.posseName ~= nil then
        Natives.SetPosseName(handle, options.posseName)
    end
    if options.bigText ~= nil then
        Natives.SetBigText(handle, options.bigText)
    end

    if options.revive == true then
        Natives.EnableReviveIcon(handle)
    elseif options.revive == false then
        Natives.DisableReviveIcon(handle)
    end

    if options.level ~= nil then
        Natives.SetVisibility(handle, options.level)
    end

    local secondaryIcon = tag.options.secondaryIcon
    if secondaryIcon ~= nil and (options.secondaryIcon ~= nil or options.level ~= nil or options.revive ~= nil) then
        Natives.SetSecondaryIcon(handle, secondaryIcon)
    end
end

--- Sets every field of a new game tag to its default, as the game gives a tag the
--- slot's previous look.
---@param handle integer The game's tag.
local function reset(handle)
    Natives.DisableReviveIcon(handle)
    Natives.SetType(handle, 0)
    Natives.SetTopIcon(handle, nil)
    Natives.SetSecondaryIcon(handle, nil)
    Natives.SetColour(handle, 0)
    Natives.SetPosseName(handle, "")
    Natives.SetBigText(handle, "")
end

--- Creates a tag's game tag and applies all its options.
---@param tag table The tag.
---@return boolean created False when the game refused.
local function create(tag)
    local options = tag.options
    if tag.isEntity then
        tag.handle = Natives.CreateOnEntity(tag.target, options.name)
    else
        tag.handle = Natives.CreateForPed(tag.target, options.name, { clanTag = options.clanTag })
    end

    if tag.handle == 0 then return false end

    -- A slot the game dropped may be reused, so no other tag may still hold it
    for _, other in pairs(State.tags) do
        if other ~= tag and other.handle == tag.handle then
            other.handle = 0
        end
    end

    reset(tag.handle)
    apply(tag, options)
    return true
end

--- Checks whether a tag's game tag still exists on its target.
---@param tag table The tag.
---@return boolean alive
local function isAlive(tag)
    return tag.handle ~= 0 and Natives.IsActive(tag.handle) and Natives.IsActiveOnEntity(tag.handle, tag.target)
end

--- Replaces a tag's game tag when it is gone, or drops the tag when its target is;
--- a dead target is left alone until it lives, as the game gives it no tag.
---@param id integer The tag's id.
---@param tag table The tag.
local function keepAlive(id, tag)
    if not DoesEntityExist(tag.target) then
        removeHandle(tag)
        State.tags[id] = nil
    elseif Util.IsTrue(IsEntityDead(tag.target)) then
        removeHandle(tag)
    elseif not isAlive(tag) then
        removeHandle(tag)
        create(tag)
    end
end

--- Checks every tag once.
local function checkTags()
    for id, tag in pairs(State.tags) do
        keepAlive(id, tag)
    end
end

local startLoop = Util.CreateLoop("gamer tags", hasTags, checkTags, CHECK_MS)

--- Adds a tag to what is kept and creates it.
---@param target integer The ped or entity.
---@param isEntity boolean Whether the target is any entity rather than a ped.
---@param options NativeLibGamerTagOptions The tag's options.
---@return integer? id The tag's id; nil when the game refused the tag.
local function add(target, isEntity, options)
    local copy = { level = DEFAULT_LEVEL }
    for key, value in pairs(options) do
        copy[key] = value
    end

    local tag = { target = target, isEntity = isEntity, options = copy, handle = 0 }
    if not create(tag) then return nil end

    State.lastId = State.lastId + 1
    State.tags[State.lastId] = tag
    startLoop()
    return State.lastId
end

--- Shows a tag over a ped; only the newest tag on a ped draws.
---@param ped integer The ped.
---@param options NativeLibGamerTagOptions The tag's name and look; the level is 3
--- unless it gives one.
---@return integer? id The tag's id; nil when the game refused the tag.
function GamerTag.Show(ped, options)
    return add(ped, false, options)
end

--- Shows a tag over any entity, such as a prop or a horse. On a prop the health
--- bar is always full; two tags on one prop both draw.
---@param entity integer The entity.
---@param options NativeLibGamerTagOptions The tag's name and look.
---@return integer? id The tag's id; nil when the game refused the tag.
function GamerTag.ShowOnEntity(entity, options)
    return add(entity, true, options)
end

--- Changes the fields given of a tag, and re-creates the tag when the game
--- dropped it.
---@param id integer The tag's id.
---@param options NativeLibGamerTagOptions The fields to change.
---@return boolean updated False when the tag is gone.
function GamerTag.Update(id, options)
    local tag = State.tags[id]
    if not tag then return false end

    for key, value in pairs(options) do
        tag.options[key] = value
    end

    if isAlive(tag) then
        apply(tag, options)
    else
        keepAlive(id, tag)
    end

    return State.tags[id] ~= nil
end

--- Hides a tag without removing it. Update it with a level to show it again.
---@param id integer The tag's id.
---@return boolean hidden False when the tag is gone.
function GamerTag.Hide(id)
    return GamerTag.Update(id, { level = Natives.VISIBILITY.NONE })
end

--- Checks whether a tag exists and shows something.
---@param id integer The tag's id.
---@return boolean shown
function GamerTag.IsShown(id)
    local tag = State.tags[id]
    if not tag or tag.options.level == Natives.VISIBILITY.NONE then return false end

    return isAlive(tag)
end

--- Removes a tag.
---@param id integer The tag's id.
---@return boolean removed False when the tag is gone already.
function GamerTag.Remove(id)
    local tag = State.tags[id]
    if not tag then return false end

    removeHandle(tag)
    State.tags[id] = nil
    return true
end

--- Removes every tag this resource shows.
---@return integer count How many were removed.
function GamerTag.RemoveAll()
    local count = 0
    for id in pairs(State.tags) do
        GamerTag.Remove(id)
        count = count + 1
    end

    return count
end

-- A resource's tags are gone with it
AddEventHandler("onResourceStop", function(resource)
    if resource == NativeLib.RESOURCE then
        GamerTag.RemoveAll()
    end
end)
