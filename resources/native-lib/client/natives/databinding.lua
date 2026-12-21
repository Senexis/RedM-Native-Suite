-- The DATABINDING natives: the data tree the UI reads. A script builds the tree
-- (containers, typed fields, UI item lists, primitive arrays), keeps the entry id
-- each add returns, and writes through it later; the UI binds to paths under
-- ScriptDatastoreRoot. Entry ids are plain integers (0 or a stale id is
-- invalid, see IsEntryValid). Every index is 0-based and -1 as an insert
-- position means append. Names go in as strings; hash parameters take a string
-- (hashed here) or a number. Removing a row from a list only unlists it: remove
-- the row's data entries with RemoveDataEntry. The virtual collection natives
-- at the end are the game side of a paged list.
--
-- Observed in game: a write or a remove on a stale, zero or nil id does nothing
-- and an add under one returns 0, with no error. A string field holds at most
-- 255 bytes and ends at an embedded NUL. A reader gives 0, "" or false for a
-- missing field, container or bad entry, and a field can be read as another
-- kind. Integer parameters are 32 bit signed (larger values wrap) and the
-- wrappers turn an integral Lua float, such as 5.0, into an integer, as the
-- native would read the float's bits; a fractional or infinite float is an
-- error.
--
-- Not wrapped: each native below has a by-name twin that is wrapped instead.
--   _DATABINDING_ADD_DATA_CONTAINER_FROM_PATH_BY_HASH (0xD7DB94AB78E8EBE4)
--   _DATABINDING_ADD_DATA_CONTAINER_BY_HASH (0x98BB14345BB68257)
--   _DATABINDING_ADD_DATA_BOOL_BY_HASH (0xBC95D3AE2ECA70D6)
--   _DATABINDING_ADD_DATA_INT_BY_HASH (0x267F9527F4350ADE)
--   _DATABINDING_ADD_DATA_HASH_BY_HASH (0x8E173DFB041993C6)
--   _DATABINDING_ADD_DATA_STRING_BY_HASH (0xEAD09E76E22630C3)
--   _DATABINDING_ADD_UI_ITEM_LIST_BY_HASH (0x3C7799283325181B)
--   _0xBFC83DA249BEFCC9 (write bool from parent by hash)
--   _DATABINDING_WRITE_DATA_INT_FROM_PARENT_BY_HASH (0x9D6E10A41D6ED6EC)
--   _DATABINDING_WRITE_DATA_HASH_STRING_FROM_PARENT_BY_HASH (0x20209529689E0953)
--   _DATABINDING_WRITE_STRING_FROM_HASH (0xA3BD6FF95E713EE5)
--   _DATABINDING_READ_DATA_BOOL_FROM_PARENT_BY_HASH (0x4CDC3FDDFAE07EB3)
--   _DATABINDING_READ_DATA_INT_FROM_PARENT_BY_HASH (0xB5F668B648EC0970)
--   _DATABINDING_READ_DATA_HASH_STRING_FROM_PARENT_BY_HASH (0x1F43BC25A119B252)
--   _0x6329C34BEE5BFF4B (read string from parent by hash)

local Util <const> = NativeLib.Util

--- Gets an integer argument. A float goes into a native as its bits (5.0 reads
--- back as 1084227584), so an integral one is converted and any other is an
--- error; a value that is not a float passes unchanged.
---@param value any The argument.
---@return any value The integer, or the value as given.
local function toInteger(value)
    if math.type(value) ~= "float" then return value end

    local whole = math.tointeger(value)
    if whole == nil then
        error(("expected a whole number, got %s"):format(tostring(value)), 0)
    end

    return whole
end

---@class NativeLibNativesDatabinding
local Databinding = {}
NativeLib.Natives.Databinding = Databinding

-- ===================================================================
-- Containers & Lookup
-- ===================================================================

--- Gets an existing container or script data list by its path.
---
--- Native: `_DATABINDING_GET_DATA_CONTAINER_FROM_PATH` (0x0C827D175F1292F2).
--- The path is root-relative and has no "ScriptDatastoreRoot." prefix. The id is
--- invalid, not an error, while the flow has not streamed the list in yet. An
--- empty path gives the root's id, a trailing dot is ignored, and paths are
--- case-sensitive.
---@param path string The dotted path, such as "satchel_menu_items".
---@return integer entry The entry id.
function Databinding.GetDataContainerFromPath(path)
    return DatabindingGetDataContainerFromPath(path)
end

--- Gets the container at a child index of a list.
---
--- Native: `_DATABINDING_GET_DATA_CONTAINER_FROM_CHILD_INDEX` (0x0C827D175F1292F3).
--- For a flow-declared script data list this is the row to fill in place. On a UI
--- item list it gives 0 for every index: use GetItemContextByIndex there. Rows
--- stream in over a few frames, so check the id with IsEntryValid; GetArrayCount
--- reads 0 on a templated list, so loop until the id is 0 (the satchel's
--- categories end at 11). It gives 0 for an index out of range.
---@param list integer The list's entry id.
---@param index integer The 0-based child index.
---@return integer entry The row container's entry id.
function Databinding.GetDataContainerFromChildIndex(list, index)
    return DatabindingGetDataContainerFromChildIndex(list, index)
end

--- Adds a container under a parent path, or gets it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_CONTAINER_FROM_PATH` (0x0C827D175F1292F4).
--- A parent path of "" makes a root. An existing root comes back with its old
--- contents, since the tree outlives a resource restart. A parent path that does
--- not exist gives 0 and adds nothing; an empty name still adds a container.
---@param parentPath string The parent's path, "" for the root.
---@param name string The container's name.
---@return integer entry The container's entry id.
function Databinding.AddDataContainerFromPath(parentPath, name)
    return DatabindingAddDataContainerFromPath(parentPath, name)
end

--- Adds a child container under a parent entry, or gets it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_CONTAINER` (0xEB4F9A3537EEABCD).
--- After a resource restart, rows under a stale parent are stale too. A name with
--- a dot cannot be reached by path.
---@param parent integer The parent's entry id.
---@param name string The container's name.
---@return integer entry The container's entry id.
function Databinding.AddDataContainer(parent, name)
    return DatabindingAddDataContainer(parent, name)
end

--- Removes an entry from the tree, its children included.
---
--- Native: `_DATABINDING_REMOVE_DATA_ENTRY` (0x0AE9938D0541F2DA).
--- An invalid id is ignored. Removing a list the UI shows leaves the UI bound to
--- the removed one: clear such a list instead (ClearBindingArray).
---@param entry integer The entry id of a container, list or field.
function Databinding.RemoveDataEntry(entry)
    DatabindingRemoveDataEntry(entry)
end

--- Checks whether an entry exists in the tree.
---
--- Native: `DATABINDING_IS_ENTRY_VALID` (0x1E7130793AAAAB8D).
--- An entry goes invalid when its container is removed or the app is torn down.
--- Treat 0 and nil as invalid before calling.
---@param entry integer The entry id of a container, list or field.
---@return boolean isValid Whether the entry exists.
function Databinding.IsEntryValid(entry)
    return Util.IsTrue(DatabindingIsEntryValid(entry))
end

-- ===================================================================
-- Fields
-- ===================================================================

--- Adds a bool field under a path, or updates it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_BOOL_FROM_PATH` (0x37BB86A751148A6A).
---@param parentPath string The parent's path, "" for the root.
---@param name string The field's name.
---@param value boolean The field's value.
---@return integer entry The field's entry id.
function Databinding.AddDataBoolFromPath(parentPath, name, value)
    return DatabindingAddDataBoolFromPath(parentPath, name, value == true)
end

--- Adds a bool field under a parent entry, or updates it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_BOOL` (0x58BAA5F635DA2FF4).
--- Keep the id to write the field later with WriteDataBool.
---@param parent integer The parent's entry id.
---@param name string The field's name.
---@param value boolean The field's value.
---@return integer entry The field's entry id.
function Databinding.AddDataBool(parent, name, value)
    return DatabindingAddDataBool(parent, name, value == true)
end

--- Adds an int field under a parent entry, or updates it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_INT` (0x307A3247C5457BDE).
--- The database types the value as a Hash; the scripts pass plain integers. After
--- a resource restart this call threw on stale rows: add a field once and write it
--- in place with WriteDataInt.
---@param parent integer The parent's entry id.
---@param name string The field's name.
---@param value integer The field's value.
---@return integer entry The field's entry id.
function Databinding.AddDataInt(parent, name, value)
    return DatabindingAddDataInt(parent, name, toInteger(value))
end

--- Adds a float field under a parent entry, or updates it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_FLOAT` (0x5154228273ADB9A6).
---@param parent integer The parent's entry id.
---@param name string The field's name.
---@param value number The field's value.
---@return integer entry The field's entry id.
function Databinding.AddDataFloat(parent, name, value)
    return DatabindingAddDataFloat(parent, name, value + 0.0)
end

--- Adds a hash field under a parent entry, or updates it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_HASH` (0x8538F1205D60ECA6).
--- The UI reads the hash as a label key, a texture name, a color or an enum. 0
--- means no label.
---@param parent integer The parent's entry id.
---@param name string The field's name.
---@param value string|integer The field's value, a string is hashed.
---@return integer entry The field's entry id.
function Databinding.AddDataHash(parent, name, value)
    return DatabindingAddDataHash(parent, name, toInteger(Util.ToHash(value)))
end

--- Adds a string field under a path, or updates it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_STRING_FROM_PATH` (0xA381DE86EE170C4A).
---@param parentPath string The parent's path, "" for the root.
---@param name string The field's name.
---@param value string The field's raw text.
---@return integer entry The field's entry id.
function Databinding.AddDataStringFromPath(parentPath, name, value)
    return DatabindingAddDataStringFromPath(parentPath, name, value)
end

--- Adds a string field under a parent entry, or updates it if it exists.
---
--- Native: `_DATABINDING_ADD_DATA_STRING` (0x617FCA1C5652BBAD).
--- The text is raw text, such as a texture dictionary name or a gamer tag.
---@param parent integer The parent's entry id.
---@param name string The field's name.
---@param value string The field's raw text.
---@return integer entry The field's entry id.
function Databinding.AddDataString(parent, name, value)
    return DatabindingAddDataString(parent, name, value)
end

--- Adds a gang id field under a parent entry.
---
--- Native: `_DATABINDING_ADD_DATA_GANG_ID` (0x7D0F2014DB28DD00).
--- Used by the online posse rows. Any integer reads back; that it is a gang id as
--- NETWORK_GET_GANG_ID gives it is unverified.
---@param parent integer The parent's entry id.
---@param name string The field's name.
---@param gangId integer The gang id.
---@return integer entry The field's entry id.
function Databinding.AddDataGangId(parent, name, gangId)
    return DatabindingAddDataGangId(parent, name, gangId)
end

--- Adds a posse id field under a parent entry.
---
--- Native: `_DATABINDING_ADD_DATA_POSSE_ID` (0x7D0F2014DB28DD01).
--- Used by the online player menu's posse rows. Any integer reads back; its online
--- meaning is unverified.
---@param parent integer The parent's entry id.
---@param name string The field's name.
---@param posseId integer The posse id.
---@return integer entry The field's entry id.
function Databinding.AddDataPosseId(parent, name, posseId)
    return DatabindingAddDataPosseId(parent, name, posseId)
end

--- Adds a gamer handle field under a parent entry.
---
--- Native: `_0x294AF5323F44B053` (0x294AF5323F44B053), called
--- AddDataGamerHandle here.
--- The game always names the field dynamic_list_item_player_gamer_handle. The
--- handle is a 16 byte struct of two 8 byte script fields (+0x00 and +0x08),
--- opaque and filled by NetworkHandleFromPlayer. A zeroed 64 byte buffer gives 0
--- (refused) and a real handle gives a valid entry; a bad buffer may risk a heap
--- fault (not seen).
---@param parent integer The parent's entry id.
---@param name string The field's name.
---@param handle DataView The 16 byte gamer handle, or a larger buffer.
---@return integer entry The field's entry id.
function Databinding.AddDataGamerHandle(parent, name, handle)
    return Citizen.InvokeNative(0x294AF5323F44B053, parent, name, handle:Buffer(), Citizen.ResultAsInteger()) -- _0x294AF5323F44B053
end

--- Writes a bool field through its kept entry.
---
--- Native: `_DATABINDING_WRITE_DATA_BOOL` (0xAB888B4B91046770).
--- The UI repaints at once.
---@param entry integer The field's entry id.
---@param value boolean The new value.
function Databinding.WriteDataBool(entry, value)
    Citizen.InvokeNative(0xAB888B4B91046770, entry, value == true) -- _DATABINDING_WRITE_DATA_BOOL
end

--- Writes a bool field by name under a container.
---
--- Native: `_DATABINDING_WRITE_DATA_BOOL_FROM_PARENT` (0xBDFE546E4C2D0E21).
--- Use it for rows whose field entries were not kept. It never adds the field.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param value boolean The new value.
function Databinding.WriteDataBoolFromParent(parent, name, value)
    DatabindingWriteDataBoolFromParent(parent, name, value == true)
end

--- Writes an int field through its kept entry.
---
--- Native: `_DATABINDING_WRITE_DATA_INT` (0x335C3F6B3766B8D9).
--- Colors are hash fields, not ints.
---@param entry integer The field's entry id.
---@param value integer The new value.
function Databinding.WriteDataInt(entry, value)
    Citizen.InvokeNative(0x335C3F6B3766B8D9, entry, toInteger(value)) -- _DATABINDING_WRITE_DATA_INT
end

--- Writes an int field by name under a container.
---
--- Native: `_DATABINDING_WRITE_DATA_INT_FROM_PARENT` (0x9EFA98238BA08FC4).
--- It never adds the field. A palette strip's index must be written this way or
--- the highlight stops moving.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param value integer The new value.
function Databinding.WriteDataIntFromParent(parent, name, value)
    DatabindingWriteDataIntFromParent(parent, name, toInteger(value))
end

--- Writes a float field through its kept entry.
---
--- Native: `_DATABINDING_WRITE_DATA_FLOAT` (0xDF504BECEB15DA93).
---@param entry integer The field's entry id.
---@param value number The new value.
function Databinding.WriteDataFloat(entry, value)
    Citizen.InvokeNative(0xDF504BECEB15DA93, entry, value + 0.0) -- _DATABINDING_WRITE_DATA_FLOAT
end

--- Writes a float field by name under a container.
---
--- Native: `_0x05AC9E1E02975AFB` (0x05AC9E1E02975AFB), called
--- WriteDataFloatFromParent here.
--- The game's butcher table writes a Progress field of its Materials containers
--- with it each frame.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param value number The new value.
function Databinding.WriteDataFloatFromParent(parent, name, value)
    Citizen.InvokeNative(0x05AC9E1E02975AFB, parent, name, value + 0.0) -- _0x05AC9E1E02975AFB
end

--- Writes a hash into a hash field through its kept entry.
---
--- Native: `_DATABINDING_WRITE_DATA_HASH_STRING` (0xACDEF586BD71B1FD).
--- The field holds a label key, texture name, color name or enum key, not text.
---@param entry integer The field's entry id.
---@param value string|integer The new value, a string is hashed.
function Databinding.WriteDataHash(entry, value)
    Citizen.InvokeNative(0xACDEF586BD71B1FD, entry, toInteger(Util.ToHash(value))) -- _DATABINDING_WRITE_DATA_HASH_STRING
end

--- Writes a hash into a hash field by name under a container.
---
--- Native: `_DATABINDING_WRITE_DATA_HASH_STRING_FROM_PARENT` (0x0971F04E1EAA7AE8).
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param value string|integer The new value, a string is hashed.
function Databinding.WriteDataHashFromParent(parent, name, value)
    DatabindingWriteDataHashStringFromParent(parent, name, toInteger(Util.ToHash(value)))
end

--- Writes raw text into a string field through its kept entry.
---
--- Native: `_DATABINDING_WRITE_DATA_STRING` (0xE1BD342F2872AEE9).
--- The engine copies the text. An empty string wipes the label field beside it.
---@param entry integer The field's entry id.
---@param value string The new text, not nil.
function Databinding.WriteDataString(entry, value)
    Citizen.InvokeNative(0xE1BD342F2872AEE9, entry, value) -- _DATABINDING_WRITE_DATA_STRING
end

--- Writes raw text into a string field by name under a container.
---
--- Native: `DATABINDING_WRITE_STRING_FROM_PARENT` (0x4FF713B2F17A391E).
--- Writes "" and UTF-8 text as given.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param value string The new text.
function Databinding.WriteDataStringFromParent(parent, name, value)
    DatabindingWriteStringFromParent(parent, name, value)
end

--- Writes a var string into a string field by name under a container, as the
--- game's scripts write a label text.
---
--- Native: `DATABINDING_WRITE_STRING_FROM_PARENT` (0x4FF713B2F17A391E).
--- The var string already holds its label's text, "" when the label isn't loaded.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param varString integer A var string, as Text.CreateLabelVarString gives.
function Databinding.WriteVarStringFromParent(parent, name, varString)
    Citizen.InvokeNative(0x4FF713B2F17A391E, parent, name, varString) -- DATABINDING_WRITE_STRING_FROM_PARENT
end

--- Writes a gang id into a gang id field by name under a container.
---
--- Native: `_DATABINDING_WRITE_DATA_GANG_ID` (0xC70041408E16BE2D).
--- The database name hides that it addresses the field by name from a parent. Used
--- by the online player menu's posse list. Any integer reads back; its online
--- meaning is unverified.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param gangId integer The gang id.
function Databinding.WriteDataGangIdFromParent(parent, name, gangId)
    DatabindingWriteDataGangId(parent, name, gangId)
end

--- Writes a posse id into a posse id field by name under a container.
---
--- Native: `_DATABINDING_WRITE_DATA_POSSE_ID` (0xC70041408E16BE2E).
--- Used by the online player menu's posse list. Any integer reads back.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param posseId integer The posse id.
function Databinding.WriteDataPosseIdFromParent(parent, name, posseId)
    DatabindingWriteDataPosseId(parent, name, posseId)
end

--- Writes a gamer handle into a gamer handle field through its kept entry.
---
--- Native: `_0x422179C7F6AD9304` (0x422179C7F6AD9304), called
--- WriteDataGamerHandle here.
--- The handle is a 16 byte struct of two 8 byte script fields (+0x00 and +0x08),
--- opaque and filled by NetworkHandleFromPlayer. The game guards the call with
--- NetworkIsHandleValid. An invalid handle is ignored without an error, and
--- writing the entry's own valid handle again changed nothing, so only a second
--- valid handle (another player's) can prove the write (unverified).
---@param entry integer The field's entry id.
---@param handle DataView The 16 byte gamer handle.
function Databinding.WriteDataGamerHandle(entry, handle)
    Citizen.InvokeNative(0x422179C7F6AD9304, entry, handle:Buffer()) -- _0x422179C7F6AD9304
end

--- Reads a bool field through its kept entry.
---
--- Native: `_DATABINDING_READ_DATA_BOOL` (0x5EEFBD4B6D7CD6EB).
---@param entry integer The field's entry id.
---@return boolean value The field's value.
function Databinding.ReadDataBool(entry)
    return Util.IsTrue(DatabindingReadDataBool(entry))
end

--- Reads a bool field by name under a container.
---
--- Native: `_DATABINDING_READ_DATA_BOOL_FROM_PARENT` (0xA8EDE09FE07BD77F).
--- The game gives 1 or 0, which the catalog and ledger read as "Hovered".
---@param parent integer The container's entry id.
---@param name string The field's name.
---@return boolean value The field's value.
function Databinding.ReadDataBoolFromParent(parent, name)
    return Util.IsTrue(Citizen.InvokeNative(0xA8EDE09FE07BD77F, parent, name, Citizen.ResultAsInteger())) -- _DATABINDING_READ_DATA_BOOL_FROM_PARENT
end

--- Reads an int field through its kept entry.
---
--- Native: `DATABINDING_READ_INT` (0x570784D782597512).
---@param entry integer The field's entry id.
---@return integer value The field's value.
function Databinding.ReadDataInt(entry)
    return DatabindingReadInt(entry)
end

--- Reads an int field by name under a container.
---
--- Native: `_DATABINDING_READ_DATA_INT_FROM_PARENT` (0xFFC566A4801F6B40).
--- The usual way to get the focused row's index from an event's datastore.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@return integer value The field's value.
function Databinding.ReadDataIntFromParent(parent, name)
    return DatabindingReadDataIntFromParent(parent, name)
end

--- Reads a float field through its kept entry.
---
--- Native: `_DATABINDING_READ_FLOAT` (0x5FE444EB67C70AD4).
--- The game only reads sliders with it, after IsEntryValid.
---@param entry integer The field's entry id.
---@return number value The field's value.
function Databinding.ReadDataFloat(entry)
    return DatabindingReadFloat(entry)
end

--- Reads a hash field through its kept entry.
---
--- Native: `_DATABINDING_READ_HASH` (0x81D7183E7A8ECA72).
---@param entry integer The field's entry id.
---@return integer value The hash, which may be negative.
function Databinding.ReadDataHash(entry)
    return DatabindingReadHash(entry)
end

--- Reads a hash field by name under a container.
---
--- Native: `_DATABINDING_READ_DATA_HASH_STRING_FROM_PARENT` (0x9B535990B01B62DE).
---@param parent integer The container's entry id.
---@param name string The field's name.
---@return integer value The hash, which may be negative.
function Databinding.ReadDataHashFromParent(parent, name)
    return DatabindingReadDataHashStringFromParent(parent, name)
end

--- Reads a string field through its kept entry.
---
--- Native: `_DATABINDING_READ_DATA_STRING` (0x3D290B5FFA7C5151).
--- The text is the engine's own, valid only briefly: use it at once.
---@param entry integer The field's entry id.
---@return string value The field's text.
function Databinding.ReadDataString(entry)
    return Citizen.InvokeNative(0x3D290B5FFA7C5151, entry, Citizen.ResultAsString()) -- _DATABINDING_READ_DATA_STRING
end

--- Reads a string field by name under a container.
---
--- Native: `_DATABINDING_READ_DATA_STRING_FROM_PARENT` (0x6323AD277C4A2AFB).
--- The text is the engine's own, valid only briefly: use it at once.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@return string value The field's text.
function Databinding.ReadDataStringFromParent(parent, name)
    return Citizen.InvokeNative(0x6323AD277C4A2AFB, parent, name, Citizen.ResultAsString()) -- _DATABINDING_READ_DATA_STRING_FROM_PARENT
end

--- Reads a gang id field by name under a container.
---
--- Native: `_0xE6AAB897120492D6` (0xE6AAB897120492D6), called
--- ReadDataGangIdFromParent here.
--- The game reads the fields PM_PE_DATABINDING_ENTRY_TYPE_POSSE_GANG_ID,
--- posse_list_entry_gang_id and invite_gang_id. The result is a plain integer.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@return integer gangId The gang id.
function Databinding.ReadDataGangIdFromParent(parent, name)
    return Citizen.InvokeNative(0xE6AAB897120492D6, parent, name, Citizen.ResultAsInteger()) -- _0xE6AAB897120492D6
end

--- Reads a posse id field by name under a container.
---
--- Native: `_0xE6AAB897120492D7` (0xE6AAB897120492D7), called
--- ReadDataPosseIdFromParent here.
--- The native fills an 8 byte out int (one script field) with the posse id. The
--- stored int reads back offline.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@return integer posseId The posse id.
function Databinding.ReadDataPosseIdFromParent(parent, name)
    local _, posseId = Citizen.InvokeNative(0xE6AAB897120492D7, parent, name, Citizen.PointerValueInt(), Citizen.ReturnResultAnyway()) -- _0xE6AAB897120492D7

    return posseId
end

--- Reads a gamer handle field by name under a container into a buffer.
---
--- Native: `_0xB138CA787F3DD858` (0xB138CA787F3DD858), called
--- ReadDataGamerHandleFromParent here.
--- The native fills a 16 byte struct of two 8 byte script fields (+0x00 and
--- +0x08), opaque. The game then checks it with NetworkIsHandleValid. A 64 byte
--- buffer received the stored handle's first slot and 0 in the second.
---@param parent integer The container's entry id.
---@param name string The field's name.
---@param handle DataView The buffer to fill.
function Databinding.ReadDataGamerHandleFromParent(parent, name, handle)
    Citizen.InvokeNative(0xB138CA787F3DD858, parent, name, handle:Buffer()) -- _0xB138CA787F3DD858
end

-- ===================================================================
-- UI Item Lists
-- ===================================================================

--- Adds a UI item list under a parent path.
---
--- Native: `_DATABINDING_ADD_UI_ITEM_LIST_FROM_PATH` (0xDB5B9A474148F699).
--- Never remove and re-add a list the UI shows, since the UI stays bound to the
--- removed one: clear it with ClearBindingArray.
---@param parentPath string The parent's path, "" for the root.
---@param name string The list's name.
---@return integer list The list's entry id.
function Databinding.AddUiItemListFromPath(parentPath, name)
    return DatabindingAddUiItemListFromPath(parentPath, name)
end

--- Adds a UI item list under a parent entry.
---
--- Native: `_DATABINDING_ADD_UI_ITEM_LIST` (0xFE74FA57E0CE6824).
--- If the id of an earlier list is still valid, clear that list instead.
---@param parent integer The parent's entry id.
---@param name string The list's name.
---@return integer list The list's entry id.
function Databinding.AddUiItemList(parent, name)
    return DatabindingAddUiItemList(parent, name)
end

--- Inserts a row into a UI item list, with its template named by a string.
---
--- Native: `_DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_CONTEXT_STRING_ALIAS`
--- (0x5859E970794D92F3).
--- The UI instantiates the template with the row's container as its data context.
--- A row that is already listed has to be removed first.
---@param list integer The list's entry id.
---@param index integer The 0-based position, -1 appends.
---@param template string The template's name, such as "pause_info_panel_list".
---@param row integer The row container's entry id.
function Databinding.InsertUiItemToListFromContextStringAlias(list, index, template, row)
    DatabindingInsertUiItemToListFromContextStringAlias(list, index, template, row)
end

--- Inserts a row into a UI item list, with its template named by a hash.
---
--- Native: `_DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_CONTEXT_HASH_ALIAS`
--- (0xEE97A05C05F16E41).
--- It works like the string alias version, for a template known by its hash.
---@param list integer The list's entry id.
---@param index integer The 0-based position, -1 appends.
---@param template string|integer The template's name or hash, a string is hashed.
---@param row integer The row container's entry id.
function Databinding.InsertUiItemToListFromContextHashAlias(list, index, template, row)
    DatabindingInsertUiItemToListFromContextHashAlias(list, index, Util.ToHash(template), row)
end

--- Inserts a row into a UI item list, with the row named by its path.
---
--- Native: `_DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_PATH_STRING_ALIAS`
--- (0x5740774F608E4FC8).
--- The catalog uses the page layer number as the index.
---@param list integer The list's entry id.
---@param index integer The 0-based position.
---@param template string The template's name, such as "image_page".
---@param rowPath string The row's absolute path, with the "ScriptDatastoreRoot."
--- prefix.
function Databinding.InsertUiItemToListFromPathStringAlias(list, index, template, rowPath)
    DatabindingInsertUiItemToListFromPathStringAlias(list, index, template, rowPath)
end

--- Unlists the row at an index of a UI item list.
---
--- Native: `_DATABINDING_REMOVE_UI_ITEM_FROM_LIST_BY_INDEX` (0x6318FB3BE37E11B3).
--- The row's data entries stay: remove them with RemoveDataEntry.
---@param list integer The list's entry id.
---@param index integer The 0-based position.
function Databinding.RemoveUiItemFromListByIndex(list, index)
    Citizen.InvokeNative(0x6318FB3BE37E11B3, list, index) -- _DATABINDING_REMOVE_UI_ITEM_FROM_LIST_BY_INDEX
end

--- Unlists the row of a UI item list whose data context is a container.
---
--- Native: `_DATABINDING_REMOVE_BINDING_ARRAY_ITEM_BY_DATA_CONTEXT_ID`
--- (0xF68B1726EAF7B285).
--- The container stays valid: unlist first, then RemoveDataEntry.
---@param list integer The list's entry id.
---@param row integer The row container's entry id, as inserted.
function Databinding.RemoveBindingArrayItemByDataContextId(list, row)
    DatabindingRemoveBindingArrayItemByDataContextId(list, row)
end

--- Unlists every row of a UI item list.
---
--- Native: `_DATABINDING_CLEAR_BINDING_ARRAY` (0xA1F15C1D03DF802D).
--- The rows' data entries stay: remove them with RemoveDataEntry.
---@param list integer The list's entry id.
function Databinding.ClearBindingArray(list)
    DatabindingClearBindingArray(list)
end

--- Gets the data context of the row at a position of a UI item list.
---
--- Native: `_DATABINDING_GET_ITEM_CONTEXT_BY_INDEX` (0xE96D7F9FEFCC105F).
--- Keep the index below GetArrayCount. On a UI item list it gave each row's
--- container (0 past the end) where GetDataContainerFromChildIndex gave 0.
---@param list integer The list's entry id.
---@param index integer The 0-based position.
---@return integer row The row container's entry id.
function Databinding.GetItemContextByIndex(list, index)
    return DatabindingGetItemContextByIndex(list, index)
end

--- Sets how many rows of a flow-declared script data list are in use.
---
--- Native: `_DATABINDING_SET_TEMPLATED_UI_ITEM_LIST_SIZE` (0xFE74FA57E0CE6825).
--- The game sets 0 first, fills the rows, then sets the real count. The list is
--- the streamed script data list, not a UI item list. The satchel's lists hold
--- at most 11 (satchel_category_items), 448 (satchel_menu_items) and 130
--- (satchel_list_items) rows, from the flow's MaxSize; a larger count changed
--- nothing in game. It is only valid on a flow-declared list: on a list made with
--- AddUiItemList the native raised an engine exception.
---@param list integer The script data list's entry id.
---@param count integer How many rows are in use.
function Databinding.SetTemplatedUiItemListSize(list, count)
    DatabindingSetTemplatedUiItemListSize(list, count)
end

--- Sets the template of a row of a flow-declared script data list.
---
--- Native: `_DATABINDING_SET_TEMPLATED_UI_ITEM_HASH_ALIAS` (0x0AE7138D0541F2DE).
--- The game writes it after the row's fields. A row past the list's maximum (see
--- SetTemplatedUiItemListSize) does not exist and the call changes nothing.
---@param list integer The script data list's entry id.
---@param index integer The 0-based row index.
---@param template string|integer The template's name or hash, a string is hashed.
function Databinding.SetTemplatedUiItemHashAlias(list, index, template)
    DatabindingSetTemplatedUiItemHashAlias(list, index, Util.ToHash(template))
end

--- Writes all the fields of a templated row in one call.
---
--- Native: `_DATABINDING_WRITE_DATA_SCRIPT_VARIABLES` (0xAB888B4B91046771).
--- The first argument picks the field layout: 0 is satchel_menu_items rows, 8 is
--- satchel_category_items and 0x8000 is satchel_list_items. The values follow
--- positionally as plain values, with no struct. Kind 0 takes (item hash, texture
--- dictionary hash, texture hash, count, enabled, overpowered, quality, color
--- hash): the count 1 shows no badge, enabled false greys the cell, overpowered
--- true gives a gold icon, quality 0 to 3 lights that many stars and the color
--- tints the icon, badge and stars. Kind 8 takes (name, navigation hash, category
--- hash, current): the navigation hash picks the tab's icon, current true draws it
--- white and the others grey, and the name is not drawn. Kind 0x8000 is untested.
--- Both worked in game. Call it before the row's template alias and the list size.
---@param kind integer The layout: 0, 8 or 0x8000.
---@param row integer The row container's entry id.
---@param ... any The values for the layout's slots, in order.
function Databinding.WriteTemplatedItemVariables(kind, row, ...)
    -- RedM's global for this native declares only two parameters and drops the
    -- values after them, so it goes through the hash
    Citizen.InvokeNative(0xAB888B4B91046771, kind, row, ...) -- _DATABINDING_WRITE_DATA_SCRIPT_VARIABLES
end

-- ===================================================================
-- Arrays
-- ===================================================================

--- Gets how many items a UI item list or primitive array holds.
---
--- Native: `_DATABINDING_GET_ARRAY_COUNT` (0xD23F5DE04FE717E2).
--- It bounds index loops and clamps steppers. It counts primitive arrays and UI
--- item lists only: it is 0 for an empty or cleared array, for anything that is
--- not one, and for a templated list (satchel_menu_items and the like, a fixed
--- pool of rows shown up to SetTemplatedUiItemListSize), so track that size
--- yourself.
---@param array integer The list's or array's entry id.
---@return integer count The item count.
function Databinding.GetArrayCount(array)
    return DatabindingGetArrayCount(array)
end

--- Adds an int array field under a parent entry.
---
--- Native: `_0xD48993A61938C64D` (0xD48993A61938C64D), called AddIntArray here.
--- The character creator's skin_tone options use it. Ints round trip through
--- GetIntArrayItem.
---@param parent integer The parent's entry id.
---@param name string The array's name.
---@return integer array The array's entry id.
function Databinding.AddIntArray(parent, name)
    return Citizen.InvokeNative(0xD48993A61938C64D, parent, name, Citizen.ResultAsInteger()) -- _0xD48993A61938C64D
end

--- Adds a hash array field under a parent entry.
---
--- Native: `_DATABINDING_ADD_HASH_ARRAY` (0x52F5F08278EA5D75).
--- Holds the options of a dynamic list row as label keys. Fill it with
--- AddHashArrayItem.
---@param parent integer The parent's entry id.
---@param name string The array's name.
---@return integer array The array's entry id.
function Databinding.AddHashArray(parent, name)
    return Citizen.InvokeNative(0x52F5F08278EA5D75, parent, name, Citizen.ResultAsInteger()) -- _DATABINDING_ADD_HASH_ARRAY
end

--- Adds a string array field under a parent entry.
---
--- Native: `_DATABINDING_ADD_STRING_ARRAY` (0x1B23E0627BDBFE85).
--- The game picks it over the hash array for rows whose options are plain text.
--- Fill it with AddStringArrayItem.
---@param parent integer The parent's entry id.
---@param name string The array's name.
---@return integer array The array's entry id.
function Databinding.AddStringArray(parent, name)
    return Citizen.InvokeNative(0x1B23E0627BDBFE85, parent, name, Citizen.ResultAsInteger()) -- _DATABINDING_ADD_STRING_ARRAY
end

--- Adds an int to an int array. A position past the end appends.
---
--- Native: `_0x1919D59E60FD516E` (0x1919D59E60FD516E), called AddIntArrayItem
--- here.
---@param array integer The int array's entry id.
---@param value integer The int to add.
---@param position integer The 0-based position, -1 appends.
function Databinding.AddIntArrayItem(array, value, position)
    Citizen.InvokeNative(0x1919D59E60FD516E, array, toInteger(value), position) -- _0x1919D59E60FD516E
end

--- Adds a hash to a hash array.
---
--- Native: `_0x7FC60C94C83C5CD7` (0x7FC60C94C83C5CD7), called AddHashArrayItem
--- here.
--- The game gives a stepper row its option labels this way.
---@param array integer The hash array's entry id.
---@param value string|integer The hash to add, a string is hashed.
---@param position integer The 0-based position, -1 appends.
function Databinding.AddHashArrayItem(array, value, position)
    Citizen.InvokeNative(0x7FC60C94C83C5CD7, array, toInteger(Util.ToHash(value)), position) -- _0x7FC60C94C83C5CD7
end

--- Adds a string to a string array.
---
--- Native: `_0xC900CEC8A172375B` (0xC900CEC8A172375B), called AddStringArrayItem
--- here.
---@param array integer The string array's entry id.
---@param value string The text to add; any other type is an error, as the native
--- faults the engine on a number.
---@param position integer The 0-based position, -1 appends.
function Databinding.AddStringArrayItem(array, value, position)
    if type(value) ~= "string" then
        error(("expected a string, got %s"):format(type(value)), 0)
    end

    Citizen.InvokeNative(0xC900CEC8A172375B, array, value, position) -- _0xC900CEC8A172375B
end

--- Gets the int at an index of an int array.
---
--- Native: `_0x02B21B6BEEDD83CC` (0x02B21B6BEEDD83CC), called GetIntArrayItem
--- here.
--- Keep the index below GetArrayCount; an index out of range gives 0.
---@param array integer The int array's entry id.
---@param index integer The 0-based index.
---@return integer value The int at the index.
function Databinding.GetIntArrayItem(array, index)
    return Citizen.InvokeNative(0x02B21B6BEEDD83CC, array, index, Citizen.ResultAsInteger()) -- _0x02B21B6BEEDD83CC
end

--- Gets the hash at an index of a hash array.
---
--- Native: `_0xF47E33F8D2523825` (0xF47E33F8D2523825), called GetHashArrayItem
--- here.
--- Keep the index below GetArrayCount.
---@param array integer The hash array's entry id.
---@param index integer The 0-based index.
---@return integer value The hash at the index, which may be negative.
function Databinding.GetHashArrayItem(array, index)
    return Citizen.InvokeNative(0xF47E33F8D2523825, array, index, Citizen.ResultAsInteger()) -- _0xF47E33F8D2523825
end

--- Empties an array so it can be filled again.
---
--- Native: `_0x3BF0767CF33FCC88` (0x3BF0767CF33FCC88), called ClearArray here.
--- The game calls it on hash, string and int arrays before its append loop. How it
--- differs from ClearBindingArray is unknown, so do not swap them untested.
---@param array integer The array's entry id.
function Databinding.ClearArray(array)
    Citizen.InvokeNative(0x3BF0767CF33FCC88, array) -- _0x3BF0767CF33FCC88
end

-- ===================================================================
-- Virtual Collections
-- ===================================================================

--- Checks whether the UI has made a virtual collection.
---
--- Native: `_VIRTUAL_COLLECTION_EXISTS` (0x37963B56755BFB35).
--- The collection id is the hash parameter of the UI's PAGED_COLLECTION_INITIALIZED
--- and PAGED_COLLECTION_RESET events. Guard the other virtual collection calls
--- with it.
---@param collection integer The collection id.
---@return boolean exists Whether the collection exists.
function Databinding.HasVirtualCollection(collection)
    return Util.IsTrue(VirtualCollectionExists(collection))
end

--- Sets how many rows a virtual collection has in total.
---
--- Native: `_VIRTUAL_COLLECTION_SET_SIZE` (0x9DCE9B01A93B58BC).
--- The UI then asks for windows of rows with PAGED_COLLECTION_REQUEST.
---@param collection integer The collection id.
---@param size integer The total row count.
function Databinding.SetVirtualCollectionSize(collection, size)
    VirtualCollectionSetSize(collection, size)
end

--- Sets the row a virtual collection loads around and focuses.
---
--- Native: `_VIRTUAL_COLLECTION_SET_INTEREST_INDEX` (0x49A8447533308BCF).
--- Use it instead of writing ItemListEntryIndex once the collection exists.
---@param collection integer The collection id.
---@param index integer The 0-based row index.
function Databinding.SetVirtualCollectionInterestIndex(collection, index)
    VirtualCollectionSetInterestIndex(collection, index)
end

--- Gives a virtual collection one row of the window the UI asked for.
---
--- Native: `_VIRTUAL_COLLECTION_ITEM_ADD` (0x6DCBF187221CF73D).
--- The row's container must exist and be filled. Only add rows the last
--- PAGED_COLLECTION_REQUEST asked for.
---@param collection integer The collection id.
---@param index integer The 0-based row index.
---@param template string|integer The row template's name or hash, a string is
--- hashed.
---@param row integer The row container's entry id.
function Databinding.AddVirtualCollectionItem(collection, index, template, row)
    VirtualCollectionItemAdd(collection, index, Util.ToHash(template), row)
end

--- Throws away all rows of a virtual collection.
---
--- Native: `_VIRTUAL_COLLECTION_RESET` (0x09D95666ED2B5F60).
--- The UI answers with PAGED_COLLECTION_RESET and asks for windows again. Guard it
--- with HasVirtualCollection.
---@param collection integer The collection id.
function Databinding.ResetVirtualCollection(collection)
    VirtualCollectionReset(collection)
end
