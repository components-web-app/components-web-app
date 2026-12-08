<template>
  <div class="mx-auto max-w-3xl px-6 py-10">
    <h1 class="mb-8 text-3xl font-semibold text-highlighted">
      {{ title }}
    </h1>
    <CwaComponentGroup
      reference="primary"
      :location="iri"
    />
  </div>
</template>

<script setup lang="ts">
import type { IriProp } from '#cwa/composables/cwa-resource'
import { computed, defineCwaConfig, useCwa } from '#imports'

defineCwaConfig({ name: 'Simple Page' })

const props = defineProps<IriProp>()
const $cwa = useCwa()
const title = computed(() => $cwa.resources.getResource(props.iri).value?.data?.title)
</script>
