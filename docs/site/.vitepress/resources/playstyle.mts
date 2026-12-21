import type { Resource } from "./index.mts";

// native-playstyle: its pages live in docs/site/playstyle/.
export const playstyle: Resource = {
    folder: "native-playstyle",
    path: "playstyle",
    title: "Native Playstyle",
    description:
        "The game's own passive icon by the minimap, with a setter for each binding and playstyle tickers; the example runs a Defensive playstyle.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/playstyle/guide/introduction", activeMatch: "/playstyle/guide/" },
        { text: "Playstyle", link: "/playstyle/playstyle/icon", activeMatch: "/playstyle/playstyle/" },
        { text: "Reference", link: "/playstyle/reference/api/client", activeMatch: "/playstyle/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/playstyle/guide/introduction" },
                { text: "Installation", link: "/playstyle/guide/installation" },
                { text: "Quick Start", link: "/playstyle/guide/quick-start" },
                { text: "Debugging", link: "/playstyle/guide/debugging" },
            ],
        },
        {
            text: "Playstyle",
            collapsed: false,
            items: [
                { text: "The Passive Icon", link: "/playstyle/playstyle/icon" },
                { text: "Tickers", link: "/playstyle/playstyle/tickers" },
                { text: "The Example's Playstyle", link: "/playstyle/playstyle/modes" },
                { text: "Switching", link: "/playstyle/playstyle/switching" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativePlaystyle (Client)", link: "/playstyle/reference/api/client" },
                { text: "Events", link: "/playstyle/reference/events" },
                { text: "Configuration", link: "/playstyle/reference/configuration" },
            ],
        },
    ],
};
