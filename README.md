# CopasLah

A lightweight, 100% local macOS menu bar clipboard manager built with SwiftUI. It keeps a searchable history of recently copied text so you can recall and re-copy it from the menu bar.

No network requests, no telemetry, no background daemons — everything stays on your Mac.

## Features (v0.1)

- Lives only in the menu bar (no Dock icon, no Cmd+Tab entry)
- Watches the system clipboard every 0.5s and captures plain-text entries
- Newest-first history, capped at 200 items; re-copying an existing item moves it to the top instead of duplicating it
- Skips empty/whitespace-only text and oversized entries (over 1 MB)
- Click any entry (or press Enter) to copy it back and close the popover
- Live, case-insensitive search
- Keyboard navigation: ↑/↓ to select, Enter to copy, Esc to close
- Clear History and Quit controls
- Copying from CopasLah does not trigger a duplicate capture (self-write guard)
- History is in-memory only for now (cleared when the app quits)

## Requirements

- macOS 27.2+ (current project deployment target; the PRD's long-term minimum is macOS 14)
- Xcode 27+

## Build & Run

1. Open `CopasLah.xcodeproj` in Xcode.
2. Select the **CopasLah** scheme and press **Run** (⌘R).
3. A clipboard icon appears in the menu bar. Click it to open the popover.

Command line (optional):

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcodebuild -project CopasLah.xcodeproj -scheme CopasLah -configuration Debug \
  -destination 'platform=macOS' build
```

## Usage

1. Copy text in any app.
2. Click the CopasLah icon in the menu bar.
3. Search or use ↑/↓ to highlight an entry.
4. Click it or press Enter to copy it back to the clipboard.

Clear History empties the list immediately. Quit exits the app.

## Privacy & Safety

- Reads and writes only the system pasteboard (`NSPasteboard.general`).
- Stores history in memory only in v0.1; nothing is written to disk.
- No network access, no privileged helpers, no launch agents, no system-wide hooks.
- App Sandbox is enabled.
- No Accessibility permissions are requested in v0.1.

## Project Structure

```
CopasLah/
├── CopasLahApp.swift        App entry point, attaches AppDelegate, no visible Window scene
├── AppDelegate.swift        NSStatusItem + NSPopover shell, owns store and watcher
├── ClipboardStore.swift     ClipboardItem model + observable history store (dedup, cap, filtering)
├── PasteboardWatcher.swift  Polls NSPasteboard changeCount, captures text, suppresses self-writes
└── ContentView.swift        Popover UI: search, list, keyboard navigation, Clear/Quit
docs/
└── PRD.md                   Product requirements and roadmap
```

## Uninstall

1. Quit CopasLah from the popover.
2. Drag `CopasLah.app` to the Trash.
3. No data folders or login items are left behind in v0.1.

## Roadmap

- **v0.2:** privacy filtering (ignore concealed/transient/auto-generated pasteboard items), SwiftData persistence with a configurable history limit, Launch at Login
- **v1.0:** global hotkey, opt-in auto-paste (Accessibility), rich media support

See [docs/PRD.md](docs/PRD.md) for full requirements, risks, and open questions.
