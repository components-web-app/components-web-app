#!/usr/bin/env node
import('../dist/add.js').then(m => m.run()).catch((err) => {
  console.error(err instanceof Error ? err.message : err)
  process.exit(1)
})
