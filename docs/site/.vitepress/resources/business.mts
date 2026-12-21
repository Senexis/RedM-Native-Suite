import type { Resource } from "./index.mts";

// native-business: its pages live in docs/site/business/.
export const business: Resource = {
    folder: "native-business",
    path: "business",
    title: "Native Business",
    description:
        "The game's own business HUDs, with the trader's materials and goods, the camp stew pot's quality and the moonshiner's mash, flavor and bottles.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/business/guide/introduction", activeMatch: "/business/guide/" },
        { text: "Boards", link: "/business/boards/trader", activeMatch: "/business/boards/" },
        { text: "Trader Menu", link: "/business/menus/trader-menu", activeMatch: "/business/menus/" },
        { text: "Reference", link: "/business/reference/api/native-business", activeMatch: "/business/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/business/guide/introduction" },
                { text: "Installation", link: "/business/guide/installation" },
                { text: "Quick Start", link: "/business/guide/quick-start" },
                { text: "Debugging", link: "/business/guide/debugging" },
            ],
        },
        {
            text: "Boards",
            collapsed: false,
            items: [
                { text: "Trader", link: "/business/boards/trader" },
                { text: "Stew Pot", link: "/business/boards/stew-pot" },
                { text: "Moonshine", link: "/business/boards/moonshine" },
                { text: "Bars", link: "/business/boards/bars" },
                { text: "Who Owns the Board", link: "/business/boards/ownership" },
            ],
        },
        {
            text: "Menus",
            collapsed: false,
            items: [{ text: "Trader Menu", link: "/business/menus/trader-menu" }],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeBusiness", link: "/business/reference/api/native-business" },
                { text: "Events", link: "/business/reference/events" },
                { text: "Configuration", link: "/business/reference/configuration" },
            ],
        },
    ],
};
