// The only browser launcher allowed for automated page checks and screenshots: Playwright WebKit.
//
// Chromium, Chrome and Edge are forbidden on the working machine. Every automated launch of them logs a
// failed Windows sign-in (event 4625), and the account policy locks the account after ten of those in ten
// minutes. WebKit was tried on that machine and logged none. Because of that, `chromium.launch` below
// throws on purpose, so an agent that reaches for it fails loudly instead of locking the account.
//
// Setup (once, see docs/INSTALL-ENVIRONMENT.md section 8): put this file in a folder that has
// `playwright-core` in its node_modules, and install the WebKit build only.
//
// Usage:
//   const { withPage, closeWebkit } = require('<this folder>/webkit.cjs');
//   await withPage({ width: 1366, height: 768 }, async (page) => {
//     await page.goto('http://localhost:3000');
//     await page.screenshot({ path: 'capture.png' });
//   });
//   await closeWebkit();
//
// One browser per process: open it once, take every capture, close it. No launch per capture and no retry
// loop when it fails to start: report it instead.
// Set WEBKIT_EXE to use a specific Playwright.exe instead of the newest webkit-* build in ms-playwright.
const fs = require('node:fs');
const path = require('node:path');
const { webkit } = require('playwright-core');

const findWebkitExe = () => {
  if (process.env.WEBKIT_EXE) return process.env.WEBKIT_EXE;
  const root = path.join(process.env.LOCALAPPDATA || '', 'ms-playwright');
  const builds = fs.existsSync(root)
    ? fs.readdirSync(root).filter((name) => /^webkit-\d+$/.test(name)).sort()
    : [];
  if (builds.length === 0) throw new Error(`No webkit-* build found in ${root}. Install WebKit only.`);
  return path.join(root, builds[builds.length - 1], 'Playwright.exe');
};

let browserPromise = null;

const launchWebkit = () => {
  if (!browserPromise) browserPromise = webkit.launch({ headless: true, executablePath: findWebkitExe() });
  return browserPromise;
};

const closeWebkit = async () => {
  if (!browserPromise) return;
  const browser = await browserPromise;
  browserPromise = null;
  await browser.close();
};

// Opens a page in its own context (cookies and storage isolated) and closes the context when done.
const withPage = async (viewport, fn, contextOptions = {}) => {
  const browser = await launchWebkit();
  const context = await browser.newContext({ viewport, ...contextOptions });
  try {
    const page = await context.newPage();
    return await fn(page, context);
  } finally {
    await context.close();
  }
};

const refuse = () => {
  throw new Error('Forbidden: automated Chromium, Chrome and Edge lock the Windows account. Use WebKit.');
};

module.exports = { launchWebkit, closeWebkit, withPage, findWebkitExe, chromium: { launch: refuse } };
