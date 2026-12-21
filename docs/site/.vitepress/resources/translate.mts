import type { Resource } from "./index.mts";

// native-translate: its pages live in docs/site/translate/.
export const translate: Resource = {
    folder: "native-translate",
    path: "translate",
    title: "Native Translate",
    description:
        "The game's own translation overlay, with a plain page, a catalog item page, a journal page, a newspaper and the poker hands, for letters, notes and books.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/translate/guide/introduction", activeMatch: "/translate/guide/" },
        { text: "Pages", link: "/translate/pages/layouts", activeMatch: "/translate/pages/" },
        { text: "Reference", link: "/translate/reference/api/native-translate", activeMatch: "/translate/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/translate/guide/introduction" },
                { text: "Installation", link: "/translate/guide/installation" },
                { text: "Quick Start", link: "/translate/guide/quick-start" },
                { text: "Debugging", link: "/translate/guide/debugging" },
            ],
        },
        {
            text: "Pages",
            collapsed: false,
            items: [
                { text: "Layouts & Rows", link: "/translate/pages/layouts" },
                { text: "Opening & Closing", link: "/translate/pages/opening" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeTranslate", link: "/translate/reference/api/native-translate" },
                { text: "Configuration", link: "/translate/reference/configuration" },
            ],
        },
    ],
};
