import type { Resource } from "./index.mts";

// native-roles: its pages live in docs/site/roles/.
export const roles: Resource = {
    folder: "native-roles",
    path: "roles",
    title: "Native Roles",
    description:
        "The game's own role cards and role pages, with ranks, rank rewards and kits to claim, buy or unlock with tokens, for the game's roles or your own.",
    shownAs: ["app"],
    nav: [
        { text: "Guide", link: "/roles/guide/introduction", activeMatch: "/roles/guide/" },
        { text: "Roles", link: "/roles/roles/roles", activeMatch: "/roles/roles/" },
        { text: "Reference", link: "/roles/reference/api/client", activeMatch: "/roles/reference/" },
    ],
    sidebar: [
        {
            text: "Guide",
            collapsed: false,
            items: [
                { text: "Introduction", link: "/roles/guide/introduction" },
                { text: "Installation", link: "/roles/guide/installation" },
                { text: "Quick Start", link: "/roles/guide/quick-start" },
                { text: "Debugging", link: "/roles/guide/debugging" },
            ],
        },
        {
            text: "Roles",
            collapsed: false,
            items: [
                { text: "Roles, Ranks & Kits", link: "/roles/roles/roles" },
                { text: "Player Actions", link: "/roles/roles/actions" },
                { text: "Your Server's Rules", link: "/roles/roles/server" },
                { text: "Opening the Screens", link: "/roles/roles/opening" },
            ],
        },
        {
            text: "Reference",
            collapsed: false,
            items: [
                { text: "NativeRoles (Client)", link: "/roles/reference/api/client" },
                { text: "Role, Rank & Kit Item Handles", link: "/roles/reference/api/handles" },
                { text: "NativeRoles (Server)", link: "/roles/reference/api/server" },
                { text: "Events", link: "/roles/reference/events" },
                { text: "Configuration", link: "/roles/reference/configuration" },
            ],
        },
    ],
};
