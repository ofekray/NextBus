# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build commands

```bash
make build    # compile and bundle NextBus.app
make run      # build then open the app
make deploy   # build and copy to /Applications
make clean    # remove NextBus.app build artifact
```

Build uses `swiftc` directly (no Xcode project needed). The compiled bundle lands at `NextBus.app/` in the repo root. Requires macOS 13+ and Xcode command line tools.

There are no tests and no linter configured.

## Architecture

This is a **menu bar only** macOS app (no Dock icon, no main window). All UI is driven imperatively from `AppDelegate` — the SwiftUI `App` struct exists only as an entry point and declares no scenes.

### Data flow

```
curlbus.app API
    └── APIService.fetchBuses(stationCode:)   [async, throws]
            └── MonitorService.poll()          [Timer loop + @MainActor]
                    ├── handleVisits()         [filters, sorts, bakes minutes into BusDisplayItem]
                    ├── sendPendingNotifications()
                    └── @Published displayItems → SwiftUI views observe via @ObservedObject
```

**MonitorService** is the central coordinator. It owns the polling timer, deduplication of notifications (via `notifiedTripIds: Set<String>`), and the published state consumed by all views. It is `@MainActor` throughout.

**ConfigStore** persists all user settings to `UserDefaults` and publishes them. MonitorService subscribes to `$pollIntervalSeconds` to reschedule its timer when it changes.

**BusDisplayItem** is a pre-computed snapshot (minutes baked in at poll time) so views never call `Date()` dynamically and display is never stale between polls.

### Window management

`AppDelegate` manages all windows manually as `NSWindow` instances (not SwiftUI scenes):
- **Popover** — `NSPopover` anchored to the status bar button; creates a fresh `NSHostingController` on each open to avoid SwiftUI view-tree caching issues with timestamps.
- **Arrivals window** — singleton `NSWindow` wrapping `ArrivalsView`; stored weakly, set to nil by `WindowCloseDelegate` on close.
- **Settings window** — singleton `NSWindow` wrapping `SettingsView`; same pattern.

### Notification deduplication

Each bus trip has a unique `tripId`. `MonitorService` fires a notification at most once per `tripId` (stored in `notifiedTripIds`). Stale IDs are pruned each poll cycle by intersecting with the current API response's trip IDs.
