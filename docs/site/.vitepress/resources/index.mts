// The suite's resources on the docs site. Each resource has its own file here, with its pages in
// docs/site/<path>/ and a home page at docs/site/<path>/index.md. Add a resource to one of the
// groups below for its entry in the top bar's Resources menu, its sections in the top bar, its
// sidebar and its card on the home page. Groups are what the player sees in game, never how the
// code works; resources sort by title within their group.
import type { DefaultTheme } from "vitepress";
import { abilities } from "./abilities.mts";
import { bounties } from "./bounties.mts";
import { business } from "./business.mts";
import { camera } from "./camera.mts";
import { catalog } from "./catalog.mts";
import { crafting } from "./crafting.mts";
import { death } from "./death.mts";
import { documents } from "./documents.mts";
import { emotes } from "./emotes.mts";
import { fasttravel } from "./fasttravel.mts";
import { fishing } from "./fishing.mts";
import { honor } from "./honor.mts";
import { hub } from "./hub.mts";
import { hud } from "./hud.mts";
import { huntmap } from "./huntmap.mts";
import { inspect } from "./inspect.mts";
import { leaderboard } from "./leaderboard.mts";
import { ledger } from "./ledger.mts";
import { lib } from "./lib.mts";
import { lobby } from "./lobby.mts";
import { location } from "./location.mts";
import { locker } from "./locker.mts";
import { map } from "./map.mts";
import { minigames } from "./minigames.mts";
import { missioninfo } from "./missioninfo.mts";
import { objectives } from "./objectives.mts";
import { playermenu } from "./playermenu.mts";
import { playstyle } from "./playstyle.mts";
import { quickselect } from "./quickselect.mts";
import { rank } from "./rank.mts";
import { rewards } from "./rewards.mts";
import { roles } from "./roles.mts";
import { satchel } from "./satchel.mts";
import { shelf } from "./shelf.mts";
import { shop } from "./shop.mts";
import { stats } from "./stats.mts";
import { tithing } from "./tithing.mts";
import { translate } from "./translate.mts";
import { wanted } from "./wanted.mts";

/**
 * How the player sees a UI, for the home page's filters: a menu at the side of the screen, a wheel,
 * a full-screen app that takes over the screen, an overlay on top of play, or a thing in the world
 * (a book, map or board in the player's hands or on a prop).
 */
export type ShownAs = "menu" | "wheel" | "app" | "overlay" | "world";

/** The filter labels of ShownAs, in the order the home page shows them. */
export const shownAsLabels: Record<ShownAs, string> = {
    menu: "Menu",
    wheel: "Wheel",
    app: "Full-Screen App",
    overlay: "Overlay",
    world: "In the World",
};

export interface Resource {
    /** The resource's folder in resources/, such as native-shop. */
    folder: string;
    /** Its folder in docs/site/ and the start of its URLs, such as shop. */
    path: string;
    /** Its name, such as Native Suite. */
    title: string;
    /** One or two sentences on its card on the home page: what it shows and what the example does. */
    description: string;
    /** How the player sees it (one or more), for the home page's filters. */
    shownAs: ShownAs[];
    /** Its sections, shown in the top bar on every page under /<path>/. */
    nav: DefaultTheme.NavItemWithLink[];
    /** Its sidebar, shown on every page under /<path>/. */
    sidebar: DefaultTheme.SidebarItem[];
    /**
     * True while it is built but not yet tested in game: every page under /<path>/ shows the beta
     * banner (theme/BetaBanner.vue).
     */
    beta?: boolean;
}

export interface ResourceGroup {
    /** Its heading in the Resources menu and on the home page, such as Shops & Storage. */
    title: string;
    /** Its resources, in any order: they sort by title. */
    resources: Resource[];
}

const byTitle = (a: Resource, b: Resource) => a.title.localeCompare(b.title, "en");

// In the order a player meets them: what they buy and carry, the wheels, camp, their progress, what
// stays on screen, the map, matches, then the cards and screens that open for one moment. The
// library goes last: server owners only install it, resource authors build on it.
export const groups: ResourceGroup[] = [
    { title: "Shops & Storage", resources: [shop, catalog, crafting, locker, satchel, shelf] },
    { title: "Wheels", resources: [emotes, quickselect] },
    { title: "Camp & Business", resources: [business, ledger, tithing] },
    { title: "Progression", resources: [abilities, honor, hub, rank, rewards, roles, stats] },
    { title: "On-Screen HUD", resources: [camera, location, objectives, playstyle, wanted] },
    { title: "Map & Travel", resources: [bounties, fasttravel, huntmap, map] },
    { title: "Matches & Lobbies", resources: [hud, leaderboard, lobby, minigames, missioninfo, playermenu] },
    { title: "Cards & Screens", resources: [death, documents, fishing, inspect, translate] },
    { title: "Shared Library", resources: [lib] },
].map((group) => ({ ...group, resources: [...group.resources].sort(byTitle) }));

export const resources: Resource[] = groups.flatMap((group) => group.resources);
