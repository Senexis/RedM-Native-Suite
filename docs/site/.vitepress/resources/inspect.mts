import type { Resource } from "./index.mts";

// native-inspect: its pages live in docs/site/inspect/.
export const inspect: Resource = {
    folder: "native-inspect",
    path: "inspect",
    title: "Native Inspect",
    description:
        "The game's own weapon inspect card, the weapon's name, its stat bars with their wear, the condition and a tip, with a setter for each property; the example fills it for the held gun.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/inspect/guide/introduction", activeMatch: "/inspect/guide/" },
        { text: "Inspect Card", link: "/inspect/card/card", activeMatch: "/inspect/card/" },
        { text: "Reference", link: "/inspect/reference/api/client", activeMatch: "/inspect/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/inspect/guide/introduction" },
                { text: "Installation", link: "/inspect/guide/installation" },
                { text: "Quick Start", link: "/inspect/guide/quick-start" },
                { text: "Debugging", link: "/inspect/guide/debugging" },
            ],
        },
        {
            text: "Inspect Card",
            collapsed: false,
            items: [
                { text: "The Inspect Card", link: "/inspect/card/card" },
                { text: "The Example's Card", link: "/inspect/card/example" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeInspect (Client)", link: "/inspect/reference/api/client" },
                { text: "Events", link: "/inspect/reference/events" },
                { text: "Configuration", link: "/inspect/reference/configuration" },
            ],
        },
    ],
};
