import type { Resource } from "./index.mts";

// native-bounties: its pages live in docs/site/bounties/.
export const bounties: Resource = {
    folder: "native-bounties",
    path: "bounties",
    title: "Native Bounties",
    description:
        "The game's own bounty board, the wanted posters and legendary bounty posters on the board's props, with a setter for each property and the board's prompts as events; the example takes, reads and turns bounties.",
    shownAs: ["world"],
    nav: [
        { text: "Guide", link: "/bounties/guide/introduction", activeMatch: "/bounties/guide/" },
        { text: "Bounty Board", link: "/bounties/board/posters", activeMatch: "/bounties/board/" },
        { text: "Reference", link: "/bounties/reference/api/client", activeMatch: "/bounties/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/bounties/guide/introduction" },
                { text: "Installation", link: "/bounties/guide/installation" },
                { text: "Quick Start", link: "/bounties/guide/quick-start" },
                { text: "Debugging", link: "/bounties/guide/debugging" },
            ],
        },
        {
            text: "Bounty Board",
            collapsed: false,
            items: [
                { text: "The Posters", link: "/bounties/board/posters" },
                { text: "Browsing the Board", link: "/bounties/board/browsing" },
                { text: "The Example's Board", link: "/bounties/board/example" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeBounties (Client)", link: "/bounties/reference/api/client" },
                { text: "Events", link: "/bounties/reference/events" },
                { text: "Configuration", link: "/bounties/reference/configuration" },
            ],
        },
    ],
};
