import { existsSync } from "node:fs";
import { defineConfig } from "vitepress";
import { groups, resources, shownAsLabels } from "./resources/index.mts";

const repository = "https://github.com/Senexis/RedM-Native-Suite";

export default defineConfig({
    title: "Native Suite",
    description: "The game's own UI for any RedM resource",
    lang: "en-US",
    base: "/RedM-Native-Suite/",
    cleanUrls: true,
    lastUpdated: true,
    head: [["link", { rel: "icon", href: "/RedM-Native-Suite/favicon.svg" }]],

    themeConfig: {
        logo: "/favicon.svg",

        // The sections of the resource being read (theme/ResourceNav.vue picks them by the page's
        // path), one menu that lists every resource by group, then what the whole suite shares
        nav: [
            {
                component: "ResourceNav",
                props: { resources: resources.map((resource) => ({ path: resource.path, nav: resource.nav })) },
            },
            {
                text: "Resources",
                activeMatch: `^/(${resources.map((resource) => resource.path).join("|")})/`,
                items: groups.map((group) => ({
                    text: group.title,
                    items: group.resources.map((resource) => ({
                        text: resource.title,
                        link: `/${resource.path}/`,
                        activeMatch: `/${resource.path}/`,
                    })),
                })),
            },
            { text: "Changelog", link: "/changelog" },
            {
                text: "About",
                items: [
                    { text: "Contributors", link: "/about/contributors" },
                    { text: "Releases", link: `${repository}/releases` },
                ],
            },
        ],

        // One sidebar per resource, under its own path; the shared pages have none
        sidebar: Object.fromEntries(resources.map((resource) => [`/${resource.path}/`, resource.sidebar])),

        // The home page's resource cards, by group, and what its filters read (theme/ResourceCards.vue).
        // A resource has a server API when it ships server/api.lua.
        resourceGroups: groups.map((group) => ({
            title: group.title,
            resources: group.resources.map((resource) => ({
                path: resource.path,
                title: resource.title,
                description: resource.description,
                shownAs: resource.shownAs,
                server: existsSync(new URL(`../../../resources/${resource.folder}/server/api.lua`, import.meta.url)),
                beta: resource.beta ?? false,
            })),
        })),
        shownAsLabels,

        // The resources that show the beta banner on every page (their `beta` in resources/)
        betaResources: resources
            .filter((resource) => resource.beta)
            .map((resource) => ({ path: resource.path, title: resource.title })),

        outline: { level: [2, 3] },
        search: { provider: "local" },
        socialLinks: [{ icon: "github", link: repository }],
        editLink: {
            // A page written from another file names that file in its frontmatter (editSource), such
            // as the API pages and the changelog. This runs in the browser, where the repository
            // constant does not exist, so the URL is written out.
            pattern: ({ filePath, frontmatter }) => {
                const edit = "https://github.com/Senexis/RedM-Native-Suite/edit/main/";
                return edit + (frontmatter.editSource ?? "docs/site/" + filePath);
            },
            text: "Edit this page on GitHub",
        },
        lastUpdated: {
            text: "Last updated",
            formatOptions: { dateStyle: "medium", timeStyle: "short" },
        },
        footer: {
            message: `Released under the <a href="${repository}/blob/main/LICENSE.md">GNU General Public License v3.0</a>.`,
            copyright: [
                `Copyright © ${new Date().getFullYear()} Senexis.`,
                "Red Dead Redemption, Red Dead Redemption 2, Red Dead Online and all related names, art,",
                "UI and game assets are the property of Rockstar Games, and all rights belong to them.",
                "This project is not affiliated with or endorsed by Rockstar Games.",
            ].join(" "),
        },
    },
});
