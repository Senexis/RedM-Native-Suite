-- Tabs, where a row listing a tab shows on it, a row without tabs shows on every
-- tab and the "All" tab shows everything. The line under the title is the tab's
-- name. A tab with no rows is left out (Clothing, until Stock Clothing shows its
-- row)

local Demo <const> = BaseDemos.Demo

NativeShop.CreateMenu({
    id = "tabs",
    title = "TABS",
    scene = "description",
    parent = "layout",
    tabs = {
        { id = "all", label = "All", all = true },
        { id = "food", label = "Food" },
        { id = "drink", label = "Drink" },
        { id = "tools", label = "Tools" },
        { id = "clothing", label = "Clothing" },
    },
    onTab = function(event)
        Demo.Say(("Switched to tab '%s':"):format(tostring(event.tab)), {
            { "Previous", tostring(event.previous) },
        })
    end,
    items = {
        {
            label = "Apple",
            tabs = { "food" },
            tooltip = "Only on Food",
            price = { cash = 0.25 },
        },
        {
            label = "Canned Peaches",
            tabs = { "food", "drink" },
            tooltip = "On Food and Drink",
            price = { cash = 0.8 },
        },
        {
            label = "Coffee",
            tabs = { "drink" },
            tooltip = "Only on Drink",
            price = { cash = 0.5 },
        },
        {
            label = "Hammer",
            tabs = { "tools" },
            tooltip = "Only on Tools",
            price = { cash = 2 },
        },
        {
            label = "Today's Offers",
            tooltip = "No tabs: on every tab",
            description = "Rows without tabs show on every tab",
        },
        {
            id = "bandana",
            label = "Bandana",
            tabs = { "clothing" },
            visible = false,
            tooltip = "Only on Clothing",
            price = { cash = 1.5 },
        },
        {
            label = "Stock Clothing",
            tooltip = "Shows or hides the only Clothing row",
            description = "A tab with no rows is left out; it comes back with one",
            toggle = true,
            onChange = function(event)
                event.menu:GetItem("bandana"):SetVisible(event.value)
            end,
        },
        {
            label = "Go to Tools",
            tooltip = "Switches the tab from script",
            description = "Tabs can be switched from script too",
            onSelect = function(event)
                event.menu:Set("tab", "tools")
            end,
        },
    },
})
