import type { Resource } from "./index.mts";

// native-minigames: its pages live in docs/site/minigames/.
export const minigames: Resource = {
    folder: "native-minigames",
    path: "minigames",
    title: "Native Minigames",
    description:
        "The game's own table game HUD for poker, dominoes and five finger fillet, the seats, cards, pot and score timer, with a setter for each property; the example plays Texas hold'em against bots.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/minigames/guide/introduction", activeMatch: "/minigames/guide/" },
        { text: "Table HUD", link: "/minigames/hud/table", activeMatch: "/minigames/hud/" },
        { text: "Reference", link: "/minigames/reference/api/client", activeMatch: "/minigames/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/minigames/guide/introduction" },
                { text: "Installation", link: "/minigames/guide/installation" },
                { text: "Quick Start", link: "/minigames/guide/quick-start" },
                { text: "Debugging", link: "/minigames/guide/debugging" },
            ],
        },
        {
            text: "Table HUD",
            collapsed: false,
            items: [
                { text: "The Table", link: "/minigames/hud/table" },
                { text: "The Seats", link: "/minigames/hud/seats" },
                { text: "The Totals, Timer & Menu", link: "/minigames/hud/totals" },
                { text: "The Fillet Prop", link: "/minigames/hud/fillet" },
                { text: "The Example's Poker", link: "/minigames/hud/poker" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeMinigames (Client)", link: "/minigames/reference/api/client" },
                { text: "Events", link: "/minigames/reference/events" },
                { text: "Configuration", link: "/minigames/reference/configuration" },
            ],
        },
    ],
};
