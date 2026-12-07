<template>
  <img
    v-if="contentUrl"
    :src="contentUrl"
    alt=""
    class="size-full object-cover"
  >
</template>

<script setup lang="ts">
import { useCwa, useCwaFileField } from '#imports'

const props = defineProps<{ iri: string }>()

await useCwa().fetchResource({ path: props.iri })
const { contentUrl } = useCwaFileField(props, { imagineFilterName: 'general' })
</script>
