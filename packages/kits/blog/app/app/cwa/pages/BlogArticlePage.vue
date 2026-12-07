<template>
  <article class="mx-auto w-full max-w-6xl px-4 py-12 lg:px-8">
    <header class="mb-10 text-center">
      <h1 class="text-4xl font-medium tracking-tight text-balance text-highlighted sm:text-5xl">
        {{ pageData?.title }}
      </h1>
      <time
        v-if="pageData?.createdAt"
        :datetime="pageData.createdAt"
        class="mt-4 block text-muted"
      >{{ formatDate(pageData.createdAt) }}</time>
    </header>
    <CwaComponentGroup
      reference="picture"
      :location="props.iri"
    />
    <div class="mt-10 max-w-3xl">
      <CwaComponentGroup
        reference="text"
        :location="props.iri"
      />
    </div>
  </article>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import type { IriProp } from '#cwa/composables/cwa-resource'
import { defineCwaConfig, useCwa } from '#imports'

defineCwaConfig({
  name: 'Blog article',
})

const props = defineProps<IriProp>()
const $cwa = useCwa()
const pageData = computed(() => $cwa.resources.pageData.value?.data)

function formatDate(date: string) {
  return new Intl.DateTimeFormat('en-GB', { dateStyle: 'long', timeZone: 'UTC' }).format(new Date(date))
}
</script>
