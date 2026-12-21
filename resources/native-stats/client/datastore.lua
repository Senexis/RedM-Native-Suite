-- Helpers render.lua and completion.lua share for writing into the game's
-- datastore: a text as the screen reads it, and a list that is cleared and filled
-- again only when its shape changes

local Text <const> = NativeLib.Text
local Bind <const> = NativeLib.Bind

---@class Datastore
local Datastore = {}
NativeStats.Datastore = Datastore

--- Reads a text as it shows: "" for nil.
---@param value any
---@return string
function Datastore.ToRaw(value)
    if value == nil or value == false then return "" end
    return Text.ToString(value)
end

--- Clears a list and fills it again when the shape it is filled in changed.
---@param shapes table<string, string> The shape each list was last filled in, by
--- list path; the list's new shape is written into it.
---@param list string The list's path.
---@param shape string The template of each entry, in order.
---@param fill fun() Inserts every entry.
function Datastore.FillList(shapes, list, shape, fill)
    if shapes[list] == shape and Bind.IsValid(Bind.lists[list]) then return end

    Bind.ClearList(list)
    fill()
    shapes[list] = shape
end
