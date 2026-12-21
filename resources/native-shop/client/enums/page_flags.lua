-- A shop layout page's flags, for the game's "All" page (it lists every other
-- page's items), pages whose filter tab reads "Color" or "Pattern", and pages only
-- shown with the Bounty Hunter expansion (Unlock is the unlock that shows them)

local Enum <const> = NativeLib.Enum
local Util <const> = NativeLib.Util

local PageFlags = Enum.New({
    ALL = 1,
    COLOR = 16,
    PATTERN = 32,
    BOUNTY_HUNTER_EXPANSION = 64,
})
NativeShop.PageFlags = PageFlags

PageFlags:AddAttribute("Unlock", {
    BOUNTY_HUNTER_EXPANSION = Util.ToUnsigned(`FEATURE_BOUNTY_HUNTER_EXPANSION`),
})
