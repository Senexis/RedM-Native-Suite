<script setup lang="ts">
// The beta banner for one section of a page: an untested part of a tested resource. Put
// <Beta /> right under the section's heading; `what` names the part ("The minigame page").
defineProps<{ what?: string }>();
</script>

<template>
    <div class="beta-banner">
        <p class="beta-banner-title">Beta</p>
        <p>
            {{ what ?? "What this section describes" }} is new and may be incomplete or unstable: it may not
            work as described here yet, and its API may still change.
        </p>
    </div>
</template>
