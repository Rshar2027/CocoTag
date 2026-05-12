# NFC Alarm (working name: CocoTag)

iOS 17+ SwiftUI implementation of the NFC-tag alarm app from the build plan.
This is the **scaffold + screens + services**, written off the Phase-0-gated
plan. The Phase 0 spikes are still your responsibility — running this code on
an iPhone is the only way to validate them.

## Open in Xcode

```bash
open NFCAlarm.xcodeproj
```

Requires Xcode 16+ (uses file-system-synchronized root groups so files added
to `NFCAlarm/` are picked up automatically — no pbxproj surgery needed).

## What's wired up

- **Models** (`Models/`): `Alarm`, `NFCTag`, `DismissEvent` as SwiftData `@Model`s; `Weekday` enum.
- **Services** (`Services/`):
  - `AlarmScheduler` — registers the `ACTIVE_ALARM` UN category, schedules up to 7 days of fires per alarm, prefers critical sound when entitled.
  - `AudioEngine` — `AVAudioPlayer` with `.playback` session, looped, volume-ramp API for the escape escalation.
  - `NFCService` — `NFCNDEFReaderSession`-backed read/write of `nfcalarm://tag/<uuid>` URI payloads, including the read-only / already-programmed / cancelled error paths from build plan §6.
- **Screens** (`Features/`): every screen from the design — list, editor, tag manager, three-step tag programming, active alarm (with wrong-tag flash, escape confirm, 5-min countdown, confession), settings, history, onboarding.
- **Design tokens** (`Shared/DesignTokens.swift`): warm-gray light theme + alarm dark theme ported from the HTML prototype's `styles.css`.

## What's NOT wired up — your work

These each need physical-device validation per build plan §3 / §10:

1. **Sound files.** `Resources/Sounds/` is empty. Drop in `.caf` or `.wav` files named `marimba.caf`, `radar.caf`, etc. — `AudioEngine.playLoop(named:)` falls back through `.caf → .wav → .m4a → .mp3`. Until you do, the alarm fires silently. Use bundled iOS alarm tones as a reference (don't ship them).
2. **Critical Alerts entitlement.** Not declared in `NFCAlarm.entitlements` because it's gated by Apple's approval (Spike C, build plan §3.C). Apply via the Developer portal. Once approved, add:
   ```xml
   <key>com.apple.developer.usernotifications.critical-alerts</key>
   <true/>
   ```
   The scheduler already checks `criticalAlertsAllowed` at runtime and uses `UNNotificationSound.criticalSoundNamed` when the system grants it.
3. **Code signing.** Set the team in Signing & Capabilities. Bundle ID defaults to `com.cocotag.NFCAlarm` — change if you've reserved a different one.
4. **NFC capability.** Already declared in `Info.plist` (`NFCReaderUsageDescription`, `com.apple.developer.nfc.readersession.formats`) and entitlements. In Xcode → target → Signing & Capabilities, confirm "Near Field Communication Tag Reading" is present once you sign with a real team.
5. **Background modes for audio.** `audio` is in `UIBackgroundModes` so the alarm can keep playing if the user backgrounds the app *after* the alarm fires. Apple's review will scrutinize this — be ready to justify it as essential to the alarm's job.

## Build it

```bash
xcodebuild -project NFCAlarm.xcodeproj -scheme NFCAlarm \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

The simulator can't fire NFC, so the **scan tag** flows will fail there.
Tap "▶ Simulate the next alarm firing" on the alarm list to walk through the
active-alarm UI without scheduling.

## How the alarm engine is supposed to behave

1. User schedules an alarm. `AlarmScheduler.reschedule(all:)` clears pending requests and posts one `UNNotificationRequest` per concrete fire time in the next 7 days.
2. At fire time, iOS posts the notification. If the app is foregrounded, `NotificationDelegateProxy.userNotificationCenter(_:willPresent:...)` routes through the firing coordinator. If the user tapped a delivered notification, `didReceive:` does the same.
3. `AlarmFiringCoordinator.activeFire` becomes non-nil; `RootView` swaps in `ActiveAlarmView`.
4. `ActiveAlarmView.onAppear` starts the audio engine, begins the elapsed-time timer, and runs until the user (a) scans the correct tag, (b) confirms the escape, or (c) the screen is dismissed externally.
5. Either path logs a `DismissEvent`. The escape path triggers the confession screen with this week / month stats.

## Known limitations

- **Killed-app behavior.** If the app is force-quit and a notification fires, iOS delivers the notification but won't run our `AudioEngine`. That's a platform limit (build plan §2.2). The notification sound plays; that's it. To handle the "you slept through it" case, build plan §7 calls for a retroactive "missed alarm" check on launch — not implemented yet, this is a v1 follow-up.
- **Snooze.** The settings toggle is present but no snooze action handler is wired up — by design, since Ronit wants snooze off-by-default (build plan §5). When you wire it, add a `SNOOZE_ALARM` UNNotificationAction.
- **Tag rename / delete.** No UI for renaming or deleting individual `NFCTag` rows yet — just the list. Tag rows are buttons in the design but currently no-op. v1 polish.
- **Apple Watch.** Not in v1 (build plan §1).

## File map

```
NFCAlarm/
├── NFCAlarm.xcodeproj/
└── NFCAlarm/
    ├── App/
    │   ├── NFCAlarmApp.swift          @main + RootView routing
    │   └── AlarmFiringCoordinator.swift
    ├── Models/
    │   ├── Alarm.swift
    │   ├── NFCTag.swift
    │   ├── DismissEvent.swift
    │   └── Weekday.swift
    ├── Services/
    │   ├── AlarmScheduler.swift
    │   ├── AudioEngine.swift
    │   └── NFCService.swift
    ├── Features/
    │   ├── AlarmList/AlarmListView.swift
    │   ├── AlarmEditor/AlarmEditorView.swift
    │   ├── TagManager/TagManagerView.swift
    │   ├── TagProgramming/TagProgrammingView.swift
    │   ├── ActiveAlarm/ActiveAlarmView.swift
    │   ├── Settings/SettingsView.swift
    │   ├── History/HistoryView.swift
    │   └── Onboarding/OnboardingView.swift
    ├── Shared/
    │   ├── DesignTokens.swift
    │   ├── Icons.swift
    │   └── Components.swift
    ├── Resources/
    │   └── Sounds/                    (add .caf files here)
    ├── Assets.xcassets/
    ├── Info.plist
    └── NFCAlarm.entitlements
```
