-- The businesses a board can be: each one's game panel, HUD context, container
-- and keys. The trader and the stew pot share one panel (the stew pot is its
-- status line alone); the moonshiner has its own, in the same game file

local Flavors <const> = NativeBusiness.Flavors

---@class Businesses
local Businesses = {}
NativeBusiness.Businesses = Businesses

-- Each business, with the kind of value each of its keys takes: a bar table, a
-- boolean, a stew quality or a flavor name
---@type table<string, table>
Businesses.list = {
    trader = {
        context = "HUD_CTX_MP_TRADER",
        container = "Trader_ProgressBars",
        keys = { materials = "bar", goods = "bar", halted = "boolean", showCash = "boolean" },
        -- The bar keys only some bars take
        bars = { materials = { preview = true }, goods = { threshold = true } },
    },
    stewPot = {
        context = "HUD_CTX_MP_TRADER",
        container = "Trader_ProgressBars",
        keys = { quality = "quality", showCash = "boolean" },
        bars = {},
    },
    moonshine = {
        context = "HUD_CTX_MP_MOONSHINE_BUSINESS",
        container = "Moonshine_ProgressBars",
        keys = {
            mash = "bar",
            flavor = "flavor",
            flavoring = "bar",
            flavorLabel = "visibility",
            bottles = "bar",
            showCash = "boolean",
        },
        bars = { mash = {}, flavoring = { track = true }, bottles = { threshold = true } },
    },
}

-- The bar keys every bar takes, and what kind of value each is
Businesses.BAR_KEYS = {
    value = "number",
    maximum = "number",
    low = "boolean",
    preview = "number",
    threshold = "threshold",
    track = "color",
}

-- The thresholds the game's UI file can place: 25% and 50% of the bar
Businesses.THRESHOLDS = { [25] = true, [50] = true }

--- Gets a business by name.
---@param name any The business's name.
---@return table? business Nil when there is no such business.
function Businesses.Get(name)
    if type(name) ~= "string" then return nil end
    return Businesses.list[name]
end

--- Lists the business names, sorted.
---@return string[] names
function Businesses.GetNames()
    local names = {}
    for name in pairs(Businesses.list) do
        names[#names + 1] = name
    end

    table.sort(names)
    return names
end

--- Lists the moonshine flavor names in the game's order.
---@return string[] names
function Businesses.GetFlavors()
    local names = {}
    for value = 0, 10 do
        names[#names + 1] = Flavors:GetName(value)
    end

    return names
end
