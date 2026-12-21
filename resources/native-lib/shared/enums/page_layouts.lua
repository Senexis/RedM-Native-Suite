-- The item database's page layouts, which say how a shop layout page is laid out.
-- Shops use LIST_LAYOUT, and catalog books lay out each page as one of the others.
-- For a Catalog layout, an item's picture is the texture named after the layout

NativeLib.Enums.PageLayouts = NativeLib.Enum.New({
    "LIST_LAYOUT",
    "INVENTORY",
    "ADVERT_FULLPAGE",
    "FULLPAGE_LAYOUT_1",
    "FULLPAGE_LAYOUT_2",
    "FULLPAGE_LAYOUT_3",
    "FULLPAGE_LAYOUT_4",
    "FULLPAGE_LAYOUT_5",
    "FULLPAGE_LAYOUT_6",
    "GRID_OF_3_LAYOUT_0",
    "GRID_OF_3_LAYOUT_1",
    "GRID_OF_4_LAYOUT_0",
    "GRID_OF_9_LAYOUT_0",
})

NativeLib.Enums.PageLayouts:AddAttribute("Catalog", {
    ADVERT_FULLPAGE = true,
    FULLPAGE_LAYOUT_1 = true,
    FULLPAGE_LAYOUT_2 = true,
    FULLPAGE_LAYOUT_3 = true,
    FULLPAGE_LAYOUT_4 = true,
    FULLPAGE_LAYOUT_5 = true,
    FULLPAGE_LAYOUT_6 = true,
    GRID_OF_3_LAYOUT_0 = true,
    GRID_OF_3_LAYOUT_1 = true,
    GRID_OF_4_LAYOUT_0 = true,
    GRID_OF_9_LAYOUT_0 = true,
})
