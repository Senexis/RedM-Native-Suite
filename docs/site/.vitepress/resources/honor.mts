import type { Resource } from "./index.mts";

// native-honor: its pages live in docs/site/honor/.
export const honor: Resource = {
    folder: "native-honor",
    path: "honor",
    title: "Native Honor",
    description:
        "The game's own honor bar, whose icon moves from bad honor to good, set from a client or server script.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/honor/guide/introduction", activeMatch: "/honor/guide/" },
        { text: "Honor Bar", link: "/honor/bar/levels", activeMatch: "/honor/bar/" },
        { text: "Reference", link: "/honor/reference/api/client", activeMatch: "/honor/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/honor/guide/introduction" },
                { text: "Installation", link: "/honor/guide/installation" },
                { text: "Quick Start", link: "/honor/guide/quick-start" },
                { text: "Debugging", link: "/honor/guide/debugging" },
            ],
        },
        {
            text: "Honor Bar",
            collapsed: false,
            items: [
                { text: "Levels", link: "/honor/bar/levels" },
                { text: "Showing the Bar", link: "/honor/bar/showing" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeHonor (Client)", link: "/honor/reference/api/client" },
                { text: "NativeHonor (Server)", link: "/honor/reference/api/server" },
                { text: "Events", link: "/honor/reference/events" },
                { text: "Configuration", link: "/honor/reference/configuration" },
            ],
        },
    ],
};
