// Testes E2E de qualidade: acessibilidade (axe/WCAG), responsividade, erros de console
// e garantias básicas de segurança no HTML. Rode com: npm run test:e2e
import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { readFile } from 'node:fs/promises';
import { createServer } from '../scripts/serve.mjs';

const require = createRequire(import.meta.url);
const { chromium } = require('playwright');
const AXE = await readFile(require.resolve('axe-core/axe.min.js'), 'utf8');

const VIEWPORTS = [
  { name: 'mobile', width: 375, height: 812 },
  { name: 'tablet', width: 768, height: 1024 },
  { name: 'desktop', width: 1440, height: 900 },
];
let server, browser, base;

before(async () => {
  server = createServer();
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  base = `http://127.0.0.1:${server.address().port}/`;
  browser = await chromium.launch();
});
after(async () => { await browser?.close(); server?.close(); });

async function open(vp) {
  const ctx = await browser.newContext({ viewport: { width: vp.width, height: vp.height } });
  const page = await ctx.newPage();
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
  await page.goto(base, { waitUntil: 'domcontentloaded' });
  await page.waitForFunction(() => !document.querySelector('#app .loading'), null, { timeout: 15000 }).catch(() => {});
  await page.waitForTimeout(500);
  return { ctx, page, errors };
}

for (const vp of VIEWPORTS) {
  test(`responsivo sem rolagem horizontal (${vp.name} ${vp.width}px)`, async () => {
    const { ctx, page, errors } = await open(vp);
    const overflow = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
    await page.screenshot({ path: `reports/screenshot-${vp.name}.png`, fullPage: false }).catch(() => {});
    await ctx.close();
    assert.ok(overflow <= 1, `conteúdo ${overflow}px mais largo que a tela`);
    assert.deepEqual(errors, [], 'erros de JavaScript na página');
  });
}

test('acessibilidade WCAG 2.1 AA (axe-core) sem violações sérias/críticas', async () => {
  const { ctx, page } = await open(VIEWPORTS[2]);
  await page.addScriptTag({ content: AXE });
  const result = await page.evaluate(() => window.axe.run(document, { runOnly: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'] }));
  await ctx.close();
  const bad = result.violations.filter((v) => ['serious', 'critical'].includes(v.impact));
  const summary = result.violations.map((v) => `[${v.impact}] ${v.id}: ${v.help} (${v.nodes.length} nó(s))`);
  if (summary.length) console.log('Violações axe:\n  ' + summary.join('\n  '));
  assert.equal(bad.length, 0, 'violações sérias/críticas:\n' + bad.map((v) => v.id).join(', '));
});

test('HTML: lang, viewport e nenhum segredo de servidor exposto', async () => {
  const html = await readFile(new URL('../index.html', import.meta.url), 'utf8');
  assert.match(html, /<html[^>]+lang=/, 'falta atributo lang');
  assert.match(html, /<meta[^>]+name=["']viewport["']/, 'falta meta viewport');
  assert.doesNotMatch(html, /service_role|sb_secret_/, 'chave secreta do Supabase no front-end');
});
