import type { Resource } from "./index.mts";

// native-shelf: its pages live in docs/site/shelf/.
export const shelf: Resource = {
    folder: "native-shelf",
    path: "shelf",
    title: "Native Shelf",
    description:
        "The game's own store shelves: the prompts on each good with your prices, the store mode, the examine card's ammo line and price footer, and events when the player buys, steals or puts a good back.",
    shownAs: ["world"],
    beta: true,
    nav: [
        { text: "Guide", link: "/shelf/guide/introduction", activeMatch: "/shelf/guide/" },
        { text: "Pages", link: "/shelf/pages/items", activeMatch: "/shelf/pages/" },
        { text: "Reference", link: "/shelf/reference/api/native-shelf", activeMatch: "/shelf/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/shelf/guide/introduction" },
                { text: "Installation", link: "/shelf/guide/installation" },
                { text: "Quick Start", link: "/shelf/guide/quick-start" },
                { text: "Debugging", link: "/shelf/guide/debugging" },
            ],
        },
        {
            text: "Pages",
            collapsed: false,
            items: [
                { text: "Items & the Store Mode", link: "/shelf/pages/items" },
                { text: "What the Game Keeps", link: "/shelf/pages/limits" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeShelf", link: "/shelf/reference/api/native-shelf" },
                { text: "Events", link: "/shelf/reference/events" },
                { text: "Configuration", link: "/shelf/reference/configuration" },
            ],
        },
    ],
};
