# Architecture

Swift 6, SwiftUI and AppKit, built with Swift Package Manager. There is no Xcode project; open `Package.swift` in Xcode if you want one.

## Layout

| Path | Holds |
| --- | --- |
| `Sources/VitaBuddyCore` | Pure logic: no UI, and no clock of its own |
| `Sources/VitaBuddy` | The app: menu, window and drawing |
| `Tests/VitaBuddyCoreTests` | Unit tests |
| `Tests/VitaBuddyE2ETests` | Tests that launch the built app |
| `assets/characters` | The pictures the app uses, one folder per character. `scripts/build.sh` copies them into the app |
| `assets/originals` | The pictures as the owner supplied them, not in the app |
| `Resources/Info.plist` | Bundle settings. `LSUIElement` keeps the app out of the Dock until its window opens |
| `scripts`, `.githooks` | Build, test, lint and git hooks |
| `build` | Output, not in git |

## VitaBuddyCore

| File | Job |
| --- | --- |
| `Reminder` | One reminder: texts, buttons, goal, schedule |
| `ReminderTemplate`, `ReminderList` | Ready-made reminders; add, duplicate and delete in the list |
| `Schedule` | Intervals, set times, days and hours; works out the next date |
| `ReminderScheduler` | Which reminder is due and when, including taking turns, pausing and "later" |
| `DailyLog` | Today's yes answers, and resting after the goal |
| `DayWindow` | A part of the day on certain days, for active and quiet hours |
| `Interruptions` | Quiet hours, pause, and what to wait for (`Hold`, `HoldGate`) |
| `History`, `HistoryFile` | Every visit, its numbers and streaks; the file it is kept in |
| `CalendarEvent`, `MeetingLink` | An event, what a calendar is for, and finding the link to join |
| `CalendarAlerts` | Calendar settings, and `Agenda`, which hands out alerts when they are due |
| `CalendarMessage` | What the character says for an alert |
| `AppleTask` | A reminder from Apple Reminders, called a task in the code; its settings, `TaskAgenda`, and what the character says |
| `Sound` | Tones, voices, and what is heard for a reminder |
| `AppSettings` | Character, size, movement and when to stay away |
| `Store` | Loads and saves everything except the history as JSON in user defaults |
| `BuddyDirector` | State machine for one visit |
| `Route` | Where the window is on the way in and out, and how long that takes |
| `ScreenChoice` | Which displays show a visit, also when the chosen one is unplugged |
| `WalkStep` | Which of the two walking pictures shows, and how wide the legs are |
| `ReminderStatus` | Text of the menu's status line |

## VitaBuddy

| File | Job |
| --- | --- |
| `AppDelegate` | Connects the saved data, scheduler, menu and character |
| `AppModel` | The one copy of the reminders and settings. The menu and settings window both edit it |
| `StatusItemController`, `MainMenu` | Menu-bar menu; hidden menu that makes shortcuts such as copy and paste work |
| `BuddyController` | Runs a visit at 60 frames per second |
| `BuddyPanel` | Clear floating window that never takes focus, one for each screen of a visit |
| `Screens` | The connected displays, or simulated ones in tests |
| `BuddyScene` | Everything needed to draw one moment, and `BuddyView`, which draws it |
| `SpeechBubble`, `CharacterView`, `Pose` | Bubble, characters, and which picture is shown and how it moves |
| `WalkFrames` | The in-between pictures of a walk, made when a character first walks |
| `CalendarSource` | Reads events: `MacCalendar` with EventKit, `SampleCalendar` in tests |
| `CalendarController` | Keeps the agenda up to date and brings the character for it |
| `TaskSource`, `TaskController` | The same two for Apple Reminders: `MacTasks`, or `SampleTasks` in tests |
| `SoundPlayer` | Plays tones and speaks, and stops when a call starts |
| `Surroundings` | Asks macOS about the camera, microphone, screen lock and idle time |
| `SettingsWindowController`, `RemindersSettings`, `ReminderEditor`, `CharacterSettings`, `SoundSettingsView`, `CalendarSettingsView`, `TaskSettingsView`, `QuietSettings`, `HistorySettings`, `HistoryChart`, `GeneralSettings` | Settings window |
| `Controls` | Form rows for text, numbers, times and days, and the preview |
| `Bell` | The bell of the app icon and the menu-bar icon |
| `Theme` | Every colour |
| `LaunchOptions`, `TestDriver`, `Snapshots` | Test hooks, active only in debug builds |

## Adding a character

1. Add a case to `CharacterKind` with a summary, and a pitch in `VoiceSettings.standard(for:)`.
2. Add five pictures to `assets/characters/<case>`: `neutral.png`, `happy.png`, `sad.png`, `walk-1.png` and `walk-2.png`. Each is 640 by 640 with a clear background, the feet in the middle on a line 96.6% down, and the character equally big in all of them. The walks go to the right, each with the other leg in front.
3. Add its points to `CharacterArt` in `CharacterView`, from 0 to 1: the hip, where the legs start in the walks, and the hand that holds the balloon for each mood.
4. Check it with the snapshots in [testing.md](testing.md).

## How a visit runs

```
hidden → walkingIn → asking → reacting(happy, sad or neutral) → walkingOut → hidden
                        └── no answer in 2 minutes, or a call starts ───→ walkingOut
```

1. The timer in `AppDelegate` fires and calls `BuddyController.summon(for:)` with the due reminder.
2. On each frame, the controller passes the elapsed time to `BuddyDirector` and moves each window to match its `Route`.
3. When the phase changes, `BuddyModel.scene` updates and SwiftUI redraws.
4. `AppDelegate` tells the scheduler when the visit starts (`walkingIn`) and ends (`hidden`). The visited reminder then gets its next time. A yes is added to `DailyLog`, and every result to `History`.

When a reminder is due, `HoldGate` decides whether it may come. While it may not, `AppDelegate` asks again every 5 seconds. Nothing is checked before a reminder is due.

The frame timer runs only during a visit, so the app does almost nothing in between.

## How an edit is saved

Any change to `AppModel` is saved at once. A change to the reminders also updates the scheduler; reminders whose schedule did not change keep their countdown.

## Good to know

- Calendar alerts and Apple reminders have their own timers in `CalendarController` and `TaskController`. All three timers leave the character alone while it is visiting, and look again when it is gone.
- `BuddyController.purpose` says why the character is here. Only `.reminder` counts for goals and history.
- A task's entry in `TaskAgenda` is known by its id and due date, so one that repeats or moves comes again.
- `MacTasks.complete` checks the due date first. A repeating reminder that was ticked off elsewhere has moved to its next date, which must stay open.
- An alert becomes a `Reminder` just before it is shown, so the minutes are right and the bubble needs no second form.
- Events are read again when the Calendar app reports a change, after sleep, and every hour.
- `Hold` means wait, and quiet hours mean skip. Holds live in `HoldGate`; quiet hours are part of working out the next date.
- The history file only grows at its end, so a crash can damage one line at most. Lines that cannot be read stay in the file.
- The reminders are saved at launch, so the first Water reminder keeps its identity.
- There is no separate queue. A reminder that has to wait keeps its past due date, and the scheduler picks the oldest.
- New saved fields need a line in `init(from:)` that falls back to a default, or data saved by older versions will not load.
- Saved data that cannot be read is copied to a key ending in `.unreadable`, never lost.
- On several screens there is one `BuddyDirector` and one scene, but a panel and a `Route` for each. The longest walk sets the time; `Route.progress` lets the shorter ones set out later.
- A display is known by its UUID, because its number can change when it is plugged in again.
- The window is cut at the screen edges, or the character would appear on a neighbouring display.
- `BuddyDirector.advance` moves at most one phase per call, so waking from sleep cannot skip the question.
- Timers stand still during sleep, so `AppDelegate` sets the timer again on wake.
