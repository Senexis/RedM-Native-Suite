import type { Resource } from "./index.mts";

// native-playermenu: its pages live in docs/site/playermenu/.
export const playermenu: Resource = {
    folder: "native-playermenu",
    path: "playermenu",
    title: "Native Player Menu",
    description:
        "The game's own player menu, its root page, camp, stables, online options, jobs, Quick Join, emote, walk style, gun spinning, players, posse, mission and invites pages, with a setter for each property and an event for each row picked; the example sets up a camp, a posse and a stable and prints what you pick.",
    shownAs: ["menu"],
    nav: [
        { text: "Guide", link: "/playermenu/guide/introduction", activeMatch: "/playermenu/guide/" },
        { text: "Player Menu", link: "/playermenu/menu/root", activeMatch: "/playermenu/menu/" },
        { text: "Reference", link: "/playermenu/reference/api/client", activeMatch: "/playermenu/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/playermenu/guide/introduction" },
                { text: "Installation", link: "/playermenu/guide/installation" },
                { text: "Quick Start", link: "/playermenu/guide/quick-start" },
                { text: "Debugging", link: "/playermenu/guide/debugging" },
            ],
        },
        {
            text: "Player Menu",
            collapsed: false,
            items: [
                { text: "The Root Page", link: "/playermenu/menu/root" },
                { text: "The Camp Pages", link: "/playermenu/menu/camp" },
                { text: "Online Options & Jobs", link: "/playermenu/menu/options" },
                { text: "Quick Join, Emotes & Styles", link: "/playermenu/menu/lists" },
                { text: "Players", link: "/playermenu/menu/players" },
                { text: "Posse", link: "/playermenu/menu/posse" },
                { text: "Stables", link: "/playermenu/menu/stables" },
                { text: "Mission Menus", link: "/playermenu/menu/missions" },
                { text: "Invites", link: "/playermenu/menu/invites" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativePlayerMenu (Client)", link: "/playermenu/reference/api/client" },
                { text: "Events", link: "/playermenu/reference/events" },
                { text: "Configuration", link: "/playermenu/reference/configuration" },
            ],
        },
    ],
};
