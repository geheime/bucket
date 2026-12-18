<p align="center">
  <img src="brand/AppIcon-1024.png" width="160" alt="Bucket app icon">
</p>

<h1 align="center">Bucket</h1>

<p align="center"><strong>Just buckit.</strong><br>Capture anything. Paste everything.</p>

<p align="center">
  <img src="docs/media/cover.gif" width="880" alt="Three screenshots of the headline go into the bucket; one Cmd+V in the terminal and Claude Code receives them as [Image #1] [Image #2] [Image #3], and the pill says Pasted 3">
</p>

Bucket is a menu bar app for macOS. You take screenshots the way you always do; they fall into a bucket. One
paste in your terminal drops the paths of all of them, and Claude Code attaches them as images.

## Who it is for

You work with a terminal agent and show it what you see: an error, a layout, a chart, a settings screen. Today that
means one screenshot, one drag or one path, and again. Bucket turns it into a loop with no friction: capture as many
as you need, paste once.

It is deliberately small. It is a clipboard with memory, not a screenshot editor and not a document manager.

## How it works

1. **Capture.** Press Cmd+Shift+4 and select an area. The selection is the native macOS one. The screenshot lands in the bucket.
2. **Repeat.** Take as many as you need. The menu bar icon and the panel show what is in the bucket.
3. **Paste.** Cmd+V in the terminal pastes the paths of every screenshot on one line, separated by spaces. Claude Code
   attaches them as images, with no files to save or drag in. When the paste happens, the bucket empties itself.

## Install

Requires macOS 14 (Sonoma) or later. The prebuilt zip is a universal binary (Apple Silicon and Intel). Building from
source needs Xcode or the Command Line Tools with Swift 5.9 or later (tested with Swift 6.2).

### Homebrew

```sh
brew install --cask geheime/tap/bucket
```

The cask installs the prebuilt app from the latest release into `/Applications` and puts the `bucket` command on
your PATH. It needs no Xcode. Bucket is not notarized, so the first launch needs **Open Anyway** once (see
"First launch"). The Claude Code skill is in `$(brew --prefix)/Caskroom/bucket/<version>/integrations`.

Bucket does not check for updates. To get a new version, run `brew upgrade --cask bucket`. The new copy has a new
ad-hoc signature, so macOS may ask for **Open Anyway** and Screen Recording again. If captures stop working, or the menu bar
icon stays struck through, while Screen Recording looks on, that switch belongs to the old copy: remove Bucket from
the list with the minus button, reopen Bucket and capture once to grant it again.

If you installed Bucket earlier with `brew install --formula`, remove that copy first: quit Bucket, run
`brew uninstall --formula bucket` and `rm ~/Applications/Bucket.app` (the link the formula asked you to make), then
install the cask. Two copies of Bucket fight over the shortcut and the permission.

### Zip

1. Download `Bucket-<version>.zip` from the [latest release](https://github.com/geheime/bucket/releases/latest).
2. Unzip it and drag `Bucket.app` to `/Applications`. (`~/Applications` works too.) The zip also contains the
   `integrations` folder with the Claude Code skill.
3. Open it. See "First launch" below: Bucket is not notarized.

Verify the download before you open it: compare `shasum -a 256 Bucket-<version>.zip` with the SHA-256 printed in the
text of the release. The release also has `Bucket-<version>.zip.sha256`, and
`shasum -a 256 -c Bucket-<version>.zip.sha256` should say `OK`.
Safari unzips downloads by itself and deletes the zip, so to check it download the zip with
`curl -LO https://github.com/geheime/bucket/releases/download/v<version>/Bucket-<version>.zip` instead.

### Build from source

```sh
git clone https://github.com/geheime/bucket.git
cd bucket
scripts/package.sh 0.3.0     # builds, signs ad-hoc, writes dist/Bucket-0.3.0.zip (needs a clean git tree, or --allow-dirty)
```

or just `swift build -c release` and run `.build/release/Bucket`. No third-party dependencies.

## First launch

**Open an unnotarized app.** Bucket is signed ad-hoc and not notarized by Apple (see Limitations), so macOS blocks it
the first time. Try to open it once, then go to System Settings > Privacy & Security, scroll to the message about
Bucket and click **Open Anyway**. Or remove the quarantine flag from Terminal:

```sh
xattr -dr com.apple.quarantine /Applications/Bucket.app   # or ~/Applications/Bucket.app
```

Check the zip's SHA-256 against the release text first (see Privacy and security).

**Screen Recording.** Bucket needs the Screen Recording permission to take screenshots. The first time you capture
without it, macOS asks, and Bucket appears in System Settings > Privacy & Security > Screen Recording. Turn it on and
capture again. Until then the menu bar icon is struck through and a capture shows a pill that takes you to that
setting; when you come back, the icon clears by itself. If Bucket is not in the list, click + and choose Bucket.app.
If you switch between the zip and the Homebrew copy, macOS sees a different signature: turn Bucket off and on again in
that list (or remove it and add it back), then reopen Bucket.

**Free the Cmd+Shift+4 shortcut.** macOS already owns Cmd+Shift+4 for its own area screenshot. Bucket registers the
shortcut itself and does not change any system setting, so turn the native one off:

1. System Settings > Keyboard > Keyboard Shortcuts...
2. Screenshots
3. Untick "Save picture of selected area as a file" (the Cmd+Shift+4 entry).

If Bucket cannot take its shortcut because another app or macOS holds it, it says so: a pill when it starts, and the
menu shows "Cmd+Shift+4 is taken by another app". You can also pick another shortcut in **Settings › Capture**:
Cmd+Shift+4, Cmd+Shift+2 or Opt+Shift+2. Bucket only switches if the new one could be registered; otherwise it keeps
the current one. If Cmd+Shift+4 is your capture shortcut and the macOS one is still on, Bucket tells you at launch,
in the menu and in Settings.

## Usage

- **Capture:** the capture shortcut, or **Capture** in the menu. Esc cancels the selection, as in macOS.
- **Paste:** Cmd+V in the terminal. The bucket empties when the paste actually happens.
- **Copy batch:** Opt+Shift+V (or **Copy batch** in the menu) copies the bucket now and empties it. If the bucket is
  empty, it re-copies the last batch instead (**Re-copy last batch** in the menu or panel), for example if you pasted
  into the wrong window.
- **Panel:** click the menu bar icon. Right-click or Control-click opens the menu instead.
- **Send last to Desktop:** in the menu. Copies the original of the newest screenshot in the bucket to your Desktop
  and takes it out of the bucket. The archive keeps its copy.
- **Remove from bucket / Clear bucket:** take screenshots out of the bucket without deleting them from the archive.
  Opt+Shift+X clears the bucket from anywhere.
- **Settings:** **Settings…** in the menu, or the gear in the panel, opens a window with every setting.
- **Open at login** (Settings › General, off by default): Bucket starts by itself when you log in. It shows up in
  System Settings > General > Login Items, where you can also turn it off.
- **Language:** Bucket follows the macOS language: Spanish or English, and English for any other. To change it for
  Bucket alone: System Settings > General > Language & Region > Applications. Logs, the CLI and the text pasted for an
  agent stay in English.
- **Paste format** (Settings › Paste): bare paths (default and recommended), numbered with prompt, @paths, or one path per line.
- **Open archive:** opens `~/Bucket` in Finder.

### Recording a region

<p align="center">
  <img src="docs/media/recording.gif" width="880" alt="Cmd+Shift+6: a region is dragged over a checkout page and a pill under it counts the time while the page goes from Pay to Processing to Payment failed; Stop, the pill says Reading and then 1 in bucket; Cmd+V in Claude Code pastes five frames as [Image #1] to [Image #5] plus the path of a .json file">
</p>

Cmd+Shift+6 records a region of the screen, so an agent can see what happened and not only how it ended up.

1. Press Cmd+Shift+6 (or **Record a region** in the menu) and drag the region. A click without a drag records the whole
   screen the cursor is on (the capsule says so). Esc or a right click cancels.
2. The screen outside the region stays dimmed while it records, and a small pill under it shows the time. The stop button, or Cmd+Shift+6 again, ends the recording. The
   cross (✕) throws it away: nothing reaches the bucket. Esc does not cancel while recording, so the app you are
   recording keeps it.
3. A window opens with the recording: the frame on screen, a timeline whose bars show how much the screen changes,
   and the frames that will be pasted. Nothing is chosen yet: you choose.
   - Drag on the timeline, or ← → to step, and **Space** to choose or drop the frame on screen. ⇧← ⇧→ jump between
     chosen frames, and ✕ on a frame in the strip drops it.
   - **Automatic** lets Bucket choose: the first and the last frame and the moments where the screen changes most (at
     most 12). It is not random: the same recording always gives the same frames. **Every change** takes every
     moment where the screen changed (at most 24), **None** clears the choice. You can then add or drop frames by
     hand, up to 24.
   - **Return** adds your choice to the bucket. **Esc** adds Bucket's automatic choice as it was. **Discard recording**
     throws it away.
4. Bucket reads the text in the chosen frames locally, and the recording lands in the bucket as **one** item.

Cmd+V in a terminal pastes the frames in order and then one `.json` with the video path, the duration, the region and,
for each frame, its time and the text on screen. When you chose the frames yourself, the json tells the agent so. Claude Code attaches the frames as images and reads the json. Say
what you want done in your message: the recording has no audio and Bucket does not describe it. In browsers and apps
only the frames are pasted, as images.

**Recording limit** (Settings › Recording): 1, 2 (default), 5 or 10 minutes, or no limit. The last 10 seconds count down, and the
recording stops by itself at the limit; what was recorded is kept. The video is saved in the archive next to your
screenshots. Recording needs the same Screen Recording permission as a screenshot.

### Pasting into apps and the web

Bucket lays out the clipboard for the app in front, and lays it out again when you switch apps:

- **Terminals** (iTerm2, Terminal, Ghostty, Warp, WezTerm, Alacritty, kitty, Hyper, and editors with an integrated
  terminal: VS Code, Cursor, Zed): the paths as text, in your paste format. This is the main use and it does not change.
- **Browsers:** one image per screenshot, so web chats get the images themselves.
- **Any other app**, such as the Claude and ChatGPT desktop apps: each screenshot as a file and as an image.

The bucket empties itself when it can tell that you pasted: in terminals and browsers. Desktop chat apps read the
clipboard as soon as they come to the front, before you paste, so Bucket cannot tell. There the bucket stays full
after the paste; clear it from the menu or panel, or paste the same batch in a terminal. If you copy something else,
Bucket never overwrites it.

The last batch you copied or pasted keeps following the app you switch to, so you can paste the same screenshots
in a terminal and then in a chat app, for as long as nothing else has replaced the clipboard.

### Copying text while the bucket is loaded

If you take screenshots and then copy some text before you paste, Cmd+V pastes the text: your copy replaced the bucket
on the clipboard, and the screenshots keep waiting (Opt+Shift+V puts them back).

**Paste copied text with the bucket** (Settings › Paste, off by default) changes that. With it on, text you copy while the
bucket is waiting travels with it:

- **Terminals:** one Cmd+V pastes the paths and then your text.
- **Browsers and other apps:** the first Cmd+V pastes the screenshots, and then your text is back on the clipboard
  for a second Cmd+V. Those apps cannot take images and text in one paste.

The companion says which one it will be when you copy ("Text added" or "Text pastes after"), and "Text ready to
paste" once the text is back. Only the last text you copied travels. An image or a file you copy still replaces the
bucket, as before, and so does anything a password manager marks as secret: Bucket does not read those. If you clear
the bucket, the text stays on the clipboard. Opt+Shift+V still copies the screenshots only.

Keep it off if you often copy things that have nothing to do with the screenshots: with it on, whatever text you copy
while the bucket is loaded is pasted with them.

Tested in iTerm2 with Claude Code, the Claude and ChatGPT desktop apps, claude.ai and chatgpt.com in Safari, and Notes.
The other terminals and browsers are listed by bundle id and expected to behave the same; they have not been tested.

## Let your agent find old screenshots

Every screenshot is read locally with Apple Vision (OCR) in the background. You can search by what is written in
them, or by the app that was in front when you captured:

```sh
/Applications/Bucket.app/Contents/MacOS/Bucket search "invoice total" --limit 5 --json
```

Words are combined with AND; case and accents are ignored. Results are newest first and include the file `path`,
the capture time, the front app and the matching text. Without `--json` you get one line per result.
`search` only reads: if `~/Bucket` does not exist yet, it prints nothing (`[]` with `--json`) and does not create it.
Unknown options exit with status 2 and the usage; `--help` prints the usage and `--version` the version.

For Claude Code there is a skill that teaches the agent to do this when you say "the screenshot where it said...".
The easy way: **Settings › Agents › Install**. It writes `~/.claude/skills/bucket-search/SKILL.md`, says when the
copy there is from another version (**Update**), removes it (**Remove**) and copies the narrow permission described
under Security. Or copy it into your skills folder by hand:

```sh
mkdir -p ~/.claude/skills
cp -R integrations/claude-code/bucket-search ~/.claude/skills/
```

The skill uses `/Applications/Bucket.app/Contents/MacOS/Bucket` and tells the agent to use the `~/Applications` path
if that is where the app is; keep the app in one of those two places.

## Where everything is stored

```
~/Bucket/
  2026-10-24/            optimized PNG per screenshot (long edge up to 1568 px) + a .json sidecar with OCR text
                         a recording: <id>.mov, <id>.json and a folder <id>/ with its frames (640 px wide)
  originals/2026-10-24/  the untouched capture; never pasted, kept as backup (a recording's frames, full size)
  .state/                what is currently in the bucket
  batches.jsonl          one line per batch that was pasted or re-copied (batch id, screenshot ids, how)
```

Nothing is deleted automatically unless you choose a limit in **Settings › General › Keep screenshots**: 1 week,
10 days, 2, 3 weeks, 1 month or 1 year (Never is the default). With a limit, Bucket deletes older captures for good
(the PNG, its sidecar, its original, and a recording's video and frames) a little after it starts and every 6 hours;
what is in the bucket or in the last batch stays. When you pick a limit that deletes something right away, it asks
first and says how many. It only touches files named after a capture id; anything else you put in `~/Bucket` stays.
The JSON sidecars are the index, so there is no database to repair. Removing a screenshot from the bucket does not
delete it from the archive.

## Privacy and security

Bucket runs entirely on your Mac. It makes no network connections, has no accounts, no analytics and no update
checker, and has no third-party dependencies. There is no MCP server and no local server of any kind: your agent gets
file paths through the clipboard and searches with a local command. OCR uses Apple's Vision framework on the device. This section says what
that means in practice, and what it does not cover.

**What is stored, and for how long.** For every screenshot, `~/Bucket` keeps the untouched PNG, an optimized PNG and
a JSON sidecar with the **full OCR text, in the clear**. That text can include passwords, tokens, emails or anything
else that was on your screen. Nothing expires unless you set **Keep screenshots** (see "Where everything is stored"). Treat `~/Bucket` as
sensitive data. Turning on FileVault is the single most useful thing you can do for it.

**Turning the text off.** Settings › Capture has **Read text in screenshots**, on by default. Turn it off and new screenshots
are not read: they stay in the archive with no text, `Bucket search` does not find them (it says so on stderr) and the
panel footer reads "Text reading is off". Turn it on again and Bucket reads what piled up in the meantime.

**Secrets in the stored text.** This release masks text that looks like an API key, a token, a card number or a
password field before it is saved in the sidecar, as `[redacted]`. It is best effort: OCR splits and misreads text,
so some secrets will get through. The PNG is not touched, so the secret is still visible in the image itself.

**Password managers.** No text is read from a screenshot taken while a password manager is the app in front. Best
effort: a manager that is only visible in the background is not detected.

**Who can read it.** Bucket creates the archive for your user only (folders `drwx------`, files `-rw-------`), and it
tightens an existing `~/Bucket` to `0700` when it opens it. Screenshots you send to the Desktop keep that mode too.
Other apps running as you can still read it, as with any file in your home.

**Spotlight and Time Machine.** On macOS 26.2, Spotlight indexed the sidecar files but not the text inside them (we
tested this on one Mac, so check yours). Even so, if you capture sensitive things you can exclude `~/Bucket` in System
Settings > Spotlight > Search Privacy. Time Machine still backs `~/Bucket` up, and that is on purpose: the archive is
your memory. If that is not what you want, exclude it in Time Machine's options. iCloud Drive does not sync `~/Bucket`
unless you move it into a synced folder.

**How to delete.** Bucket has no delete or purge command yet. Remove screenshots by hand in Finder, or erase
everything with `rm -rf ~/Bucket` (this is permanent and also removes the originals).

**Permissions.** Bucket asks for Screen Recording only. It does not ask for Accessibility or Input Monitoring, does
not read your keystrokes (the shortcuts use the system hotkey API) and does not use the network. It does not read
what you copy either, unless you turn on **Paste copied text with the bucket**: then it reads the plain text you copy
while the bucket is waiting on the clipboard, keeps it in memory until that paste, and never writes it to disk or to
the log. Copies marked as secret by their app (password managers) are skipped. You can check the
last part yourself: `otool -L Bucket.app/Contents/MacOS/Bucket` lists system frameworks only, and the source is short.

**It does not change your system.** Bucket does not edit macOS settings. You turn off the native Cmd+Shift+4
yourself in System Settings > Keyboard > Keyboard Shortcuts > Screenshots.

**What gets pasted.** Bucket pastes file paths. Ordinary paths are pasted exactly as before; a path with spaces goes
in double quotes; a path with shell-special characters (`$`, quotes, `;`, `&`, parentheses, backticks...) gets a
backslash before each one, the way Finder does when you drag a file into a terminal, so it cannot run anything.
A path with a newline or other control character is not pasted at all. The backslash form is verified against zsh, not
against Claude Code. The archive is also treated as untrusted: a JSON file edited by hand cannot make Bucket copy the
contents of files outside `~/Bucket`.

**Distribution, signing and Gatekeeper.** The release zip is signed ad-hoc with the hardened runtime. That proves
nothing about who built it: there is no Apple Developer ID and no notarization. The real anchor of trust is building
from source, which has zero dependencies and no network code. If you use the zip:

- Compare its SHA-256 with the one printed **in the text of the GitHub release** (not only the `.sha256` file that
  travels with the zip, which protects nothing if someone replaced both):
  `shasum -a 256 -c Bucket-0.2.0.zip.sha256`.
- Open it with **Open Anyway** in System Settings > Privacy & Security (on macOS 15 and later Control-click is not enough).
- Use `xattr -dr com.apple.quarantine` only after the hash matches, and only on `Bucket.app` itself, never on
  `/Applications` as a whole.
- The zip hash cannot be reproduced by building it yourself (the signature and the build change the bytes); it is only
  good against the published hash.

**The Claude Code skill.** If you let an agent run Bucket, give it a narrow permission: only `search`, for example
`Bash(/Applications/Bucket.app/Contents/MacOS/Bucket search:*)`. The other subcommands are development tools and
refuse to run without `BUCKET_DEV=1`. And remember that the text of your screenshots reaches the agent: anything that
was on a web page you captured can contain instructions aimed at it. The skill tells the agent to treat that text as
untrusted data, but that is guidance, not a guarantee; do not give the agent permissions you would not give that page.

## FAQ

**Does it replace the macOS screenshot tool?**
It reuses it. The area selection is the native macOS one; Bucket decides where the file goes and what the paste looks like.

**Which agents does it work with?**
In the terminal it has only been tested with Claude Code. The terminal paste is plain text (file paths), so other
agents may accept it, but that is not tested and not promised. For desktop and web chat apps, see "Pasting into apps
and the web".

**Why did the bucket empty itself?**
That is the idea: once you paste, the batch is done. With the bucket empty, Opt+Shift+V puts the last batch back on
the clipboard, and the screenshots are always in the archive.

**I pasted and the bucket is still full.**
Some apps read the clipboard before you paste (to preview it, for example), so Bucket never learns that the paste
happened. Opt+Shift+X clears the bucket. Nothing is deleted from the archive.

**I have two Buckets.**
Usually one from the old `brew install --formula` and one from the cask. Quit both, run `brew uninstall --formula bucket`,
delete `~/Applications/Bucket.app` if it is there, then remove Bucket from System Settings > Privacy & Security > Screen
Recording with the minus button, open the copy in `/Applications` and capture once to grant it again.

**Can I use my own shortcut?**
Not yet. There are three presets in Settings › Capture (see above).

**The first screenshot did nothing.**
Check the menu bar icon. If it is struck through, grant Screen Recording. If the menu says the shortcut is taken,
free the native macOS shortcut or pick another preset.

**I rebuilt the app and macOS asks for Screen Recording again.**
An ad-hoc signature changes with every build, and macOS ties the permission to the signature. Grant it again, or
sign your own builds with a stable local certificate (`scripts/make-signing-cert.sh`, used by `scripts/build.sh`).

## Limitations

- **Not notarized.** Bucket is not signed with an Apple Developer ID. The first launch needs "Open Anyway".
- **Tested with Claude Code** in the terminal, and with the apps and browser listed in "Pasting into apps and the web".
- **macOS 14 or later.** The release zip is universal (arm64 and x86_64). The Apple Silicon slice is what is used and
  tested day to day; the Intel slice has been checked to launch and run `search` under Rosetta, not on Intel hardware.
- Three shortcut presets, no custom recorder yet.
- English interface only.

## Development

```sh
swift build                 # debug build
swift run BucketChecks      # assert-based checks, no XCTest needed
swift build -c release
BUCKET_DEV=1 swift run Bucket render <state> <out.png> [--dark]   # renders the UI states to PNG (headless)
BUCKET_DEV=1 .build/debug/Bucket companion-check                  # the companion's own checks
```

The `Bucket` executable doubles as a headless CLI. Two subcommands are public: `search` and `ocr --backfill`.
The development ones (`ingest`, `render`, `render-motion`, `migrate`, `motion-smoke`, `companion-check`,
`companion-demo`) answer only when `BUCKET_DEV=1` is set; without it they are "unknown command". That way a
program allowed to run Bucket (an AI agent, for instance) can search and nothing else.
`--root <dir>` points any subcommand at an isolated archive instead of `~/Bucket`.
`BucketChecks` and `tools/make-media.sh` set `BUCKET_DEV=1` themselves.

`scripts/package.sh <version>` builds the release zip. See [docs/RELEASING.md](docs/RELEASING.md) for the release
process and [CHANGELOG.md](CHANGELOG.md) for what changed.

## Contributors

- **[@tomillo](https://github.com/tomillo)**: first, an amazing contributor 😎💫
  - **0.5.1:** the bucket empties itself after pasting into apps that take files, and copied text can be pasted
    with the bucket.
  - **0.6.0:** the settings window, Spanish, open at login, the Claude Code skill installer and *Keep screenshots*.

Pull requests are welcome. See [CHANGELOG.md](CHANGELOG.md) for what each release brought.

## License

[MIT](LICENSE) © 2026 Sebastián Vizzo
