import type { Resource } from "./index.mts";

// native-map: its pages live in docs/site/map/.
export const map: Resource = {
    folder: "native-map",
    path: "map",
    title: "Native Map",
    description:
        "The game's own pause map, with info cards for your blips, the game's town cards, a job card's prompt, tags under the cursor and the footer that names where it is.",
    shownAs: ["app"],
    nav: [
        { text: "Guide", link: "/map/guide/introduction", activeMatch: "/map/guide/" },
        { text: "Map", link: "/map/features/cards", activeMatch: "/map/features/" },
        { text: "Reference", link: "/map/reference/api/client", activeMatch: "/map/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/map/guide/introduction" },
                { text: "Installation", link: "/map/guide/installation" },
                { text: "Quick Start", link: "/map/guide/quick-start" },
                { text: "Debugging", link: "/map/guide/debugging" },
            ],
        },
        {
            text: "Map",
            collapsed: false,
            items: [
                { text: "Cards", link: "/map/features/cards" },
                { text: "Town Cards", link: "/map/features/towns" },
                { text: "Zones & the Footer", link: "/map/features/zones" },
                { text: "Opening", link: "/map/features/opening" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeMap (Client)", link: "/map/reference/api/client" },
                { text: "Events", link: "/map/reference/events" },
                { text: "Configuration", link: "/map/reference/configuration" },
            ],
        },
    ],
};
