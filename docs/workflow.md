# Workflow

## Making a change

1. Update `main`, then create a branch: `feat/…`, `fix/…`, `docs/…` or `chore/…`.
2. Make one commit per task, with a message such as `feat: add daily water count`.
3. Ask the owner to review before you commit and push.
4. Push and open a pull request into `main`.
5. Merge with **Create a merge commit**. Do not squash or rebase, so every commit stays in the history.

`main` gets one direct commit, the very first, because a pull request needs something to compare with.

## Git hooks

Turn them on once per clone with `scripts/setup.sh`.

| Hook | Runs |
| --- | --- |
| `pre-commit` | Blocks commits on `main`, then formatting and unit tests |
| `pre-push` | Blocks pushes to `main`, then formatting, unit tests, e2e tests and the release build |

If a hook fails, fix the cause. Do not use `--no-verify`.
