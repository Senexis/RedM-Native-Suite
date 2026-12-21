-- /native_hub: the resource's own command, for integrators checking what the
-- pages show
--   /native_hub state   prints the open pages, the rewards tile and the coupons

local Util <const> = NativeLib.Util
local Text <const> = NativeLib.Text
local State <const> = NativeHub.State
local Render <const> = NativeHub.Render

--- Prints what the pages show.
local function printState()
    local tile = State.tile
    local names = {}
    for _, coupon in ipairs(State.coupons) do
        names[#names + 1] = ("%d %s (%s)"):format(coupon.id, Text.ToString(coupon.keys.name), coupon.owner)
    end

    Util.Log("The hub's pages:", {
        { "Hub open", tostring(State.open.hub) },
        { "Coupons open", tostring(State.open.coupons) },
        { "Tile owner", State.tileOwner or "none" },
        { "Tile text", Text.ToString(tile.text) },
        { "Tile image", ("%s/%s"):format(tile.image[1], tile.image[2]) },
        { "Tile VIP", tostring(tile.vip) },
        { "Tile enabled", tostring(tile.enabled) },
        { "Coupons", #names > 0 and table.concat(names, ", ") or "none" },
        { "Focus", Render.focus },
        { "Collection", Render.collection and Util.ToHex(Render.collection) or "none" },
    })
end

RegisterCommand("native_hub", function(_, arguments)
    if arguments[1] == "state" then
        printState()
        return
    end

    Util.Log("Usage: /native_hub state")
end, false)
