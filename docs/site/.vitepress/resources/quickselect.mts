import type { Resource } from "./index.mts";

// native-quickselect: its pages live in docs/site/quickselect/.
export const quickselect: Resource = {
    folder: "native-quickselect",
    path: "quickselect",
    title: "Native Quick Select",
    description:
        "The game's own weapon, item, horse and fishing wheels, with an event for everything the player does in them, your items in the item wheel and the horse panel filled in.",
    shownAs: ["wheel"],
    nav: [
        { text: "Guide", link: "/quickselect/guide/introduction", activeMatch: "/quickselect/guide/" },
        { text: "Wheels", link: "/quickselect/wheels/items", activeMatch: "/quickselect/wheels/" },
        { text: "Reference", link: "/quickselect/reference/api/client", activeMatch: "/quickselect/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/quickselect/guide/introduction" },
                { text: "Installation", link: "/quickselect/guide/installation" },
                { text: "Quick Start", link: "/quickselect/guide/quick-start" },
                { text: "Debugging", link: "/quickselect/guide/debugging" },
            ],
        },
        {
            text: "Wheels",
            collapsed: false,
            items: [
                { text: "Items", link: "/quickselect/wheels/items" },
                { text: "The Horse Panel", link: "/quickselect/wheels/horse" },
                { text: "The Fishing Wheel", link: "/quickselect/wheels/fishing" },
                { text: "Keeping the Wheels Closed", link: "/quickselect/wheels/closing" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeQuickSelect (Client)", link: "/quickselect/reference/api/client" },
                { text: "Events", link: "/quickselect/reference/events" },
                { text: "Configuration", link: "/quickselect/reference/configuration" },
            ],
        },
    ],
};
