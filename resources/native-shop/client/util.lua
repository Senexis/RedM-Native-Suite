-- Small helpers every core file shares: native-lib's Util, plus the shop's own
-- (its UI app, where a warning applies, unset values) and the library's text, flow
-- and prompt helpers under the names the core uses

local Text <const> = NativeLib.Text
local Flow <const> = NativeLib.Flow
local Prompts <const> = NativeLib.Prompts
local Bind <const> = NativeLib.Bind

-- The shop UI's lists, which the databinding adds as UI item lists
for _, path in ipairs({
    "GenericShop.ItemPaletteList",
    "GenericShop.ItemRecipeImageList",
    "GenericShop.ItemRecipeTextList",
    "GenericShop.Scene.SaddleStats",
    "GenericShop.Scene.StirrupStats",
}) do
    Bind.MarkList(path)
end

---@class Util : NativeLibUtil
---@field RESOURCE string The name of this resource.
---@field APP string The name of the game's shop UI app.
---@field ENTRY string The entry point of the shop's flow block.
local Util <const> = NativeLib.Util

Util.RESOURCE = NativeLib.RESOURCE
Util.APP = "shop_menu"
Util.ENTRY = "generic_shop"

-- Flows, prompts and sounds
Util.RequestFlow = Flow.Request
Util.IsFlowLoaded = Flow.IsLoaded
Util.EnterFlow = Flow.Enter
Util.ReleaseFlowBlock = Flow.ReleaseBlock
Util.ReleaseFlow = Flow.Release
Util.CreatePrompt = Prompts.Create
Util.DeletePrompt = Prompts.Delete
Util.PlaySound = Prompts.PlaySound
Util.ReadImage = Bind.ReadImage

-- Texts
Util.GetGameString = Text.GetGameString
Util.GetGameTextKey = Text.GetGameTextKey
Util.GetGameText = Text.GetGameText
Util.Translate = Text.Translate
Util.IsTranslatedText = Text.IsTranslatedText
Util.IsTextValue = Text.IsTextValue
Util.IsText = Text.IsText
Util.GetTextString = Text.ToString
Util.GetErrorText = Text.ToErrorText
Util.CreateVarString = Text.CreateVarString
Util.RequestTextBlocks = Text.RequestBlocks
Util.LoadTextBlocks = Text.LoadBlocks

--- Creates a value that stands for one of the core's own texts, read when it is
--- shown, so it follows the language. NativeShop.GetText makes the same for a
--- resource's texts.
---@param key string The text's key.
---@param values table? The values for the text's {name} placeholders.
---@return table text The translated text value.
function Util.GetText(key, values)
    return Text.GetText(key, values)
end

--- Gets the detail lines that say where a warning applies: the menu, the item and
--- the key.
---@param menuKey string? The menu's full key.
---@param itemId any? The item's id.
---@param key string? The key the warning is about.
---@return table details { label, value } pairs, to add more to and pass to
--- Util.Warn.
function Util.GetWhere(menuKey, itemId, key)
    local details = {}
    if menuKey then
        details[#details + 1] = { "Menu", menuKey }
    end

    if itemId ~= nil then
        details[#details + 1] = { "Item", tostring(itemId) }
    end

    if key then
        details[#details + 1] = { "Key", key }
    end

    return details
end

-- ===================================================================
-- Values
-- ===================================================================

--- Checks whether a value is NativeShop.unset. It arrives as a marked table, since
--- it crosses resources.
---@param value any The value to check.
---@return boolean
function Util.IsUnset(value)
    return type(value) == "table" and value.__nativeShopUnset == true
end
