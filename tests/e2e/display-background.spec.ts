import { test, expect } from '@playwright/test';
import { readFile } from 'node:fs/promises';

test('display backgrounds: local admin choices, safe uploads and export', async ({ page }, testInfo) => {
  await page.goto('/admin/', { waitUntil: 'domcontentloaded' });
  await page.getByRole('button', { name: 'TV display', exact: true }).click();
  await expect(page.locator('#cancel-background-upload')).toBeHidden();
  await expect(page.locator('[data-preset="dunes"]')).toHaveCSS('flex-direction', 'column');
  await page.getByRole('button', { name: 'Quiet dunes', exact: true }).click();
  await expect(page.getByRole('button', { name: 'Quiet dunes', exact: true })).toHaveAttribute('aria-pressed', 'true');
  await page.getByRole('button', { name: 'Save local draft' }).click();
  await expect(page.locator('#editor-message')).toContainText('Saved locally');
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('openmasjid-draft')!).displayBackground)).toEqual({ type: 'preset', preset: 'dunes' });
  await page.reload({ waitUntil: 'domcontentloaded' });
  await page.getByRole('button', { name: 'TV display', exact: true }).click();
  await expect(page.getByRole('button', { name: 'Quiet dunes', exact: true })).toHaveAttribute('aria-pressed', 'true');
  await page.locator('#background-upload').setInputFiles({ name: 'invalid.svg', mimeType: 'image/svg+xml', buffer: Buffer.from('<svg/>') });
  await expect(page.locator('#background-upload-status')).toContainText('PNG, JPEG, or WebP');
  const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgaGD4DwAChAGA+gVWHQAAAABJRU5ErkJggg==', 'base64');
  // Reject at the real browser decoder boundary, after signature validation.
  await page.evaluate(() => {
    const original = window.createImageBitmap;
    window.createImageBitmap = (() => {
      window.createImageBitmap = original;
      return Promise.reject(new Error('Injected decode failure'));
    }) as typeof createImageBitmap;
  });
  await page.locator('#background-upload').setInputFiles({ name: 'decode-failure.png', mimeType: 'image/png', buffer: png });
  await expect(page.locator('#background-upload-status')).toContainText('Background must be a valid');
  await expect(page.locator('#editor')).toHaveAttribute('aria-busy', 'false');
  await expect(page.locator('#background-upload')).toBeEnabled();
  await expect(page.locator('#cancel-background-upload')).toBeHidden();
  await page.getByRole('button', { name: 'Quiet dunes', exact: true }).click();
  await expect(page.locator('[data-preset="dunes"]')).toHaveAttribute('aria-pressed', 'true');
  await page.locator('#background-upload').setInputFiles({ name: 'background.png', mimeType: 'image/png', buffer: png });
  await expect(page.locator('#background-upload-status')).toContainText('selected');
  await expect(page.locator('#editor')).toHaveAttribute('aria-busy', 'false');
  await expect(page.locator('#cancel-background-upload')).toBeVisible();
  await page.getByRole('button', { name: 'Save local draft' }).click();
  await expect(page.locator('#editor-message')).toContainText('Publish or cancel');
  await page.locator('#cancel-background-upload').click();
  await page.locator('#background-image-url').fill('assets/display-mountains.svg');
  await page.locator('#use-background-url').click();
  await page.getByRole('button', { name: 'Save local draft' }).click();
  expect(await page.evaluate(() => JSON.parse(localStorage.getItem('openmasjid-draft')!).displayBackground)).toEqual({ type: 'custom', image: 'assets/display-mountains.svg' });
  await page.screenshot({ path: testInfo.outputPath('admin-display-background.png') });
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  await page.getByRole('button', { name: 'Import / export' }).click();
  const downloadPromise = page.waitForEvent('download');
  await page.locator('#export-json').click();
  const download = await downloadPromise;
  const exported = JSON.parse(await readFile((await download.path())!, 'utf8'));
  expect(exported.displayBackground).toEqual({ type: 'custom', image: 'assets/display-mountains.svg' });
});

test('display backgrounds render on runtime refresh without changing geometry', async ({ page }, testInfo) => {
  await page.setViewportSize({ width: 1366, height: 768 });
  let background: unknown = undefined;
  await page.route('**/data/v1/site.json', async route => {
    const response = await route.fetch();
    const content = await response.json();
    delete content.displayBackground;
    if (background !== undefined) content.displayBackground = background;
    await route.fulfill({ json: content });
  });
  await page.goto('/display', { waitUntil: 'domcontentloaded' });
  await expect(page.locator('.display-shell')).toHaveAttribute('data-background', 'arches');
  await expect(page.locator('[data-display-clock]')).not.toHaveText('--:--:--');
  const bounds = await page.locator('.display-prayers').boundingBox();
  await page.screenshot({ path: testInfo.outputPath('display-default-1366.png') });
  background = { type: 'preset', preset: 'mountains' };
  await page.reload({ waitUntil: 'domcontentloaded' });
  await expect(page.locator('.display-shell')).toHaveAttribute('data-background', 'image');
  await expect(page.locator('.display-shell')).toHaveCSS('--display-image', 'url("/assets/display-mountains.svg")');
  expect(await page.locator('.display-prayers').boundingBox()).toEqual(bounds);
  await page.screenshot({ path: testInfo.outputPath('display-mountains-1366.png') });
  background = { type: 'custom', image: 'assets/display-dunes.svg' };
  await page.reload({ waitUntil: 'domcontentloaded' });
  await expect(page.locator('.display-shell')).toHaveCSS('--display-image', 'url("/assets/display-dunes.svg")');
  expect(await page.evaluate(() => document.documentElement.scrollWidth === innerWidth && document.documentElement.scrollHeight === innerHeight)).toBe(true);
});
