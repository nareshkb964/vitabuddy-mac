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

## Behaviour

- The character never takes keyboard focus from the app in use.
- Clicks pass through it except while the question is showing.
- It also shows up over full-screen apps.

## Menu

| Item | Does |
| --- | --- |
| Status line | "Water in 42 minutes", "Water tomorrow at 09:00", "Reminders paused", "Your buddy is here" or "No reminders are on" |
| Remind Me Now | Brings the next reminder early, even while paused |
| Pause / Resume Reminders | Stops everything, or starts it all afresh. Not remembered after quitting |
| One item per reminder | Shows the goal, such as "3 of 8". Inside: Turned On, Remind Me Now, and Remind Me Every |
| Settings… | Opens the settings window |
| Quit VitaBuddy | Quits |

The icon is a filled drop, or an outline while paused.

## Settings window

A standard Mac settings window. Sliders set the times, with a field beside each one for the exact value. Other choices are in pop-up menus. Changes apply and are saved at once; there is no Save button.

- **Reminders:** the list, an editor and a live preview. **+** offers Water, Stretch, Rest Eyes, Walk, Posture or an empty one. Drag to reorder, or right-click to duplicate or delete. Deleting asks first. While a reply is being edited, the preview shows that reaction.
- **Character:** who comes, size, animation, speed (quick, natural or relaxed), where it enters, leaves and stops, with a live preview.
- **General:** start at login, and the version.

**Try on Screen** shows a visit without counting it or changing the schedule.

Changing a reminder's schedule restarts its countdown. Changing its texts does not.

## Privacy

VitaBuddy makes no network requests. It stores your reminders, settings and today's counts, on this Mac only.
