---
paths:
  - "**/*.kt"
  - "**/*.kts"
  - "**/*.java"
  - "**/*.swift"
  - "**/*.dart"
  - "**/*.gradle"
  - "**/gradle.properties"
  - "**/libs.versions.toml"
  - "**/AndroidManifest.xml"
  - "**/res/**/*.xml"
  - "**/Info.plist"
  - "**/*.xcconfig"
  - "**/*.pbxproj"
  - "**/*.storyboard"
  - "**/*.strings"
  - "**/*.xcstrings"
  - "**/Podfile"
  - "**/Package.swift"
---

# Android and iOS Apps: Platform and Proof on the Device

Part of the global constitution (`~/.claude/CLAUDE.md`): read it before Android or iOS app work, before building anything that reaches the user later (a notification, an alarm, scheduled sound or speech), and before reporting a result that was installed or tested on a phone, tablet or emulator.

## Platform

- **Cross-Platform Mobile (Android & iOS):** Architect for full Android/iOS compatibility. Keep Google Play `.aab` bundles strictly **under 200 MB** (Play Asset Delivery, asset compression, dependency pruning, WebP assets at ~720 px width; measure bundle impact before adding models, datasets, or media).
- **Delivery paths checked where they are set:** a feature that reaches the user later (notification, alarm, scheduled sound or speech) checks at set-up time every switch that can silence it (runtime permission, the app's system notification switch, its channel, exact-alarm and background/battery limits) and shows an inline one-tap fix; it never shows "set" while it cannot deliver, and any failure on the way still leaves a plain notification.
- **Device Lock and App Memory:** the lock for phones and emulators, and the rule for memory-heavy features, are in `builds-and-locks.md`.

## Proof on the Device

- **Real use on the real device:** a feature that depends on hardware or system behaviour (camera, torch, sensors, microphone, windows over other apps, the app in the background, motion synced to speech) is reported working only after it ran the way a user runs it on the real device and its result was checked (the measurement finished, the window shows over another app and answers a tap, the recording was watched with sound). A step that needs the owner's own body or hands is reported as unverified, with an on-device diagnostic log ready, never as done. When the owner names a system-level thing (a widget, a notification, an overlay), build the system-level version; an in-app imitation is only a fallback, stated before building. Motion or video that nobody on our side could watch at real speed is sent as "not yet watched, may look wrong", never presented as an improvement.
- **Certainty Gate, Device Items:** they continue the Certainty gate list of the core (Section 4), and each one is checked before reporting:
  - **Device tests:** every new or changed device test was run and seen green; a test that never ran is reported as "not run", never as passing.
  - **Crashes:** after every install on a real device, read its crash records (`adb -s <serial> shell dumpsys dropbox --print data_app_crash`, `adb -s <serial> logcat -b crash -d`) and run a scripted stress pass (monkey or a 200-action UI loop) over the touched screens on an emulator; any crash blocks "done".
  - **Rendered on a real renderer:** JVM/Robolectric pictures do not show blur effects, system bars, the device's dark theme or overlays. Every visible change is also captured on an emulator or the device (screencap) in light and dark theme before it is shown as done, and after each install on the owner's device the lead tours the touched screens there in both themes first.
  - **Shared machines:** locks are taken atomically, and installs go only to the locked device by its serial, never through a build task that installs to every device. The package installed is the one just built: its file time is newer than the build start, or the install stops.
