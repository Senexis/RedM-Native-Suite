// The docs site's theme: VitePress's default theme, plus the top bar's per-resource sections, the
// beta banners and the home page's resource cards by group
import { h } from "vue";
import type { Theme } from "vitepress";
import DefaultTheme from "vitepress/theme";
import ResourceNav from "./ResourceNav.vue";
import BetaBanner from "./BetaBanner.vue";
import Beta from "./Beta.vue";
import ResourceCards from "./ResourceCards.vue";
import "./beta.css";

export default {
    extends: DefaultTheme,
    Layout: () =>
        h(DefaultTheme.Layout, null, {
            "doc-before": () => h(BetaBanner),
            "home-hero-before": () => h(BetaBanner),
        }),
    enhanceApp({ app }) {
        app.component("ResourceNav", ResourceNav);
        app.component("Beta", Beta);
        app.component("ResourceCards", ResourceCards);
    },
} satisfies Theme;
