import type { Resource } from "./index.mts";

// native-lib: its pages live in docs/site/lib/.
export const lib: Resource = {
    folder: "native-lib",
    path: "lib",
    title: "Native Lib",
    description:
        "The shared library every suite resource is built on. Install it first; read here for the settings and interrupts every resource shares, or to build a resource of your own on it.",
    shownAs: [],
    nav: [
        { text: "Guide", link: "/lib/guide/introduction", activeMatch: "/lib/guide/" },
        { text: "Building on It", link: "/lib/building/overview", activeMatch: "/lib/building/" },
        { text: "Reference", link: "/lib/reference/api/native-lib", activeMatch: "/lib/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/lib/guide/introduction" },
                { text: "Installing the Suite", link: "/lib/guide/installation" },
                { text: "Shared Settings", link: "/lib/guide/settings" },
                { text: "Interrupts", link: "/lib/guide/interrupts" },
                { text: "Languages & Units", link: "/lib/guide/languages" },
                { text: "Debugging", link: "/lib/guide/debugging" },
            ],
        },
        {
            text: "Building on It",
            collapsed: false,
            items: [
                { text: "Overview", link: "/lib/building/overview" },
                { text: "Texts & Translations", link: "/lib/building/texts" },
                { text: "Feed Messages", link: "/lib/building/feed" },
                { text: "Gamer Tags", link: "/lib/building/gamer-tags" },
                { text: "Prompts", link: "/lib/building/prompts" },
                { text: "UI Natives", link: "/lib/building/natives" },
                { text: "Server Calls", link: "/lib/building/server-calls" },
                { text: "Your Own API", link: "/lib/building/consumers" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeLib", link: "/lib/reference/api/native-lib" },
                { text: "Texts & Formats", link: "/lib/reference/api/texts" },
                { text: "UI Apps & Databinding", link: "/lib/reference/api/ui" },
                { text: "UI Natives", link: "/lib/reference/api/natives" },
                { text: "Game Data", link: "/lib/reference/api/game" },
                { text: "Interrupts, Settings & Consumers", link: "/lib/reference/api/resources" },
                { text: "NativeLib (Server)", link: "/lib/reference/api/server" },
                { text: "Events", link: "/lib/reference/events" },
            ],
        },
    ],
};
