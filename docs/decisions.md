# Decisions

Newest first. Add an entry when a choice would surprise the next person.

## 2026-12-27: the DMG

- **The DMG is in git, in `releases/`, and on a GitHub release.** The owner wants it in the repo. Git keeps every version forever, about 13 MB each, so commit only versions that are released.
- **One app for Apple and Intel Macs.** Nobody has to know which one to download. Other builds stay for this Mac only, which is faster.
- **A plain window without a background picture.** Arranging it needs permission to control Finder, which a build script should not ask for.

## 2026-12-27: which screen

- **The screen in use stays the default.** That is where the user is looking, and it is what the app did before.
- **One answer sends every copy away.** On all screens it is still one reminder, so it counts once.
- **All copies arrive together.** Walking at the same pace from the start would leave the question open on one screen while the character still walks on another.
- **An unplugged display is replaced, not skipped.** A reminder nobody sees is worse than one on another screen. The choice is kept for when the display is back.
- **One setting for the whole app.** It is not a choice for each reminder, to keep the editor short.

## 2026-12-27: new characters

- **Pictures instead of drawings in code.** The owner chose six 3D characters, which code cannot draw. This replaces the P0 choice; Mochi and the old Drip and Sprout are gone.
- **In-between steps are made by the app.** Two walking pictures alone flicker. The app narrows the legs row by row, so there is no edge at the hip, and swaps the pictures while the feet pass.
- **Walks at any height.** It used to hang from a balloon on the way to the centre, which showed one still picture. The balloon is now only for moving up and down.
- **Pictures live in `assets`.** `characters` is what the app needs: 640 pixels, cleaned of faint specks, feet and heads lined up. `originals` keeps what the owner supplied.
- **A sad character rocks instead of walking.** The walking pictures smile, so it leaves with its sad picture.
- **Someone who had Mochi or Sprout gets Drip.** Their other settings stay.

## 2026-12-27: icons and full screen

- **A bell instead of the drop.** The app started with water, and now reminds of anything. The characters stay as they are, Drip included.
- **In the Dock only while the window is open.** A window that can be full screen needs a menu bar and a place to return to from other apps. The rest of the day the app stays out of the way.
- **Full screen is not in the automated tests.** It would take over the owner's screen at every push. Resizing, which uses the same layout, is.

## 2026-12-27: where the character stops

- **Centre is the middle of the whole screen.** It used to be the middle of the bottom edge, which is now called Bottom.
- **Left and right are at the very edge.** They used to be a fifth of the screen further in, so the character walked even when it came from the same side.
- **No walk when it stops where it comes from.** The owner expects it to show the message there and hide again.
- **New users start with a stop at the bottom.** With right for everything, they would never see the character walk.

## 2026-12-27: P4

- **The tones and voices of macOS.** They need no files, licences or network, and the user can add voices.
- **A tone is on from the start.** The owner asked for sound, and one that is off would hardly be found. It plays at half volume, and Mute is in the menu.
- **Silence during calls has no switch.** Others would hear the sound, and nobody wants that.
- **Titles are not spoken by default.** A bubble is seen by one person, but a voice is heard by the whole room.
- **More than three Apple reminders share one visit.** After a day away, or on first connecting, ten visits in a row would be a nuisance.
- **Done is the only change made to Apple Reminders.** Everything else stays in Apple's app.
- **Apple reminders stay out of the history,** like meetings, because their titles are private.
- **They are called tasks in the code,** because `Reminder` was taken.

## 2026-12-27: P3

- **EventKit instead of the services of Google and Microsoft.** It covers all of them through the Mac, needs no passwords and stays offline.
- **The user says what each calendar is for.** macOS marks birthday calendars but not holiday ones, so the app can only guess from the name.
- **Meetings come during calls, but without their title.** The next meeting matters most when you are in one, and others may see your screen.
- **Only links to known services get a Join button.** Anyone can send an invitation, so a link must use https and belong to the service's own site.
- **Calendar visits stay out of the history.** Meeting titles are private, and "yes" means nothing there.
- **Reminders on holidays rest until midnight,** as after a goal. Important ones still come.
- **Release builds use a certificate if there is one.** Otherwise macOS would probably forget the calendar permission with each build.
- **Tests never touch the real calendar.** Any run with its own settings store uses a sample.

## 2026-12-27: P2

- **Every settings pane has the same size.** Mac settings windows often resize for each pane, but the owner found the jumping distracting.
- **The history is a text file with one line per visit,** not a database. It needs no dependency, a year is about 1 MB, and adding a line cannot harm earlier ones.
- **Each visit keeps the name and goal of its time.** Deleted reminders can still be shown, and a new goal does not rewrite old streaks.
- **`DailyLog` stays.** Deleting the history should not bring back a reminder that already reached its goal today.
- **The camera and microphone are checked only when a reminder is due,** and once a second during a visit. The app stays idle otherwise.
- **The device decides, not the list of recording apps.** macOS lists a process as recording even when no microphone is on.
- **A wait of 30 seconds after a call.** The character should not appear the moment someone hangs up.
- **Quiet hours skip, calls wait.** Nobody wants the whole night's reminders in the morning, but one missed during a call is still useful.
- **"Until tomorrow" ends at midnight,** when goals start again too.
- **Two colours in the chart.** Yes is what matters; the table below it lists the other answers.

## 2026-12-27: native settings window

The owner asked for input fields like other Mac apps, and for Apple's design language. These entries replace the ones about chips, boxes and the segmented tabs below.

- **Standard controls instead of our own chips and boxes.** They look right in every macOS version and with every accent colour, and work with the keyboard and VoiceOver.
- **Text fields follow a picture from the owner:** a white box with soft corners that starts right after its label. It is the one control we draw ourselves.
- **Sliders for every time, always with a field beside them.** The owner asked for sliders. They are quick but coarse, so the field sets the exact minute.
- **The interval slider stops at 4 hours.** A longer range would make the common values hard to hit. The field takes up to 24 hours.
- **Toolbar panes from `NSTabViewController`.** AppKit gives the standard look. The window cannot be resized by hand.
- **The e2e tests open each pop-up menu for real.** SwiftUI fills a menu only when it opens.
- **Speed changes only coming and going.** Quick is 1.6 times natural and relaxed is 0.65 times. The legs speed up too, so the feet do not slide. How long the question and the reaction stay is the same at every speed.

## 2026-12-27: P1 steps 2 to 6

- **Chips and visible boxes instead of plain rows.** The first version hid its text fields and left only a stepper for the interval, so going from 60 to 120 minutes took many clicks. The owner found that very hard to use.
- **Numbers apply while typing.** Nobody should have to press Return or guess whether a change was saved.
- **"Try on Screen" does not count.** Testing a reminder should not fill the goal.
- **A goal rests the reminder until midnight.** It uses the same dates as the rest of the schedule, so there is no special case.
- **One face and one set of limbs for all characters.** A new character needs only a body and colours.
- **A steady walking pace, between 2 and 7 seconds.** A fixed time made long walks look like a sprint.
- **Tabs are a segmented control,** not the system tab view, which did not draw correctly in night mode captures.

## 2026-12-27: P1 step 2, first version

- **No Save button.** Changes apply at once, as in other Mac settings windows.
- **Blank fields get a stand-in instead of an error.** The user can never get stuck, and the grey text shows what will appear.
- **The e2e tests use the app's accessibility tree from inside.** It needs no permission, and it fails if a control loses its label or identifier.

## 2026-12-27: P1 step 1

- **Waiting reminders have no queue of their own.** Keeping the past due date gives the right order for free, and nothing can get out of step.
- **Drip waits 5 seconds between visits.** Otherwise it would turn around at the screen edge.
- **Reminders are JSON in user defaults.** The list is small, and the tests can use a separate store.

## 2026-12-27: P0

- **Native Swift, no dependencies.** The app runs all day, so it should be small and light, and it needs close control of windows.
- **Swift Package Manager and a script, no Xcode project.** Any editor can build it, and there is no project file to conflict.
- **The character is drawn in code.** It stays sharp, follows the system colours, and any AI editor can change it.
- **The visit logic has no clock.** Tests run a whole visit in no time.
- **E2e tests drive the app from inside.** Driving it from outside needs Accessibility permission on every machine.
- **Drip leaves after 2 minutes without an answer.** Otherwise it would stand there all night on an empty desk. This was not in the original request.
- **The interval counts from when Drip leaves.** A slow answer never eats into the next interval.
- **`AGENTS.md`, not `agent.md`.** Many AI editors look for that exact name. `CLAUDE.md` and `GEMINI.md` point to it.
