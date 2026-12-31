# Changelog

All notable changes to Bucket are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.6.2] - 2026-12-31

### Changed
- Releases are now signed with one stable certificate instead of a new ad-hoc signature each time, so Screen Recording stays granted when you update. Coming from 0.6.1 or earlier you grant it one last time: if the switch is on and captures do nothing, remove Bucket from the list with the minus button, reopen it and capture once. "Open Anyway" does not change: Bucket is still not notarized.

## [0.6.1] - 2026-12-28

### Fixed
- The companion pill could follow the cursor on an invisible Space; Bucket now asks the window server whether it is on screen and rebuilds it if not.
- The bucket could empty itself when a terminal read the image on its own about a second after a click in its window; the click that counts as a paste (Edit > Paste, the context menu) is now 0.4 s instead of 1.5 s.
- A fast Cmd+Tab then Cmd+V into a terminal could leave the bucket loaded: the paste landed inside the 0.5 s after the app came to the front, where a file URL read was always ignored; a key pressed after the activation (the V) now counts.
- The bucket could stay loaded after every paste once an app had read the clipboard in a burst (Photoshop does it when it comes to the front): Bucket stopped putting its promise back and never learned of the paste. It now goes back when another app comes to the front, or once after a quiet second.
- Clicking in an app that reads the clipboard on its own, like Photoshop, emptied the bucket before any paste. In desktop apps only Cmd+V counts now; after a paste from a menu the bucket stays loaded (⌥⇧X empties it). Terminals and browsers are unchanged, except that what brings the app to the front (a click, Cmd+Tab) never counts.

### Known limitations
- In a desktop app, another Cmd shortcut (Cmd+Z, Cmd+S) can empty the bucket if the app reads the clipboard at that moment. ⌥⇧V copies the last batch again.
- Whether the bucket empties after Cmd+V inside Photoshop is not confirmed yet: the paste may come from the copy Photoshop already read. ⌥⇧X empties it.

## [0.6.0] - 2026-12-05

Thanks to [@tomillo](https://github.com/tomillo), who built everything in this release.

### Added
- **Keep screenshots** (Settings › General, Never by default): 1 week, 10 days, 2 weeks, 3 weeks, 1 month or 1 year.
  Older captures are deleted from `~/Bucket` for good, with their originals and, for recordings, the video and
  frames; a little after launch and every 6 hours. What is in the bucket or the last batch stays. Choosing a limit that
  deletes something right away asks first, with the count. Only files named after a capture id are touched.
- **Settings › Agents.** Explains the Claude Code skill (search your screenshots by their text) and installs it with
  one button in `~/.claude/skills/bucket-search`. It also updates or removes it, and copies the narrow permission
  (`search` only). The app carries the skill, and a check keeps that copy equal to `integrations/`.
- **Open at login** (Settings › General, off by default). Bucket registers itself as a login item with macOS
  (ServiceManagement: no helper app, no permission), so it is back after a restart without opening it by hand.
- **Spanish.** Menus, settings, the panel and the companion follow the macOS language: Spanish or English, English
  for any other. Bucket can also have its own language in System Settings > General > Language & Region >
  Applications. Logs, the CLI and the text pasted for an agent (the numbered prompt, the recording note) stay in English.
- **Settings window.** The switches that lived at the bottom of the menu (paste format, capture shortcut, recording
  limit, reading text, copied text, following the cursor) moved to their own window: **Settings…** in the menu
  or the gear in the panel. A sidebar splits them into General, Capture, Paste and Recording; Shortcuts lists every
  global shortcut and says which one another app holds. The menu keeps the actions.

### Changed
- The paste animation is quicker: the bucket pours, says "Pasted N" and is gone in 1.6 s instead of 2.3 s.

## [0.5.1] - 2026-11-19

### Added
- **Paste copied text with the bucket** (menu, off by default). Until now, text you copied after taking screenshots
  replaced the bucket on the clipboard, and Cmd+V pasted only the text. With the switch on, that text travels with the
  bucket: in a terminal one Cmd+V pastes the paths and then the text; in browsers and apps the first Cmd+V pastes the
  screenshots and the text is back on the clipboard for a second one. The companion says which ("Text added", "Text
  pastes after", "Text ready to paste"). Images, files and anything a password manager marks as secret are not read
  and still replace the bucket. The text is kept in memory only. With the switch off Bucket does not look at what you
  copy, as before.

### Fixed
- Pasting into apps that take the screenshots as files (T3 Code and other Electron apps) now empties the bucket.
  Those apps only ask for the file, and Bucket never counted a file request as a paste. Now it counts when Cmd is held
  down (Cmd+V), except in the first half second after an app comes to the front, when apps read the clipboard on their own.
  For this to work, a bucket that is waiting on the clipboard for one of those apps stays on this Mac (no Universal
  Clipboard): macOS read the file ahead of time to have it ready for your other devices, and that early read used up
  the paste. In terminals and browsers, and for anything you copy by hand, nothing changes.

## [0.5.0] - 2026-11-06

### Added
- **Screen recording.** Cmd+Shift+6 records a region of the screen. You drag the region on Bucket's own overlay (a click
  without a drag takes the whole screen, and Esc or a right click cancels), the screen outside it stays dimmed while it records, a
  small pill under it shows the time and has a stop button and a cross to discard, and Cmd+Shift+6 again stops it.
  The menu has **Record a region** / **Stop recording**.
- A recording is **one item** in the bucket. Bucket picks the frames where the screen changes (at most 12, 640 px
  wide), reads the text in each one locally (on the full-size frame, with the same secret masking as screenshots, and
  only if **Read text in screenshots** is on) and saves the video in the archive next to your screenshots. Cmd+V in a
  terminal pastes the frames in order and then a `.json` (video path, duration, region, and for each frame its time,
  its text and what text appeared). In browsers and apps the frames are pasted as images.
- **Recording limit** in the menu: 1, 2 (default), 5 or 10 minutes, or no limit. The last 10 seconds count down, the
  recording stops by itself at the limit and Bucket says "Stopped at 2:00". What was recorded is kept.
- In the panel, a recording shows its first frame with its duration.
- No Screen Recording permission: a recording that ends without a file shows the same permission pill as a screenshot.

### Fixed
- The bucket no longer empties by itself. Some apps read the clipboard for their own reasons (Safari does it when you
  type an accent with Option+E), and Bucket took that as a paste. Now a read only counts as a paste if Cmd is held
  down (Cmd+V) or you clicked a moment ago (Edit > Paste, the context menu) without Option. Any other read still gets
  its data, and Bucket puts the clipboard back the way it was, so the real paste still empties the bucket.
- The menu now warns when the macOS Cmd+Shift+4 is on. The warning never showed: Bucket looked at the wrong system
  setting (macOS keeps this shortcut as entry 30, and it is on until you turn it off). With that shortcut on, macOS
  starts its own crosshair too; turn it off in System Settings > Keyboard > Keyboard Shortcuts > Screenshots.
- Cmd+Shift+4 with Bucket's menu open now closes the menu and captures right away. Before, the key waited until the
  menu closed, and the macOS crosshair (when that shortcut was on) was what you saw in the meantime.
- After an update, System Settings can still show Screen Recording "on" for Bucket: that switch belongs to the
  previous copy. The pill now says what to do (remove Bucket with −, reopen it, and give the permission again), and a
  capture that fails for lack of permission no longer passes as a cancel.

## [0.4.3] - 2026-10-27

### Changed
- The panel shows Opt+Shift+X next to **Clear bucket**, as it shows Opt+Shift+V next to **Re-copy**.

## [0.4.2] - 2026-10-27

### Added
- Opt+Shift+X clears the bucket. Some apps read the clipboard before the paste, so the bucket did not empty
  itself; now you can empty it from anywhere. The archive keeps every screenshot. The menu shows the shortcut next to
  **Clear bucket**.
- Landing and agent prompt: a note on Opt+Shift+X for apps where the bucket does not empty itself.

### Known issues
- Capturing while Bucket's settings menu is open can still hang the crosshair. Close the menu first.

## [0.4.1] - 2026-10-27

### Fixed
- The pill and the bucket could disappear until Bucket was restarted, after entering and leaving a full-screen app:
  the companion window stayed on other Spaces. It is now rebuilt when it is found off the active Space.
- `bucket --version` printed "dev" when run through the Homebrew `bucket` command. It now prints the real version.

### Changed
- The menu toggle "Keep in menu bar" is now **Follow the cursor**, shown the other way round (on = the companion follows the cursor). Your setting is kept.
- README: how to update with `brew upgrade --cask bucket`.

### Known issues
- Capturing while Bucket's settings menu is open can still hang the crosshair. Close the menu first.

## [0.4.0] - 2026-10-25

Privacy pass: the stored text is less valuable to anything that reads your files.

### Added
- Secrets in the OCR text are masked as `[redacted]` before the sidecar is written: API keys and tokens with known
  prefixes (OpenAI, Anthropic, GitHub, Slack, AWS, Google, Stripe), JWTs, private key blocks, card numbers that pass
  Luhn, and the value after `password`, `secret`, `token` or `api_key`. Best effort: OCR splits and misreads text, and
  the PNG is not touched.
- Screenshots already in the archive get the same masking once, on first launch of 0.4 (and in `ocr --backfill`).
- No text is read from a screenshot taken while a password manager is the app in front (1Password, Bitwarden, Keychain
  Access, Passwords and others). Best effort: one only visible in the background is not detected.
- **Read text in screenshots** in the menu turns OCR off and on. While off, new screenshots are kept without text and
  `search` says so; turning it back on reads what piled up.
- A gear in the panel footer opens the settings menu.

### Changed
- On/off menu items show a checkbox in both states.
- Screen Recording is requested again whenever a capture finds it missing, so Bucket reappears in System Settings
  after the permission is removed or after switching between the zip and the Homebrew copy.
- If a capture is asked while Bucket's own menu is open, the menu is closed first.
- README: the Spotlight and Time Machine notes say what was measured on macOS 26.2.

### Known issues
- Capturing while Bucket's settings menu is open can still hang the crosshair. Close the menu first.

## [0.3.0] - 2026-10-25

First public version.

### Added
- The clipboard follows the app in front: terminals get the paths, browsers get one image per screenshot, other apps
  (such as the Claude and ChatGPT desktop apps) get each screenshot as a file and as an image. The last batch keeps
  following the app you switch to.
- Screen Recording is requested on the first capture; until it is granted, the menu bar icon is struck through and a
  capture shows a pill that opens the setting.
- Bucket says when it cannot take its capture shortcut, at launch and in the menu.
- A landing page (`site/`, https://bucket-app.pages.dev) with install instructions a coding agent can follow
  (`site/agent.md`).
- `docs/media/cover.gif`, the README cover, rendered from `tools/cover/`.
- `batches.jsonl` is documented in the storage layout.

### Changed
- Pasted paths are quoted: a path with spaces goes in double quotes, shell-special characters get a backslash, and a
  path with a control character is not pasted.
- The archive is created for your user only (`0700` folders, `0600` files).
- The release zip is a universal binary (arm64 and x86_64) and also contains the `integrations` folder.
- `scripts/package.sh` refuses to package a working tree with uncommitted changes unless `--allow-dirty` is given.
- `First launch.txt` links to the repository, asks to verify the SHA-256 before removing quarantine, and covers both
  `/Applications` and `~/Applications`.
- README and the Claude Code skill document `/Applications` first, with `~/Applications` as the alternative.
- Homebrew formula: loads on current Homebrew, signs with the hardened runtime, links with `ln -sfn`, notes that
  `brew upgrade` asks for Screen Recording again, and its test checks the output of `search --json`.
- CI: checkout without persisted credentials, job timeout, superseded runs are cancelled; Dependabot keeps the pinned
  actions up to date.

## [0.2.0]

First version, not published.

### Added
- Menu bar app for macOS 14+. The capture shortcut (default Cmd+Shift+4) runs the native macOS area selection
  and drops each screenshot into the bucket.
- Paste once: Cmd+V in the terminal pastes the paths of every screenshot in the bucket. The bucket empties itself
  when the paste happens (clipboard promise).
- Opt+Shift+V re-copies the last batch.
- Panel from the menu bar icon; the menu (right click or Control-click) has Capture, Copy batch, Re-copy last batch,
  Send last to Desktop, paste format, capture shortcut presets, Keep in menu bar and Open archive.
- Paste formats: bare paths (default, one line separated by spaces), numbered with prompt, @paths, one path per line.
- Capture shortcut presets: Cmd+Shift+4, Cmd+Shift+2, Opt+Shift+2. If a shortcut is held by another app, the menu says so.
- Archive in `~/Bucket/yyyy-MM-dd/`: an optimized PNG (long edge up to 1568 px) and a JSON sidecar per screenshot;
  the untouched original lives in `~/Bucket/originals/`. Nothing is deleted automatically.
- Local OCR with Apple Vision, run in the background. Never blocks a capture.
- `Bucket search "<words>" [--limit N] [--json]` over the OCR text and the front app name.
- Claude Code skill `bucket-search` in `integrations/claude-code/bucket-search/`.
- Headless modes: `search` and `ocr --backfill` are public. `ingest`, `render`, `render-motion`, `migrate` and the other development
  subcommands need `BUCKET_DEV=1`. `--root <dir>` points any of them at an isolated archive.
- `BucketChecks`, an assert-based check suite (no XCTest needed).
- `scripts/package.sh` for an ad-hoc signed `Bucket.app` zip; GitHub Actions CI.

### Security
- The archive is owner-only (umask 077, `~/Bucket` forced to 0700).
- Pasted paths are quoted for the shell (backslash-escaped when they contain special characters; control characters are never pasted).
- `search` derives each result path from the sidecar's location and cleans the text it returns; sidecars and `bucket.json` are validated against the archive.
- `ingest` refuses to write through symlinks; development subcommands need `BUCKET_DEV=1`; the release is signed with the hardened runtime.

### Known limitations
- Not notarized; the first launch needs "Open Anyway".
- Only tested with Claude Code.
