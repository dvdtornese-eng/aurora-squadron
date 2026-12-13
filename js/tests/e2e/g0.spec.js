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


test('mobile touch layout and gameplay load', async ({ browser }) => {
  const context = await browser.newContext({
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 2,
    isMobile: true,
    hasTouch: true
  });
  const page = await context.newPage();
  const pageErrors = [];
  page.on('pageerror', error => pageErrors.push(error.message));

  try {
    await page.goto(`${base}/?2d=1`, { waitUntil: 'networkidle' });
    await expect(page.locator('#ov.home')).toBeVisible({ timeout: 20000 });
    await page.screenshot({ path: 'test-results/aurora-mobile-menu.png', fullPage: true });

    const layout = await page.evaluate(() => ({
      viewportWidth: window.innerWidth,
      documentWidth: document.documentElement.scrollWidth,
      canvas: (() => {
        const c = document.querySelector('#c');
        if (!c) return null;
        const r = c.getBoundingClientRect();
        return { width: r.width, height: r.height, right: r.right, bottom: r.bottom };
      })()
    }));
    expect(layout.documentWidth).toBeLessThanOrEqual(layout.viewportWidth + 1);
    expect(layout.canvas).not.toBeNull();
    expect(layout.canvas.width).toBeGreaterThan(0);
    expect(layout.canvas.height).toBeGreaterThan(0);

    await page.locator('#ov #btn').tap();
    await expect(page.locator('#ov.sel')).toBeVisible();
    await page.locator('#ov #btn').tap();
    await expect(page.locator('#ov')).toBeHidden();
    await page.waitForTimeout(1200);
    expect(pageErrors, 'no uncaught browser JavaScript errors on mobile').toEqual([]);
    await page.screenshot({ path: 'test-results/aurora-mobile-gameplay.png', fullPage: true });
  } finally {
    await context.close();
  }
});

test('campaign, hangar and pause/resume navigation', async ({ page }) => {
  test.setTimeout(60000);
  const pageErrors = [];
  page.on('pageerror', error => pageErrors.push(error.message));

  await page.goto(base, { waitUntil: 'networkidle' });
  await expect(page.locator('#ov.home')).toBeVisible({ timeout: 20000 });

  await page.locator('#campaign').click();
  await expect(page.locator('#ov.campaign')).toBeVisible();
  await expect(page.locator('#ov [data-stage]')).toHaveCount(11);
  await expect(page.locator('#ov [data-stage="1"]')).toBeEnabled();
  await expect(page.locator('#ov [data-stage="2"]')).toBeDisabled();

  await page.locator('#ov [data-stage="1"]').click();
  await expect(page.locator('#ov.sel')).toBeVisible();
  await page.locator('#ov #back').click();
  await expect(page.locator('#ov.home')).toBeVisible();

  await page.locator('#hangar-open').click();
  await expect(page.locator('#ov.sel')).toBeVisible();
  await expect(page.locator('#ov #plane')).toBeVisible();
  await page.locator('#ov #btn').click();
  await expect(page.locator('#ov')).toBeHidden();

  await page.keyboard.press('p');
  await expect(page.locator('#ov')).toBeVisible();
  await expect(page.locator('#ov')).toContainText('PAUSED');
  await page.locator('#ov #btn').click();
  await expect(page.locator('#ov')).toBeHidden();
  expect(pageErrors, 'no uncaught browser JavaScript errors').toEqual([]);
});
