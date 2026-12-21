import type { Resource } from "./index.mts";

// native-fasttravel: its pages live in docs/site/fasttravel/.
export const fasttravel: Resource = {
    folder: "native-fasttravel",
    path: "fasttravel",
    title: "Native Fast Travel",
    description:
        "The game's own fast travel menu, with destinations and their fares, the region filter, a bounty line, and the move behind a screen fade.",
    shownAs: ["menu"],
    nav: [
        { text: "Guide", link: "/fasttravel/guide/introduction", activeMatch: "/fasttravel/guide/" },
        { text: "Menu", link: "/fasttravel/menu/destinations", activeMatch: "/fasttravel/menu/" },
        { text: "Reference", link: "/fasttravel/reference/api/client", activeMatch: "/fasttravel/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/fasttravel/guide/introduction" },
                { text: "Installation", link: "/fasttravel/guide/installation" },
                { text: "Quick Start", link: "/fasttravel/guide/quick-start" },
                { text: "Debugging", link: "/fasttravel/guide/debugging" },
            ],
        },
        {
            text: "Menu",
            collapsed: false,
            items: [
                { text: "Destinations", link: "/fasttravel/menu/destinations" },
                { text: "Regions", link: "/fasttravel/menu/regions" },
                { text: "Traveling", link: "/fasttravel/menu/traveling" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeFastTravel (Client)", link: "/fasttravel/reference/api/client" },
                { text: "Events", link: "/fasttravel/reference/events" },
                { text: "Configuration", link: "/fasttravel/reference/configuration" },
            ],
        },
    ],
};
