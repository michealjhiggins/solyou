# Solyou

Solyou is a native iPhone habit tracker from SERPKA. You are the sun. Each habit is a planet. Keeping a streak makes that planet brighter and larger, and the system around you fills in over time.

The name is a placeholder. Display name, bundle id, tagline, and the other brand strings live in one file: [`Brand.xcconfig`](Brand.xcconfig).

## Requirements

- Mac with Xcode 26 on macOS 26
- iPhone or simulator running iOS 17 or later
- No third-party packages. Habits stay on the device: no account, no server, no analytics.

Xcode 27 is not required, and this project does not use it.

## Open and run

1. Open `Solyou.xcodeproj` in Xcode 26.
2. Select the **Solyou** scheme and an iPhone simulator (iOS 17 or newer), or your iPhone.
3. In Signing & Capabilities, choose your Apple Development team for both **Solyou** and **SolyouWidget**.
4. Press Run.

The first screen is the orbit. Add a habit with the plus button. **Build** habits are kept with one tap a day. **Quit** habits count clean days on their own; tap only to record a slip. The **Today** tab is the fast path for that tap. The orbit is the long view.

On a build habit, a missed day spends a streak freeze when one is held (one earned every 7 days, two at most). A quit slip is always kept on the record. If a freeze is held, the slip does not end the streak.

## Widget

The home screen widget is the **Today** widget. After the app and the widget extension share the App Group `group.com.serpka.solyou`, it shows today's habits and streaks.

1. In the Apple Developer portal, register the App Group and add it to both App IDs (`com.serpka.solyou` and `com.serpka.solyou.widget`).
2. The entitlements file already requests `$(SOLYOU_APP_GROUP)` from `Brand.xcconfig`.
3. On the iPhone home screen, add the Solyou widget.

If the group is not available, the app still stores habits privately and the widget explains that the group is missing.

## App icon

The mark is Micheal's S. The file to replace is [`Artwork/s-logo-1024.png`](Artwork/s-logo-1024.png) (1024×1024, S on black, no rounded frame). Then regenerate the derived images:

```sh
python3 scripts/render_icon.py
```

That script writes:

- `Solyou/Assets.xcassets/AppIcon.appiconset/AppIcon.png`, a byte copy used as the iOS 17 fallback. The default and dark catalog slots both point at it. `AppIcon-Tinted.png` is the grayscale template for the tinted slot.
- `Solyou/AppIcon.icon`, the Icon Composer document Xcode 26 uses because `ASSETCATALOG_COMPILER_APPICON_NAME` is `AppIcon`. Layers, back to front: `Assets/background-black.png` (hidden in the tinted appearance, so the system can tint the background) and `Assets/s-mark.png` (the S, orange-to-yellow pixels kept, black knocked out). The tinted appearance swaps the foreground to `Assets/s-mark-tinted.png` (the same shape in white). The S group has Liquid Glass and specular turned on; iOS draws those highlights, they are not painted into the PNG.
- `Solyou/Assets.xcassets/LaunchMark.imageset`, the same S centered on the black launch screen.

Do not ship a pre-rounded tile. iOS masks the icon.

## Reminders

Each habit can have a daily local notification. The body is the one-line reason you wrote. Settings also has an evening nudge for build habits that might still be open. The nudge text stays general, because it repeats even when Solyou has not been opened that day. iOS allows a limited number of pending notifications; Solyou schedules the evening nudge plus up to 60 habit reminders.

Allow notifications when asked, or later from Settings.

## Archive for TestFlight

1. Join the Apple Developer Program and select that team for both targets.
2. Register the bundle ids and the App Group described above.
3. Set the version in `Brand.xcconfig` (`MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`) if this is not 1.0 (1).
4. Choose **Any iOS Device (arm64)** as the run destination.
5. Product → Archive.
6. In the Organizer, Distribute App → App Store Connect → Upload.
7. In App Store Connect, open TestFlight and add testers.

Export compliance is already answered in the project (`ITSAppUsesNonExemptEncryption` = NO). Solyou does not use custom encryption.

## Rename the app

Edit only `Brand.xcconfig`, then regenerate the Swift constants:

```sh
python3 scripts/generate_brand.py
```

That updates `SolyouCore/Sources/SolyouCore/Brand.swift`. The Xcode project reads the display name, version, bundle id, App Group, URL scheme, and notification sentence from the same xcconfig. A unit test fails if the Swift file drifts from the config.

## Tests

Logic tests (streaks, freezes, quit slips, goals, the brand file) live in the `SolyouCore` package:

```sh
cd SolyouCore
swift test
```

UI tests in the Solyou scheme cover adding a build habit and ticking it, adding a quit habit and logging a slip, and a 3-day milestone. Product → Test, with a simulator selected.

## How the code is split

- `SolyouCore` is plain Swift: streak rules, copy, brand, support links, and the SwiftData models. The streak rules do not import SwiftUI, so they can be tested on their own.
- `Solyou` is the SwiftUI app: orbit, today list, habit detail, reminders, settings.
- `SolyouWidget` is the WidgetKit extension. It reads the same store.

`SolyouAccess` in `EntitlementPolicy.swift` is unlimited in this version (`freeHabitLimit` is nil). A later update can set that limit to 3 and pass a paid flag into `canAddHabit` without rewriting the add screen. The upgrade screen already exists for that case and is not shown while the limit is off. There is no payment code in v1.

Personal finance (budgets, bills, savings) is not in this version. `ModuleRegistry` only ships the habit universe. A finance area should be a new module with its own models and screens, not extra fields on a habit.

## Support

Settings and quit habits link to Quitline, Lifeline, Gambling Help Online, and Beyond Blue. Solyou is not medical advice and is not a crisis service.

## Limitations

- iPhone, portrait only.
- Streaks follow the device calendar and time zone.
- There is no iCloud sync. Deleting the app deletes the habits.
- The widget needs the App Group on a signed build. The simulator can show an empty widget until that capability is active.
- Reminders are local. Changing a habit updates them the next time the app is opened; the daily repeat keeps firing in between.
- Milestone cards are images you share from the celebration or from the habit's milestone list. The system share sheet does the sending.
- Freezes cap at two. A seventh-day award while both are held is not stored for later.
- Quit habits can be backdated with "Clean since". Build habits start the day they are added.
