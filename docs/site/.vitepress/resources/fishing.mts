import type { Resource } from "./index.mts";

// native-fishing: its pages live in docs/site/fishing/.
export const fishing: Resource = {
    folder: "native-fishing",
    path: "fishing",
    title: "Native Fishing",
    description:
        "The game's own fish info card, the catch's weight and name over the fish's description, with a setter for each property; the example shows a catch with its own fish, weight and name.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/fishing/guide/introduction", activeMatch: "/fishing/guide/" },
        { text: "Fish Card", link: "/fishing/card/card", activeMatch: "/fishing/card/" },
        { text: "Reference", link: "/fishing/reference/api/client", activeMatch: "/fishing/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/fishing/guide/introduction" },
                { text: "Installation", link: "/fishing/guide/installation" },
                { text: "Quick Start", link: "/fishing/guide/quick-start" },
                { text: "Debugging", link: "/fishing/guide/debugging" },
            ],
        },
        {
            text: "Fish Card",
            collapsed: false,
            items: [
                { text: "The Fish Card", link: "/fishing/card/card" },
                { text: "The Example's Catch", link: "/fishing/card/example" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeFishing (Client)", link: "/fishing/reference/api/client" },
                { text: "Events", link: "/fishing/reference/events" },
                { text: "Configuration", link: "/fishing/reference/configuration" },
            ],
        },
    ],
};
