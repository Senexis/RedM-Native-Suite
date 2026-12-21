import type { Resource } from "./index.mts";

// native-huntmap: its pages live in docs/site/huntmap/.
export const huntmap: Resource = {
    folder: "native-huntmap",
    path: "huntmap",
    title: "Native Hunt Map",
    description:
        "The game's own hand-drawn hunt map in the player's hands, with 28 areas to mark and draw one by one; the example marks a treasure hunt, and legendary animals as they are unlocked.",
    shownAs: ["world"],
    nav: [
        { text: "Guide", link: "/huntmap/guide/introduction", activeMatch: "/huntmap/guide/" },
        { text: "Hunt Map", link: "/huntmap/display/zones", activeMatch: "/huntmap/display/" },
        { text: "Reference", link: "/huntmap/reference/api/client", activeMatch: "/huntmap/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/huntmap/guide/introduction" },
                { text: "Installation", link: "/huntmap/guide/installation" },
                { text: "Quick Start", link: "/huntmap/guide/quick-start" },
                { text: "Debugging", link: "/huntmap/guide/debugging" },
            ],
        },
        {
            text: "Hunt Map",
            collapsed: false,
            items: [
                { text: "The Marked Areas", link: "/huntmap/display/zones" },
                { text: "The Example's Hunts", link: "/huntmap/display/hunts" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeHuntMap (Client)", link: "/huntmap/reference/api/client" },
                { text: "Events", link: "/huntmap/reference/events" },
                { text: "Configuration", link: "/huntmap/reference/configuration" },
            ],
        },
    ],
};
