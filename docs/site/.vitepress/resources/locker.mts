import type { Resource } from "./index.mts";

// native-locker: its pages live in docs/site/locker/.
export const locker: Resource = {
    folder: "native-locker",
    path: "locker",
    title: "Native Locker",
    description:
        "The game's own weapon locker, with its All, Locker, Horse and Equipped tabs, equip slots and stat bars, where your resource or your server decides each move.",
    shownAs: ["menu"],
    nav: [
        { text: "Guide", link: "/locker/guide/introduction", activeMatch: "/locker/guide/" },
        { text: "Locker", link: "/locker/usage/weapons", activeMatch: "/locker/usage/" },
        { text: "Reference", link: "/locker/reference/api/client", activeMatch: "/locker/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/locker/guide/introduction" },
                { text: "Installation", link: "/locker/guide/installation" },
                { text: "Quick Start", link: "/locker/guide/quick-start" },
                { text: "Debugging", link: "/locker/guide/debugging" },
            ],
        },
        {
            text: "Locker",
            collapsed: false,
            items: [
                { text: "Weapons", link: "/locker/usage/weapons" },
                { text: "Moves", link: "/locker/usage/moves" },
                { text: "From the Server", link: "/locker/usage/server" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeLocker (Client)", link: "/locker/reference/api/client" },
                { text: "NativeLocker (Server)", link: "/locker/reference/api/server" },
                { text: "Events", link: "/locker/reference/events" },
                { text: "Configuration", link: "/locker/reference/configuration" },
            ],
        },
    ],
};
