import type { Resource } from "./index.mts";

// native-crafting: its pages live in docs/site/crafting/.
export const crafting: Resource = {
    folder: "native-crafting",
    path: "crafting",
    title: "Native Crafting",
    description:
        "The game's own crafting menu, with filter tabs, recipes, ingredients and the Effects page, where your resource decides every craft.",
    shownAs: ["menu"],
    nav: [
        { text: "Guide", link: "/crafting/guide/introduction", activeMatch: "/crafting/guide/" },
        { text: "Menu", link: "/crafting/menu/recipes", activeMatch: "/crafting/menu/" },
        { text: "Reference", link: "/crafting/reference/api/client", activeMatch: "/crafting/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/crafting/guide/introduction" },
                { text: "Installation", link: "/crafting/guide/installation" },
                { text: "Quick Start", link: "/crafting/guide/quick-start" },
                { text: "Debugging", link: "/crafting/guide/debugging" },
            ],
        },
        {
            text: "Menu",
            collapsed: false,
            items: [
                { text: "Recipes", link: "/crafting/menu/recipes" },
                { text: "Crafting", link: "/crafting/menu/crafting" },
                { text: "Prompts & Tabs", link: "/crafting/menu/prompts" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeCrafting (Client)", link: "/crafting/reference/api/client" },
                { text: "NativeCrafting (Server)", link: "/crafting/reference/api/server" },
                { text: "Events", link: "/crafting/reference/events" },
                { text: "Configuration", link: "/crafting/reference/configuration" },
            ],
        },
    ],
};
