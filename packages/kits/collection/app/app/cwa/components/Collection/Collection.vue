<template>
  <ul class="flex flex-col gap-2">
    <li
      v-for="item of collectionItems"
      :key="item['@id']"
    >
      <CwaLink
        :to="resolveResourceLink(item, 'routePath')"
        class="text-highlighted underline"
      >
        {{ item.title }}
      </CwaLink>
    </li>
  </ul>
</template>

<script setup lang="ts">
import type { IriProp } from '#cwa/composables/cwa-resource'
import { useCwaComponent, withCollection, defineCwaConfig } from '#imports'

defineCwaConfig({
  name: 'Collection',
  description: 'A list of pages of one type.',
  icon: 'articles',
  group: 'Lists',
})

const props = defineProps<IriProp>()
const { exposeMeta, collectionItems, resolveResourceLink } = useCwaComponent(props, [withCollection()])
defineExpose(exposeMeta)
</script>
