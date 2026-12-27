# Testing

```bash
scripts/test.sh          # both suites
scripts/test.sh unit
scripts/test.sh e2e
```

## Unit tests

They cover `VitaBuddyCore`. Dates and elapsed time are passed in, so nothing waits.

## E2e tests

They launch the real debug app and follow a full visit: scheduled reminder, a mouse click on Yes or No, the reaction, leaving, and the next visit. They also cover being ignored, Remind Me Now and Pause.

- You will see several Drips cross the screen for a few seconds. That is expected.
- They run in parallel, each with its own settings store, so your settings are safe.
- No Accessibility permission is needed: `TestDriver` sends mouse events from inside the app and writes a log that the tests read.
- Run them through `scripts/test.sh`. A plain `swift test` skips them, because it does not build the app bundle.

## Test options

Debug builds only; release builds ignore them.

| Option | Does |
| --- | --- |
| `--interval`, `--walk`, `--reaction`, `--answer-timeout` | Set a time in seconds |
| `--defaults-suite <name>` | Uses a separate settings store |
| `--e2e-log <file>` | Writes one line per event |
| `--e2e-answer yes` or `no` | Clicks that button. Needs `--e2e-log` |
| `--e2e-menu <title>` | Picks a menu item after launch. Needs `--e2e-log` |
| `--snapshots <folder>` | Saves every phase as `day.png` and `night.png`, then quits |

## Checking how it looks

```bash
scripts/build.sh --debug
mkdir -p build/snapshots
build/debug/VitaBuddy.app/Contents/MacOS/VitaBuddy --snapshots build/snapshots
```

## Not covered by automated tests

Check these by hand when you change them: several displays, full-screen apps, and sleep and wake.
