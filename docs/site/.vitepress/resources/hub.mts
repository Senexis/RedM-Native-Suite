import type { Resource } from "./index.mts";

// native-hub: its pages live in docs/site/hub/.
export const hub: Resource = {
    folder: "native-hub",
    path: "hub",
    title: "Native Hub",
    description:
        "The game's own online hub page, with its rewards tile, and its coupons page, with coupons that a script adds and decides what using one does.",
    shownAs: ["app"],
    beta: true,
    nav: [
        { text: "Guide", link: "/hub/guide/introduction", activeMatch: "/hub/guide/" },
        { text: "Pages", link: "/hub/pages/hub", activeMatch: "/hub/pages/" },
        { text: "Reference", link: "/hub/reference/api/native-hub", activeMatch: "/hub/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/hub/guide/introduction" },
                { text: "Installation", link: "/hub/guide/installation" },
                { text: "Quick Start", link: "/hub/guide/quick-start" },
                { text: "Debugging", link: "/hub/guide/debugging" },
            ],
        },
        {
            text: "Pages",
            collapsed: false,
            items: [
                { text: "The Hub & Rewards Tile", link: "/hub/pages/hub" },
                { text: "Coupons", link: "/hub/pages/coupons" },
                { text: "What the Game Keeps", link: "/hub/pages/limits" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeHub", link: "/hub/reference/api/native-hub" },
                { text: "Events", link: "/hub/reference/events" },
                { text: "Configuration", link: "/hub/reference/configuration" },
            ],
        },
    ],
};
