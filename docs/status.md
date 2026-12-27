# Status

Last updated: 2026-12-27

**Now:** a setting for the screen the character appears on is in a pull request from `feat/choose-screen`, ready for the owner to merge.
**Next:** merge it, then agree the P5 scope in [roadmap.md](roadmap.md).

| Phase | State |
| --- | --- |
| P0: the buddy walks in, asks, reacts and leaves | Merged |
| P1: several reminders, settings, goals, movement, characters | Merged |
| P2: history, pause, quiet hours and calls | Merged |
| P3: calendar | Merged |
| P4: sound and Apple Reminders | Merged |
| P5: ready to share | Not started |

## Known gaps

- Start at login has not been tried on a real login, because that changes the owner's Mac. It may ask for approval in System Settings, since the app is not signed with a Developer ID.
- The app is signed for local use only. Other Macs will block it until P5 adds notarization.
- VoiceOver announcements have not been checked by ear.
- Waiting for calls was tested with a simulated camera and microphone, not in a real call. The checks themselves were run on a real Mac with both off.
- A headset that plays and records is only told apart from one that just plays music on macOS 14.4 and later. On older versions, music through it counts as a call.
- The calendar was built and tested with a sample. `MacCalendar`, which reads the real one, has not run yet, because that needs the owner's permission.
- Without a signing certificate, macOS probably forgets the calendar and reminders permissions after every build. See [workflow.md](workflow.md).
- Apple Reminders was built and tested with a sample. `MacTasks`, which reads the real ones and ticks them off, has not run yet, because that needs the owner's permission.
- Tones and speech were checked on a real Mac at a very low volume. Nobody has judged yet how the voices sound.
- Unplugging a display during a visit was tested with simulated displays, not by pulling a real cable.
- The app cannot tell whether macOS Focus is on, so sounds play then too.
