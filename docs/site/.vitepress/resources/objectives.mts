import type { Resource } from "./index.mts";

// native-objectives: its pages live in docs/site/objectives/.
export const objectives: Resource = {
    folder: "native-objectives",
    path: "objectives",
    title: "Native Objectives",
    description:
        "The game's own objective line at the bottom of the screen, with a dot for each step of a job and the failed flash when the player is sent back a step.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/objectives/guide/introduction", activeMatch: "/objectives/guide/" },
        { text: "Objective", link: "/objectives/objective/line", activeMatch: "/objectives/objective/" },
        { text: "Reference", link: "/objectives/reference/api/native-objectives", activeMatch: "/objectives/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/objectives/guide/introduction" },
                { text: "Installation", link: "/objectives/guide/installation" },
                { text: "Quick Start", link: "/objectives/guide/quick-start" },
                { text: "Debugging", link: "/objectives/guide/debugging" },
            ],
        },
        {
            text: "Objective",
            collapsed: false,
            items: [
                { text: "The Line", link: "/objectives/objective/line" },
                { text: "Steps", link: "/objectives/objective/steps" },
                { text: "Who Owns the Line", link: "/objectives/objective/ownership" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeObjectives", link: "/objectives/reference/api/native-objectives" },
                { text: "Events", link: "/objectives/reference/events" },
                { text: "Configuration", link: "/objectives/reference/configuration" },
            ],
        },
    ],
};
