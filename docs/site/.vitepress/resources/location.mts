import type { Resource } from "./index.mts";

// native-location: its pages live in docs/site/location/.
export const location: Resource = {
    folder: "native-location",
    path: "location",
    title: "Native Location",
    description:
        "The game's own location bar, the place name and the time or a warning under it, with a setter for each property; the example runs a full set of rules over region volumes.",
    shownAs: ["overlay"],
    nav: [
        { text: "Guide", link: "/location/guide/introduction", activeMatch: "/location/guide/" },
        { text: "Location Bar", link: "/location/bar/bar", activeMatch: "/location/bar/" },
        { text: "Reference", link: "/location/reference/api/client", activeMatch: "/location/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/location/guide/introduction" },
                { text: "Installation", link: "/location/guide/installation" },
                { text: "Quick Start", link: "/location/guide/quick-start" },
                { text: "Debugging", link: "/location/guide/debugging" },
            ],
        },
        {
            text: "Location Bar",
            collapsed: false,
            items: [
                { text: "The Location Bar", link: "/location/bar/bar" },
                { text: "The Example's Rules", link: "/location/bar/rules" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeLocation (Client)", link: "/location/reference/api/client" },
                { text: "Events", link: "/location/reference/events" },
                { text: "Configuration", link: "/location/reference/configuration" },
            ],
        },
    ],
};
