import type { Resource } from "./index.mts";

// native-catalog: its pages live in docs/site/catalog/.
export const catalog: Resource = {
    folder: "native-catalog",
    path: "catalog",
    title: "Native Catalog",
    description:
        "A catalog book, in the hand or on a shop counter, with page layouts, stamps, the item panel and the counter's weapon view.",
    shownAs: ["world"],
    nav: [
        { text: "Guide", link: "/catalog/guide/introduction", activeMatch: "/catalog/guide/" },
        { text: "Catalog Book", link: "/catalog/book/overview", activeMatch: "/catalog/book/" },
        { text: "Reference", link: "/catalog/reference/api/native-catalog", activeMatch: "/catalog/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/catalog/guide/introduction" },
                { text: "Installation", link: "/catalog/guide/installation" },
                { text: "Quick Start", link: "/catalog/guide/quick-start" },
                { text: "Debugging", link: "/catalog/guide/debugging" },
            ],
        },
        {
            text: "Catalog Book",
            collapsed: false,
            items: [
                { text: "Overview", link: "/catalog/book/overview" },
                { text: "Sections & Layouts", link: "/catalog/book/sections" },
                { text: "Items & Stamps", link: "/catalog/book/items" },
                { text: "Opening & the Counter", link: "/catalog/book/opening" },
                { text: "Input & Prompts", link: "/catalog/book/prompts" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeCatalog", link: "/catalog/reference/api/native-catalog" },
                { text: "Catalog Handles", link: "/catalog/reference/api/catalog" },
                { text: "Events", link: "/catalog/reference/events" },
                { text: "Configuration", link: "/catalog/reference/configuration" },
            ],
        },
    ],
};
