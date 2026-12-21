<script setup lang="ts">
// The home page's resource cards, one section per group of .vitepress/resources/index.mts, each
// sorted by title, with filters above them: a name search, how the UI is shown, and only those
// with a server API or in beta. Filters within one row add up (Menu or Wheel), rows narrow
// each other (Menu and Server API). The picks are kept in the page's query string, so a filtered
// list can be linked, such as /?shown=overlay&server.
import { computed, onMounted, ref, watch } from "vue";
import { useData } from "vitepress";
import VPFeature from "vitepress/dist/client/theme-default/components/VPFeature.vue";

interface Card {
    path: string;
    title: string;
    description: string;
    shownAs: string[];
    server: boolean;
    beta: boolean;
}

interface Group {
    title: string;
    resources: Card[];
}

const { theme } = useData();
const groups: Group[] = theme.value.resourceGroups ?? [];
const shownAsLabels: Record<string, string> = theme.value.shownAsLabels ?? {};
const total = groups.reduce((count, group) => count + group.resources.length, 0);

const search = ref("");
const shown = ref<string[]>([]);
const server = ref(false);
const beta = ref(false);

const active = computed(() => search.value !== "" || shown.value.length > 0 || server.value || beta.value);

function matches(card: Card): boolean {
    const words = search.value.trim().toLowerCase();
    if (words && !`${card.title} ${card.description}`.toLowerCase().includes(words)) return false;
    if (shown.value.length > 0 && !card.shownAs.some((kind) => shown.value.includes(kind))) return false;
    if (server.value && !card.server) return false;
    if (beta.value && !card.beta) return false;
    return true;
}

const visible = computed(() =>
    groups
        .map((group) => ({ title: group.title, resources: group.resources.filter(matches) }))
        .filter((group) => group.resources.length > 0),
);
const count = computed(() => visible.value.reduce((sum, group) => sum + group.resources.length, 0));

function toggleShown(kind: string) {
    shown.value = shown.value.includes(kind) ? shown.value.filter((k) => k !== kind) : [...shown.value, kind];
}

function clear() {
    search.value = "";
    shown.value = [];
    server.value = false;
    beta.value = false;
}

function slug(text: string): string {
    return text.toLowerCase().replace(/[^a-z]+/g, "-");
}

// The query string holds the picks: ?q=map&shown=menu,app&server&beta
onMounted(() => {
    const query = new URLSearchParams(window.location.search);
    search.value = query.get("q") ?? "";
    shown.value = (query.get("shown") ?? "").split(",").filter((kind) => kind in shownAsLabels);
    server.value = query.has("server");
    beta.value = query.has("beta");

    watch([search, shown, server, beta], () => {
        const parts: string[] = [];
        if (search.value) parts.push(`q=${encodeURIComponent(search.value)}`);
        if (shown.value.length > 0) parts.push(`shown=${shown.value.join(",")}`);
        if (server.value) parts.push("server");
        if (beta.value) parts.push("beta");
        const url = window.location.pathname + (parts.length > 0 ? `?${parts.join("&")}` : "") + window.location.hash;
        window.history.replaceState(window.history.state, "", url);
    });
});
</script>

<template>
    <div class="resource-cards">
        <div class="resource-filters" role="search">
            <input
                v-model="search"
                class="resource-search"
                type="search"
                placeholder="Find a resource"
                aria-label="Find a resource by name or description"
            />
            <div class="resource-filter-row">
                <span class="resource-filter-label">Shown as</span>
                <button
                    v-for="(label, kind) in shownAsLabels"
                    :key="kind"
                    type="button"
                    class="resource-chip"
                    :aria-pressed="shown.includes(kind)"
                    @click="toggleShown(kind)"
                >
                    {{ label }}
                </button>
            </div>
            <div class="resource-filter-row">
                <span class="resource-filter-label">Only</span>
                <button type="button" class="resource-chip" :aria-pressed="server" @click="server = !server">
                    Server API
                </button>
                <button type="button" class="resource-chip" :aria-pressed="beta" @click="beta = !beta">
                    Beta
                </button>
            </div>
            <p class="resource-count" aria-live="polite">
                <template v-if="active">
                    {{ count }} of {{ total }} resources
                    <button type="button" class="resource-clear" @click="clear">Clear filters</button>
                </template>
                <template v-else>{{ total }} resources</template>
            </p>
        </div>

        <section v-for="group in visible" :key="group.title" class="resource-group">
            <h2 :id="slug(group.title)" class="resource-group-title">{{ group.title }}</h2>
            <div class="resource-group-items">
                <div v-for="resource in group.resources" :key="resource.path" class="resource-group-item">
                    <VPFeature
                        :title="resource.title"
                        :details="resource.description"
                        :link="`/${resource.path}/`"
                        link-text="Read the docs"
                    />
                    <ul class="resource-tags" aria-label="Tags">
                        <li v-for="kind in resource.shownAs" :key="kind">{{ shownAsLabels[kind] }}</li>
                        <li v-if="resource.server">Server API</li>
                        <li v-if="resource.beta" class="resource-tag-beta">Beta</li>
                    </ul>
                </div>
            </div>
        </section>

        <p v-if="count === 0" class="resource-empty">
            No resource matches these filters.
            <button type="button" class="resource-clear" @click="clear">Clear filters</button>
        </p>
    </div>
</template>

<style scoped>
.resource-cards {
    max-width: 1152px;
    margin: 0 auto;
    padding: 0 24px 48px;
}

@media (min-width: 640px) {
    .resource-cards {
        padding: 0 48px 64px;
    }
}

@media (min-width: 960px) {
    .resource-cards {
        padding: 0 64px 64px;
    }
}

.resource-filters {
    display: flex;
    flex-direction: column;
    gap: 12px;
    padding-top: 24px;
    border-top: 1px solid var(--vp-c-divider);
}

.resource-search {
    width: 100%;
    max-width: 400px;
    padding: 6px 12px;
    border: 1px solid var(--vp-c-divider);
    border-radius: 8px;
    background-color: var(--vp-c-bg-alt);
    color: var(--vp-c-text-1);
    font-size: 14px;
    line-height: 24px;
}

.resource-search:focus {
    border-color: var(--vp-c-brand-1);
    outline: none;
}

.resource-filter-row {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: 8px;
}

.resource-filter-label {
    margin-right: 4px;
    color: var(--vp-c-text-2);
    font-size: 13px;
    font-weight: 600;
}

.resource-filter-label:not(:first-child) {
    margin-left: 12px;
}

.resource-chip {
    padding: 2px 12px;
    border: 1px solid var(--vp-c-divider);
    border-radius: 16px;
    color: var(--vp-c-text-1);
    font-size: 13px;
    line-height: 24px;
    transition:
        border-color 0.25s,
        background-color 0.25s;
}

.resource-chip:hover {
    border-color: var(--vp-c-brand-1);
}

.resource-chip[aria-pressed="true"] {
    border-color: var(--vp-c-brand-1);
    background-color: var(--vp-c-brand-soft);
    color: var(--vp-c-brand-1);
}

.resource-count,
.resource-empty {
    color: var(--vp-c-text-2);
    font-size: 13px;
}

.resource-empty {
    padding-top: 32px;
}

.resource-clear {
    margin-left: 8px;
    color: var(--vp-c-brand-1);
    font-weight: 500;
}

.resource-clear:hover {
    text-decoration: underline;
}

.resource-group {
    padding-top: 32px;
}

.resource-group-title {
    margin-bottom: 16px;
    padding-top: 24px;
    border-top: 1px solid var(--vp-c-divider);
    font-size: 20px;
    font-weight: 600;
    line-height: 28px;
}

.resource-group-items {
    display: grid;
    gap: 16px;
    grid-template-columns: 1fr;
}

@media (min-width: 640px) {
    .resource-group-items {
        grid-template-columns: repeat(2, 1fr);
    }
}

@media (min-width: 960px) {
    .resource-group-items {
        grid-template-columns: repeat(3, 1fr);
    }
}

/* The card fills its cell, with its tags laid over its bottom right, next to Read the docs */
.resource-group-item {
    position: relative;
}

.resource-group-item :deep(.VPFeature) {
    height: 100%;
}

.resource-tags {
    position: absolute;
    right: 16px;
    bottom: 16px;
    display: flex;
    flex-wrap: wrap;
    justify-content: flex-end;
    gap: 4px;
    max-width: 60%;
    margin: 0;
    padding: 0;
    list-style: none;
    pointer-events: none;
}

.resource-tags li {
    padding: 0 8px;
    border-radius: 4px;
    background-color: var(--vp-c-default-soft);
    color: var(--vp-c-text-2);
    font-size: 11px;
    font-weight: 500;
    line-height: 20px;
}

.resource-tags .resource-tag-beta {
    background-color: var(--vp-c-warning-soft);
    color: var(--vp-c-warning-1);
}
</style>
