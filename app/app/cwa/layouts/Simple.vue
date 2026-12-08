<template>
  <div class="flex min-h-dvh flex-col bg-default text-default">
    <header class="border-b border-default">
      <div class="mx-auto max-w-3xl px-6 py-4">
        <NuxtLink
          to="/"
          class="font-semibold text-highlighted"
        >
          Home
        </NuxtLink>
      </div>
    </header>
    <main class="grow">
      <slot />
    </main>
  </div>
</template>

<script setup lang="ts">
import { useCwaLayout, defineCwaConfig } from '#imports'

defineCwaConfig({ name: 'Simple Layout' })

useCwaLayout()
</script>
