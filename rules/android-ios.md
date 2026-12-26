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
  - "**/project.godot"
  - "**/*.gd"
  - "**/*.tscn"
  - "**/ProjectSettings/ProjectSettings.asset"
---

# Android and iOS Apps: Platform and Proof on the Device

Part of the global constitution (`~/.claude/CLAUDE.md`): read it before Android or iOS app work, before building anything that reaches the user later (a notification, an alarm, scheduled sound or speech), and before reporting a result that was installed or tested on a phone, tablet or emulator.

## Platform

- **Cross-Platform Mobile (Android & iOS):** Architect for full Android/iOS compatibility. Keep Google Play `.aab` bundles strictly **under 200 MB** (Play Asset Delivery, asset compression, dependency pruning, WebP assets at ~720 px width; measure bundle impact before adding models, datasets, or media).
- **Phones, Tablets and Foldables Alike (owner rule):** every mobile app, game or book is built for tablets and foldable phones as well as phones, from its first sketch, not added afterwards. The layout follows the size of its window, never the device type: Android's window size classes (width under 600 dp compact, from 600 dp medium, from 840 dp expanded; developer.android.com, read 26 Dec 2026) and the size classes of Apple's phones and iPad choose it, and its height too: under 480 dp high (a phone on its side) it stays one pane, however wide. A wide window gets a layout made for it (two panes, a rail, a grid), never the phone screen stretched: in its picture no button, text field or bottom sheet runs the full width, no line of reading text passes about 80 characters, and the extra room shows more content or a second pane. An app turns with the device, runs in split screen and in a resized window, and keeps where the user was, what they typed and what was playing when the device is folded, unfolded, turned or resized. Nothing the user must see or touch lies across a hinge that splits the screen (half open, or two screens), under a cut-out or under a system bar.
  - **Games:** a game may keep one orientation when its play needs it (said in its design document). Its picture is never stretched or cropped; it turns right side up; in its own orientation it fills every shape (the view grows, no frame), and only in a turned window it does not support does its own artwork frame it, never black bars; its controls stay reachable and its touches land. It follows the stores' large-screen rules for games; a controller, a keyboard and a mouse are the owner's choice.
  - **Aim and floor:** an app aims at the layout and touch part of Android's "adaptive optimized" quality tier (Tier 2): each item of the official checklist, read that day, is reported met, not met or not applicable, keyboard and mouse included. On iPad: every orientation, no full-screen-only setting, usable at every window size; an iPhone-only app is still tried on an iPad. The owner's yes can drop only what lies above the stores' own floor for large screens, read on their official pages that day, never the floor itself, and the owner gives it after hearing in plain words what tablet users would see. A release carries the large-screen store pictures the stores require that day.
  - **Proof:** every visible change shows its own screen on a phone, and on an unfolded foldable too when it can move or resize something. The whole-app tour before an install covers a phone, a foldable (folded, unfolded, and half open with the hinge line drawn on its picture) and a tablet, each upright and turned, plus one narrow split-screen window with the largest text; on every touched screen that holds something to lose (typed text, the place in a list or a book, sound, a running game) it folds, unfolds, turns and resizes once, and the thing is still there. On our side these are emulators, and the report says which real devices nobody tried; iPhone and iPad are proved in Apple's simulator on a Mac, and without one the report says "not tried on iPad", never "done". An app that was built for phones only is proved on the phone until the owner has answered the lead's one question about widening it, asked before its next install.
- **Delivery paths checked where they are set:** a feature that reaches the user later (notification, alarm, scheduled sound or speech) checks at set-up time every switch that can silence it (runtime permission, the app's system notification switch, its channel, exact-alarm and background/battery limits) and shows an inline one-tap fix; it never shows "set" while it cannot deliver, and any failure on the way still leaves a plain notification.
- **Device Lock and App Memory:** the lock for phones and emulators, and the rule for memory-heavy features, are in `builds-and-locks.md`.

## Proof on the Device

- **Real use on the real device:** a feature that depends on hardware or system behaviour (camera, torch, sensors, microphone, windows over other apps, the app in the background, motion synced to speech) is reported working only after it ran the way a user runs it on the real device and its result was checked (the measurement finished, the window shows over another app and answers a tap, the recording was watched with sound). A step that needs the owner's own body or hands is reported as unverified, with an on-device diagnostic log ready, never as done. When the owner names a system-level thing (a widget, a notification, an overlay), build the system-level version; an in-app imitation is only a fallback, stated before building. Motion or video that nobody on our side could watch at real speed is sent as "not yet watched, may look wrong", never presented as an improvement.
- **Certainty Gate, Device Items:** they continue the Certainty gate list of the core (Section 4), and each one is checked before reporting:
  - **Device tests:** every new or changed device test was run and seen green; a test that never ran is reported as "not run", never as passing.
  - **Crashes:** after every install on a real device, read its crash records (`adb -s <serial> shell dumpsys dropbox --print data_app_crash`, `adb -s <serial> logcat -b crash -d`) and run a scripted stress pass (monkey or a 200-action UI loop) over the touched screens on an emulator; any crash blocks "done".
  - **Finger test (owner rule):** scripted device tests act many times a second and often hand the action to the control itself, so they pass where a finger fails: a control under the keyboard or a system bar, a layer that swallows the touch, a target too small or off its picture, a second tap that arrives before the first is answered, a swipe that fights a scroll. After the device tests are green, the main actions of the touched screens are also done as a finger does them: touches sent through the system's own touch path (`adb -s <serial> shell input tap` and `swipe`, at positions read from the live screen), one at a time at a person's pace (about half a second between actions, a swipe of about a third of a second), each followed by a screenshot checked against what the user should see. It is not the fast test run slowly: it also judges how the screen feels under the finger. Besides the tap it presses and holds, drags, swipes slowly and flings; around each swipe it resets and reads the app's frame counters (`adb -s <serial> shell dumpsys gfxinfo <package> reset` before, the same without `reset` after: the share of janky frames and the slow percentiles, `framestats` for single frames) and keeps a short screen recording whose frames are checked for a blank frame, a flicker or content that jumps against the finger; each tap must show its pressed state, its result or a progress sign within one second. A frame over 700 ms (frozen by the platform's own measure), a jump or flicker, a tap left unanswered, or a janky share worse than the same screen's last recorded one blocks "done"; the numbers go into the report in plain words (smooth, stutters while scrolling, answers late). Smoothness numbers judge only on a real phone: an emulator's are reported as an emulator's and decide nothing. Every writer's device pass runs it on an emulator. On the owner's own phone only the lead runs it, after each install and its data backup, and only when the phone lets the PC send touches (some makers have a separate security switch for that next to USB debugging; one harmless key event shows whether it is on). Nobody changes that switch for the owner; when it is off, the report says "finger test not run on the phone: the switch is off", never "done". On the owner's phone the test opens, scrolls, types and goes back, and removes only what the test itself made, never anything the owner made.
  - **Rendered on a real renderer:** JVM/Robolectric pictures do not show blur effects, system bars, the device's dark theme or overlays. Every visible change is also captured on an emulator or the device (screencap) in light and dark theme before it is shown as done, and after each install on the owner's device the lead tours the touched screens there in both themes first.
  - **Shared machines:** locks are taken atomically, and installs go only to the locked device by its serial, never through a build task that installs to every device. The package installed is the one just built: its file time is newer than the build start, or the install stops.
