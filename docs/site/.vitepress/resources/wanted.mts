import type { Resource } from "./index.mts";

// native-wanted: its pages live in docs/site/wanted/.
export const wanted: Resource = {
    folder: "native-wanted",
    path: "wanted",
    title: "Native Wanted",
    description:
        "The game's own wanted display, the law's messages at the top right and the bounty hunter warning, with a setter for each property; the example plays a sequence of steps without making anyone wanted.",
    shownAs: ["overlay"],
    beta: true,
    nav: [
        { text: "Guide", link: "/wanted/guide/introduction", activeMatch: "/wanted/guide/" },
        { text: "Wanted Display", link: "/wanted/display/messages", activeMatch: "/wanted/display/" },
        { text: "Reference", link: "/wanted/reference/api/client", activeMatch: "/wanted/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/wanted/guide/introduction" },
                { text: "Installation", link: "/wanted/guide/installation" },
                { text: "Quick Start", link: "/wanted/guide/quick-start" },
                { text: "Debugging", link: "/wanted/guide/debugging" },
            ],
        },
        {
            text: "Wanted Display",
            collapsed: false,
            items: [
                { text: "The Law Messages", link: "/wanted/display/messages" },
                { text: "The Bounty Hunter Warning", link: "/wanted/display/warning" },
                { text: "The Bounty Line", link: "/wanted/display/bounty" },
                { text: "The Example's Steps", link: "/wanted/display/steps" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeWanted (Client)", link: "/wanted/reference/api/client" },
                { text: "Events", link: "/wanted/reference/events" },
                { text: "Configuration", link: "/wanted/reference/configuration" },
            ],
        },
    ],
};
