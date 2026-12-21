import type { Resource } from "./index.mts";

// native-satchel: its pages live in docs/site/satchel/.
export const satchel: Resource = {
    folder: "native-satchel",
    path: "satchel",
    title: "Native Satchel",
    description:
        "A satchel, with tabs, items, folders and prompts that your resources fill, and events for every action the player takes.",
    shownAs: ["menu"],
    nav: [
        { text: "Guide", link: "/satchel/guide/introduction", activeMatch: "/satchel/guide/" },
        { text: "Satchel", link: "/satchel/inventory/items", activeMatch: "/satchel/inventory/" },
        { text: "Reference", link: "/satchel/reference/api/client", activeMatch: "/satchel/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/satchel/guide/introduction" },
                { text: "Installation", link: "/satchel/guide/installation" },
                { text: "Quick Start", link: "/satchel/guide/quick-start" },
                { text: "Debugging", link: "/satchel/guide/debugging" },
            ],
        },
        {
            text: "Satchel",
            collapsed: false,
            items: [
                { text: "Items", link: "/satchel/inventory/items" },
                { text: "The Item Database", link: "/satchel/inventory/item-database" },
                { text: "Categories", link: "/satchel/inventory/categories" },
                { text: "Folders", link: "/satchel/inventory/folders" },
                { text: "Opening", link: "/satchel/inventory/opening" },
                { text: "Prompts & Actions", link: "/satchel/inventory/prompts" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeSatchel (Client)", link: "/satchel/reference/api/client" },
                { text: "NativeSatchel (Server)", link: "/satchel/reference/api/server" },
                { text: "Events", link: "/satchel/reference/events" },
                { text: "Configuration", link: "/satchel/reference/configuration" },
            ],
        },
    ],
};
