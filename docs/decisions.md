# Decisions

Newest first. Add an entry when a choice would surprise the next person.

## 2026-12-27: P0

- **Native Swift, no dependencies.** The app runs all day, so it should be small and light, and it needs close control of windows.
- **Swift Package Manager and a script, no Xcode project.** Any editor can build it, and there is no project file to conflict.
- **The character is drawn in code.** It stays sharp, follows the system colours, and any AI editor can change it.
- **The visit logic has no clock.** Tests run a whole visit in no time.
- **E2e tests drive the app from inside.** Driving it from outside needs Accessibility permission on every machine.
- **Drip leaves after 2 minutes without an answer.** Otherwise it would stand there all night on an empty desk. This was not in the original request.
- **The interval counts from when Drip leaves.** Two visits can never come back to back.
- **`AGENTS.md`, not `agent.md`.** Many AI editors look for that exact name. `CLAUDE.md` and `GEMINI.md` point to it.
