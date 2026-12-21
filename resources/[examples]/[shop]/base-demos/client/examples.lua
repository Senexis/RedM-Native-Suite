-- The shop's examples in [examples], each its own resource, and the catalog
-- example on top of it. The core grays the row of an example that is not started

local EXAMPLES <const> = {
    {
        resource = "example-general-store",
        command = "general_store",
        label = "General Store",
        description = "Tabs, quantities, stock, a sale and a wallet",
    },
    {
        resource = "example-gunsmith",
        command = "gunsmith",
        label = "Gunsmith",
        description = "The game's own gunsmith menus; buys weapons and ammo and customizes them for real",
    },
    {
        resource = "example-stables",
        command = "stables",
        label = "Stables",
        description = "Horses with stats or info, and provisions",
    },
    {
        resource = "example-tailor",
        command = "tailor",
        label = "Tailor",
        description = "Hats and shirts in two styles, each color a swatch tile; puts them on",
    },
    {
        resource = "example-train-station",
        command = "train_station",
        label = "Train Station",
        description = "Every station nearest first, with live distances and fares; travels there",
    },
    {
        resource = "example-moonshiner",
        command = "moonshiner",
        label = "Moonshiner",
        description = "Business rows, a timed batch, recipes and buyers",
    },
    {
        resource = "example-admin-menu",
        menu = "admin",
        command = "admin_menu",
        label = "Admin Menu",
        description = "After txAdmin and vorp_admin: player modes, toggles, teleports, healing, every player and developer tools",
    },
    {
        resource = "example-world-states",
        menu = "worldstates",
        command = "world_states",
        label = "World States",
        description = "Every world state of the game's online script, from map pieces to doors, to turn on or off",
    },
    {
        resource = "example-catalog",
        command = "catalog_example",
        label = "Catalog",
        description = "The game's catalog book with every page layout, in the hand, on a counter or in a shopkeeper's hands",
    },
}

local items = {}
for index, example in ipairs(EXAMPLES) do
    items[index] = {
        id = example.resource,
        label = example.label,
        description = example.description,
        tooltip = "/" .. example.command .. " opens it on its own",
        -- Open another resource's menu by "resource:id", where the stores' menus are all
        -- "store". The core grays the row while that resource is not started
        opens = example.resource .. ":" .. (example.menu or "store"),
        sale = false,
    }
end

NativeShop.CreateMenu({
    id = "examples",
    title = "EXAMPLES",
    subtitle = "One Resource Each",
    scene = "menu",
    parent = "demos",
    items = items,
})
