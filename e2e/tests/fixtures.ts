import { createHash, createHmac } from 'node:crypto'
import { readFileSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { expect, test as base, type Page } from '@playwright/test'

// Statuses that mean the front end and API disagree about a write (method, Accept or Content-Type).
const BROKEN_WRITE_STATUSES = [405, 406, 415]

// What a test reads from the Nuxt app the page mounted on #__nuxt.
type NuxtRoot = HTMLElement & { __vue_app__?: { $nuxt: { isHydrating?: boolean } } }

// Fails a page's test on an API write the API refused as mismatched, or on an uncaught error (#157).
async function watchPage(page: Page, use: (page: Page) => Promise<void>) {
  const brokenWrites: string[] = []
  page.on('response', (response) => {
    const request = response.request()
    if (request.method() !== 'GET' && request.method() !== 'HEAD' && new URL(response.url()).pathname.startsWith('/_api')
      && BROKEN_WRITE_STATUSES.includes(response.status())) {
      brokenWrites.push(`${request.method()} ${response.url()} → ${response.status()}`)
    }
  })
  const pageErrors: string[] = []
  page.on('pageerror', error => pageErrors.push(error.message))
  await use(page)
  expect(brokenWrites, 'API writes the API refused as a mismatched request').toEqual([])
  expect(pageErrors, 'uncaught errors in the page').toEqual([])
}

export const test = base.extend<{ page: Page, visitor: Page }>({
  page: async ({ page }, use) => watchPage(page, use),
  // An anonymous visitor in its own browser context, beside a signed-in `page`; closed after the test.
  visitor: async ({ browser }, use) => {
    const context = await browser.newContext()
    await watchPage(await context.newPage(), use)
    await context.close()
  },
})

export { expect }

export const adminPassword = () => {
  const password = process.env.E2E_ADMIN_PASSWORD
  if (!password) throw new Error('E2E_ADMIN_PASSWORD is not set')
  return password
}

// RFC 6238 with the bundle's settings: SHA-1, 6 digits, 30 s steps.
export function totpCode(secret: string, step: number) {
  let bits = ''
  for (const char of secret.replace(/=+$/, '')) {
    const value = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'.indexOf(char)
    if (value < 0) throw new Error('The authenticator key is not base32')
    bits += value.toString(2).padStart(5, '0')
  }
  const key = Buffer.from((bits.match(/.{8}/g) ?? []).map(byte => Number.parseInt(byte, 2)))
  const counter = Buffer.alloc(8)
  counter.writeBigUInt64BE(BigInt(step))
  const hmac = createHmac('sha1', key).update(counter).digest()
  const offset = (hmac.at(-1) ?? 0) & 0x0F
  return String((hmac.readUInt32BE(offset) & 0x7FFFFFFF) % 1_000_000).padStart(6, '0')
}

// The admin's authenticator, set up by run.sh (#251). The API takes each 30 s step once, within one step either side of now.
// The last step used is kept in a file, not in memory: Playwright starts a new worker after a failed test, and that worker
// would otherwise reuse the step the failed test's sign-in took.
function lastStepFile(secret: string) {
  return join(tmpdir(), `cwa-e2e-totp-${createHash('sha256').update(secret).digest('hex').slice(0, 16)}`)
}

function readLastStep(file: string) {
  try {
    return Number(readFileSync(file, 'utf8')) || 0
  }
  catch {
    return 0
  }
}

async function nextAdminCode() {
  const secret = process.env.E2E_ADMIN_TOTP_SECRET
  if (!secret) throw new Error('E2E_ADMIN_TOTP_SECRET is not set')
  const file = lastStepFile(secret)
  const lastStep = Math.max(readLastStep(file), Number(process.env.E2E_ADMIN_TOTP_STEP ?? 0))
  const step = Math.max(lastStep + 1, Math.floor(Date.now() / 30_000) - 1)
  writeFileSync(file, String(step))
  const wait = (step - 1) * 30_000 - Date.now()
  if (wait > 0) await new Promise(resolve => setTimeout(resolve, wait + 1_000))
  return totpCode(secret, step)
}

export async function logIn(page: Page) {
  await page.goto('/login')
  // Before hydration the form submits natively and reloads /login.
  await isHydrated(page)
  await page.getByLabel('Username or Email').fill('admin')
  await page.getByLabel('Password', { exact: true }).fill(adminPassword())
  await page.getByRole('button', { name: 'Sign In' }).click()
  await page.getByLabel('Authentication code').fill(await nextAdminCode())
  await Promise.all([
    page.waitForURL(url => !url.pathname.startsWith('/login')),
    page.getByRole('button', { name: 'Verify' }).click(),
  ])
  await expect(page.getByRole('button', { name: 'Edit' })).toBeVisible()
}

export async function isHydrated(page: Page) {
  await page.waitForFunction(() => !!document.querySelector<NuxtRoot>('#__nuxt')?.__vue_app__)
}

// Nuxt ignores the loading indicator until hydration has finished, which is after the app mounts.
export async function hydrationFinished(page: Page) {
  await page.waitForFunction(() => document.querySelector<NuxtRoot>('#__nuxt')?.__vue_app__?.$nuxt.isHydrating === false)
}
