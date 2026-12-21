import { expect, isHydrated, test } from './fixtures'

test('the home page loads', async ({ page }) => {
  const response = await page.goto('/')
  expect(response?.status()).toBe(200)
  await isHydrated(page)
  await expect(page.locator('main, #__nuxt').first()).not.toBeEmpty()
})
