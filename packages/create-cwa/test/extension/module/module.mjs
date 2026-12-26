import { fileURLToPath } from 'node:url'

export default function acmeShop(_options, nuxt) {
  nuxt.hook('cwa:build:extend', register => register({
    name: 'acme-shop',
    prefix: 'AcmeShop',
    label: 'Acme shop',
    adminPages: [{ path: 'orders', label: 'Orders', file: fileURLToPath(new URL('./orders.vue', import.meta.url)) }],
  }))
}
