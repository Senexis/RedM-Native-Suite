-- The databinding tree
-- We keep containers by dotted path ("GenericShop.Scene.price_details"), so any
-- field can be written again later
-- Each field remembers what was last written, so writing it again costs nothing
-- A UI can rewrite whole panels, and only the changes reach the game
--
-- How the game's databinding behaves:
-- - We clear lists right after adding them, even the first time
--   The tree outlives a resource restart, and adding a list that already exists
--   returns it with its old items
-- - A list the UI shows is never removed, only cleared
-- - Text (label key) fields need one key per text, as re-adding one won't repaint
-- - A field path needs a container and a field ("Root.field"): a top-level name
--   raises an error, as Bind.Read and Bind.Write split it into a parent first

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local Databinding <const> = NativeLib.Natives.Databinding

---@class NativeLibBind
---@field containers table<string, integer> The handle of each container, by path.
---@field lists table<string, integer> The handle of each UI item list, by path.
---@field fields table<string, any> What was last written to each field, by path.
---@field fieldKinds table<string, string> The kind each field was last written as,
--- by path.
---@field arrays table<string, integer> The handle of each primitive array made by
--- Bind.SetArray, by path.
---@field arrayKeys table<string, string> What each of those arrays holds, as one
--- key, by path.
---@field dicts table The texture dictionaries asked for (requested) and still
--- loading (pending).
local Bind = {
    containers = {},
    lists = {},
    fields = {},
    fieldKinds = {},
    arrays = {},
    arrayKeys = {},
    dicts = { requested = {}, pending = {} },
}
NativeLib.Bind = Bind

-- Dictionaries made while the game runs rather than streamed, which are always
-- there while the UI that makes them runs; Bind.AddRuntimeDict adds more
local RUNTIME_DICTS <const> = { SwatchTxd = true }

--- Marks a dictionary as made while the game runs, so it counts as there and
--- loaded.
---@param dict string The dictionary's name.
function Bind.AddRuntimeDict(dict)
    RUNTIME_DICTS[dict] = true
end

--- Checks whether a databinding handle points at an entry that still exists.
---@param handle integer? The handle.
---@return boolean
local function isValid(handle)
    return handle ~= nil and handle ~= 0 and Databinding.IsEntryValid(handle)
end

Bind.IsValid = isValid

--- Splits a dotted path into its parent path and last name.
---@param path string The dotted path.
---@return string? parent Nil for a top-level path.
---@return string leaf The last name.
local function splitPath(path)
    local parent, leaf = path:match("^(.*)%.([^%.]+)$")
    return parent, leaf or path
end

-- Paths that are UI item lists rather than plain containers, as Bind.MarkList
-- marks them
local LIST_PATHS <const> = {}

--- Gets the handle of the container at a path, adding it and its parents when
--- needed.
---@param path string The container's dotted path.
---@return integer handle
function Bind.GetContainer(path)
    local handle = Bind.containers[path] or Bind.lists[path]
    if isValid(handle) then return handle end

    local parent, leaf = splitPath(path)
    if not parent and LIST_PATHS[path] then
        handle = Databinding.AddUiItemListFromPath("", path)
        Bind.lists[path] = handle
        return handle
    elseif not parent then
        handle = Databinding.AddDataContainerFromPath("", path)
    elseif LIST_PATHS[path] then
        handle = Databinding.AddUiItemList(Bind.GetContainer(parent), leaf)
        Bind.lists[path] = handle
        return handle
    else
        handle = Databinding.AddDataContainer(Bind.GetContainer(parent), leaf)
    end

    Bind.containers[path] = handle
    return handle
end

--- Adds a container under a parent whose handle the caller just got, with no
--- checks.
---@param parent integer The parent's handle.
---@param path string The new container's dotted path.
---@param name string Its name in the parent.
---@return integer handle
function Bind.AddContainer(parent, path, name)
    local handle = Databinding.AddDataContainer(parent, name)
    Bind.containers[path] = handle
    return handle
end

--- Forgets everything cached under a path (its entries are gone or about to be).
---@param prefix string The dotted path.
---@param includeSelf boolean Whether to forget the path itself too.
local function forgetPath(prefix, includeSelf)
    local dotted = prefix .. "."
    for _, cache in ipairs({
        Bind.containers,
        Bind.lists,
        Bind.fields,
        Bind.fieldKinds,
        Bind.arrays,
        Bind.arrayKeys,
    }) do
        for path in pairs(cache) do
            if (includeSelf and path == prefix) or path:find(dotted, 1, true) == 1 then
                cache[path] = nil
            end
        end
    end
end

--- Clears a UI item list (adding it first if needed) and returns its handle.
---@param path string The list's dotted path.
---@return integer handle
function Bind.ClearList(path)
    local handle = Bind.lists[path]
    if not isValid(handle) then
        handle = Bind.GetContainer(path)
    end

    Databinding.ClearBindingArray(handle)
    forgetPath(path, false)
    return handle
end

--- Marks a path as a UI item list, so Bind.GetContainer and Bind.ClearList add it
--- as one. A top-level path becomes a root list
--- (_DATABINDING_ADD_UI_ITEM_LIST_FROM_PATH), as the map's MapFocus is.
---@param path string The list's dotted path.
function Bind.MarkList(path)
    LIST_PATHS[path] = true
end

--- Inserts an entry container (made with Bind.GetContainer) into a list, under a
--- row template. A template given as a number goes through the hash alias insert,
--- a name through the string alias insert.
---@param listPath string The list's dotted path.
---@param entryPath string The entry container's dotted path.
---@param template string|integer The row template's name, or its hash.
---@param index integer? The 0-based position. At the end by default.
function Bind.Insert(listPath, entryPath, template, index)
    local list = Bind.GetContainer(listPath)
    local row = Bind.GetContainer(entryPath)
    if type(template) == "number" then
        Databinding.InsertUiItemToListFromContextHashAlias(list, index or -1, template, row)
    else
        Databinding.InsertUiItemToListFromContextStringAlias(list, index or -1, template, row)
    end
end

--- Removes a container and everything under it.
---@param path string The container's dotted path.
function Bind.Remove(path)
    local handle = Bind.containers[path] or Bind.lists[path]
    if isValid(handle) then
        Databinding.RemoveDataEntry(handle)
    end

    forgetPath(path, true)
end

--- Unlists an entry container from a list, so the list no longer shows its row.
---
--- The container stays: Bind.Remove removes it. Nothing happens when either is
--- not there. A path that holds no list gives false.
---@param listPath string The list's dotted path.
---@param entryPath string The entry container's dotted path.
---@return boolean unlisted Whether the entry was unlisted.
function Bind.Unlist(listPath, entryPath)
    local list = Bind.lists[listPath]
    local row = Bind.containers[entryPath] or Bind.lists[entryPath]
    if not isValid(list) or not isValid(row) then return false end

    Databinding.RemoveBindingArrayItemByDataContextId(list, row)
    return true
end

--- Forgets every cached container, list, array and field.
function Bind.ForgetAll()
    Bind.containers = {}
    Bind.lists = {}
    Bind.fields = {}
    Bind.fieldKinds = {}
    Bind.arrays = {}
    Bind.arrayKeys = {}
end

-- ===================================================================
-- Fields
-- ===================================================================

-- The native that adds a field of each kind
-- A label field takes its label key as a string, which the native hashes, or 0
local FIELD_ADDERS <const> = {
    label = Databinding.AddDataHash,
    hash = Databinding.AddDataHash,
    raw = Databinding.AddDataString,
    bool = Databinding.AddDataBool,
    int = Databinding.AddDataInt,
    float = Databinding.AddDataFloat,
}

--- Writes a hash or label field in place: a string is hashed by the layer, a
--- number goes as a whole number.
---@param entry integer The field's entry id.
---@param value string|number The field's value, as coerce gives it.
local function writeHash(entry, value)
    if type(value) ~= "string" then
        value = math.tointeger(value) or 0
    end
    Databinding.WriteDataHash(entry, value)
end

-- The natives that write a field's entry in place, by the field's kind
local FIELD_WRITERS <const> = {
    label = writeHash,
    hash = writeHash,
    raw = Databinding.WriteDataString,
    bool = Databinding.WriteDataBool,
    int = Databinding.WriteDataInt,
    float = Databinding.WriteDataFloat,
}

--- Converts a value to what a field of a kind takes. Labels and hashes read nil,
--- false and "" as 0.
---@param kind string The field's kind: "label", "hash", "raw", "bool", "int" or
--- "float".
---@param value any The value to convert.
---@return any value
local function coerce(kind, value)
    if kind == "bool" then return value == true end
    if kind == "int" then return math.floor((tonumber(value) or 0) + 0.5) end
    if kind == "float" then return (tonumber(value) or 0) + 0.0 end
    if kind == "raw" then return value == nil and "" or tostring(value) end
    if value == nil or value == false or value == "" then return 0 end
    return value
end

--- Writes one field even when its value is unchanged. Used for fields the UI
--- also writes itself, such as the focused row's index.
---@param path string The field's dotted path.
---@param kind string The field's kind: "label", "hash", "raw", "bool", "int" or
--- "float".
---@param value any The value to write.
function Bind.ForceSet(path, kind, value)
    Bind.fields[path] = nil
    Bind.fieldKinds[path] = nil
    Bind.Set(path, kind, value)
end

--- Writes one field. Writing what is already there does nothing.
---@param path string The field's dotted path.
---@param kind string The field's kind: "label", "hash", "raw", "bool", "int" or
--- "float".
---@param value any The value to write.
function Bind.Set(path, kind, value)
    Bind.SetIn(path, nil, kind, value)
end

--- Writes one field whose container is known, as Bind.Set does. Writing what is
--- already there does nothing.
---@param path string The field's dotted path.
---@param handle integer? The container's handle, when the caller holds a valid
--- one.
---@param kind string The field's kind: "label", "hash", "raw", "bool", "int" or
--- "float".
---@param value any The value to write.
---@param parent string? The container's path; split from path when nil.
---@param leaf string? The field's name; split from path when nil.
function Bind.SetIn(path, handle, kind, value, parent, leaf)
    value = coerce(kind, value)
    if Bind.fieldKinds[path] == kind and Bind.fields[path] == value then return end

    if not handle then
        if not leaf then
            parent, leaf = splitPath(path)
        end

        handle = Bind.GetContainer(parent)
    end

    local ok, reason = pcall(FIELD_ADDERS[kind], handle, leaf, value)
    if not ok then
        error(("adding the %s field '%s' failed: %s"):format(kind, path, tostring(reason)), 0)
    end

    Bind.fields[path] = value
    Bind.fieldKinds[path] = kind
end

--- Writes an int with Write only, never Add. The palette strip's index must be
--- written this way on left/right, or the highlight stops moving.
---@param path string The field's dotted path.
---@param value number The value to write, rounded down.
function Bind.WriteInt(path, value)
    local parent, leaf = splitPath(path)
    value = math.floor(value)
    Databinding.WriteDataIntFromParent(Bind.GetContainer(parent), leaf, value)
    Bind.fields[path] = value
    Bind.fieldKinds[path] = "int"
end

--- Writes a bool with Write only, never Add.
---@param path string The field's dotted path.
---@param value any The value to write. True only when exactly true.
function Bind.WriteBool(path, value)
    local parent, leaf = splitPath(path)
    Databinding.WriteDataBoolFromParent(Bind.GetContainer(parent), leaf, value == true)
    Bind.fields[path] = value == true
    Bind.fieldKinds[path] = "bool"
end

--- Writes a float with Write only, never Add. An integer is stored as a float and
--- nil writes 0.
---@param path string The field's dotted path.
---@param value number The value to write.
function Bind.WriteFloat(path, value)
    local parent, leaf = splitPath(path)
    value = coerce("float", value)
    Databinding.WriteDataFloatFromParent(Bind.GetContainer(parent), leaf, value)
    Bind.fields[path] = value
    Bind.fieldKinds[path] = "float"
end

--- Writes a hash with Write only, never Add.
---
--- A string is hashed, a number goes as a whole number: a fractional number
--- writes 0, and a value over 2^31 reads back as a signed number.
---@param path string The field's dotted path.
---@param value string|integer? The value to write; nil writes 0.
function Bind.WriteHash(path, value)
    local parent, leaf = splitPath(path)
    value = coerce("hash", value)
    if type(value) ~= "string" then
        value = math.tointeger(value) or 0
    end

    Databinding.WriteDataHashFromParent(Bind.GetContainer(parent), leaf, value)
    Bind.fields[path] = value
    Bind.fieldKinds[path] = "hash"
end

--- Writes a raw string with Write only, never Add. A number is stored as its
--- text.
---@param path string The field's dotted path.
---@param value any The value to write, as a string; nil writes "".
function Bind.WriteRaw(path, value)
    local parent, leaf = splitPath(path)
    value = coerce("raw", value)
    Databinding.WriteDataStringFromParent(Bind.GetContainer(parent), leaf, value)
    Bind.fields[path] = value
    Bind.fieldKinds[path] = "raw"
end

--- Writes a game text label into a string field as a var string, the way the game's
--- scripts do, with Write only, never Add.
---@param path string The field's dotted path.
---@param key string The label's key.
function Bind.WriteVarString(path, key)
    if Bind.fieldKinds[path] == "varString" and Bind.fields[path] == key then return end

    local parent, leaf = splitPath(path)
    Databinding.WriteVarStringFromParent(Bind.GetContainer(parent), leaf, Text.CreateLabelVarString(key))
    Bind.fields[path] = key
    Bind.fieldKinds[path] = "varString"
end

--- Reads an int field back from the game.
---@param path string The field's dotted path.
---@return integer value
function Bind.ReadInt(path)
    local parent, leaf = splitPath(path)
    return Databinding.ReadDataIntFromParent(Bind.GetContainer(parent), leaf)
end

--- Reads a bool field back from the game, as the UI writes Hovered.
---@param path string The field's dotted path.
---@return boolean value
function Bind.ReadBool(path)
    local parent, leaf = splitPath(path)
    return Databinding.ReadDataBoolFromParent(Bind.GetContainer(parent), leaf)
end

--- Reads a hash field back from the game.
---@param path string The field's dotted path.
---@return integer value The hash, which may be negative.
function Bind.ReadHash(path)
    local parent, leaf = splitPath(path)
    return Databinding.ReadDataHashFromParent(Bind.GetContainer(parent), leaf)
end

--- Reads a raw string field back from the game. The text is the engine's own and
--- valid only briefly, so use it at once.
---@param path string The field's dotted path.
---@return string value
function Bind.ReadRaw(path)
    local parent, leaf = splitPath(path)
    return Databinding.ReadDataStringFromParent(Bind.GetContainer(parent), leaf)
end

-- ===================================================================
-- Arrays
-- ===================================================================

-- The natives that add an array of each kind and append to it. Label and hash
-- arrays are hash arrays
local ARRAY_NATIVES <const> = {
    label = { add = Databinding.AddHashArray, append = Databinding.AddHashArrayItem },
    hash = { add = Databinding.AddHashArray, append = Databinding.AddHashArrayItem },
    int = { add = Databinding.AddIntArray, append = Databinding.AddIntArrayItem },
    raw = { add = Databinding.AddStringArray, append = Databinding.AddStringArrayItem },
}

--- Converts one value of an array to what its kind appends.
---@param kind string "label", "hash", "int" or "raw".
---@param value any The value.
---@return string|integer converted
local function coerceArrayValue(kind, value)
    if kind == "label" then return Util.ToHash(Bind.GetLabel(value)) end
    if kind == "hash" then return Util.ToHash(value) end
    if kind == "int" then return coerce("int", value) end
    return coerce("raw", value)
end

--- Fills a primitive array field with values, adding the array under its parent
--- container once.
---
--- "label" takes texts and turns them into label hashes (Bind.GetLabel), "hash"
--- takes names or hashes, "int" takes numbers and rounds them to the nearest whole
--- number, and "raw" takes strings (**unverified**; a string array showed nothing
--- on the lobby's stepper). Setting the values it already holds does nothing;
--- otherwise the array is cleared and each value appended at the end.
---@param path string The array's dotted path.
---@param kind string "label", "hash", "int" or "raw".
---@param values table The values, in order.
function Bind.SetArray(path, kind, values)
    local natives = ARRAY_NATIVES[kind]
    if not natives then
        error(("unknown array kind '%s' for '%s'"):format(tostring(kind), path), 0)
    end

    local handle = Bind.arrays[path]
    if not isValid(handle) then
        local parent, leaf = splitPath(path)
        handle = natives.add(Bind.GetContainer(parent), leaf)
        Bind.arrays[path] = handle
        Bind.arrayKeys[path] = nil
    end

    local converted = {}
    for index, value in ipairs(values) do
        converted[index] = coerceArrayValue(kind, value)
    end

    local key = kind .. ":" .. table.concat(converted, ",")
    if Bind.arrayKeys[path] == key then return end

    Databinding.ClearArray(handle)
    for _, value in ipairs(converted) do
        natives.append(handle, value, -1)
    end

    Bind.arrayKeys[path] = key
end

--- Gets how many items an array made by Bind.SetArray, or a list, holds.
---
--- 0 when the path holds neither.
---@param path string The array's or list's dotted path.
---@return integer count
function Bind.GetArrayCount(path)
    local handle = Bind.arrays[path] or Bind.lists[path]
    if not isValid(handle) then return 0 end

    return Databinding.GetArrayCount(handle)
end

-- ===================================================================
-- Label Keys
-- ===================================================================

-- The label key we made for each text, and how many we have made
local labelKeys = {}
local labelCount = 0

--- Gets the label key for a text: the game key for a game text
--- (NativeLib.Text.GetGameText), otherwise one key per distinct text, made with
--- AddTextEntry.
---@param text any The text, as a string, number, game text or translated text.
---@return string|integer key 0 for nil or false.
function Bind.GetLabel(text)
    if text == nil or text == false then return 0 end

    local game = Text.GetGameTextKey(text)
    if game then return game end

    text = Text.ToString(text)
    local key = labelKeys[text]
    if not key then
        labelCount = labelCount + 1
        key = ("%s_%05d"):format(NativeLib.names.labelPrefix, labelCount)
        labelKeys[text] = key
        AddTextEntry(key, text)
    end

    return key
end

-- ===================================================================
-- Writer
-- ===================================================================

-- Field writes relative to one container, used by the declarative field maps

---@class Writer
---@field base string The dotted path of the writer's container.
local Writer = {}
Writer.__index = Writer

--- Checks whether a texture dictionary exists in the game's files or a resource's
--- stream, so it can load at all.
---@param dict string The texture dictionary's name.
---@return boolean
function Bind.DoesDictExist(dict)
    return RUNTIME_DICTS[dict] == true or Util.IsTrue(DoesStreamedTxdExist(dict))
end

--- Checks whether a texture dictionary is loaded, requesting it when not. A
--- dictionary that does not exist is never ready and never requested.
---@param dict string The texture dictionary's name.
---@return boolean
function Bind.IsDictReady(dict)
    if RUNTIME_DICTS[dict] then return true end
    if not Bind.DoesDictExist(dict) then return false end

    if Util.IsTrue(HasStreamedTxdLoaded(dict)) then
        Bind.dicts.pending[dict] = nil
        return true
    end

    if not Bind.dicts.pending[dict] then
        RequestStreamedTxd(dict, false)
    end

    Bind.dicts.requested[dict] = true
    Bind.dicts.pending[dict] = true
    return false
end

--- Checks whether a dictionary an image waited for has loaded since the last call.
---@return boolean
function Bind.HasDictLoaded()
    local anyLoaded = false
    for dict in pairs(Bind.dicts.pending) do
        if Util.IsTrue(HasStreamedTxdLoaded(dict)) then
            Bind.dicts.pending[dict] = nil
            anyLoaded = true
        end
    end

    return anyLoaded
end

--- Waits until every existing dictionary of a set has loaded, or until timeout
--- ms pass. Only a thread can wait.
---@param dicts table<string, true> The dictionaries' names, as keys.
---@param timeout integer How long to wait at most, in ms.
---@return string[] missing The dictionaries that did not load in time.
function Bind.WaitForDicts(dicts, timeout)
    local waiting = {}
    for dict in pairs(dicts) do
        if Bind.DoesDictExist(dict) then
            waiting[#waiting + 1] = dict
        end
    end

    local missing = {}
    if Util.WaitFor(function()
        for _, dict in ipairs(waiting) do
            if not Bind.IsDictReady(dict) then return false end
        end

        return true
    end, timeout) then
        return missing
    end

    for _, dict in ipairs(waiting) do
        if not Bind.IsDictReady(dict) then
            missing[#missing + 1] = dict
        end
    end

    return missing
end

--- Reads an image: { dict, texture, color? } or { dict = ..., texture = ..., color
--- = ... }.
---@param value any The value to read.
---@return string? dict The texture dictionary's name; nil when the value is no
--- image.
---@return string? texture The texture's name.
---@return string? color The color's name, when it has one.
function Bind.ReadImage(value)
    if type(value) ~= "table" then return nil end

    local dict = value.dict or value[1]
    local texture = value.texture or value[2]
    if type(dict) ~= "string" or type(texture) ~= "string" then return nil end
    return dict, texture, value.color or value[3]
end

--- Asks for the dictionaries of every image in a value, looking through nested
--- tables.
---@param value any A UI's values, or part of them.
---@param dicts table<string, true>? Collects the dictionaries asked for.
---@param depth integer? How deep to look; 4 by default.
---@param skip table<string, true>? Keys whose tables hold no images, so they
--- aren't looked through.
function Bind.RequestImages(value, dicts, depth, skip)
    depth = depth or 4
    if type(value) ~= "table" or depth < 0 then return end

    local dict = Bind.ReadImage(value)
    if dict then
        Bind.IsDictReady(dict)
        if dicts then
            dicts[dict] = true
        end

        return
    end

    if Text.IsTextValue(value) then return end

    for key, child in pairs(value) do
        if type(child) == "table" and not (skip and skip[key]) then
            Bind.RequestImages(child, dicts, depth - 1, skip)
        end
    end
end

--- Creates a writer for the container at a path.
---@param base string The container's dotted path.
---@param atOnce boolean? No Wait runs between writes, so the container is looked
--- up once.
---@param fresh integer? A just-made container's handle; writes skip the cache.
---@return table writer
function Bind.CreateWriter(base, atOnce, fresh)
    return setmetatable({
        base = base,
        atOnce = atOnce == true or fresh ~= nil,
        fresh = fresh ~= nil,
        handle = fresh,
    }, Writer)
end

--- Creates a writer for a row container the UI keeps. Each field is added once
--- and written in place after, as the game's scripts do.
---@param handle integer The container's handle.
---@param entries table The field entries added so far, by name; dropped with the
--- container, as its handle can be reused.
---@return table writer
function Bind.CreateRowWriter(handle, entries)
    return setmetatable({
        base = "",
        atOnce = true,
        fresh = true,
        handle = handle,
        entries = entries,
    }, Writer)
end

-- The paths made from a container's path and a field's name, so writing a field
-- again makes no string; emptied once it holds PATH_CACHE_SIZE paths, as list rows
-- bring new containers
local PATH_CACHE_SIZE <const> = 4000
local paths = {}
local pathCount = 0

--- Gets the path of a field in a container.
---@param base string The container's dotted path.
---@param field string The field's name.
---@return string path
local function getPath(base, field)
    local byField = paths[base]
    if not byField then
        if pathCount >= PATH_CACHE_SIZE then
            paths = {}
            pathCount = 0
        end

        byField = {}
        paths[base] = byField
    end

    local path = byField[field]
    if not path then
        path = base .. "." .. field
        byField[field] = path
        pathCount = pathCount + 1
    end

    return path
end

--- Writes one field of the writer's container.
---@param field string The field's name.
---@param kind string The field's kind: "label", "hash", "raw", "bool", "int" or
--- "float".
---@param value any The value to write.
function Writer:Set(field, kind, value)
    local handle = nil
    if self.atOnce then
        handle = self.handle
        if not handle then
            handle = Bind.GetContainer(self.base)
            self.handle = handle
        end
    end

    if self.entries then
        value = coerce(kind, value)
        local entry = self.entries[field]
        if entry and entry.kind == kind and isValid(entry.handle) then
            FIELD_WRITERS[kind](entry.handle, value)
        else
            local ok, added = pcall(FIELD_ADDERS[kind], handle, field, value)
            if not ok then
                error(("adding the %s field '%s' failed: %s"):format(kind, field, tostring(added)), 0)
            end

            self.entries[field] = { kind = kind, handle = added }
        end

        return
    end

    if self.fresh then
        FIELD_ADDERS[kind](handle, field, coerce(kind, value))
        return
    end

    Bind.SetIn(getPath(self.base, field), handle, kind, value, self.base, field)
end

--- Gets the full path of a field under the writer's container.
---@param field string The field's name.
---@return string path
function Writer:GetPath(field)
    return getPath(self.base, field)
end

--- Writes a raw string field.
---@param field string The field's name.
---@param value any The value, written as a string.
function Writer:WriteRaw(field, value)
    self:Set(field, "raw", value)
end

--- Writes a bool field. Anything but true writes false.
---@param field string The field's name.
---@param value any The value.
function Writer:WriteBool(field, value)
    self:Set(field, "bool", value == true)
end

--- Writes an int field. Nil writes 0.
---@param field string The field's name.
---@param value number? The value.
function Writer:WriteInt(field, value)
    self:Set(field, "int", value or 0)
end

--- Writes a float field. Nil writes 0.
---@param field string The field's name.
---@param value number? The value.
function Writer:WriteFloat(field, value)
    self:Set(field, "float", value or 0)
end

--- Writes a hash field, as a string the native hashes or a number. Nil writes 0.
---@param field string The field's name.
---@param value string|integer? The value.
function Writer:WriteHash(field, value)
    self:Set(field, "hash", value or 0)
end

--- Writes a text as a label key field.
---@param field string The field's name.
---@param text any The text, as a string, number or game text.
function Writer:WriteLabel(field, text)
    self:Set(field, "label", Bind.GetLabel(text))
end

--- Writes an image as three fields: visible flag, dictionary and texture
--- (optionally a color field). Any of the field names may be nil when the template
--- has no such field.
---@param visibleField string? The visible flag's field name.
---@param dictField string? The dictionary's field name.
---@param textureField string? The texture's field name.
---@param image any An image, as Bind.ReadImage reads it.
---@param colorField string? The color's field name.
function Writer:WriteImage(visibleField, dictField, textureField, image, colorField)
    local dict, texture, color = Bind.ReadImage(image)

    -- A dictionary that does not exist never loads, so the image stays blank
    if dict and not Bind.DoesDictExist(dict) then
        Util.Warn(("Texture dictionary '%s' does not exist, so the image '%s' stays blank."):format(dict, tostring(texture)))
    end

    -- The UI never draws an image written before its dictionary has loaded
    if dict and not Bind.IsDictReady(dict) then
        dict = nil
        if textureField then
            self:WriteHash(textureField, 0)
        end
    end

    if visibleField then
        self:WriteBool(visibleField, dict ~= nil)
    end

    if dict then
        if dictField then
            self:WriteHash(dictField, dict)
        end

        if textureField then
            self:WriteHash(textureField, texture)
        end

        if colorField then
            self:WriteHash(colorField, color or "COLOR_WHITE")
        end
    end
end

--- Creates a writer for a child container.
---@param name string The child container's name.
---@return table writer
function Writer:GetChild(name)
    return Bind.CreateWriter(self:GetPath(name))
end
