import type { Resource } from "./index.mts";

// native-leaderboard: its pages live in docs/site/leaderboard/.
export const leaderboard: Resource = {
    folder: "native-leaderboard",
    path: "leaderboard",
    title: "Native Leaderboard",
    description:
        "The game's own match leaderboard, with standings players hold a key to see, a results screen with its vote and prompts, and the HUD's mini leaderboard.",
    shownAs: ["overlay", "app"],
    nav: [
        { text: "Guide", link: "/leaderboard/guide/introduction", activeMatch: "/leaderboard/guide/" },
        { text: "Board", link: "/leaderboard/board/rows", activeMatch: "/leaderboard/board/" },
        { text: "Reference", link: "/leaderboard/reference/api/native-leaderboard", activeMatch: "/leaderboard/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/leaderboard/guide/introduction" },
                { text: "Installation", link: "/leaderboard/guide/installation" },
                { text: "Quick Start", link: "/leaderboard/guide/quick-start" },
                { text: "Debugging", link: "/leaderboard/guide/debugging" },
            ],
        },
        {
            text: "Board",
            collapsed: false,
            items: [
                { text: "Rows", link: "/leaderboard/board/rows" },
                { text: "Results", link: "/leaderboard/board/results" },
                { text: "Screens", link: "/leaderboard/board/screens" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeLeaderboard", link: "/leaderboard/reference/api/native-leaderboard" },
                { text: "Events", link: "/leaderboard/reference/events" },
                { text: "Configuration", link: "/leaderboard/reference/configuration" },
            ],
        },
    ],
};
