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

test('mission defeat, retry checkpoint, stage advance and victory flow', async ({ page }) => {
  test.setTimeout(60000);
  const pageErrors = [];
  page.on('pageerror', error => pageErrors.push(error.message));

  // Enable the existing opt-in QA seam before the application modules execute.
  await page.addInitScript(() => { window.__test = {}; });
  await page.goto(base, { waitUntil: 'networkidle' });
  await expect(page.locator('#ov.home')).toBeVisible({ timeout: 20000 });
  await expect.poll(() => page.evaluate(() => typeof window.__test?.gameOver)).toBe('function');

  // Start directly at stage 2, then exercise the same defeat handler used by combat.
  await page.evaluate(() => window.__test.start(2));
  await expect(page.locator('#ov')).toBeHidden();
  expect(await page.evaluate(() => window.__test.G().level)).toBe(2);
  await page.evaluate(() => window.__test.gameOver());
  await expect(page.locator('#ov')).toContainText('MISSION FAILED', { timeout: 5000 });
  await expect(page.locator('#ov #btn')).toContainText('RETRY STAGE 2');

  // Retry must restore the stage-start checkpoint and return to active gameplay.
  await page.locator('#ov #btn').click();
  await expect(page.locator('#ov')).toBeHidden();
  await expect.poll(() => page.evaluate(() => window.__test.G().level)).toBe(2);
  expect(await page.evaluate(() => window.__test.state())).toBe('play');

  // Exercise the stage transition function deterministically, without waiting for a full arcade run.
  await page.evaluate(() => window.__test.nextStage());
  expect(await page.evaluate(() => window.__test.G().level)).toBe(3);

  // Exercise the victory handler and the actual post-victory "Fly Again" action.
  await page.evaluate(() => window.__test.victory());
  await expect(page.locator('#ov')).toContainText('MISSION COMPLETE', { timeout: 5000 });
  await page.locator('#ov #btn').click();
  await expect(page.locator('#ov')).toBeHidden();
  expect(await page.evaluate(() => window.__test.G().level)).toBe(1);
  expect(await page.evaluate(() => window.__test.state())).toBe('play');
  expect(pageErrors, 'no uncaught browser JavaScript errors in mission end/retry flow').toEqual([]);
});


test('native Canvas 2D entry boots without requesting WebGL', async ({ page }) => {
  test.setTimeout(60000);
  const pageErrors = [];
  const webglRequests = [];
  page.on('pageerror', error => pageErrors.push(error.message));
  await page.addInitScript(() => {
    const original = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function(type, ...args) {
      if (typeof type === 'string' && /^(webgl2?|experimental-webgl)$/i.test(type)) {
        window.__webglRequests = (window.__webglRequests || []).concat(type);
        throw new Error('WebGL is disabled in the native 2D browser test');
      }
      return original.call(this, type, ...args);
    };
  });
  const nativeBase = process.env.AURORA_NATIVE_BASE_URL || 'http://127.0.0.1:4174';
  await page.goto(`${nativeBase}/native2d.html`, { waitUntil: 'networkidle' });
  await expect(page.locator('#ov.home')).toBeVisible({ timeout: 20000 });
  await page.screenshot({ path: 'test-results/aurora-native-2d-menu.png', fullPage: true });
  await page.locator('#ov #hangar-open').click();
  await expect(page.locator('#ov.sel')).toBeVisible();
  await expect(page.locator('#msel')).toBeVisible();
  await page.waitForTimeout(300);
  await page.screenshot({ path: 'test-results/aurora-native-2d-hangar.png', fullPage: true });
  await page.locator('#ov #back').click();
  await expect(page.locator('#ov.home')).toBeVisible();
  await page.locator('#ov #btn').click();
  await expect(page.locator('#ov.sel')).toBeVisible();
  await page.locator('#ov #btn').click();
  await expect(page.locator('#ov')).toBeHidden();
  await page.waitForTimeout(1000);
  await expect(page.locator('#c3')).toHaveCount(0);
  await page.keyboard.press('p');
  await expect(page.locator('#ov')).toContainText('PAUSED');
  await page.locator('#ov #btn').click();
  await expect(page.locator('#ov')).toBeHidden();
  expect(await page.evaluate(() => window.__webglRequests || [])).toEqual([]);
  expect(pageErrors, 'native 2D must boot without uncaught errors').toEqual([]);
  await page.screenshot({ path: 'test-results/aurora-native-2d-gameplay.png', fullPage: true });
});
