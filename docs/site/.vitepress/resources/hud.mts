import type { Resource } from "./index.mts";

// native-hud: its pages live in docs/site/hud/.
export const hud: Resource = {
    folder: "native-hud",
    path: "hud",
    title: "Native HUD",
    description:
        "The game's own multiplayer match HUD, with a timer, team scores, a tug bar, round meters, avatars, the countdown and the wrong-way warning.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/hud/guide/introduction", activeMatch: "/hud/guide/" },
        { text: "HUD", link: "/hud/parts/layouts", activeMatch: "/hud/parts/" },
        { text: "Reference", link: "/hud/reference/api/native-hud", activeMatch: "/hud/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/hud/guide/introduction" },
                { text: "Installation", link: "/hud/guide/installation" },
                { text: "Quick Start", link: "/hud/guide/quick-start" },
                { text: "Debugging", link: "/hud/guide/debugging" },
            ],
        },
        {
            text: "HUD",
            collapsed: false,
            items: [
                { text: "Layouts", link: "/hud/parts/layouts" },
                { text: "Timer & Message", link: "/hud/parts/timer" },
                { text: "Scores & Tug Bar", link: "/hud/parts/scores" },
                { text: "Meters & Avatars", link: "/hud/parts/meters" },
                { text: "Countdowns & Wrong Way", link: "/hud/parts/countdown" },
                { text: "Corner Lines", link: "/hud/parts/corner" },
                { text: "Capitale Counter", link: "/hud/parts/capitale" },
                { text: "Score Stack", link: "/hud/parts/stack" },
                { text: "Match Screens", link: "/hud/parts/match-screens" },
                { text: "Bait Counter", link: "/hud/parts/bait-counter" },
                { text: "Who Owns the HUD", link: "/hud/parts/ownership" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeHud", link: "/hud/reference/api/native-hud" },
                { text: "Events", link: "/hud/reference/events" },
                { text: "Configuration", link: "/hud/reference/configuration" },
            ],
        },
    ],
};
