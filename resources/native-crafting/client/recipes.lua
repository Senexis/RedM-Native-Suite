-- The recipes of an open: each recipe read into one shape (with the item
-- database's label, image, description and effects), and the tip, the prompt label
-- and the ingredient lines the game shows for it. Every value the menu shows is a
-- key the resource sets (craftable, crafts, an ingredient's have and enough): the
-- menu never works one out from the player's items

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local ItemDatabase <const> = NativeLib.ItemDatabase

---@class Recipes
local Recipes = {}
NativeCrafting.Recipes = Recipes

-- The most ingredients the game's menu shows
Recipes.MAX_INGREDIENTS = 4

-- The verbs, with the game's prompt label and tip for each; the tip takes the
-- crafts
local VERBS <const> = {
    craft = { prompt = "CAMP_REC_MAKE", tip = "CRFT_ING_HAVE" },
    cook = { prompt = "CAMP_REC_COOK", tip = "COOK_ING_HAVE", batchPrompt = "CAMP_REC_COOK_MLT" },
    brew = { prompt = "CAMP_REC_BREW", tip = "BREW_ING_HAVE", singleTip = "BREW_ING_HAVE1" },
}

-- The keys a recipe takes, so a misspelled one is warned about in debug mode
local RECIPE_KEYS <const> = {
    id = true,
    item = true,
    itemDatabase = true,
    label = true,
    image = true,
    description = true,
    category = true,
    ingredients = true,
    variants = true,
    amount = true,
    max = true,
    batch = true,
    verb = true,
    locked = true,
    disabled = true,
    tip = true,
    effects = true,
    preview = true,
    overpower = true,
    order = true,
    craftable = true,
    crafts = true,
    full = true,
    carrying = true,
    amountVisible = true,
    variantVisible = true,
    variantText = true,
}

--- Reads a whole number of at least a minimum.
---@param value any
---@param fallback integer What a missing or wrong value reads as.
---@param minimum integer
---@return integer
local function readCount(value, fallback, minimum)
    local number = tonumber(value)
    if not number then return fallback end
    return math.max(math.floor(number), minimum)
end

--- Reads a key that is a boolean or left out.
---@param value any
---@return boolean? value Nil for anything but a boolean.
local function readBoolean(value)
    if type(value) == "boolean" then return value end
    return nil
end

--- Looks up an item database item, when it names one the game has.
---@param name any The item's name or hash.
---@return table? info
local function lookup(name)
    if type(name) ~= "string" and math.type(name) ~= "integer" then return nil end
    return ItemDatabase.Lookup(name) or nil
end

--- Reads an ingredient: { item, count, label?, image?, itemDatabase?, have?,
--- enough? }; have is its icon's count (0 by default), enough = false disables it.
---@param ingredient any
---@param owner string The resource whose recipe it is, for warnings.
---@param recipeId string
---@return table? ingredient
local function readIngredient(ingredient, owner, recipeId)
    if type(ingredient) ~= "table" or (type(ingredient.item) ~= "string" and type(ingredient.item) ~= "number") then
        Util.DebugWarn(owner, "An ingredient needs an item id. Leaving it out.", {
            { "Recipe", recipeId },
        })
        return nil
    end

    local info = lookup(ingredient.itemDatabase)
    return {
        item = ingredient.item,
        count = readCount(ingredient.count, 1, 1),
        label = ingredient.label or (info and info.label) or tostring(ingredient.item),
        image = ingredient.image or (info and info.image) or nil,
        have = readCount(ingredient.have, 0, 0),
        enough = ingredient.enough ~= false,
        text = ingredient.text,
    }
end

--- Reads one list of ingredients, keeping the first four.
---@param list any
---@param owner string
---@param recipeId string
---@return table[] ingredients
local function readIngredients(list, owner, recipeId)
    local ingredients = {}
    for _, ingredient in ipairs(type(list) == "table" and list or {}) do
        local read = readIngredient(ingredient, owner, recipeId)
        if read then
            if #ingredients >= Recipes.MAX_INGREDIENTS then
                Util.DebugWarn(owner, ("The crafting menu shows at most %d ingredients. Leaving out the rest."):format(Recipes.MAX_INGREDIENTS), {
                    { "Recipe", recipeId },
                })
                break
            end

            ingredients[#ingredients + 1] = read
        end
    end

    return ingredients
end

--- Warns in debug mode about each key of a recipe the menu doesn't know.
---@param recipe table
---@param owner string
---@param recipeId string
local function warnUnknownKeys(recipe, owner, recipeId)
    for key in pairs(recipe) do
        if not RECIPE_KEYS[key] then
            Util.DebugWarn(owner, "A recipe has a key the crafting menu doesn't know. Ignoring it.", {
                { "Recipe", recipeId },
                { "Key", tostring(key) },
            }, "recipe-key:" .. tostring(key))
        end
    end
end

--- Reads a recipe's variants, each a list of ingredients. The ingredients alone are
--- one variant.
---@param recipe table
---@param owner string
---@param recipeId string
---@return table[][] variants
local function readVariants(recipe, owner, recipeId)
    if type(recipe.variants) ~= "table" or #recipe.variants == 0 then
        return { readIngredients(recipe.ingredients, owner, recipeId) }
    end

    local variants = {}
    for _, list in ipairs(recipe.variants) do
        variants[#variants + 1] = readIngredients(list, owner, recipeId)
    end

    return variants
end

--- Reads a recipe into the shape the menu uses.
---@param recipe any
---@param owner string The resource whose recipe it is, for warnings.
---@return table? recipe Nil when it can't be shown.
local function readRecipe(recipe, owner)
    if type(recipe) ~= "table" or (type(recipe.id) ~= "string" and type(recipe.id) ~= "number") then
        Util.Warn("A recipe needs an id. Leaving it out.", { { "Resource", owner } })
        return nil
    end

    local id = tostring(recipe.id)
    warnUnknownKeys(recipe, owner, id)
    local variants = readVariants(recipe, owner, id)
    local info = lookup(recipe.itemDatabase)
    local verb = VERBS[recipe.verb] and recipe.verb or "craft"
    local preview = recipe.preview
    if preview == nil then
        preview = (info and info.effects) and "player" or false
    end

    return {
        id = id,
        item = recipe.item or recipe.id,
        itemDatabase = info and recipe.itemDatabase or nil,
        label = recipe.label or (info and info.label) or id,
        image = recipe.image or (info and info.image) or nil,
        description = recipe.description or (info and info.description) or nil,
        category = recipe.category,
        variants = variants,
        variant = 1,
        amount = readCount(recipe.amount, 1, 1),
        max = recipe.max ~= nil and readCount(recipe.max, 0, 0) or nil,
        batch = readCount(recipe.batch, 1, 1),
        verb = verb,
        locked = recipe.locked == true,
        disabled = recipe.disabled ~= nil and recipe.disabled ~= false and recipe.disabled or nil,
        tip = recipe.tip,
        effects = recipe.effects or (info and info.effects) or nil,
        preview = (preview == "player" or preview == "horse") and preview or nil,
        overpower = recipe.overpower == true,
        order = tonumber(recipe.order),
        craftable = recipe.craftable ~= false,
        crafts = recipe.crafts ~= nil and readCount(recipe.crafts, 0, 0) or nil,
        full = recipe.full == true,
        carrying = readCount(recipe.carrying, 0, 0),
        amountVisible = readBoolean(recipe.amountVisible),
        variantVisible = readBoolean(recipe.variantVisible),
        variantText = recipe.variantText,
    }
end

--- Reads an open's recipes, in order: by order, then as given. A second recipe with
--- an id is left out.
---@param list any The recipes.
---@param owner string The resource that opened the menu.
---@return table[] recipes
function Recipes.Read(list, owner)
    local recipes = {}
    local seen = {}
    for index, recipe in ipairs(type(list) == "table" and list or {}) do
        local read = readRecipe(recipe, owner)
        if read and seen[read.id] then
            Util.Warn("Two recipes have the same id. Leaving out the second.", {
                { "Resource", owner },
                { "Recipe", read.id },
            })
        elseif read then
            seen[read.id] = true
            read.position = index
            recipes[#recipes + 1] = read
        end
    end

    table.sort(recipes, function(left, right)
        local leftOrder = left.order or math.huge
        local rightOrder = right.order or math.huge
        if leftOrder ~= rightOrder then return leftOrder < rightOrder end
        return left.position < right.position
    end)

    return recipes
end

--- Gets a recipe's shown ingredients: those of its current variant.
---@param recipe table
---@return table[] ingredients
function Recipes.GetIngredients(recipe)
    return recipe.variants[recipe.variant] or {}
end

--- Gets how many crafts one press of Craft makes: the batch when the player picked
--- it, up to the crafts the resource said the player can make.
---@param recipe table
---@param batching boolean Whether Change Quantity is on.
---@return integer
function Recipes.GetCraftCount(recipe, batching)
    if not batching then return 1 end
    return math.max(math.min(recipe.batch, recipe.crafts or recipe.batch), 1)
end

--- Checks whether Change Quantity has anything to change for a recipe.
---@param recipe table
---@return boolean
function Recipes.CanBatch(recipe)
    return recipe.batch > 1 and (recipe.crafts == nil or recipe.crafts > 1)
end

--- Gets the Craft prompt's label: Craft, Cook or Brew, and the game's "Cook x3" for
--- a batch.
---@param recipe table?
---@param count integer The crafts one press makes.
---@return string label
function Recipes.GetPromptLabel(recipe, count)
    local verb = VERBS[recipe and recipe.verb or "craft"]
    local label = Text.GetGameString(verb.prompt, "Craft")
    if count <= 1 then return label end
    if verb.batchPrompt then
        return Text.FillNumbered(Text.GetGameString(verb.batchPrompt, label .. " x~1~"), count)
    end

    return ("%s x%d"):format(label, count)
end

--- Gets the tip for a recipe, the game's text for the keys the resource set, as the
--- game's crafting menu picks it: the recipe's own tip, then locked, disabled, full
--- (carrying of max), crafts = 0 (missing ingredients), else how many crafts; none
--- without crafts.
---@param recipe table
---@return string tip
function Recipes.GetTip(recipe)
    if recipe.tip ~= nil then return Text.ToString(recipe.tip) end
    if recipe.locked then return Text.GetGameString("CRFT_ING_LOCK", "") end
    if recipe.disabled then return Text.ToErrorText(Text.ToString(recipe.disabled)) end

    if recipe.full then
        return Text.FillNumbered(Text.GetGameString("CRFT_ING_MAX", "~1~/~2~ ~3~"), recipe.carrying, recipe.max or recipe.carrying, Text.ToString(recipe.label))
    end

    if recipe.crafts == nil then return "" end
    if recipe.crafts == 0 then return Text.GetGameString("CRFT_ING_NEED", "") end

    local verb = VERBS[recipe.verb]
    local key = (recipe.crafts == 1 and verb.singleTip) or verb.tip
    return Text.FillNumbered(Text.GetGameString(key, "~1~"), recipe.crafts)
end

--- Gets the ingredient lines and icons of a recipe: each ingredient's label and
--- count (times the crafts one press makes), its image, and its have and enough as
--- the resource set them.
---@param recipe table
---@param count integer The crafts one press makes.
---@return table[] lines { text, image, have, enough }
function Recipes.GetLines(recipe, count)
    local lines = {}
    for index, ingredient in ipairs(Recipes.GetIngredients(recipe)) do
        lines[index] = {
            text = ingredient.text and Text.ToString(ingredient.text) or Text.FillNumbered(Text.GetGameString("CRFT_ING_LIST", "~1~ x ~2~"), Text.ToString(ingredient.label), ingredient.count * count),
            image = ingredient.image,
            have = ingredient.have,
            enough = ingredient.enough,
        }
    end

    return lines
end

--- Gets the totals a craft takes: each ingredient's item and count.
---@param recipe table
---@param count integer The crafts.
---@return table[] ingredients { item, count }
function Recipes.GetTotals(recipe, count)
    local totals = {}
    for index, ingredient in ipairs(Recipes.GetIngredients(recipe)) do
        totals[index] = { item = ingredient.item, count = ingredient.count * count }
    end

    return totals
end
