import type { Resource } from "./index.mts";

// native-tithing: its pages live in docs/site/tithing/.
export const tithing: Resource = {
    folder: "native-tithing",
    path: "tithing",
    title: "Native Tithing",
    description:
        "The game's own tithing panel, with a camp's funds, the player's cash and the camp's supply levels, for any shared pot of money.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/tithing/guide/introduction", activeMatch: "/tithing/guide/" },
        { text: "Panel", link: "/tithing/panel/keys", activeMatch: "/tithing/panel/" },
        { text: "Reference", link: "/tithing/reference/api/native-tithing", activeMatch: "/tithing/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/tithing/guide/introduction" },
                { text: "Installation", link: "/tithing/guide/installation" },
                { text: "Quick Start", link: "/tithing/guide/quick-start" },
                { text: "Debugging", link: "/tithing/guide/debugging" },
            ],
        },
        {
            text: "Panel",
            collapsed: false,
            items: [
                { text: "The Panel", link: "/tithing/panel/keys" },
                { text: "Who Owns the Panel", link: "/tithing/panel/ownership" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeTithing", link: "/tithing/reference/api/native-tithing" },
                { text: "Events", link: "/tithing/reference/events" },
                { text: "Configuration", link: "/tithing/reference/configuration" },
            ],
        },
    ],
};
