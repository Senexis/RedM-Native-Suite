import type { Resource } from "./index.mts";

// native-camera: its pages live in docs/site/camera/.
export const camera: Resource = {
    folder: "native-camera",
    path: "camera",
    title: "Native Camera",
    description:
        "The game's own camera display, the camera roll and the photo mode lines, with a setter for each property; the example raises a camera with its own roll and filters.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/camera/guide/introduction", activeMatch: "/camera/guide/" },
        { text: "Camera Display", link: "/camera/display/display", activeMatch: "/camera/display/" },
        { text: "Reference", link: "/camera/reference/api/client", activeMatch: "/camera/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/camera/guide/introduction" },
                { text: "Installation", link: "/camera/guide/installation" },
                { text: "Quick Start", link: "/camera/guide/quick-start" },
                { text: "Debugging", link: "/camera/guide/debugging" },
            ],
        },
        {
            text: "Camera Display",
            collapsed: false,
            items: [
                { text: "The Camera Display", link: "/camera/display/display" },
                { text: "The Example's Camera", link: "/camera/display/example" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeCamera (Client)", link: "/camera/reference/api/client" },
                { text: "Events", link: "/camera/reference/events" },
                { text: "Configuration", link: "/camera/reference/configuration" },
            ],
        },
    ],
};
