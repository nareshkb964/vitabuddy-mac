# Product

## Idea

Notifications are easy to ignore. A little character who walks up and asks you is harder to ignore, and nicer. There are three: **Drip** the water drop, **Mochi** the cat and **Sprout** the potted plant.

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
2. The character comes in from the chosen edge of the screen in use, and stops at the chosen spot. It walks from the sides, floats down from the top on a balloon, and pops up from the bottom.
3. A speech bubble shows the question and buttons.
4. The character reacts for 2 seconds and says its reply: a yes makes it jump, a no makes it droop and shed a tear, and "Ask me in 10 minutes" gets "OK, I’ll come back soon."
5. It leaves toward the chosen edge, still in that mood.
6. The reminder's next time is worked out from the moment the character is gone.

If nobody answers within 2 minutes, the character leaves without reacting.

With animation off, or Reduce Motion on in System Settings, the character fades in at its spot, stands still and fades out.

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
| Remind Me Now | Brings the next reminder early, even while paused |
| Pause Reminders | For 30 minutes, 1 hour or 2 hours, until tomorrow, or until resumed. While paused, this is **Resume Reminders** |
| One item per reminder | Shows the goal, such as "3 of 8". Inside: Turned On, Remind Me Now, and Remind Me Every |
| History… | Opens the history |
| Settings… | Opens the settings window |
| Quit VitaBuddy | Quits |

The icon is a filled drop, or an outline while paused.

## Settings window

A standard Mac settings window. Sliders set the times, with a field beside each one for the exact value. Other choices are in pop-up menus. Changes apply and are saved at once; there is no Save button.

- **Reminders:** the list, an editor and a live preview. **+** offers Water, Stretch, Rest Eyes, Walk, Posture or an empty one. Drag to reorder, or right-click to duplicate or delete. Deleting asks first. While a reply is being edited, the preview shows that reaction.
- **Character:** who comes, size, animation, speed (quick, natural or relaxed), where it enters, leaves and stops, with a live preview.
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
