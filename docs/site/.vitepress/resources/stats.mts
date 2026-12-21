import type { Resource } from "./index.mts";

// native-stats: its pages live in docs/site/stats/.
export const stats: Resource = {
    folder: "native-stats",
    path: "stats",
    title: "Native Stats",
    description:
        "The game's own player stats screen, with the player's and the horse's pages filled from the game, and rows, card lines and info boxes from any resource.",
    shownAs: ["app"],
    nav: [
        { text: "Guide", link: "/stats/guide/introduction", activeMatch: "/stats/guide/" },
        { text: "Screen", link: "/stats/screen/pages", activeMatch: "/stats/screen/" },
        { text: "Pause Menu", link: "/stats/pause/flags", activeMatch: "/stats/pause/" },
        { text: "Reference", link: "/stats/reference/api/client", activeMatch: "/stats/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/stats/guide/introduction" },
                { text: "Installation", link: "/stats/guide/installation" },
                { text: "Quick Start", link: "/stats/guide/quick-start" },
                { text: "Debugging", link: "/stats/guide/debugging" },
            ],
        },
        {
            text: "Screen",
            collapsed: false,
            items: [
                { text: "Pages", link: "/stats/screen/pages" },
                { text: "Builders", link: "/stats/screen/builders" },
                { text: "Opening & Closing", link: "/stats/screen/opening" },
            ],
        },
        {
            text: "Pause Menu",
            collapsed: false,
            items: [
                { text: "Pause Menu Flags", link: "/stats/pause/flags" },
                { text: "Total Completion", link: "/stats/pause/completion" },
                { text: "Benchmark Overlay", link: "/stats/pause/benchmark" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeStats (Client)", link: "/stats/reference/api/client" },
                { text: "NativeStats (Server)", link: "/stats/reference/api/server" },
                { text: "Events", link: "/stats/reference/events" },
                { text: "Configuration", link: "/stats/reference/configuration" },
            ],
        },
    ],
};
