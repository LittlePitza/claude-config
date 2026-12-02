# Mobile CSS verification without running the app

Use when a review needs to show that layout breaks (overflow, clipping, wrapping) at phone widths and the app cannot run locally (no `.env`, no database). Everything lives in `$TMPDIR`; the repository is only read.

## 1. Build the fixture per ref

- For `main` and the branch, `git -C <repo> show <ref>:<path>` the global CSS and its tokens into `$TMPDIR/<label>/`.
- Write one `index.html` per ref that copies the **rendered** markup of the components under review (class strings as the component outputs them, including the house container and paddings), with realistic content (the longest real name from the seed, an empty and a filled input).
- Fonts change widths: declare `@font-face` pointing at the repo's font files (`file:///.../src/assets/fonts/...`) and set the CSS variables `next/font` would have set (`--font-archivo-black: "X"`, etc.).

## 2. Compile Tailwind v4 with the repo's own install (pnpm layout)

- `require("postcss")` from the repo root fails under pnpm: resolve it through the plugin instead.
  ```js
  const req = require("module").createRequire("<repo>/package.json");
  const tw = req("@tailwindcss/postcss");
  const postcss = require("module").createRequire(req.resolve("@tailwindcss/postcss"))("postcss");
  const out = await postcss([tw({ base: dir })]).process(css, { from: dir + "/in.css" });
  ```
- `@import "tailwindcss";` cannot resolve from `$TMPDIR`: replace it with the absolute path and an explicit source so only the fixture is scanned:
  `@import "<repo>/node_modules/tailwindcss/index.css" source(none); @source "./index.html";`
- Grep the output CSS for the arbitrary classes in the diff (`clamp(`, `min-w-0`) to prove they were generated.

## 3. Measure, do not eyeball

- Playwright from the repo (`req("@playwright/test")`): `webkit` with `devices["iPhone 13"]` and `chromium` with `devices["Pixel 7"]`, overriding `viewport` and `screen` per width (320, 375, 390, 430, plus one px below each breakpoint touched).
- Await `document.fonts.ready`, then collect `document.documentElement.scrollWidth` vs `innerWidth`, each element's `getBoundingClientRect()` (right edge vs container), height vs computed `font-size` (line count), and `scrollWidth > clientWidth`.
- Run both refs: the base must show the bug, or the harness is blind to it (see SKILL.md section 10).
- Full-page screenshot at the narrowest width for each ref and look at it: measurements catch overflow, the eye catches a word broken in half.
- Test the proposed fix the same way (a `fix/` copy of the fixture) before putting its diff in a finding.

## Limits

- WebKit browsers in Playwright do not reproduce iOS-only UA controls (native date/time pickers and their intrinsic min-width). Those need a real iPhone or the iOS simulator.
- The fixture is copied markup: say so in "No revisado" and list what only the running app would show (real photos, data-driven states).
- Installing a Playwright browser goes to the user cache (`ms-playwright`), never into the repo config.
