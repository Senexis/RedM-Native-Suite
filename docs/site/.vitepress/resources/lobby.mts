import type { Resource } from "./index.mts";

// native-lobby: its pages live in docs/site/lobby/.
export const lobby: Resource = {
    folder: "native-lobby",
    path: "lobby",
    title: "Native Lobby",
    description:
        "The game's own pre-match lobbies menu, its teams, players, player options, game options, outfits, Ready Up and leave alert, with a setter for each property; the example plays a team shootout lobby with sample players.",
    shownAs: ["menu"],
    nav: [
        { text: "Guide", link: "/lobby/guide/introduction", activeMatch: "/lobby/guide/" },
        { text: "Lobby Menu", link: "/lobby/menu/main", activeMatch: "/lobby/menu/" },
        { text: "Reference", link: "/lobby/reference/api/client", activeMatch: "/lobby/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/lobby/guide/introduction" },
                { text: "Installation", link: "/lobby/guide/installation" },
                { text: "Quick Start", link: "/lobby/guide/quick-start" },
                { text: "Debugging", link: "/lobby/guide/debugging" },
            ],
        },
        {
            text: "Lobby Menu",
            collapsed: false,
            items: [
                { text: "The Main Page", link: "/lobby/menu/main" },
                { text: "Teams & Players", link: "/lobby/menu/players" },
                { text: "Options & Outfits", link: "/lobby/menu/options" },
                { text: "Stable & Inventory", link: "/lobby/menu/stable" },
                { text: "Loadout & Purchases", link: "/lobby/menu/loadout" },
                { text: "Missions & Invites", link: "/lobby/menu/missions" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeLobby (Client)", link: "/lobby/reference/api/client" },
                { text: "Events", link: "/lobby/reference/events" },
                { text: "Configuration", link: "/lobby/reference/configuration" },
            ],
        },
    ],
};
