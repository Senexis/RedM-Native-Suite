<script setup lang="ts">
// The beta banner at the top of a page. A resource that is built but not yet tested in game sets
// `beta: true` in its file in .vitepress/resources/, and every page under its path shows the
// banner, its home page too. A page about an untested part of a tested resource sets
// `beta: true` in its frontmatter instead. A section of a page uses <Beta /> (Beta.vue).
import { computed } from "vue";
import { useData } from "vitepress";

const { page, frontmatter, theme } = useData();

const resource = computed(() => {
    const folder = page.value.relativePath.split("/")[0];
    const list: { path: string; title: string }[] = theme.value.betaResources ?? [];
    return list.find((entry) => entry.path === folder);
});
</script>

<template>
    <div v-if="resource" class="beta-banner">
        <p class="beta-banner-title">Beta</p>
        <p>
            {{ resource.title }} is new and may be incomplete or unstable: it may not work as described here
            yet, and its API may still change.
        </p>
    </div>
    <div v-else-if="frontmatter.beta" class="beta-banner">
        <p class="beta-banner-title">Beta</p>
        <p>
            What this page describes is new and may be incomplete or unstable: it may not work as
            described here yet, and its API may still change.
        </p>
    </div>
</template>
