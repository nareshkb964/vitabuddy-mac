# Product

## Idea

Notifications are easy to ignore. A little character who walks up and asks you is harder to ignore, and nicer. The character is called **Drip**.

## A visit

1. The interval runs out, or the user picks **Remind Me Now**.
2. Drip walks in from the right edge, along the bottom of the screen in use, and stops about a fifth of the way in.
3. A speech bubble asks "Time to drink water! Will you have a glass now?" with **No** and **Yes**.
4. Drip reacts for 2 seconds:
   - **Yes:** jumps with arms up and says "Yay! Cheers to you!"
   - **No:** droops, sheds a tear and says "Oh… maybe next time."
5. Drip walks back off to the right, still in that mood.
6. A full new interval starts once Drip is gone.

If nobody answers within 2 minutes, Drip leaves without reacting.

## Behaviour

- Drip never takes keyboard focus from the app in use.
- Clicks pass through Drip except while the question is showing.
- Only one visit happens at a time.
- Drip also shows up over full-screen apps.
- If a reminder came due while the Mac slept, Drip visits once on wake.

## Menu

| Item | Does |
| --- | --- |
| Status line | "Next reminder in 42 minutes", "Reminders paused" or "Your buddy is here" |
| Remind Me Now | Starts a visit, even while paused |
| Pause / Resume Reminders | Stops the countdown, or starts a full new one. Not remembered after quitting |
| Remind Me Every | 15, 30, 45, 60 (default), 90 or 120 minutes. Remembered |
| Quit VitaBuddy | Quits |

The icon is a filled drop, or an outline while paused.

## Privacy

VitaBuddy makes no network requests. The only thing it stores is the chosen interval, on this Mac.
