# Changelog

All notable changes to CopasLah are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-25

### Added

- Menu bar app shell (`NSStatusItem` + `NSPopover`) with no Dock icon or Cmd+Tab entry
- Clipboard watcher polling `NSPasteboard.general.changeCount` every 0.5s, capturing plain-text entries only
- Self-write suppression so copying from the app does not re-capture its own write
- Observable clipboard history store: newest-first, deduplicated (re-copy moves to top), capped at 200 items, skips empty/whitespace-only and oversized (>1 MB) entries
- Popover UI with live case-insensitive search, keyboard navigation (↑/↓, Enter, Esc), click-to-copy, empty states, Clear History, and Quit
- Project documentation: PRD and README
