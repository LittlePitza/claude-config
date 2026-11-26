---
name: feedback-no-automated-chromium
description: Never launch Chromium, Chrome or Edge from automation (it locks the Windows account); only Playwright WebKit through the project's launcher, or the built-in browser
metadata:
  type: feedback
---

**Never launch Chromium, Chrome or Edge from automation**, headless or not, and never let an agent do it. That covers Playwright `chromium`, `channel: 'msedge'`, an installed Chrome without a window and the IDE's browser.

**Allowed:** the built-in browser of the Claude desktop app, and Playwright **WebKit** only through the launcher (`docs/reference/webkit.cjs`, one browser per process, no retry loops).

**Why:** on the reference machine each automated Chromium start logged a failed Windows sign-in (event 4625). The account policy locks the account after ten in ten minutes, and it was locked three times in one morning before anyone connected it to the screenshots. WebKit logged none.

**How to apply:**
- Put "no Chromium, Chrome or Edge; captures only with the WebKit launcher or the built-in browser" in every prompt of a hand that verifies in a browser. Visual items go on a "to review by hand" list.
- If a report mentions Chromium, stop that hand.
- If the user says the computer "shut down" or "cut out", ask first whether the account was locked. The Security event log is the user's to read.

See [[reference-console-tools]].
