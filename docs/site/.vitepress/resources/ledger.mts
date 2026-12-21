import type { Resource } from "./index.mts";

// native-ledger: its pages live in docs/site/ledger/.
export const ledger: Resource = {
    folder: "native-ledger",
    path: "ledger",
    title: "Native Ledger",
    description:
        "A camp ledger book on a table, with the gang's contributions and the camp's upgrades, a setter for each property and an event for each price the player picks; the example keeps a camp's funds and upgrades.",
    shownAs: ["world"],
    beta: true,
    nav: [
        { text: "Guide", link: "/ledger/guide/introduction", activeMatch: "/ledger/guide/" },
        { text: "Ledger", link: "/ledger/display/pages", activeMatch: "/ledger/display/" },
        { text: "Reference", link: "/ledger/reference/api/client", activeMatch: "/ledger/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/ledger/guide/introduction" },
                { text: "Installation", link: "/ledger/guide/installation" },
                { text: "Quick Start", link: "/ledger/guide/quick-start" },
                { text: "Debugging", link: "/ledger/guide/debugging" },
            ],
        },
        {
            text: "Ledger",
            collapsed: false,
            items: [
                { text: "The Pages", link: "/ledger/display/pages" },
                { text: "Reading the Book", link: "/ledger/display/reading" },
                { text: "The Example's Camp", link: "/ledger/display/camp" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeLedger (Client)", link: "/ledger/reference/api/client" },
                { text: "Events", link: "/ledger/reference/events" },
                { text: "Configuration", link: "/ledger/reference/configuration" },
            ],
        },
    ],
};
