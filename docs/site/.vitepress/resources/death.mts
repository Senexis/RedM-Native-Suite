import type { Resource } from "./index.mts";

// native-death: its pages live in docs/site/death/.
export const death: Resource = {
    folder: "native-death",
    path: "death",
    title: "Native Death",
    description:
        "The game's own death screen, who killed the player and how, and its respawn prompts, with a setter for each property; the example shows it on a death and respawns the player.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/death/guide/introduction", activeMatch: "/death/guide/" },
        { text: "Death Screen", link: "/death/screen/screen", activeMatch: "/death/screen/" },
        { text: "Reference", link: "/death/reference/api/client", activeMatch: "/death/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/death/guide/introduction" },
                { text: "Installation", link: "/death/guide/installation" },
                { text: "Quick Start", link: "/death/guide/quick-start" },
                { text: "Debugging", link: "/death/guide/debugging" },
            ],
        },
        {
            text: "Death Screen",
            collapsed: false,
            items: [
                { text: "The Screen", link: "/death/screen/screen" },
                { text: "The Prompts", link: "/death/screen/prompts" },
                { text: "The Example's Rules", link: "/death/screen/rules" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeDeath (Client)", link: "/death/reference/api/client" },
                { text: "Events", link: "/death/reference/events" },
                { text: "Configuration", link: "/death/reference/configuration" },
            ],
        },
    ],
};
