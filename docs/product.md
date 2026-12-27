# Product

## Idea

Notifications are easy to ignore. A little character who walks up and asks you is harder to ignore, and nicer. The character is called **Drip**.

## Reminders

New users start with one reminder, Water, every 60 minutes. Each reminder has:

| Field | Notes |
| --- | --- |
| Name | Shown in the menu |
| Question and sub line | Up to two lines each in the bubble; the rest is cut. The sub line can be empty |
| Response mode | **Yes / No**, or a **single button** that counts as a yes |
| Button labels | One per button |
| Replies | One per answer. An empty reply shows no bubble |
| Interval | In minutes |
| On or off | An off reminder never comes by itself |

## A visit

1. A reminder comes due, or the user picks **Remind Me Now**.
2. Drip walks in from the right edge, along the bottom of the screen in use, and stops about a fifth of the way in.
3. A speech bubble shows the reminder's question and buttons.
4. Drip reacts for 2 seconds: a yes makes it jump with arms up, a no makes it droop and shed a tear. It says the reminder's reply.
5. Drip walks back off to the right, still in that mood.
6. That reminder starts a full new interval once Drip is gone.

If nobody answers within 2 minutes, Drip leaves without reacting.

## Taking turns

- Only one visit happens at a time.
- A reminder that comes due during a visit waits for its turn, and Drip returns 5 seconds after leaving.
- The one that has waited longest goes first. Ties follow the order of the list.
- However late a reminder is, for example after sleep, it comes once and not once per missed interval.

## Behaviour

- Drip never takes keyboard focus from the app in use.
- Clicks pass through Drip except while the question is showing.
- Drip also shows up over full-screen apps.

## Menu

| Item | Does |
| --- | --- |
| Status line | "Water in 42 minutes", "Reminders paused", "Your buddy is here" or "No reminders are on" |
| Remind Me Now | Brings the next reminder early, even while paused |
| Pause / Resume Reminders | Stops every countdown, or starts them all afresh. Not remembered after quitting |
| One item per reminder | Turned On, Remind Me Now, and Remind Me Every (15 to 120 minutes) |
| Quit VitaBuddy | Quits |

The icon is a filled drop, or an outline while paused.

## Privacy

VitaBuddy makes no network requests. It stores only your reminders, on this Mac.
