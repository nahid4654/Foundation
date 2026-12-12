import fs from 'node:fs';
import path from 'node:path';
import { chromium } from 'playwright';
import pixelmatch from 'pixelmatch';
import { PNG } from 'pngjs';

const root = process.cwd();
const outputDir = path.join(root, 'qa', 'screenshots');
fs.mkdirSync(outputDir, { recursive: true });
for (const name of fs.readdirSync(outputDir)) {
  if (name.startsWith('dashboard-') || name === 'comparison-report.md') {
    fs.rmSync(path.join(outputDir, name), { recursive: true, force: true });
  }
}
let browser;

async function capture(name, viewport, deviceScaleFactor = 1) {
  const context = await browser.newContext({ viewport, deviceScaleFactor, isMobile: true, hasTouch: true });
  const page = await context.newPage();
  const runtimeErrors = [];
  page.on('pageerror', error => runtimeErrors.push(error.message));
  page.on('console', message => { if (message.type() === 'error') runtimeErrors.push(message.text()); });
  await page.goto('http://127.0.0.1:4173/', { waitUntil: 'load', timeout: 90000 });
  await page.waitForFunction(() => Boolean(document.querySelector('flt-glass-pane') || document.querySelector('flutter-view') || document.querySelector('canvas')), null, { timeout: 90000 });
  await page.evaluate(async () => { if (document.fonts?.ready) await document.fonts.ready; });
  await page.waitForTimeout(1800);
  const file = path.join(outputDir, name);
  await page.screenshot({ path: file, fullPage: false, animations: 'disabled' });
  if (runtimeErrors.length) {
    fs.writeFileSync(path.join(outputDir, `${name}.runtime-errors.txt`), runtimeErrors.join('\n'));
    await context.close();
    throw new Error(`Browser runtime errors during ${name}: ${runtimeErrors.join(' | ')}`);
  }
  await context.close();
  return file;
}

try {
  browser = await chromium.launch({ headless: true, args: ['--no-sandbox'] });
  const referenceViewport = { width: 430, height: 645 };
  const referenceScale = 1024 / 430;
  const referenceScreen = await capture('dashboard-reference-viewport.png', referenceViewport, referenceScale);
  const androidPortrait = await capture('dashboard-android-portrait.png', { width: 393, height: 852 }, 1);
  const compactPortrait = await capture('dashboard-compact-portrait.png', { width: 360, height: 800 }, 1);

  const referencePath = path.join(root, 'qa', 'reference', 'dashboard_reference.png');
  const expected = PNG.sync.read(fs.readFileSync(referencePath));
  const actual = PNG.sync.read(fs.readFileSync(referenceScreen));
  const reportLines = [
    '# Screenshot comparison report',
    '',
    `- Target: \`${path.relative(root, referencePath)}\``,
    `- Captured: \`${path.relative(root, referenceScreen)}\``,
    `- Reference dimensions: ${expected.width} × ${expected.height}`,
    `- Captured dimensions: ${actual.width} × ${actual.height}`,
    `- Responsive capture 1: \`${path.relative(root, androidPortrait)}\` (393 × 852)`,
    `- Responsive capture 2: \`${path.relative(root, compactPortrait)}\` (360 × 800)`,
  ];

  if (expected.width !== actual.width || expected.height !== actual.height) {
    reportLines.push('', '**Result: BLOCKED** — source and capture dimensions differ; visual pixel comparison was not run.');
    fs.writeFileSync(path.join(outputDir, 'comparison-report.md'), reportLines.join('\n'));
    throw new Error('Screenshot dimensions do not match the reference.');
  }

  const diff = new PNG({ width: expected.width, height: expected.height });
  const changed = pixelmatch(expected.data, actual.data, diff.data, expected.width, expected.height, {
    threshold: 0.18,
    includeAA: false,
    diffColor: [235, 55, 55],
    alpha: 0.65,
  });
  const ratio = changed / (expected.width * expected.height);
  fs.writeFileSync(path.join(outputDir, 'dashboard-diff.png'), PNG.sync.write(diff));
  reportLines.push(
    `- Changed pixels: ${(ratio * 100).toFixed(2)}%`,
    `- Similar pixels: ${((1 - ratio) * 100).toFixed(2)}%`,
    `- Diff image: \`qa/screenshots/dashboard-diff.png\``,
    '',
    '**Result: REVIEW REQUIRED** — a pixel-difference signal is recorded, but a human must review layout, Bengali text, iconography, crop, spacing and responsive behavior before sign-off. This is not an automatic visual pass.',
  );
  fs.writeFileSync(path.join(outputDir, 'comparison-report.md'), reportLines.join('\n'));

  const maxDiff = Number(process.env.VISUAL_DIFF_MAX ?? '');
  if (Number.isFinite(maxDiff) && maxDiff > 0 && ratio > maxDiff) {
    reportLines.push(`- Automated pixel-difference gate: FAILED (maximum ${(maxDiff * 100).toFixed(2)}%).`);
    fs.writeFileSync(path.join(outputDir, 'comparison-report.md'), reportLines.join('\n'));
    throw new Error(`Visual difference ${(ratio * 100).toFixed(2)}% exceeds configured maximum ${(maxDiff * 100).toFixed(2)}%.`);
  }
  reportLines.push(`- Automated pixel-difference gate: within ${(maxDiff * 100).toFixed(2)}% maximum; human review is still required.`);
  fs.writeFileSync(path.join(outputDir, 'comparison-report.md'), reportLines.join('\n'));
  console.log(`Screenshot captures complete. Pixel difference: ${(ratio * 100).toFixed(2)}%. Human review is still required.`);
} catch (error) {
  const report = path.join(outputDir, 'comparison-report.md');
  if (!fs.existsSync(report)) {
    fs.writeFileSync(report, [
      '# Screenshot comparison report',
      '',
      '**Result: BLOCKED** — screenshot capture or browser validation failed.',
      '',
      `- Error: ${String(error?.message ?? error).replaceAll('\n', ' ')}`,
    ].join('\n'));
  }
  throw error;
} finally {
  if (browser) await browser.close();
}
