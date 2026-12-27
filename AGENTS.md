# Memory

## Project Overview
See @README.md for project overview and build/run instructions.

## Code Style Guidelines
- Use descriptive variable names
- Follow existing patterns in the codebase
- Extract complex conditions into meaningful boolean variables

## Architecture Notes
Add important architectural decisions and patterns here.

## Common Workflows
Document frequently used workflows and commands here.

Run the shortcut model check: `swiftc -swift-version 5 CopasLah/HotkeyShortcut.swift scripts/hotkey-check/main.swift -o /tmp/hotkey-check && /tmp/hotkey-check`
Run the image processor check: `swiftc -swift-version 5 CopasLah/ClipboardImage.swift scripts/image-check/main.swift -o /tmp/image-check && /tmp/image-check`
Build a release DMG: `./scripts/build-dmg.sh`
Pushing a `v*` tag runs the release workflow (tests, DMG build, GitHub Release upload); pushes to `main` and PRs run CI.
Run unit tests: `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test`
