# Architecture

Swift 6, SwiftUI and AppKit, built with Swift Package Manager. There is no Xcode project; open `Package.swift` in Xcode if you want one.

## Layout

| Path | Holds |
| --- | --- |
| `Sources/VitaBuddyCore` | Pure logic: no UI, and no clock of its own |
| `Sources/VitaBuddy` | The app: menu, window and drawing |
| `Tests/VitaBuddyCoreTests` | Unit tests |
| `Tests/VitaBuddyE2ETests` | Tests that launch the built app |
| `Resources/Info.plist` | Bundle settings. `LSUIElement` keeps the app out of the Dock |
| `scripts`, `.githooks` | Build, test, lint and git hooks |
| `build` | Output, not in git |

## VitaBuddyCore

| Type | Job |
| --- | --- |
| `BuddyDirector` | State machine for one visit |
| `Reminder` | One reminder: texts, buttons, interval |
| `ReminderList.swift` | Add, duplicate and delete in the list |
| `ReminderStore` | Loads and saves the reminders as JSON in user defaults |
| `ReminderScheduler` | Which reminder is due and when, including taking turns |
| `WalkPath` | Where the window is during the walk |
| `ReminderStatus` | Text of the menu's status line |

## VitaBuddy

| Type | Job |
| --- | --- |
| `AppDelegate` | Connects the reminders, scheduler, menu and character |
| `RemindersModel` | The one copy of the reminders. The menu and settings both edit it |
| `StatusItemController` | Menu-bar icon and menu |
| `SettingsWindowController`, `RemindersSettings`, `ReminderEditor` | Settings window |
| `MainMenu` | Hidden menu that makes shortcuts such as copy and paste work |
| `BuddyController` | Runs a visit at 60 frames per second |
| `BuddyPanel` | Clear floating window that never takes focus |
| `BuddyView`, `SpeechBubble`, `CharacterView` | Drawing |
| `Pose` | Joint angles and face for a phase and time |
| `Theme` | Every colour |
| `LaunchOptions`, `TestDriver` | Test hooks, active only in debug builds |

## How a visit runs

```
hidden → walkingIn → asking → reacting(happy or sad) → walkingOut → hidden
                        └── no answer in 2 minutes ───→ walkingOut
```

1. The timer in `AppDelegate` fires and calls `BuddyController.summon(for:)` with the due reminder.
2. On each frame, the controller passes the elapsed time to `BuddyDirector` and moves the window to match `WalkPath`.
3. When the phase changes, `BuddyModel` updates and SwiftUI redraws.
4. `AppDelegate` tells the scheduler when the visit starts (`walkingIn`) and ends (`hidden`). The visited reminder then starts a new interval.

The frame timer runs only during a visit, so the app does almost nothing in between.

## How an edit is saved

Any change to `RemindersModel.reminders` calls `AppDelegate.remindersChanged()`, which saves the list and updates the scheduler. Reminders with an unchanged interval keep their countdown.

## Good to know

- There is no separate queue. A reminder that has to wait keeps its past due date, and the scheduler picks the oldest.
- New fields on `Reminder` need a default in `init(from:)`, or reminders saved by older versions will not load.
- Saved data that cannot be read is moved to `reminders.unreadable`, never overwritten.
- The window is cut at the screen's right edge, or Drip would appear on a second display to the right.
- `BuddyDirector.advance` moves at most one phase per call, so waking from sleep cannot skip the question.
- Timers stand still during sleep, so `AppDelegate` sets the timer again on wake.
