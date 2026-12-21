import type { Resource } from "./index.mts";

// native-rewards: its pages live in docs/site/rewards/.
export const rewards: Resource = {
    folder: "native-rewards",
    path: "rewards",
    title: "Native Rewards",
    description:
        "A season pass page and Progress tile, with ranks, XP, a VIP track and rewards that a server script adds, charges and hands out.",
    shownAs: ["app"],
    nav: [
        { text: "Guide", link: "/rewards/guide/introduction", activeMatch: "/rewards/guide/" },
        { text: "Rewards", link: "/rewards/pass/passes", activeMatch: "/rewards/pass/" },
        { text: "Reference", link: "/rewards/reference/api/client", activeMatch: "/rewards/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/rewards/guide/introduction" },
                { text: "Installation", link: "/rewards/guide/installation" },
                { text: "Quick Start", link: "/rewards/guide/quick-start" },
                { text: "Debugging", link: "/rewards/guide/debugging" },
            ],
        },
        {
            text: "Rewards",
            collapsed: false,
            items: [
                { text: "The Pass, Ranks & Rewards", link: "/rewards/pass/passes" },
                { text: "Player Actions", link: "/rewards/pass/actions" },
                { text: "Your Server's Rules", link: "/rewards/pass/server" },
                { text: "Opening the Page", link: "/rewards/pass/opening" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeRewards (Client)", link: "/rewards/reference/api/client" },
                { text: "Pass, Rank, Reward & Tile Handles", link: "/rewards/reference/api/handles" },
                { text: "NativeRewards (Server)", link: "/rewards/reference/api/server" },
                { text: "Events", link: "/rewards/reference/events" },
                { text: "Configuration", link: "/rewards/reference/configuration" },
            ],
        },
    ],
};
