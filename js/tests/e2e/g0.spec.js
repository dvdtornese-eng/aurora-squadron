import { test, expect } from '@playwright/test';

const base = process.env.AURORA_BASE_URL || 'http://127.0.0.1:4173';

for (const mode of ['default', '2d']) {
  test(`menu, pilot selection and gameplay load (${mode})`, async ({ page }) => {
    test.setTimeout(60000);
    const pageErrors = [];
    page.on('pageerror', error => pageErrors.push(error.message));

    const url = mode === '2d' ? `${base}/?2d=1` : `${base}/`;
    await page.goto(url, { waitUntil: 'networkidle' });

    await expect(page.locator('#ov.home')).toBeVisible({ timeout: 20000 });
    await page.screenshot({ path: `test-results/aurora-${mode}-menu.png`, fullPage: true });

    await page.locator('#ov #btn').click();
    await expect(page.locator('#ov.sel')).toBeVisible();

    await page.locator('#ov #btn').click();
    await expect(page.locator('#ov')).toBeHidden();
    await page.waitForTimeout(1200);
    if (mode === '2d') await expect(page.locator('#c3')).toHaveCount(0);

    const visiblePixels = await page.locator('#c').evaluate(canvas => {
      const context = canvas.getContext('2d');
      if (!context) return 0;
      const pixels = context.getImageData(0, 0, canvas.width, canvas.height).data;
      let count = 0;
      for (let i = 3; i < pixels.length; i += 4) {
        if (pixels[i] > 0) count++;
      }
      return count;
    });
    expect(visiblePixels, 'the 2D overlay/game canvas should render visible pixels').toBeGreaterThan(100);
    expect(pageErrors, 'no uncaught browser JavaScript errors').toEqual([]);

    await page.screenshot({ path: `test-results/aurora-${mode}-gameplay.png`, fullPage: true });
  });
}
