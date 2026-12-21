-- Small helpers every catalog file shares: native-lib's Util, plus the catalog's
-- own (unset values, the shop's UIs the book never opens over) and the library's
-- text, flow and prompt helpers under the names the book's files use

local Text <const> = NativeLib.Text
local Flow <const> = NativeLib.Flow
local Prompts <const> = NativeLib.Prompts
local App <const> = NativeLib.App
local Bind <const> = NativeLib.Bind

---@class Util : NativeLibUtil
---@field RESOURCE string The name of this resource.
local Util <const> = NativeLib.Util

Util.RESOURCE = NativeLib.RESOURCE

-- Flows, prompts and sounds
Util.RequestFlow = Flow.Request
Util.IsFlowLoaded = Flow.IsLoaded
Util.EnterFlow = Flow.Enter
Util.ReleaseFlow = Flow.Release
Util.PlaySound = Prompts.PlaySound
Util.ReadImage = Bind.ReadImage

-- Texts
Util.GetGameString = Text.GetGameString
Util.GetGameText = Text.GetGameText
Util.IsTextValue = Text.IsTextValue
Util.GetTextString = Text.ToString
Util.CreateVarString = Text.CreateVarString
Util.RequestTextBlocks = Text.RequestBlocks
Util.AreTextBlocksLoaded = Text.AreBlocksLoaded

--- Checks whether a value is NativeCatalog.unset. It arrives as a marked table,
--- since it crosses resources.
---@param value any The value to check.
---@return boolean
function Util.IsUnset(value)
    return type(value) == "table" and value.__nativeCatalogUnset == true
end

-- ===================================================================
-- native-shop
-- ===================================================================

-- native-shop's UI app, and the UI state machine of its info cards. The book never
-- opens over either, and keeps the text blocks they read
local SHOP_APP <const> = "shop_menu"
local CARD_MACHINE <const> = 0xA872702B

-- native-shop's resource, whose menus catalog items open and customize with
Util.SHOP = "native-shop"

--- Checks whether native-shop shows something: a shop menu or an info card. The
--- item panel runs on the card's state machine, so its holder passes holdsMachine.
---@param holdsMachine boolean? Whether the caller created the card's state machine
--- itself.
---@return boolean
function Util.IsShopShown(holdsMachine)
    return App.IsRunning(SHOP_APP) or (holdsMachine ~= true and Flow.StateMachineExists(CARD_MACHINE))
end

--- Checks whether native-shop runs, for the shop menus catalog items open.
---@return boolean
function Util.IsShopRunning()
    return GetResourceState(Util.SHOP) == "started"
end
