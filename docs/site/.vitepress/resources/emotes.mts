import type { Resource } from "./index.mts";

// native-emotes: its pages live in docs/site/emotes/.
export const emotes: Resource = {
    folder: "native-emotes",
    path: "emotes",
    title: "Native Emotes",
    description:
        "An emote wheel, with every resource's emotes, favorites per category, and before and after events.",
    shownAs: ["wheel"],
    beta: true,
    nav: [
        { text: "Guide", link: "/emotes/guide/introduction", activeMatch: "/emotes/guide/" },
        { text: "Emote Wheel", link: "/emotes/wheel/emotes", activeMatch: "/emotes/wheel/" },
        { text: "Reference", link: "/emotes/reference/api/native-emotes", activeMatch: "/emotes/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/emotes/guide/introduction" },
                { text: "Installation", link: "/emotes/guide/installation" },
                { text: "Quick Start", link: "/emotes/guide/quick-start" },
                { text: "Debugging", link: "/emotes/guide/debugging" },
            ],
        },
        {
            text: "Emote Wheel",
            collapsed: false,
            items: [
                { text: "Emotes", link: "/emotes/wheel/emotes" },
                { text: "The Wheel & Slots", link: "/emotes/wheel/slots" },
                { text: "Kit Emotes", link: "/emotes/wheel/kit-emotes" },
                { text: "Opening & Using", link: "/emotes/wheel/using" },
                { text: "Favorites & Manage", link: "/emotes/wheel/favorites" },
                { text: "People Around", link: "/emotes/wheel/reactions" },
                { text: "Gun Spinning", link: "/emotes/wheel/gun-spinning" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeEmotes", link: "/emotes/reference/api/native-emotes" },
                { text: "Events", link: "/emotes/reference/events" },
                { text: "Configuration", link: "/emotes/reference/configuration" },
            ],
        },
    ],
};
