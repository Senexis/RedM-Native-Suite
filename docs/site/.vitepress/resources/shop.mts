import type { Resource } from "./index.mts";

// native-shop: its pages live in docs/site/shop/.
export const shop: Resource = {
    folder: "native-shop",
    path: "shop",
    title: "Native Suite",
    description:
        "The game's own shop UI, with menus, items, details panels, prompts and tabs, all changeable while they are on screen.",
    shownAs: ["menu"],
    nav: [
        { text: "Guide", link: "/shop/guide/introduction", activeMatch: "/shop/guide/" },
        { text: "Shop Menus", link: "/shop/menus/menus", activeMatch: "/shop/menus/" },
        { text: "Reference", link: "/shop/reference/api/native-shop", activeMatch: "/shop/reference/" },
    ],
    // Groups fold, so the long list stays short; the group of the page being read opens by itself
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/shop/guide/introduction" },
                { text: "Installation", link: "/shop/guide/installation" },
                { text: "Quick Start", link: "/shop/guide/quick-start" },
                { text: "API Basics", link: "/shop/guide/basics" },
                { text: "Debugging", link: "/shop/guide/debugging" },
                { text: "Writing Menu Text", link: "/shop/guide/menu-text" },
                { text: "Translations", link: "/shop/guide/translations" },
                { text: "Formatting", link: "/shop/guide/formatting" },
                { text: "Player Settings", link: "/shop/guide/settings" },
            ],
        },
        {
            text: "Menus & Rows",
            collapsed: true,
            items: [
                { text: "Menus", link: "/shop/menus/menus" },
                { text: "Items", link: "/shop/menus/items" },
                { text: "Row Styles", link: "/shop/menus/styles" },
                { text: "Details", link: "/shop/menus/details" },
                { text: "Scenes & Views", link: "/shop/menus/scenes" },
                { text: "Prompts & Handlers", link: "/shop/menus/prompts" },
                { text: "Game Items & Layouts", link: "/shop/menus/game-items" },
            ],
        },
        {
            text: "Values",
            collapsed: true,
            items: [
                { text: "Value Rows", link: "/shop/menus/values" },
                { text: "Bound Rows", link: "/shop/menus/bound" },
                { text: "Options, Sliders & Palettes", link: "/shop/menus/adjustables" },
            ],
        },
        {
            text: "Lists",
            collapsed: true,
            items: [
                { text: "Tabs", link: "/shop/menus/tabs" },
                { text: "Search", link: "/shop/menus/search" },
                { text: "Filter", link: "/shop/menus/filter" },
                { text: "Sort", link: "/shop/menus/sort" },
                { text: "Loading & Empty", link: "/shop/menus/list-states" },
                { text: "Kept Rows & Counts", link: "/shop/menus/kept-rows" },
            ],
        },
        {
            text: "Flow & Checks",
            collapsed: true,
            items: [
                { text: "Navigation", link: "/shop/menus/navigation" },
                { text: "Permissions", link: "/shop/menus/permissions" },
                { text: "Checks & Results", link: "/shop/menus/results" },
                { text: "Busy", link: "/shop/menus/busy" },
                { text: "Pickers & Guards", link: "/shop/menus/pickers" },
            ],
        },
        {
            text: "Server",
            collapsed: true,
            items: [
                { text: "Server Actions", link: "/shop/menus/server-actions" },
                { text: "Server Menus", link: "/shop/menus/server-menus" },
            ],
        },
        {
            text: "More",
            collapsed: true,
            items: [{ text: "Cards, Toasts & More", link: "/shop/features/extras" }],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeShop", link: "/shop/reference/api/native-shop" },
                { text: "Menu & Item Handles", link: "/shop/reference/api/menu" },
                { text: "Stores", link: "/shop/reference/api/store" },
                { text: "NativeShop (Server)", link: "/shop/reference/api/server" },
                { text: "Events", link: "/shop/reference/events" },
                { text: "Configuration", link: "/shop/reference/configuration" },
            ],
        },
    ],
};
