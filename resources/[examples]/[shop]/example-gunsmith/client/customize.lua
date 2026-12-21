-- Weapon customization on the player's own weapon. The game's customization pages
-- are one part of the weapon each (barrel, grip, sight, wrap, ...), and every item
-- on a page is a weapon component for that part, or the page's "None" row that
-- takes the part off. Focusing a row tries it on the weapon in the player's hands;
-- Buy keeps it, and leaving a menu puts back what was bought there

---@class Customize
---@field weapon integer? The weapon being customized.
---@field bought table<string, integer[]> The components bought, by page id.
---@field preview table? The page being tried on.
---@field token integer The latest try; an older try puts nothing on.
local Customize = {
    weapon = nil,
    bought = {},
    preview = nil,
    token = 0,
}
ExampleGunsmith.Customize = Customize

-- The item groups of the shop layout items that are weapon components
local COMPONENT_GROUPS <const> = { WEAPON_MOD = true, WEAPON_DECORATION = true }

--- Checks whether a native's boolean result is true; natives return true or 1.
---@param value any The native's result.
---@return boolean
function Customize.IsTrue(value)
    return value == true or value == 1
end

local isTrue = Customize.IsTrue

--- Checks whether a page item is a weapon component (or a "None" row for one).
---@param item table A page item of a shop layout.
---@return boolean
function Customize.IsComponent(item)
    return COMPONENT_GROUPS[item.group] == true or item.remove
end

--- Puts a component on the weapon being customized, loading its model first.
--- Nothing goes on when something else was tried on while the model loaded.
---@param component integer The component's hash.
---@param token integer The try it belongs to.
local function giveComponent(component, token)
    local model = Citizen.InvokeNative(0x59DE03442B6C9598, component, Citizen.ResultAsInteger()) -- _GET_WEAPON_COMPONENT_TYPE_MODEL
    if model and model ~= 0 and isTrue(IsModelValid(model)) then
        RequestModel(model, false)
        NativeShop.WaitFor(function()
            return isTrue(HasModelLoaded(model))
        end, 2000)
    end

    if token ~= Customize.token then return end

    GiveWeaponComponentToEntity(PlayerPedId(), component, Customize.weapon, true)
end

--- Takes a component off the weapon being customized.
---@param component integer The component's hash.
local function removeComponent(component)
    RemoveWeaponComponentFromPed(PlayerPedId(), component, Customize.weapon)
end

--- Makes a page's part of the weapon wear exactly the components listed: the others
--- of that page come off, the listed ones go on.
---@param page table A page of a shop layout.
---@param components integer[] The hashes of the components to wear.
local function wearComponents(page, components)
    local token = Customize.token
    local keep = {}
    for _, component in ipairs(components) do
        keep[component] = true
    end

    for _, item in ipairs(page.items) do
        if not item.remove and not keep[item.item] then
            removeComponent(item.item)
        end
    end

    for _, component in ipairs(components) do
        giveComponent(component, token)
    end
end

--- Starts customizing a weapon the player has: it goes into their hands so they see
--- each part as they try it.
---@param weapon integer The weapon's hash.
function Customize.Start(weapon)
    Customize.weapon = weapon
    Customize.bought = {}
    Customize.preview = nil
    SetCurrentPedWeapon(PlayerPedId(), weapon, true, 0, false, false)
end

--- Puts back what was bought on the page being tried on.
function Customize.Restore()
    local page = Customize.preview
    Customize.preview = nil
    Customize.token = Customize.token + 1
    if page and Customize.weapon then
        wearComponents(page, Customize.bought[page.id] or {})
    end
end

--- Tries a page item on: a component goes on in place of the page's others, "None"
--- takes them all off. Trying something on another page first puts back what that
--- page had.
---@param page table The page of a shop layout the item is on.
---@param item table The page item.
function Customize.Try(page, item)
    if not Customize.weapon then return end

    if Customize.preview and Customize.preview ~= page then
        Customize.Restore()
    end

    Customize.preview = page
    Customize.token = Customize.token + 1
    wearComponents(page, item.remove and {} or { item.item })
end

--- Keeps a page item as what the page wears.
---@param page table The page of a shop layout the item is on.
---@param item table The page item.
function Customize.Buy(page, item)
    if not Customize.weapon then return end

    Customize.bought[page.id] = item.remove and {} or { item.item }
    Customize.preview = nil
    Customize.token = Customize.token + 1
    wearComponents(page, Customize.bought[page.id])
end
