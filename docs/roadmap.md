# Roadmap

The owner reviews each phase before the next one starts. At the owner's request, P1 steps 2 to 6 share one pull request.

## P0: the core idea (done)

The character walks in, asks, reacts to Yes or No, and walks away. Includes the menu, the interval choice, day and night mode, tests, scripts, hooks and docs.

## P1: any reminder, your way (done)

1. **Several reminders:** saved on the Mac, each with its own texts and schedule, taking turns when due together.
2. **Settings window:** add from ready-made reminders, edit, duplicate, delete, reorder, and turn on or off, with standard Mac controls and a live preview.
3. **Goals and times:** a daily goal per reminder, set times as well as intervals, days of the week, active hours, and "Ask me in 10 minutes".
4. **Movement:** enter from and leave toward left, right, top, bottom or random. Stop at left, right, top, bottom or centre. Small, medium or large. Quick, natural or relaxed. Animation on or off.
5. **Characters:** Mochi the cat and Sprout the plant join Drip. A Character tab with a live preview and **Try on Screen**.
6. **Finishing:** start at login, Reduce Motion, VoiceOver, and an app icon.

Agreed defaults:

- Each reminder can have its own character. Size and movement apply to the whole app.
- A reminder that reaches its goal stops until the next day, with a switch to keep going.
- Trying a reminder from the settings window never counts toward its goal.
- Characters float down from the top on a balloon and pop up from the bottom, because walking does not suit those edges.

## P2: history and good timing (done)

1. **History storage:** every answer is kept in a file on this Mac.
2. **Pause:** for 30 minutes, 1 hour, 2 hours, until tomorrow, or until resumed. Remembered after quitting.
3. **Do not interrupt:** quiet hours, and waiting while the camera or microphone is in use, the user is away, or the screen is locked. Important reminders can come during quiet hours.
4. **History screen:** chart, yes rate, streaks and every answer, for each reminder. Export and delete.

## P3: calendar (done)

1. **Connection:** a Calendar tab that asks for access only when the user connects. Each calendar is used for meetings, holidays or birthdays, or not at all.
2. **Meetings:** one or two reminders before each, with **Join** for Zoom, Meet, Teams and Webex, and "Remind me at the start".
3. **Smarter reminders:** the others wait during meetings, and the menu shows the next one.
4. **Holidays, birthdays and all-day events:** told at a time of day, with extra notice, and other reminders can take holidays off.

## P4: sound and Apple Reminders (done)

1. **Sounds:** a tone when the character comes, with a choice of tones, a volume, and a sound for each reminder.
2. **Voice:** the character says the reminder, with a voice, speed and pitch for each character.
3. **Silence:** none during calls, a mute switch, and private titles.
4. **Apple Reminders:** the character comes when one is due, and Done ticks it off.

## P5: ready to share (proposed)

- A DMG, for Apple and Intel Macs (done)
- Developer ID signing and notarization, which need a paid Apple developer account
- Automatic updates
- Checks on GitHub for every pull request

## Ideas for later

- Creating Apple reminders and calendar events
- Recording your own voice for a reminder
- "Time to leave", using the travel time
- A summary of the day in the morning, perhaps spoken, or of the week
- Following macOS Focus, which needs a permission and perhaps signing
- Importing your own characters, and sync between Macs
