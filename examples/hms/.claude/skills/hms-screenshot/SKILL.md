---
name: hms-screenshot
description: Capture a screenshot of an HMS page from the user's logged-in Chrome and (optionally) attach it to a GitHub PR comment. Use when the user asks for a screenshot of a page, to show a UI change, or to add a screenshot to a PR.
argument-hint: <route within the org, e.g. configuration | patients | outpatients/new> [PR number]
allowed-tools: Bash(bash .claude/skills/hms-dev/dev.sh status*), Bash(gh pr view *)
---

# HMS screenshot

Route: first word of $ARGUMENTS (a path inside the org, e.g. `configuration`). PR: the number after it,
if any.

Use **Claude in Chrome** (the user's real browser, already signed in to the app and to GitHub). Load
its tools in one ToolSearch call: `tabs_context_mcp`, `tabs_create_mcp`, `navigate`, `computer`,
`find`, `upload_image`, `tabs_close_mcp`. Never type credentials. If Chrome shows the Clerk sign-in
page, stop and ask the user to sign in there.

## 1. Make sure the app is up

`bash .claude/skills/hms-dev/dev.sh status`. If it's down, offer `/hms-dev up`; don't start it
unasked.

## 2. Capture

1. `tabs_context_mcp` (createIfEmpty), then `tabs_create_mcp` for a fresh tab.
2. Navigate to `http://localhost:5173/home?to=<route>`. `/home` forwards to the user's first org's
   host (`{slug}.localhost:5173`), so no slug is needed.
3. Wait for the data to load (screenshot until the loading spinner is gone), scroll to the top, take
   the screenshot, and show it to the user.

## 3. Attach to the PR (only if a PR number was given)

Screenshot ids expire within minutes, so capture right before uploading (retake if needed).

1. Find the repo: UI routes are webapp changes, so default to `appzad-org/webapp`; confirm with
   `gh pr view <n> --repo appzad-org/webapp`.
2. Open `https://github.com/appzad-org/<repo>/pull/<n>` in a new tab. Scroll to the comment box,
   `find` its file input ("attach files" / hidden `input[type=file]`), and
   `upload_image` with that `ref`, the screenshot `imageId`, and `filename` `<route>.png`. Type a
   one-line caption.
3. **Stop and ask before clicking Comment.** Posting is visible to others; the user confirms.
4. If the upload can't reach the file input, fall back: tell the user the page is open and to drag the
   screenshot into the comment box themselves.

## 4. Clean up

Close the tabs you opened, except one the user wants to keep (e.g. the unposted comment).
