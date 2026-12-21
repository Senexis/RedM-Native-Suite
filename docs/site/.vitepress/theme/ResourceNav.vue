<script setup lang="ts">
// The sections of the resource whose page is being read, as top bar links: Guide, its topics and
// Reference. Pages outside a resource (the home page, the changelog) show none.
import { computed } from "vue";
import { useData } from "vitepress";
import type { DefaultTheme } from "vitepress/theme";
import VPNavBarMenuLink from "vitepress/dist/client/theme-default/components/VPNavBarMenuLink.vue";
import VPNavScreenMenuLink from "vitepress/dist/client/theme-default/components/VPNavScreenMenuLink.vue";

const props = defineProps<{
    resources: { path: string; nav: DefaultTheme.NavItemWithLink[] }[];
    screenMenu?: boolean;
}>();

const { page } = useData();

const items = computed(() => {
    const folder = page.value.relativePath.split("/")[0];
    return props.resources.find((resource) => resource.path === folder)?.nav ?? [];
});
</script>

<template>
    <template v-for="item in items" :key="item.link">
        <VPNavScreenMenuLink v-if="screenMenu" :item="item" />
        <VPNavBarMenuLink v-else :item="item" />
    </template>
</template>
