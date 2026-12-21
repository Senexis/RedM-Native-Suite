-- The MP gamer tag natives (HUD): the name, icons and health bar the game draws
-- over a ped's head. A create native returns the tag's id (0 when refused), which
-- every other function takes. A tag is one entry of the GamerTags UI movie
-- (GamerTagManager.GamerTags), so a visibility level switches parts of one entry
-- on and off. Verified in game (b1491) except SetType, SetAllowLocalized and the
-- clan arguments, which show nothing (unclear).
--
-- The game has 96 tag slots: ids 1 to 96, the 97th create returns 0, and a new
-- tag in a freed slot starts with that slot's old look, so set every field.
-- Only the newest tag on a ped draws; tags on different entities all draw.
-- Tags survive the pause menu (hidden while it is open) and are hidden by
-- DisplayHud(false); the game removes a tag when its ped dies.
--
-- Visibility levels (VISIBILITY): 0 nothing, 1 the top icon and the big text,
-- 2 the icons, the name and the big text, 3 adds the health bar and the posse
-- name below it. The health bar follows the ped's health (a prop's is full).
--
-- Hash arguments take a name or a hash. Types the scripts pass: GENERIC_PLAYER,
-- DEADDROP, HOTPROPERTY, MINIGAMES. Top icons: GENERIC_PLAYER (dot),
-- POSSE_LEADER (star), REVIVE (plus), DEADEYE (eye with an X), PLAYER_HORSE
-- (grey horse), PLAYER_HORSE_TEMP (white horse), GENERIC_OBJECTIVE (chevron); an
-- invalid one draws nothing. Secondary icons: SPEAKER (talking), TROPHY; the
-- spelling THROPY draws nothing. Colours: the COLOR_* names (COLOR_WHITE,
-- COLOR_FRIENDLY, COLOR_POSSE_ENEMY, COLOR_NOTORIETY_HIGH, COLOR_YELLOWSTRONG);
-- 0 resets to white and an invalid hash shows magenta.
--
-- SetVisibility, EnableReviveIcon and DisableReviveIcon clear the secondary
-- icon; set it after them.
--
-- Not wrapped: none

local Util <const> = NativeLib.Util

---@class NativeLibNativesGamerTag
local GamerTag = {}
NativeLib.Natives.GamerTag = GamerTag

---@class NativeLibGamerTagCreateOptions
---@field pointedClanTag boolean? The native's first clan flag; false by default.
---@field isRockstarClan boolean? The native's second clan flag; false by default.
---@field clanTag string? The clan tag; "" by default.
---@field clanFlag integer? The clan flag; 0 by default.

-- The visibility levels _SET_MP_GAMER_TAG_VISIBILITY takes
GamerTag.VISIBILITY = {
    NONE = 0,
    ICON = 1,
    SIMPLE = 2,
    COMPLEX = 3,
}

local MIN_LEVEL <const> = GamerTag.VISIBILITY.NONE
local MAX_LEVEL <const> = GamerTag.VISIBILITY.COMPLEX

-- ===================================================================
-- Create and remove
-- ===================================================================

--- Creates a tag over a ped.
---
--- Native: `CREATE_FAKE_MP_GAMER_TAG` (0x53CB4B502E1C57EA). The scripts' tags for
--- non-player peds. The clan arguments draw nothing in RedM; a reused slot keeps
--- its old look.
---@param ped integer The ped.
---@param name string The name line.
---@param options NativeLibGamerTagCreateOptions? The clan arguments.
---@return integer id The tag's id, or 0 when refused.
function GamerTag.CreateForPed(ped, name, options)
    options = options or {}
    return Citizen.InvokeNative(0x53CB4B502E1C57EA, ped, name, options.pointedClanTag == true, options.isRockstarClan == true, options.clanTag or "", options.clanFlag or 0, Citizen.ResultAsInteger()) -- CREATE_FAKE_MP_GAMER_TAG
end

--- Creates a tag over a player's ped.
---
--- Native: `_CREATE_MP_GAMER_TAG` (0xD877AF112AD2B41B). The scripts' player tags;
--- the player's own ped gets one that draws too.
---@param player integer The player index.
---@param name string The name line.
---@param options NativeLibGamerTagCreateOptions? The clan arguments.
---@return integer id The tag's id, or 0 when refused.
function GamerTag.CreateForPlayer(player, name, options)
    options = options or {}
    return Citizen.InvokeNative(0xD877AF112AD2B41B, player, name, options.pointedClanTag == true, options.isRockstarClan == true, options.clanTag or "", options.clanFlag or 0, Citizen.ResultAsInteger()) -- _CREATE_MP_GAMER_TAG
end

--- Creates a tag over any entity, such as a prop or a horse.
---
--- Native: `_CREATE_MP_GAMER_TAG_ON_ENTITY` (0xE961BF23EAB76B12). The dead drop
--- and hot property scripts use it. The health bar is always full on a prop.
---@param entity integer The entity.
---@param text string The text line.
---@return integer id The tag's id, or 0 when refused.
function GamerTag.CreateOnEntity(entity, text)
    return Citizen.InvokeNative(0xE961BF23EAB76B12, entity, text, Citizen.ResultAsInteger()) -- _CREATE_MP_GAMER_TAG_ON_ENTITY
end

--- Removes a tag.
---
--- Native: `REMOVE_MP_GAMER_TAG` (0x839BFD7D7E49FE09). The scripts and txAdmin
--- pass the id by pointer; a plain int raises an engine exception and the tag
--- stays.
---@param id integer The tag's id.
function GamerTag.Remove(id)
    Citizen.InvokeNative(0x839BFD7D7E49FE09, Citizen.PointerValueIntInitialized(id)) -- REMOVE_MP_GAMER_TAG
end

-- ===================================================================
-- State
-- ===================================================================

--- Checks whether a tag still exists. The game drops one silently, for example
--- under the pause menu.
---
--- Native: `IS_MP_GAMER_TAG_ACTIVE` (0x6E1C31E14C7A5F97).
---@param id integer The tag's id.
---@return boolean active
function GamerTag.IsActive(id)
    return Util.IsTrue(Citizen.InvokeNative(0x6E1C31E14C7A5F97, id, Citizen.ResultAsInteger())) -- IS_MP_GAMER_TAG_ACTIVE
end

--- Checks whether a tag is still on an entity.
---
--- Native: `_IS_MP_GAMER_TAG_ACTIVE_ON_ENTITY` (0x502E1591A504F843). The scripts
--- reset a tag whose entity changed.
---@param id integer The tag's id.
---@param entity integer The entity.
---@return boolean active
function GamerTag.IsActiveOnEntity(id, entity)
    return Util.IsTrue(Citizen.InvokeNative(0x502E1591A504F843, id, entity, Citizen.ResultAsInteger())) -- _IS_MP_GAMER_TAG_ACTIVE_ON_ENTITY
end

-- ===================================================================
-- Look
-- ===================================================================

--- Sets what a tag shows.
---
--- Native: `_SET_MP_GAMER_TAG_VISIBILITY` (0x93171DDDAB274EB8). A level outside 0
--- to 3 is clamped; see VISIBILITY. Level 1 shows nothing without an icon, and
--- the call clears the secondary icon.
---@param id integer The tag's id.
---@param level integer The visibility level, 0 to 3.
function GamerTag.SetVisibility(id, level)
    Citizen.InvokeNative(0x93171DDDAB274EB8, id, math.max(MIN_LEVEL, math.min(MAX_LEVEL, math.floor(level)))) -- _SET_MP_GAMER_TAG_VISIBILITY
end

--- Sets a tag's type.
---
--- Native: `_SET_MP_GAMER_TAG_TYPE` (0x25B9C78A25105C35). What a type changes in
--- the drawn tag is unclear: no type changed anything visible on a ped or a prop.
---@param id integer The tag's id.
---@param tagType string|integer The type's name or hash.
function GamerTag.SetType(id, tagType)
    Citizen.InvokeNative(0x25B9C78A25105C35, id, Util.ToHash(tagType)) -- _SET_MP_GAMER_TAG_TYPE
end

--- Colours a tag.
---
--- Native: `_SET_MP_GAMER_TAG_COLOUR` (0x84BD27DDF9575816). Every part of the tag
--- takes the one colour, after about a second; 0 resets it to white and an
--- invalid hash shows magenta.
---@param id integer The tag's id.
---@param colour string|integer|nil The colour's name or hash.
function GamerTag.SetColour(id, colour)
    Citizen.InvokeNative(0x84BD27DDF9575816, id, Util.ToHash(colour)) -- _SET_MP_GAMER_TAG_COLOUR
end

--- Renames a tag.
---
--- Native: `SET_MP_GAMER_TAG_NAME` (0xEA6F4B8D4B4B5B3E). The name is drawn as
--- written, in capitals, with `~COLOR_RED~` codes; a label key is not resolved.
---@param id integer The tag's id.
---@param name string The name line.
function GamerTag.SetName(id, name)
    Citizen.InvokeNative(0xEA6F4B8D4B4B5B3E, id, name) -- SET_MP_GAMER_TAG_NAME
end

--- Sets the posse name line, shown below the health bar at level 3; "" clears it.
---
--- Native: `_SET_MP_GAMER_TAG_NAME_POSSE` (0x1EA716E0628A6F44).
---@param id integer The tag's id.
---@param name string The posse name.
function GamerTag.SetPosseName(id, name)
    Citizen.InvokeNative(0x1EA716E0628A6F44, id, name) -- _SET_MP_GAMER_TAG_NAME_POSSE
end

--- Sets the big text line, drawn above the icon at levels 1 and 2 (and 3); ""
--- clears it.
---
--- Native: `SET_MP_GAMER_TAG_BIG_TEXT` (0xA0D7CE5F83259663). The revive icon
--- hides it at level 2.
---@param id integer The tag's id.
---@param text string The text.
function GamerTag.SetBigText(id, text)
    Citizen.InvokeNative(0xA0D7CE5F83259663, id, text) -- SET_MP_GAMER_TAG_BIG_TEXT
end

--- Sets the icon over the name.
---
--- Native: `_SET_MP_GAMER_TAG_TOP_ICON` (0x5F57522BC1EB9D9D). The icon is a
--- texture name of the `overhead` dictionary; an invalid one draws nothing.
---@param id integer The tag's id.
---@param icon string|integer|nil The icon's name or hash.
function GamerTag.SetTopIcon(id, icon)
    Citizen.InvokeNative(0x5F57522BC1EB9D9D, id, Util.ToHash(icon)) -- _SET_MP_GAMER_TAG_TOP_ICON
end

--- Sets the icon beside the name, such as the talking speaker.
---
--- Native: `_SET_MP_GAMER_TAG_SECONDARY_ICON` (0x95384C6CE1526EFF). txAdmin
--- clears it with nil; 0 is the same hash. The name is TROPHY, not THROPY, which
--- draws nothing. SetVisibility and the revive natives clear it.
---@param id integer The tag's id.
---@param icon string|integer|nil The icon's name or hash; none clears it.
function GamerTag.SetSecondaryIcon(id, icon)
    Citizen.InvokeNative(0x95384C6CE1526EFF, id, Util.ToHash(icon)) -- _SET_MP_GAMER_TAG_SECONDARY_ICON
end

--- Lets a tag show the revive icon, as the scripts do for an incapacitated
--- player.
---
--- Native: `_MP_GAMER_TAG_ENABLE_REVIVE_TOP_ICON` (0xFFF6579CF0139FCE). The plus
--- in a magenta ring replaces the top icon and hides the health bar; it clears the
--- secondary icon.
---@param id integer The tag's id.
function GamerTag.EnableReviveIcon(id)
    Citizen.InvokeNative(0xFFF6579CF0139FCE, id) -- _MP_GAMER_TAG_ENABLE_REVIVE_TOP_ICON
end

--- Stops a tag showing the revive icon.
---
--- Native: `_MP_GAMER_TAG_DISABLE_REVIVE_TOP_ICON` (0x1F9A64C2804B3471). It clears
--- the secondary icon.
---@param id integer The tag's id.
function GamerTag.DisableReviveIcon(id)
    Citizen.InvokeNative(0x1F9A64C2804B3471, id) -- _MP_GAMER_TAG_DISABLE_REVIVE_TOP_ICON
end

--- Allows localized characters in a tag.
---
--- Native: `_SET_MP_GAMER_TAG_UNK_ALLOW_LOCALIZED` (0xEF7AB1A0E8C86170). The
--- database calls it a nullsub; true and false drew the same in game (accents
--- draw either way, CJK is boxes), so the effect is unclear.
---@param id integer The tag's id.
---@param allow boolean Whether to allow them.
function GamerTag.SetAllowLocalized(id, allow)
    Citizen.InvokeNative(0xEF7AB1A0E8C86170, id, allow == true) -- _SET_MP_GAMER_TAG_UNK_ALLOW_LOCALIZED
end
