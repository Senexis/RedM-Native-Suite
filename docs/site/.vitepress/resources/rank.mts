import type { Resource } from "./index.mts";

// native-rank: its pages live in docs/site/rank/.
export const rank: Resource = {
    folder: "native-rank",
    path: "rank",
    title: "Native Rank",
    description:
        "The game's own rank bar in the weapon wheel, with the rank shield, the XP header and the XP meter, set from the client or the server.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/rank/guide/introduction", activeMatch: "/rank/guide/" },
        { text: "Rank Bar", link: "/rank/bar/values", activeMatch: "/rank/bar/" },
        { text: "Reference", link: "/rank/reference/api/client", activeMatch: "/rank/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/rank/guide/introduction" },
                { text: "Installation", link: "/rank/guide/installation" },
                { text: "Quick Start", link: "/rank/guide/quick-start" },
                { text: "Debugging", link: "/rank/guide/debugging" },
            ],
        },
        {
            text: "Rank Bar",
            collapsed: false,
            items: [
                { text: "The Bar's Keys", link: "/rank/bar/values" },
                { text: "From the Server", link: "/rank/bar/server" },
                { text: "Who Owns the Bar", link: "/rank/bar/ownership" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeRank (Client)", link: "/rank/reference/api/client" },
                { text: "NativeRank (Server)", link: "/rank/reference/api/server" },
                { text: "Configuration", link: "/rank/reference/configuration" },
            ],
        },
    ],
};
