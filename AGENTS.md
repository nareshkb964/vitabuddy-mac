# VitaBuddy: guide for AI editors

VitaBuddy is a macOS menu-bar app. Every so often a small animated character walks onto the screen and reminds you of something, such as drinking water. **Yes** makes it happy, **No** makes it sad, and either way it leaves again.

This file is the starting point for any AI editor or person working on the project.

## Read first

1. [docs/status.md](docs/status.md): what is done and what is next
2. [docs/prompts.md](docs/prompts.md): what the owner asked for, in their own words
3. The file that covers your task:

| File | Covers |
| --- | --- |
| [docs/product.md](docs/product.md) | What the app does, and the exact behaviour |
| [docs/roadmap.md](docs/roadmap.md) | P0, P1 and P2 scope |
| [docs/architecture.md](docs/architecture.md) | Code layout and how a visit runs |
| [docs/brand.md](docs/brand.md) | Colours, day and night mode, character, wording |
| [docs/testing.md](docs/testing.md) | Unit and e2e tests |
| [docs/workflow.md](docs/workflow.md) | Branches, commits, hooks, pull requests |
| [docs/decisions.md](docs/decisions.md) | Why things are the way they are |

## Commands

```bash
scripts/setup.sh           # once after cloning: turns on the git hooks
scripts/build.sh --run     # build the release app and open it
scripts/test.sh            # unit and e2e tests (or: unit, e2e)
scripts/lint.sh --fix      # format, then check
scripts/icon.sh            # draw the app icon again
scripts/dmg.sh             # make and check build/VitaBuddy-<version>.dmg
```

Needs macOS 14 or later and Xcode with Swift 6. There are no other dependencies.

## Rules

- Work on one phase at a time. The owner reviews each phase before the next one starts.
- Do not commit or push until the owner has reviewed the work.
- Every change goes on a branch and through a pull request. Never commit to `main`.
- Make one commit per task. Do not squash, amend away or rebase away commits.
- Never skip the hooks with `--no-verify`.
- Every behaviour change comes with a test.
- Put logic in `VitaBuddyCore`, which must not import AppKit or SwiftUI.
- Use colours only through `Theme.swift`, and only Apple system colours.
- Ask before adding a dependency.

## Before you finish a task

1. `scripts/lint.sh` and `scripts/test.sh` pass.
2. Add the owner's prompt, word for word, to `docs/prompts.md`.
3. Update `docs/status.md`, and any other doc your change made wrong.
