-- Writes what the crafting menu shows to the game's crafting UI: the
-- CraftingDatastore (the header, the filter tabs, the tip, the variant counter,
-- the ingredients page and the Effects page), its recipes list (one
-- CRAFTING_LIST_ITEM row per recipe) and the ingredient lines
-- (CRAFTING_RECIPE_LINE rows in recipes_lines)

local Bind <const> = NativeLib.Bind
local Details <const> = NativeLib.Details
local Text <const> = NativeLib.Text
local Databinding <const> = NativeLib.Natives.Databinding

---@class Render
---@field rows table[] The rows written: { path, handle, recipe } by 1-based index.
local Render = {
    rows = {},
}
NativeCrafting.Render = Render

-- The datastore and its lists
local ROOT <const> = "CraftingDatastore"
local RECIPES <const> = ROOT .. ".recipes"
local LINES <const> = ROOT .. ".recipes_lines"

-- The ingredient icons in use; the panel's Recipe header and underline show while
-- its Size is above 0 (they show when it is missing)
local INGREDIENTS <const> = ROOT .. ".ingredients"

-- The row templates, by the names the game's script inserts them under
local RECIPE_TEMPLATE <const> = "CRAFTING_LIST_ITEM"
local LINE_TEMPLATE <const> = "CRAFTING_RECIPE_LINE"
local ICON_TEMPLATE <const> = "CRAFTING_GRID_ITEM"

-- The dictionary the game's own rows name when they have no image
local DEFAULT_DICT <const> = "inventory_items"

-- The rows written so far, so each draw makes containers with new names
local rowSerial = 0

Bind.MarkList(RECIPES)
Bind.MarkList(LINES)
Bind.MarkList(INGREDIENTS)

--- Writes a field of the datastore.
---@param field string
---@param kind string
---@param value any
local function set(field, kind, value)
    Bind.Set(ROOT .. "." .. field, kind, value)
end

--- Reads an image into its dictionary and texture, as the game's rows take them.
---@param image any { dict, texture }.
---@return string dict
---@return string texture
local function readImage(image)
    local dict, texture = Bind.ReadImage(image)
    if not dict then return DEFAULT_DICT, "" end
    return dict, texture or ""
end

--- Adds the datastore with every field the crafting UI reads, empty, and its two
--- lists.
---@param title any The header's text.
function Render.Init(title)
    set("headerText", "label", Bind.GetLabel(title))
    set("filter", "label", 0)
    set("filterCount", "int", 1)
    set("filterIndex", "int", 0)
    set("tipText", "raw", "")
    set("variantVisible", "bool", false)
    set("variantText", "raw", " ")
    set("variantCount", "int", 0)
    set("variantIndex", "int", 0)
    set("ShowRpgDescription", "bool", false)
    set("ShowRpgPlayer", "bool", false)
    set("ShowRpgHorse", "bool", false)
    set("RPGDescription", "label", 0)
    set("ShowIngredients", "bool", true)
    Bind.ClearList(LINES)
    Bind.ClearList(INGREDIENTS)

    -- The four ingredient icons and the four lines, as the game's script adds them
    for index = 0, 3 do
        local icon = Bind.CreateWriter(ROOT .. ".ingredient" .. index)
        icon:WriteBool("visible", false)
        icon:WriteRaw("texture", "")
        icon:WriteRaw("textureDictionary", DEFAULT_DICT)
        icon:WriteInt("count", 0)
        icon:WriteInt("enabled", 1)
        icon:WriteBool("inUse", false)

        local line = Bind.CreateWriter(ROOT .. ".tip" .. index)
        line:WriteRaw("Text", "")
        line:WriteInt("Enabled", 0)
    end

    Bind.ClearList(RECIPES)
    Render.rows = {}
end

--- Writes the header's text.
---@param title any
function Render.Title(title)
    set("headerText", "label", Bind.GetLabel(title))
end

--- Removes the datastore, as the menu closes.
function Render.Clear()
    Bind.Remove(ROOT)
    Render.rows = {}
end

--- Writes the filter tabs: how many, the current one and its title.
---@param categories table[] { id, label }.
---@param current integer The current tab, 1-based.
function Render.Filter(categories, current)
    set("filterCount", "int", math.max(#categories, 1))
    Bind.WriteInt(ROOT .. ".filterIndex", current - 1)
    local category = categories[current]
    set("filter", "label", Bind.GetLabel(category and category.label))
end

--- Reads the tab the filter moved to; the UI writes it.
---@return integer current 1-based.
function Render.GetFilterIndex()
    return Bind.ReadInt(ROOT .. ".filterIndex") + 1
end

--- Writes one recipe row's fields.
---@param writer table A writer on the row's container.
---@param recipe table
---@param index integer The row's 1-based index.
local function fillRow(writer, recipe, index)
    local dict, texture = readImage(recipe.image)
    writer:WriteLabel("name", recipe.label)
    writer:WriteInt("iIndex", index)
    writer:WriteRaw("texture", texture)
    writer:WriteRaw("textureDictionary", dict)
    writer:WriteRaw("count", tostring(recipe.amount))
    -- The amount badge shows for more than one, unless the resource says
    local amountVisible = recipe.amountVisible
    if amountVisible == nil then
        amountVisible = recipe.amount > 1
    end

    writer:WriteBool("visible", amountVisible)
    writer:WriteInt("enabled", recipe.craftable and 1 or 0)
    writer:WriteBool("lockVisible", recipe.locked)
    writer:WriteBool("overpower", recipe.overpower)
    Details.WriteEffects(writer, recipe.effects)
end

--- Writes the recipes list again: every row anew.
---@param recipes table[] The recipes shown, in order.
function Render.Recipes(recipes)
    for _, row in ipairs(Render.rows) do
        Bind.Remove(row.path)
    end

    Bind.ClearList(RECIPES)
    Render.rows = {}
    for index, recipe in ipairs(recipes) do
        rowSerial = rowSerial + 1
        local path = ("%s.r_%d"):format(RECIPES, rowSerial)
        local handle = Bind.GetContainer(path)
        fillRow(Bind.CreateWriter(path, true, handle), recipe, index)
        Bind.Insert(RECIPES, path, RECIPE_TEMPLATE)
        Render.rows[index] = { path = path, handle = handle, recipe = recipe }
    end
end

--- Writes one row again in place, as its recipe's keys or variant changed.
---@param index integer The row's 1-based index.
function Render.UpdateRow(index)
    local row = Render.rows[index]
    if not row then return end

    fillRow(Bind.CreateWriter(row.path, true, row.handle), row.recipe, index)
end

--- Finds the row a UI event names by its container.
---@param datastore integer The row's container.
---@return integer? index The row's 1-based index.
function Render.FindRow(datastore)
    if not Bind.IsValid(datastore) then return nil end

    local index = Databinding.ReadDataIntFromParent(datastore, "iIndex")
    if Render.rows[index] then return index end
    return nil
end

--- Writes the ingredients page: the icons and the lines, or nothing.
---@param lines table[]? As Recipes.GetLines gives them; nil empties the page.
function Render.Ingredients(lines)
    lines = lines or {}
    Bind.ClearList(LINES)
    Bind.ClearList(INGREDIENTS)
    for index = 1, 4 do
        local line = lines[index]
        local icon = Bind.CreateWriter(ROOT .. ".ingredient" .. (index - 1))
        local tip = Bind.CreateWriter(ROOT .. ".tip" .. (index - 1))
        if line then
            local dict, texture = readImage(line.image)
            icon:WriteBool("visible", true)
            icon:WriteRaw("texture", texture)
            icon:WriteRaw("textureDictionary", dict)
            icon:WriteInt("count", line.have)
            icon:WriteInt("enabled", line.enough and 1 or 0)
            icon:WriteBool("inUse", true)
            tip:WriteRaw("Text", line.text)
            tip:WriteInt("Enabled", line.enough and 1 or 0)
            Bind.Insert(LINES, ROOT .. ".tip" .. (index - 1), LINE_TEMPLATE)
            Bind.Insert(INGREDIENTS, ROOT .. ".ingredient" .. (index - 1), ICON_TEMPLATE)
        else
            icon:WriteBool("visible", false)
            icon:WriteBool("inUse", false)
        end
    end
end

--- Writes the variant counter ("2 of 3"), shown for recipes with more than one.
---@param index integer The current variant, 1-based.
---@param count integer How many there are.
---@param visible boolean? Shows or hides it; by default it shows above 1.
---@param text any The counter's text; " " (the game's own counter) by default.
function Render.Variant(index, count, visible, text)
    if visible == nil then
        visible = count > 1
    end

    set("variantVisible", "bool", visible)
    set("variantText", "raw", text ~= nil and Text.ToString(text) or " ")
    set("variantCount", "int", count)
    set("variantIndex", "int", index)
end

--- Writes the tip line.
---@param text string?
function Render.Tip(text)
    set("tipText", "raw", text or "")
end

--- Shows the ingredients page or the Effects page, with its description and core
--- meters.
---@param effects boolean Whether the Effects page shows.
---@param description any The description's text.
---@param preview string? "player" or "horse": which core meters show.
function Render.Page(effects, description, preview)
    set("ShowIngredients", "bool", not effects)
    set("ShowRpgDescription", "bool", effects)
    set("RPGDescription", "label", effects and Bind.GetLabel(description) or 0)
    set("ShowRpgPlayer", "bool", effects and preview == "player")
    set("ShowRpgHorse", "bool", effects and preview == "horse")
end
