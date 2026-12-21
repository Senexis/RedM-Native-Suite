-- The item panel beside the book: the game's inspection view of the focused
-- item. The game opens it as a second flow: flow block SHOP_BROWSING_MAIN_FLOW
-- entered at catalog_item_inspection (or catalog_weapon_inspection for a weapon),
-- then UI state machine 0xA872702B.
-- The screens read DynamicCatalogItems.CatalogItemInspection: the name,
-- description, ammo, the price footer (shop_footer_price), the effect icons
-- (menu_item_effects_container) and the weapon bars

local Util <const> = NativeLib.Util
local Bind <const> = NativeLib.Bind
local Pages <const> = NativeCatalog.Pages

---@class Panel
---@field hidden boolean Whether the player hid it with View; kept across books.
---@field block integer? The flow block, once requested.
---@field entry integer? The entry the flow was entered at.
---@field machine boolean Whether the state machine was created.
---@field failed boolean Whether its flow could not be entered; it stays hidden
--- until the next book.
local Panel = {
    hidden = false,
    block = nil,
    entry = nil,
    machine = false,
    failed = false,
}
NativeCatalog.Panel = Panel

local FLOW <const> = "SHOP_BROWSING_MAIN_FLOW"
local MACHINE <const> = 0xA872702B
local ITEM_ENTRY <const> = 0xD61B3290 -- catalog_item_inspection
local WEAPON_ENTRY <const> = 0x03378F9E -- catalog_weapon_inspection
local ROOT <const> = Pages.ROOT .. ".CatalogItemInspection"

-- Weapon stat keys to the weapon screen's bar fields
local WEAPON_FIELDS <const> = {
    power = "damage",
    range = "range",
    fireRate = "fireRate",
    reload = "reloadTime",
    accuracy = "accuracy",
}

--- Gets the entry the panel shows an item at: the weapon screen for an item with
--- weapon stats.
---@param item table The focused item.
---@return integer entry The entry point's hash.
local function getEntry(item)
    return Pages.GetValue(item, "weaponStats") ~= nil and WEAPON_ENTRY or ITEM_ENTRY
end

--- Gets a weapon stat as one bar value, 0 to 100.
---@param stat any A number or { value, ... }.
---@return integer value The bar value.
local function getStatValue(stat)
    if type(stat) == "table" then
        stat = stat.value or stat[1]
    end

    if type(stat) ~= "number" then return 0 end
    return math.floor(Util.Clamp(stat, 0, 100) + 0.5)
end

--- Writes an item into the panel's container.
---@param item table The focused item.
local function writeItem(item)
    local writer = Bind.CreateWriter(ROOT)
    writer:WriteBool("isVisible", true)
    writer:WriteLabel("itemLabel", Pages.GetValue(item, "label"))
    local description = Pages.GetValue(item, "description")
    writer:WriteRaw("itemDescription", description ~= nil and Util.GetTextString(description) or "")

    local ammo = type(item.ammo) == "table" and item.ammo or nil
    writer:WriteBool("ammoVisible", ammo ~= nil)
    writer:WriteInt("ammoCurrent", ammo and ammo.current or 0)
    writer:WriteInt("ammoMax", ammo and ammo.max or 0)
    local dict = nil
    local texture = nil
    if ammo and ammo.image then
        dict, texture = Util.ReadImage(ammo.image)
        if dict then
            Bind.IsDictReady(dict)
        end
    end

    writer:WriteRaw("ammoTextureDictionary", dict or "")
    writer:WriteRaw("ammoTexture", texture or "")
    local mail = Pages.GetValue(item, "mail")
    local mailShown = mail ~= nil and mail ~= false
    writer:WriteBool("mailVisible", mailShown)
    writer:WriteRaw("mailCurrent", mailShown and Util.GetTextString(mail) or "")

    local price = Pages.GetValue(item, "price")
    NativeLib.Details.WritePrice(writer, type(price) == "table" and price or nil)

    -- The effect icons share a row with the ammo count, so an item shows one or
    -- the other, ammo first
    local effects = ammo == nil and Pages.GetValue(item, "effects") or nil
    local effectWriter = writer:GetChild("effects")
    NativeLib.Details.WriteEffects(effectWriter, effects)
    effectWriter:WriteBool("areValid", type(effects) == "table" and next(effects) ~= nil)

    -- Write the weapon bars, the same on both screens
    local weaponStats = Pages.GetValue(item, "weaponStats")
    local stats = type(weaponStats) == "table" and weaponStats or {}
    local statWriter = writer:GetChild("stats")
    local compareWriter = writer:GetChild("compareStats")
    for key, field in pairs(WEAPON_FIELDS) do
        statWriter:WriteInt(field, getStatValue(stats[key]))
        compareWriter:WriteInt(field, getStatValue(stats[key]))
    end
end

--- Destroys the panel's state machine and releases its flow block, whichever are
--- held.
function Panel.Release()
    Util.ReleaseFlow(Panel, MACHINE)
    Panel.entry = nil
    Bind.Set(ROOT .. ".isVisible", "bool", false)
end

--- Shows the panel for an item, or hides it for nil. Runs every frame, entering
--- the flow again when the item needs the other screen.
---@param item table? The focused item, or nil to hide the panel.
function Panel.RunFrame(item)
    -- An info card uses the same flow and state machine, so the panel steps aside
    if item == nil or Panel.hidden or Panel.failed or Util.IsShopShown(Panel.machine) then
        if Panel.block then
            Panel.Release()
        end

        return
    end

    -- Release the flow when the item needs the other screen
    local entry = getEntry(item)
    if Panel.entry and Panel.entry ~= entry then
        Panel.Release()
    end

    -- A bad item key leaves its field as it was rather than the panel hidden
    local written, failure = pcall(writeItem, item)
    if not written then
        Util.Warn("The item panel could not write an item:", {
            { "Item", tostring(item.id) },
            { "Error", tostring(failure) },
        })
    end

    -- Request the flow, then enter it once it has loaded
    if not Panel.block then
        Panel.block = Util.RequestFlow(FLOW)
        return
    end

    if Panel.entry or not Util.IsFlowLoaded(Panel.block) then return end

    local entered, created = Util.EnterFlow(Panel.block, entry, MACHINE)
    if not entered then
        Util.Warn("The item panel's flow could not be entered. Hiding the panel.")
        Panel.Release()
        Panel.failed = true
        return
    end

    Panel.entry = entry
    Panel.machine = created
    Util.Trace(("Item panel shown on the %s screen."):format(entry == WEAPON_ENTRY and "weapon" or "item"))
end
