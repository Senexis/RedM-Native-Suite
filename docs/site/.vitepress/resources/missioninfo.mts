import type { Resource } from "./index.mts";

// native-missioninfo: its pages live in docs/site/missioninfo/.
export const missioninfo: Resource = {
    folder: "native-missioninfo",
    path: "missioninfo",
    title: "Native Mission Info",
    description:
        "The game's own mission info screen, a mission's name, picture, description and player count with the lobby's timers and Ready Up prompt, with a setter for each property; the example shows a briefing with a lobby countdown.",
    shownAs: ["app"],
    nav: [
        { text: "Guide", link: "/missioninfo/guide/introduction", activeMatch: "/missioninfo/guide/" },
        { text: "Mission Info Screen", link: "/missioninfo/screen/menu", activeMatch: "/missioninfo/screen/" },
        { text: "Reference", link: "/missioninfo/reference/api/client", activeMatch: "/missioninfo/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/missioninfo/guide/introduction" },
                { text: "Installation", link: "/missioninfo/guide/installation" },
                { text: "Quick Start", link: "/missioninfo/guide/quick-start" },
                { text: "Debugging", link: "/missioninfo/guide/debugging" },
            ],
        },
        {
            text: "Mission Info Screen",
            collapsed: false,
            items: [
                { text: "The Mission Menu", link: "/missioninfo/screen/menu" },
                { text: "The Lobby Panel", link: "/missioninfo/screen/lobby" },
                { text: "The Example's Briefing", link: "/missioninfo/screen/briefing" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeMissionInfo (Client)", link: "/missioninfo/reference/api/client" },
                { text: "Events", link: "/missioninfo/reference/events" },
                { text: "Configuration", link: "/missioninfo/reference/configuration" },
            ],
        },
    ],
};
