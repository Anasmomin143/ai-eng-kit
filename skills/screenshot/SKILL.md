---
name: screenshot
description: Capture screenshots of a page of the running app — at desktop and phone width, and in dark mode when the product has one, next to a reference screen when asked — with a browser tool, and optionally attach them to a GitHub PR comment after the user confirms. Use when the user asks for a screenshot of a page, to show a UI change, or to add screenshots to a PR.
license: MIT
compatibility: Needs a browser-automation tool (one that can navigate, resize and capture; attaching to a PR also needs file upload into a page). Without one, it tells the user the exact pages and widths to capture by hand.
allowed-tools: Bash(bash *dev/scripts/dev.sh status*), Bash(gh pr view *)
---

# Screenshot

The page is the route or screen the user named (a path, a page name, or "the screen I just changed");
a PR number after it means "attach them there".

**Project playbook.** If the project has `docs/kit/screenshot.md` (or the folder the `playbooks` Kit
setting names), read it first: how to reach a page (tenant subdomains, a start URL that forwards to
the user's workspace), which widths, and where evidence goes.

Settings used: `app-url` (where the app runs, default the first dev server with a port),
`screenshot.widths` (default `1440 390`), `screenshot.dark` (default `false`; `true` when the
product has a dark mode).

Never type credentials. If the browser lands on a sign-in page, stop and ask the user to sign in
there, then carry on.

## 1. Make sure the app is up

Check with the `dev` skill's status. If it's down, offer to start it; don't start it unasked. For a
deployed preview the user names, skip this.

## 2. Capture

1. Open a fresh tab at `<app-url>/<route>` (or the start URL the playbook gives).
2. For each width in `screenshot.widths` (and once more in dark mode when `screenshot.dark` is
   true, via the app's theme switch or the browser's colour-scheme emulation): resize, reload, wait
   until loading indicators are gone, scroll to the top, and capture.
3. **Reference screen** (when the ticket names one, or the user asks for a before/after): capture it
   at the same widths so they can be compared side by side.
4. Show the screenshots to the user.

## 3. Attach to the PR (only when a PR was given)

Screenshot handles can expire within minutes, so capture right before uploading.

1. Confirm the repo: `gh pr view <n> --repo <owner/repo>`.
2. Open the PR page in a new tab, find the comment box's file input, and upload the images with
   names like `<route>-<width>.png`. Type a one-line caption per image.
3. **Stop and ask before clicking Comment**: posting is visible to others; the user confirms.
4. If the upload can't reach the file input, tell the user the page is open and to drag the images
   in themselves.

## 4. Clean up

Reset any viewport size or colour-scheme emulation you set, and close the tabs you opened except one
the user wants to keep (an unposted comment).
