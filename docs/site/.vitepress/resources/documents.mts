import type { Resource } from "./index.mts";

// native-documents: its pages live in docs/site/documents/.
export const documents: Resource = {
    folder: "native-documents",
    path: "documents",
    title: "Native Documents",
    description:
        "The game's documents on their props: the player journal's spreads of pictures with the gang take totals, and a newspaper edition with its dynamic articles; the example puts each in the player's hands.",
    shownAs: ["world"],
    beta: true,
    nav: [
        { text: "Guide", link: "/documents/guide/introduction", activeMatch: "/documents/guide/" },
        { text: "Documents", link: "/documents/display/journal", activeMatch: "/documents/display/" },
        { text: "Reference", link: "/documents/reference/api/native-documents", activeMatch: "/documents/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/documents/guide/introduction" },
                { text: "Installation", link: "/documents/guide/installation" },
                { text: "Quick Start", link: "/documents/guide/quick-start" },
                { text: "Debugging", link: "/documents/guide/debugging" },
            ],
        },
        {
            text: "Documents",
            collapsed: false,
            items: [
                { text: "The Journal", link: "/documents/display/journal" },
                { text: "The Newspaper", link: "/documents/display/newspaper" },
                { text: "The Wanted Poster", link: "/documents/display/poster" },
                { text: "Opening & Closing", link: "/documents/display/opening" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeDocuments", link: "/documents/reference/api/native-documents" },
                { text: "Configuration", link: "/documents/reference/configuration" },
            ],
        },
    ],
};
