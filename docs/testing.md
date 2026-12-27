# Testing

```bash
scripts/test.sh          # both suites
scripts/test.sh unit
scripts/test.sh e2e
```

## Unit tests

They cover `VitaBuddyCore`. Dates and elapsed time are passed in, so nothing waits.

## E2e tests

They launch the real debug app and follow a full visit: scheduled reminder, a mouse click on the answer, the reaction, leaving, and the next visit. They also cover being ignored, "later", the daily goal, taking turns, pausing, calls, quiet hours, history, sound, a sample calendar and sample Apple reminders, and working the settings window with real clicks and typing.

- You will see several characters cross the screen for a few seconds. That is expected.
- They make no sound. The log says what would be heard.
- They run in parallel, each with its own settings store, so your settings are safe.
- No Accessibility permission is needed: `TestDriver` sends mouse events from inside the app and writes a log that the tests read.
- Run them through `scripts/test.sh`. A plain `swift test` skips them, because it does not build the app bundle.

## Test options

Debug builds only; release builds ignore them.

| Option | Does |
| --- | --- |
| `--interval` | Sets every reminder's interval, in seconds |
| `--walk`, `--reaction`, `--answer-timeout`, `--gap`, `--later` | Set a time in seconds |
| `--reminders <file>` | Loads reminders from JSON into a separate store, never your own settings |
| `--defaults-suite <name>` | Uses a separate settings store and history. Real calls and idle time are ignored |
| `--calendar <file>` | Uses events from a JSON file, such as [calendar.json](../Tests/Samples/calendar.json), instead of this Mac's calendars. A run with its own store never reads those |
| `--tasks <file>` | The same for Apple Reminders, such as [tasks.json](../Tests/Samples/tasks.json) |
| `--connected 1` | Starts with the calendar and Apple Reminders turned on. Needs `--defaults-suite` |
| `--history <file>` | Uses this history file |
| `--hold-grace` | Wait after a call, in seconds |
| `--e2e-log <file>` | Writes one line per event |
| `--e2e-answer yes`, `no` or `later` | Clicks that button. Needs `--e2e-log` |
| `--e2e-menu <title>` | Picks a menu item after launch, such as `Water>Remind Me Now`. Needs `--e2e-log` |
| `--e2e-steps <steps>` | Works the settings window. Steps are split by `;`: `menu:<title>`, `tab:<title>`, `press:<id or label>`, `choose:<id>=<item>` for a pop-up menu, `slide:<id>=<0 to 1>` for a slider, `type:<id>=<text>`, `click:<id or label>` with the mouse, `row:<number>` in the pane's list, `find:<id or label>`, `screens:<number>` to cut the main screen into that many simulated displays, `around:<camera, microphone, locked, away or none>` to simulate a call or being away, `wait:<seconds>`, `capture:<file>`, `frames:<seconds>` to log whether standing and walking characters are drawn, `size:<width>x<height>`, `fullscreen:`, `close:`, `reopen:` as if the Dock icon was clicked, `window:` to log the window's state. Needs `--e2e-log` |
| `--night` | Runs in night mode, whatever the system setting |
| `--snapshots <folder>` | Saves every character in every phase as `day.png` and `night.png`, two steps of every walk as `walk.png`, and the menu-bar icons as `menu-bar.png`, then quits |

## Trying several reminders

This loads Water, Stretch and Rest Eyes from [several-reminders.json](../Tests/Samples/several-reminders.json), 1 to 2 minutes apart. Quit any other VitaBuddy first so you don't mix them up.

```bash
scripts/build.sh --debug
build/debug/VitaBuddy.app/Contents/MacOS/VitaBuddy --reminders Tests/Samples/several-reminders.json
```

## Trying the calendar with a sample

This starts with a Zoom meeting in 5 minutes. Open Settings, Calendar, and connect. The permission is only pretended, and nothing real is read.

```bash
scripts/build.sh --debug
build/debug/VitaBuddy.app/Contents/MacOS/VitaBuddy --defaults-suite VitaBuddySample --calendar Tests/Samples/calendar.json
```

## Trying Apple Reminders with a sample

The first reminder comes a minute after launch. Open Settings, Apple Reminders, and connect. Done ticks off the sample only.

```bash
scripts/build.sh --debug
build/debug/VitaBuddy.app/Contents/MacOS/VitaBuddy --defaults-suite VitaBuddySample --tasks Tests/Samples/tasks.json
```

## Checking how it looks

```bash
scripts/build.sh --debug
mkdir -p build/snapshots
build/debug/VitaBuddy.app/Contents/MacOS/VitaBuddy --snapshots build/snapshots
```

The settings window uses real system controls, which snapshots cannot draw. Capture it from the running app, then quit the app:

```bash
build/debug/VitaBuddy.app/Contents/MacOS/VitaBuddy --reminders Tests/Samples/several-reminders.json --e2e-log build/log.txt --e2e-steps "menu:Settings…;capture:build/snapshots/settings.png"
```

## Checking the DMG

`scripts/dmg.sh` stops if the disk image is damaged, the signature is broken, or the app is not for both kinds of Mac. To see that the app starts without touching your own settings, copy it from the DMG and run its `Contents/MacOS/VitaBuddy` with `CFFIXED_USER_HOME` set to an empty folder. `arch -x86_64` in front starts the Intel version.

## Not covered by automated tests

Check these by hand when you change them: plugging a real display in and out, full-screen apps, the settings window in full screen (left out because it would take over your screen), sleep and wake, dragging to reorder reminders, keyboard shortcuts, start at login, VoiceOver, a real call with the camera or microphone, a locked screen, exporting the history, how sounds and voices sound, and the real calendar and Apple Reminders with their permissions.
