-- Models of menu layouts as the UI files stack them, top to bottom, to find
-- divider lines that show with nothing visible between them

local Dividers = {}

--- Finds the dividers that show right under another shown divider, with no shown
--- content between them.
---@param layout table[] The screen's parts, top to bottom: { name, divider,
--- shown }; shown is a boolean, a function(read) returning one, or nil (shown).
---@param read (fun(path: string): any)? Reads a datastore field for shown
--- functions.
---@return string[] stacked "upper + lower" for each pair, in order.
function Dividers.FindStacked(layout, read)
    local stacked = {}
    local last = nil
    for _, part in ipairs(layout) do
        local shown = part.shown
        if type(shown) == "function" then
            shown = shown(read)
        end

        if shown ~= false then
            if part.divider then
                if last then
                    stacked[#stacked + 1] = last .. " + " .. part.name
                end
                last = part.name
            else
                last = nil
            end
        end
    end

    return stacked
end

--- Makes a shown function that checks a field against a value.
---@param path string The field.
---@param wanted any The value that shows the part; true by default.
---@return fun(read: fun(path: string): any): boolean
function Dividers.When(path, wanted)
    if wanted == nil then
        wanted = true
    end

    return function(read)
        return read(path) == wanted
    end
end

--- Makes a shown function that is true while a field isn't a value.
---@param path string The field.
---@param hidden any The value that hides the part; true by default.
---@return fun(read: fun(path: string): any): boolean
function Dividers.Unless(path, hidden)
    if hidden == nil then
        hidden = true
    end

    return function(read)
        return read(path) ~= hidden
    end
end

-- The trader's side menu (sidemenus/trader/sidemenu_trader): the list's bottom
-- line, GRD_INFO (icons or stats in row 0, the description in row 1, an unbound
-- HorizontalDivider over the price in row 2), then the frame's footer divider
Dividers.TRADER = {
    { name = "list bottom line", divider = true },
    { name = "icons", shown = Dividers.Unless("TraderMenu.Info.ShowDeliveryStats") },
    { name = "stats", shown = Dividers.When("TraderMenu.Info.ShowDeliveryStats") },
    {
        name = "description",
        shown = function(read)
            return read("TraderMenu.Info.ShowDeliveryStats") ~= true and (read("TraderMenu.Info.Description") or "") ~= ""
        end,
    },
    { name = "info divider", divider = true },
    { name = "price", shown = Dividers.When("TraderMenu.Info.Price.visible") },
    { name = "footer divider", divider = true },
    { name = "footer" },
}

-- The lobby's starting inventory (lobby/lobby_starting_inventory) in
-- sidemenu_pm_lobby: a star row pushes the panel down to the frame's unbound
-- footer divider, and its price grid has SCROLLER_LINE separators above and below
Dividers.LOBBY_INVENTORY = {
    { name = "list bottom line", divider = true },
    {
        name = "title and contents",
        shown = Dividers.When("lobby_starting_inventory_data.item_info_visible"),
    },
    {
        name = "price top line",
        divider = true,
        shown = Dividers.When("lobby_starting_inventory_data.item_info_visible"),
    },
    { name = "price", shown = Dividers.When("lobby_starting_inventory_data.item_info_visible") },
    {
        name = "price bottom line",
        divider = true,
        shown = Dividers.When("lobby_starting_inventory_data.item_info_visible"),
    },
    { name = "footer divider", divider = true },
    { name = "footer" },
}

-- The lobby's purchases (lobby/lobby_purchases) in sidemenu_pm_lobby: the effect
-- icons, description and restock price, then an unbound Separator_Bottom over the
-- frame's unbound footer divider
Dividers.LOBBY_PURCHASES = {
    { name = "list bottom line", divider = true },
    { name = "effect icons", shown = Dividers.When("lobby_purchases_data.item_icon_visible") },
    { name = "description", shown = Dividers.When("lobby_purchases_data.item_desc_visible") },
    {
        name = "price",
        shown = Dividers.When("lobby_purchases_data.lobby_purchase_refill_price_visible"),
    },
    { name = "separator", divider = true },
    { name = "footer divider", divider = true },
    { name = "footer" },
}

-- The player menu's Online Options (mp/mp_options) in sidemenu_pm:
-- OPTION_DETAILS_PANEL's picture and text, its unbound HorizontalDivider over the
-- price, then the frame's pm_footer_divider (hidden only while the list scrolls)
Dividers.PLAYER_OPTIONS = {
    { name = "options list" },
    { name = "picture", shown = Dividers.When("options_data.details_photo_visibility") },
    { name = "text", shown = Dividers.When("options_data.details_text_visibility") },
    { name = "details divider", divider = true },
    { name = "price", shown = Dividers.When("options_data.price_details.visible") },
    { name = "footer divider", divider = true },
    { name = "footer" },
}

return Dividers
