-- The databinding tree the UI reads: containers, lists, arrays and fields, with
-- the natives that build, write and read it

local Coverage = require("support.coverage")
local Hashes = require("mocks.hashes")

local Databinding = {}

--- Installs the databinding natives into the mock and shares context.entry.
---@param Mock table The mock, from require("mocks").
---@param context table The state the mock's parts share.
function Databinding.Install(Mock, context)
    local joaat = Hashes.Joaat

    local globals = context.globals
    local databinding = { entries = {}, roots = {}, names = {}, nameIds = {}, next = 100 }

    -- How many field names a field entry's number makes room for
    local FIELD_NAMES <const> = 4096
    Mock.databinding = databinding

    --- Gets an entry's datastore path; a list item reads as its list's path plus "[]".
    ---@param record table
    ---@return string
    function databinding.PathOf(record, seen)
        -- An item can sit in a list under itself; the seen set stops the climb there
        seen = seen or {}
        if seen[record] then return "ScriptDatastoreRoot.?" end
        seen[record] = true

        if record.list and databinding.entries[record.list] then
            return databinding.PathOf(databinding.entries[record.list], seen) .. "[]"
        end

        if record.parent and databinding.entries[record.parent] then
            return databinding.PathOf(databinding.entries[record.parent], seen) .. "." .. record.name
        end

        if record.name == "@root" or record.name == "" then return "ScriptDatastoreRoot" end
        return "ScriptDatastoreRoot." .. record.name
    end

    -- With --ui-paths <file>, every field path the run writes is appended to it when
    -- the run ends
    local pathsFile <const> = context.flags["ui-paths"] or Coverage.GetPathsFile()
    if pathsFile then
        databinding.paths = Coverage.RecordPaths(pathsFile)
    end

    --- Adds a databinding entry, under parent or as a root.
    ---@param parent integer? Nil for a root.
    ---@param name string
    ---@param kind string "container", "list" or "array".
    ---@return integer handle
    local function newEntry(parent, name, kind)
        databinding.next = databinding.next + 1
        local record = {
            id = databinding.next,
            name = name,
            parent = parent,
            kind = kind,
            children = {},
            fields = {},
            items = {},
            valid = true,
        }
        databinding.entries[record.id] = record

        if parent then
            databinding.entries[parent].children[name] = record.id
        end

        return record.id
    end

    --- Gets the entry behind a handle, or nil when the handle is unknown or its entry
    --- was removed.
    ---@param handle integer
    ---@return table?
    local function entry(handle)
        local record = databinding.entries[handle]
        if not record or not record.valid then return nil end
        return record
    end

    --- Gets the child entry called name under parent, added with kind when there is
    --- none.
    ---@param parent integer
    ---@param name string
    ---@param kind string "container", "list" or "array".
    ---@return integer handle
    local function child(parent, name, kind)
        local parentRecord = entry(parent)
        if not parentRecord then
            error(("databinding: invalid parent %s for '%s'"):format(tostring(parent), tostring(name)))
        end

        local id = parentRecord.children[name]
        if id and entry(id) then return id end
        return newEntry(parent, name, kind)
    end

    --- There is one root container per path: while it is valid, every call returns it.
    globals.DatabindingAddDataContainerFromPath = function(_, path)
        local id = databinding.roots[path]
        if id and entry(id) then return id end

        id = newEntry(nil, path, "container")
        databinding.roots[path] = id
        return id
    end

    --- A root list, one per path as a root container is.
    globals.DatabindingAddUiItemListFromPath = function(_, path)
        local id = databinding.roots[path]
        if id and entry(id) then return id end

        id = newEntry(nil, path, "list")
        databinding.roots[path] = id
        return id
    end

    globals.DatabindingAddDataContainer = function(parent, name)
        return child(parent, name, "container")
    end

    globals.DatabindingAddUiItemList = function(parent, name)
        return child(parent, name, "list")
    end

    --- Sets a field of an entry, counting every write in Mock.writes.
    ---@param parent integer
    ---@param name string
    ---@param kind string "hash", "string", "bool", "int" or "float".
    ---@param value any
    ---@return integer parent
    local function setField(parent, name, kind, value)
        local parentRecord = entry(parent)
        if not parentRecord then
            error(("databinding: invalid parent for field '%s'"):format(name))
        end

        parentRecord.fields[name] = { kind = kind, value = value }
        Mock.writes = (Mock.writes or 0) + 1
        if databinding.paths then
            databinding.paths[databinding.PathOf(parentRecord) .. "." .. name] = kind
        end

        return parent
    end

    --- Adds a field to an entry, counting every add in Mock.adds by the field's name.
    ---@param parent integer
    ---@param name string
    ---@param kind string "hash", "string", "bool", "int" or "float".
    ---@param value any
    ---@return integer field The field's entry for the write natives: a negative
    --- number from the container and the name, so an add allocates no table.
    local function addField(parent, name, kind, value)
        setField(parent, name, kind, value)
        Mock.adds = Mock.adds or {}
        Mock.adds[name] = (Mock.adds[name] or 0) + 1

        local nameId = databinding.nameIds[name]
        if not nameId then
            databinding.names[#databinding.names + 1] = name
            nameId = #databinding.names
            databinding.nameIds[name] = nameId
        end

        return -(parent * FIELD_NAMES + nameId)
    end

    --- Gets the container and name of a field entry addField gave.
    ---@param handle any
    ---@return integer? parent
    ---@return string? name
    local function readFieldEntry(handle)
        if math.type(handle) ~= "integer" or handle >= 0 then return nil, nil end
        return -handle // FIELD_NAMES, databinding.names[-handle % FIELD_NAMES]
    end

    -- The container that holds the fields added at the datastore's root, which
    -- Mock.get reads as "@root.<field>"
    local ROOT_FIELDS <const> = "@root"

    --- A string field at the datastore's root, as the generic MP HUD reads
    --- capitaleHudValue; its entry takes the write natives as any field's does.
    globals.DatabindingAddDataStringFromPath = function(_, name, value)
        return addField(globals.DatabindingAddDataContainerFromPath("", ROOT_FIELDS), name, "string", value)
    end

    --- A bool field at the datastore's root, as the pause menu's flags; raises an
    --- error for a value that is not a boolean, so tests catch it.
    globals.DatabindingAddDataBoolFromPath = function(_, name, value)
        if type(value) ~= "boolean" then
            error("bool field '" .. name .. "' got " .. type(value))
        end

        return addField(globals.DatabindingAddDataContainerFromPath("", ROOT_FIELDS), name, "bool", value)
    end

    --- Writes a field through its own entry, as the _DATABINDING_WRITE_DATA_* natives
    --- do; raises an error for an entry that is no field or whose container is gone.
    ---@param handle integer The field's entry.
    ---@param value any
    function Mock.WriteFieldEntry(handle, value)
        local parent, name = readFieldEntry(handle)
        local record = parent and entry(parent)
        local field = record and record.fields[name]
        if not field then
            error("databinding: write to an invalid field entry " .. tostring(handle))
        end

        setField(parent, name, field.kind, value)
    end

    --- A string value is stored as its hash.
    globals.DatabindingAddDataHash = function(parent, name, value)
        if type(value) == "string" then
            value = joaat(value)
        end

        return addField(parent, name, "hash", value)
    end

    globals.DatabindingAddDataString = function(parent, name, value)
        return addField(parent, name, "string", value)
    end

    --- Raises an error for a value that is not a boolean, so tests catch it.
    globals.DatabindingAddDataBool = function(parent, name, value)
        if type(value) ~= "boolean" then
            error("bool field '" .. name .. "' got " .. type(value))
        end

        return addField(parent, name, "bool", value)
    end

    --- Raises an error for a value that is not an integer (a float included), so tests
    --- catch it.
    globals.DatabindingAddDataInt = function(parent, name, value)
        if math.type(value) ~= "integer" then
            error("int field '" .. name .. "' got " .. tostring(value))
        end

        return addField(parent, name, "int", value)
    end

    globals.DatabindingAddDataFloat = function(parent, name, value)
        return addField(parent, name, "float", value)
    end

    globals.DatabindingWriteDataIntFromParent = function(parent, name, value)
        return setField(parent, name, "int", value)
    end

    globals.DatabindingWriteDataBoolFromParent = function(parent, name, value)
        return setField(parent, name, "bool", value)
    end

    --- A missing entry or field reads as 0.
    globals.DatabindingReadDataIntFromParent = function(parent, name)
        local record = entry(parent)
        local field = record and record.fields[name]
        return field and field.value or 0
    end

    globals.DatabindingIsEntryValid = function(handle)
        local parent, name = readFieldEntry(handle)
        if parent then return entry(parent) and entry(parent).fields[name] and 1 or 0 end
        return entry(handle) and 1 or 0
    end

    globals.DatabindingClearBindingArray = function(listHandle)
        local record = entry(listHandle)
        if not record or record.kind ~= "list" then
            error("clear: not a list")
        end

        record.items = {}
    end

    --- Appends an entry to a list; raises an error when either handle is not valid.
    ---@param listHandle integer
    ---@param template any The template's name or hash.
    ---@param itemHandle integer
    local function insertItem(listHandle, template, itemHandle)
        local record = entry(listHandle)
        if not record or record.kind ~= "list" then
            error("insert: not a list")
        end

        if not entry(itemHandle) then
            error("insert: invalid entry")
        end

        table.insert(record.items, { template = template, entry = itemHandle })
        entry(itemHandle).list = listHandle

        -- An item kept outside its list still fills the list's item path
        if databinding.paths then
            databinding.paths[databinding.PathOf(record) .. "[]"] = "item"
        end
    end

    globals.DatabindingInsertUiItemToListFromContextStringAlias = function(listHandle, _, template, itemHandle)
        insertItem(listHandle, template, itemHandle)
    end

    --- The hash alias twin: the template is a hash, kept as given.
    globals.DatabindingInsertUiItemToListFromContextHashAlias = function(listHandle, _, template, itemHandle)
        insertItem(listHandle, template, itemHandle)
    end

    --- The path twin (_DATABINDING_INSERT_UI_ITEM_TO_LIST_FROM_PATH_STRING_ALIAS): the
    --- row is named by its absolute path, so only the list's item path is recorded.
    context.nativeMocks[0x5740774F608E4FC8] = function(listHandle, _, _, rowPath)
        local record = entry(listHandle)
        if not record or record.kind ~= "list" then
            error("insert: not a list")
        end

        if type(rowPath) ~= "string" or not rowPath:find("^ScriptDatastoreRoot%.") then
            error("insert: the row path needs the ScriptDatastoreRoot prefix")
        end

        if databinding.paths then
            databinding.paths[databinding.PathOf(record) .. "[]"] = "item"
        end
    end

    --- Unlists the item whose entry is row; the entry itself stays valid.
    globals.DatabindingRemoveBindingArrayItemByDataContextId = function(listHandle, row)
        local record = entry(listHandle)
        if not record or record.kind ~= "list" then
            error("unlist: not a list")
        end

        for index, item in ipairs(record.items) do
            if item.entry == row then
                table.remove(record.items, index)
                break
            end
        end
    end

    --- How many items a list or an array holds.
    globals.DatabindingGetArrayCount = function(handle)
        local record = entry(handle)
        if not record then
            error("databinding: invalid entry " .. tostring(handle))
        end

        if record.kind == "array" then return #record.values end
        return #record.items
    end

    --- Marks an entry and everything under it as removed.
    ---@param id integer
    local function invalidate(id)
        local record = databinding.entries[id]
        if not record then return end

        record.valid = false
        for _, childId in pairs(record.children) do
            invalidate(childId)
        end
    end

    --- Removes an entry and everything under it, and unlinks it from its parent or the
    --- roots.
    globals.DatabindingRemoveDataEntry = function(handle)
        local record = entry(handle)
        if not record then return end

        if record.parent and databinding.entries[record.parent] then
            databinding.entries[record.parent].children[record.name] = nil
        end

        if not record.parent then
            databinding.roots[record.name] = nil
        end

        invalidate(handle)
    end

    --- Reads a field or a child entry by dotted path, such as
    --- "GenericShop.Scene.ItemTooltip".
    ---@param path string
    ---@return any value The field's value, the child entry, or nil when nothing is
    --- there.
    function Mock.get(path)
        local parts = {}
        for part in path:gmatch("[^%.]+") do
            parts[#parts + 1] = part
        end

        local id = databinding.roots[parts[1]]
        if not id or not entry(id) then return nil end
        if #parts == 1 then return entry(id) end

        for index = 2, #parts - 1 do
            id = entry(id).children[parts[index]]
            if not id or not entry(id) then return nil end
        end

        local record = entry(id)
        local field = record.fields[parts[#parts]]
        if field then return field.value end

        local childId = record.children[parts[#parts]]
        if childId then return entry(childId) end
    end

    --- Sets a field by dotted path, as the UI does (Hovered under the mouse).
    ---@param path string
    ---@param value any
    function Mock.set(path, value)
        local parent, name = path:match("^(.*)%.([^%.]+)$")
        local record = Mock.get(parent)
        assert(type(record) == "table" and record.fields, "no entry at " .. parent)
        record.fields[name] = { kind = type(value), value = value }
    end

    --- Gets the array entry behind a handle; raises an error for any other handle.
    ---@param handle integer
    ---@return table record
    local function arrayEntry(handle)
        local record = entry(handle)
        if not record or record.kind ~= "array" then
            error("databinding: not an array " .. tostring(handle))
        end

        return record
    end

    --- Makes the native that adds an array of kind under a parent: one array per
    --- name while it is valid, holding its values in order in record.values.
    ---@param kind string "hash", "string" or "int".
    ---@return function native
    local function addArray(kind)
        return function(parent, name)
            local id = child(parent, name, "array")
            local record = entry(id)
            record.arrayKind = kind
            record.values = record.values or {}
            if databinding.paths then
                databinding.paths[databinding.PathOf(record)] = kind .. "Array"
            end

            return id
        end
    end

    --- Appends a value to an array; the game's index argument is always -1 (the end).
    ---@param handle integer
    ---@param value any
    local function insertIntoArray(handle, value)
        local record = arrayEntry(handle)
        record.values[#record.values + 1] = value
    end

    context.nativeMocks[0x52F5F08278EA5D75] = addArray("hash") -- _DATABINDING_ADD_HASH_ARRAY
    context.nativeMocks[0x1B23E0627BDBFE85] = addArray("string") -- _DATABINDING_ADD_STRING_ARRAY
    context.nativeMocks[0xD48993A61938C64D] = addArray("int") -- _0xD48993A61938C64D
    context.nativeMocks[0x7FC60C94C83C5CD7] = insertIntoArray -- inserts a hash
    context.nativeMocks[0x1919D59E60FD516E] = insertIntoArray -- inserts an int
    context.nativeMocks[0xC900CEC8A172375B] = insertIntoArray -- inserts a string

    --- Empties an array.
    context.nativeMocks[0x3BF0767CF33FCC88] = function(handle)
        arrayEntry(handle).values = {}
    end

    -- _DATABINDING_WRITE_DATA_HASH_STRING, _STRING, _BOOL, _INT and _FLOAT
    context.nativeMocks[0xACDEF586BD71B1FD] = Mock.WriteFieldEntry
    context.nativeMocks[0xE1BD342F2872AEE9] = Mock.WriteFieldEntry
    context.nativeMocks[0xAB888B4B91046770] = Mock.WriteFieldEntry
    context.nativeMocks[0x335C3F6B3766B8D9] = Mock.WriteFieldEntry
    context.nativeMocks[0xDF504BECEB15DA93] = Mock.WriteFieldEntry

    --- Writes a field by name under a container, as the write-from-parent natives do.
    ---@param kind string The field's kind, for a field the write adds.
    ---@return function native
    local function writeFromParent(kind)
        return function(parent, name, value)
            local record = entry(parent)
            local field = record and record.fields[name]
            setField(parent, name, field and field.kind or kind, value)
        end
    end

    context.nativeMocks[0x05AC9E1E02975AFB] = writeFromParent("float") -- _0x05AC9E1E02975AFB
    globals.DatabindingWriteDataHashStringFromParent = function(parent, name, value)
        if type(value) == "string" then
            value = joaat(value)
        end

        writeFromParent("hash")(parent, name, value)
    end

    globals.DatabindingWriteStringFromParent = writeFromParent("string")
    context.nativeMocks[0x4FF713B2F17A391E] = writeFromParent("string") -- DATABINDING_WRITE_STRING_FROM_PARENT

    --- Reads a hash field by name; a missing field reads as 0.
    globals.DatabindingReadDataHashStringFromParent = function(parent, name)
        local record = entry(parent)
        local field = record and record.fields[name]
        return field and field.value or 0
    end

    --- Reads a string field by name; a missing field reads as "".
    context.nativeMocks[0x6323AD277C4A2AFB] = function(parent, name) -- _DATABINDING_READ_DATA_STRING_FROM_PARENT
        local record = entry(parent)
        local field = record and record.fields[name]
        return field and field.value or ""
    end

    --- Reads a bool field of an entry, as the UI writes Hovered.
    context.nativeMocks[0xA8EDE09FE07BD77F] = function(parent, name) -- DATABINDING_READ_DATA_BOOL_FROM_PARENT
        local record = entry(parent)
        local field = record and record.fields[name]
        return field and field.value == true or false
    end

    context.entry = entry
end

return Databinding
