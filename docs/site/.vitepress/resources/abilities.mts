import type { Resource } from "./index.mts";

// native-abilities: its pages live in docs/site/abilities/.
export const abilities: Resource = {
    folder: "native-abilities",
    path: "abilities",
    title: "Native Abilities",
    description:
        "The game's own ability cards screen, with cards, tiers, ranks and slots that a server script owns and checks.",
    shownAs: ["app"],
    nav: [
        { text: "Guide", link: "/abilities/guide/introduction", activeMatch: "/abilities/guide/" },
        { text: "Abilities", link: "/abilities/cards/cards", activeMatch: "/abilities/cards/" },
        { text: "Reference", link: "/abilities/reference/api/client", activeMatch: "/abilities/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/abilities/guide/introduction" },
                { text: "Installation", link: "/abilities/guide/installation" },
                { text: "Quick Start", link: "/abilities/guide/quick-start" },
                { text: "Debugging", link: "/abilities/guide/debugging" },
            ],
        },
        {
            text: "Abilities",
            collapsed: false,
            items: [
                { text: "Cards & Slots", link: "/abilities/cards/cards" },
                { text: "Player Actions", link: "/abilities/cards/actions" },
                { text: "Your Server's Rules", link: "/abilities/cards/server" },
                { text: "Opening the UI", link: "/abilities/cards/opening" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeAbilities (Client)", link: "/abilities/reference/api/client" },
                { text: "Card, Tier & Slot Handles", link: "/abilities/reference/api/handles" },
                { text: "NativeAbilities (Server)", link: "/abilities/reference/api/server" },
                { text: "Events", link: "/abilities/reference/events" },
                { text: "Configuration", link: "/abilities/reference/configuration" },
            ],
        },
    ],
};
