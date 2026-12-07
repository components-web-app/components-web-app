<template>
  <section class="flex w-full flex-col gap-8">
    <UFormField
      label="Search articles"
      class="max-w-sm"
    >
      <UInput
        v-model="search"
        type="search"
        size="xl"
        class="w-full"
        :loading="isLoadingCollection"
      />
    </UFormField>
    <div class="grid gap-x-6 gap-y-10 sm:grid-cols-2 lg:grid-cols-3">
      <article
        v-for="post of collectionItems"
        :key="post['@id']"
      >
        <CwaLink
          :to="resolveResourceLink(post, 'routePath')"
          class="group flex flex-col gap-2"
        >
          <span class="block aspect-4/3 overflow-hidden rounded-2xl bg-elevated">
            <BlogCardImage
              v-if="post.image"
              :iri="post.image"
              class="transition-transform duration-500 group-hover:scale-105 motion-reduce:transition-none"
            />
          </span>
          <h2 class="mt-2 text-xl font-medium text-highlighted">
            {{ post.title }}
          </h2>
          <time
            :datetime="post.createdAt"
            class="text-sm text-muted"
          >{{ formatDate(post.createdAt) }}</time>
          <UBadge
            v-if="!post.routePath"
            color="warning"
            class="self-start"
          >
            Draft
          </UBadge>
        </CwaLink>
      </article>
    </div>
    <p
      v-if="collectionItems && !collectionItems.length"
      class="text-muted"
    >
      No articles found.
    </p>
    <UPagination
      v-if="totalPages && totalPages > 1"
      :page="pageModel || 1"
      :total="totalPages"
      :items-per-page="1"
      @update:page="changePage"
    />
  </section>
</template>

<script setup lang="ts">
import type { IriProp } from '#cwa/composables/cwa-resource'
import { useQueryBoundModel } from '#cwa/composables/cwa-query-bound-model'
import { defineCwaConfig, useCwaComponent, withCollection } from '#imports'

defineCwaConfig({
  name: 'Blog cards',
})

const props = defineProps<IriProp>()
const { exposeMeta, collectionItems, isLoadingCollection, pageModel, totalPages, changePage, resolveResourceLink } = useCwaComponent(props, [withCollection()])
const { model: search } = useQueryBoundModel(['search'], { delay: 250 })

function formatDate(date: string) {
  return new Intl.DateTimeFormat('en-GB', { dateStyle: 'long', timeZone: 'UTC' }).format(new Date(date))
}

defineExpose(exposeMeta)
</script>
