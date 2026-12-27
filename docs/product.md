# Product

## Idea

Notifications are easy to ignore. A little character who walks up and asks you is harder to ignore, and nicer. There are six: **Drip** the water drop, **Bolt** the robot, **Bunny** the kid in a bunny hoodie, **Uncle** with his glass of water, **Momo** the red panda and **Maya** with her headphones.

## Reminders

New users start with one reminder, Water, every hour with a goal of 8 a day. Each reminder has:

| Field | Notes |
| --- | --- |
| Name | Shown in the menu. Up to 30 characters |
| Question and sub line | Up to 60 and 70 characters. A blank question shows the name; a blank sub line shows nothing |
| When | **Every so often** (1 to 1440 minutes) or **at set times** |
| Certain hours | Only for "every so often". The end may be past midnight |
| Days | Any days of the week |
| Daily goal | 0 (none) to 99. Each yes counts as one, and the count starts again at midnight |
| Stop at the goal | On by default: the reminder stays away until tomorrow |
| Buttons | **Yes / No**, or a **single button** that counts as a yes. Labels up to 12 characters |
| Replies | One per answer, up to 60 characters. An empty reply shows no bubble |
| Allow during quiet hours | Off by default. For important reminders, such as medicine |
| Ask me in 10 minutes | A link in the bubble. Can be turned off |
| Character | The app's character, or one of its own |
| On or off | An off reminder never comes by itself |

## A visit

1. A reminder comes due, or the user picks **Remind Me Now**.
2. The character comes in from the chosen edge of the chosen screen, and stops at the chosen spot: the left, right, top or bottom edge, or the centre of the screen. It walks when it moves sideways, at any height, and hangs from a balloon when it comes down from the top or goes up to a high spot. When it stops at the edge it comes from, it appears there without walking, and when it leaves toward the edge it is at, it just fades away.
3. A speech bubble shows the question and buttons.
4. The character reacts for 2 seconds and says its reply: a yes makes it jump, a no makes it sad, and "Ask me in 10 minutes" gets "OK, I’ll come back soon."
5. It leaves toward the chosen edge, still in that mood.
6. The reminder's next time is worked out from the moment the character is gone.

If nobody answers within 2 minutes, the character leaves without reacting.

With animation off, or Reduce Motion on in System Settings, the character fades in at its spot, stands still and fades out.

## Several screens

**Appears on**, in the Character settings, picks where visits are shown:

| Choice | Shows on |
| --- | --- |
| Screen in Use (default) | The screen the user is working on when the visit starts |
| Main Screen | The main display in System Settings |
| All Screens | Every screen at once |
| A display by name | Always that one |

- On all screens the character arrives everywhere at the same moment. One answer is enough: every copy reacts and leaves. It counts once, and the sound plays once.
- A chosen display that is not connected stays chosen. Until it is back, the screen in use stands in for it, and the settings say so.
- If a screen is unplugged during a visit, the character goes on asking on another one.

## Taking turns

- Only one visit happens at a time.
- A reminder that comes due during a visit waits for its turn, and the character returns 5 seconds after leaving.
- The one that has waited longest goes first. Ties follow the order of the list.
- After sleep, a late reminder comes once if it still fits: on the same day for set times, or within its days and hours for "every so often". Otherwise it waits for its next time.

## Staying out of the way

**Quiet hours** (off by default, 22:00 to 07:00) skip reminders. When they end, every reminder starts afresh. The same start and end time means the whole day.

**Waiting** (on by default, with a switch for each) holds a due reminder back while:

- the camera is in use
- the microphone is in use
- the screen is locked, or the Mac has not been touched for 5 minutes

Reminders come 30 seconds after that is over, one after the other, if they still fit their schedule. If a call starts or the screen locks while the character is there, it leaves without an answer and comes back later. A visit the user asked for during a call stays.

**Pause** stops everything for the chosen time and is remembered after quitting. Then every reminder starts afresh.

**Remind Me Now** always works.

## Calendar

Off until the user connects it in the Calendar tab. It covers every account in the Calendar app, and only reads.

**Calendars:** each is used for meetings and events, holidays or birthdays, or not at all. The app guesses first.

**Meetings:** the character comes 5 minutes before (1 to 60), and a second time if wanted.

- The bubble shows the title, the minutes left, the time and the place.
- **Join** opens the video link and appears only if there is one from Zoom, Google Meet, Teams or Webex. **OK** closes. Neither is a sad answer.
- **Remind me at the start** brings it back when the meeting begins.
- Declined and cancelled meetings are left out. One that is in two calendars comes once. Five minutes after the start it is too late.

**Holidays, birthdays and all-day events:** told at 09:00 or another time. Holidays also come the day before, and birthdays can come up to 14 days early. An event of several days is told on its first day.

**Together with the rest:**

| When | Calendar reminders |
| --- | --- |
| In a call | Meetings still come, without title and place, in case others see the screen. Holidays and the like wait |
| Screen locked | Wait, if there is still time |
| Quiet hours | Wait, and are dropped if it is too late by the end. A switch allows them |
| Paused | Do not come |

Other reminders wait while the calendar shows a meeting marked as busy. They can also take holidays off, except those allowed during quiet hours.

Calendar visits are not kept in the history.

## Apple Reminders

Off until the user connects it in the Apple Reminders tab. Every list counts unless it is turned off.

- A reminder with a time comes at that time. One with only a date comes at 09:00 or another time.
- An overdue one comes once each day at that same time, until it is done. A switch turns this off.
- The buttons are **Done**, **Not Yet** and **Ask me in 10 minutes**. Done also ticks it off in the Reminders app, which is the only thing VitaBuddy ever changes there. If that fails, the character says so. Lists the user may only read have an **OK** button instead.
- With more than three waiting, the character comes once for all of them, and **Show** opens the Reminders app.
- One ticked off elsewhere while the character is asking makes it leave.
- Pause stops them, and calls and being away make them wait. During quiet hours they wait, unless allowed. One that waited past the end of its day comes as overdue.
- They are not kept in the history. Reminders without a date, and those tied to a place, do not come.

## Sound

Each reminder can be silent, or have a tone, the character's voice, or both. The Sound tab sets the default, a tone to begin with. Each reminder, the calendar and Apple Reminders can have their own.

- The tone plays when the character sets off. The voice says the question when the bubble appears.
- An extra tone after Yes and No can be turned on.
- Each character has its own voice, speed and pitch, from the voices installed on the Mac.
- **There is no sound while the camera or microphone is in use, or the screen is locked.** One that is playing stops when a call starts.
- Titles of meetings, all-day events and Apple reminders are not said aloud unless the user turns that on. The character then says "Your next meeting is in 5 minutes" or "You have a reminder".
- **Mute Sounds** in the menu silences everything, and is remembered.
- With VoiceOver on, the character does not speak, because VoiceOver reads the question already.

## History

Every visit is kept with its reminder, time and result: yes, no, later or no answer. **Try on Screen** and visits cut short by a call are not kept. Deleting a reminder keeps its history.

- **Streak:** days in a row on which the goal was reached, or one yes given if there is no goal. For all reminders together, each one that came that day must have made it. Days without a visit are skipped, and today cannot end a streak.
- **Goal changes** do not affect earlier days.
- **Export** saves everything for the chosen reminder as a CSV file.
- **Delete** asks first. It leaves reminders and today's goal count alone.

## Behaviour

- The character never takes keyboard focus from the app in use.
- Clicks pass through it except while the question is showing.
- It also shows up over full-screen apps.

## Menu

| Item | Does |
| --- | --- |
| Status line | "Water in 42 minutes", "Water tomorrow at 09:00", "Paused until 15:30", "Quiet until 07:00", "Waiting: camera in use", "Your buddy is here" or "No reminders are on" |
| Next meeting | "Design review at 15:00", if there is one today |
| Apple reminders | "2 Apple reminders due today", if there are any |
| Remind Me Now | Brings the next reminder early, even while paused |
| Pause Reminders | For 30 minutes, 1 hour or 2 hours, until tomorrow, or until resumed. While paused, this is **Resume Reminders** |
| One item per reminder | Shows the goal, such as "3 of 8". Inside: Turned On, Remind Me Now, and Remind Me Every |
| Mute Sounds | Turns all sound off or on |
| History… | Opens the history |
| Settings… | Opens the settings window |
| Quit VitaBuddy | Quits |

The icon is a smiling bell, or an outline with closed eyes while paused.

## Settings window

A standard Mac settings window. It can be resized, minimized and made full screen, with the green button or ⌃⌘F, and keeps its size when switching tabs.

While it is open, VitaBuddy has a Dock icon and a menu bar of its own. Closing it leaves only the menu-bar icon. Opening the app again while it runs opens this window.

Sliders set the times, with a field beside each one for the exact value. Other choices are in pop-up menus. Changes apply and are saved at once; there is no Save button.

- **Reminders:** the list, an editor and a live preview. **+** offers Water, Stretch, Rest Eyes, Walk, Posture or an empty one. Drag to reorder, or right-click to duplicate or delete. Deleting asks first. While a reply is being edited, the preview shows that reaction.
- **Character:** who comes, size, animation, which screen it appears on, speed (quick, natural or relaxed), where it enters, leaves and stops, with a live preview. The preview plays a whole visit over and over, or only the moment picked below it.
- **Sound:** tones, volume, voices and mute.
- **Apple Reminders:** connecting, the time for those without one, overdue ones, and which lists to use.
- **Calendar:** connecting, meetings, holidays and birthdays, and what each calendar is for.
- **Quiet Time:** quiet hours, and what to wait for.
- **History:** a chart by day, week or month, the yes rate, streaks and every answer, for all reminders or one.
- **General:** start at login, and the version.

**Try on Screen** shows a visit without counting it or changing the schedule.

Changing a reminder's schedule restarts its countdown. Changing its texts does not.

## Privacy

VitaBuddy makes no network requests. It stores your reminders, settings and history, on this Mac only. The history is in `~/Library/Application Support/VitaBuddy/history.jsonl`.

It asks macOS whether the camera or microphone is on. It never uses them, so macOS asks for no permission.

The calendar needs permission, which macOS asks for when the user connects it. Events are read when needed and never saved. Only the ids of reminders already shown are kept for a while, so that none comes twice.

Apple Reminders needs a permission of its own and works the same way, except that Done ticks a reminder off. Speech is made on the Mac.
