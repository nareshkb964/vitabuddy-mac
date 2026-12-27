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

## Making a release

1. Raise both `CFBundleShortVersionString` and `CFBundleVersion` in `Resources/Info.plist`.
2. Run `scripts/dmg.sh`. It builds for Apple and Intel Macs, makes `build/VitaBuddy-<version>.dmg`, and checks the signature and both versions inside.
3. Attach the file to a GitHub release named `v<version>`. It does not go into git, where every version would stay in the history for good.

The app is not notarized, so other Macs block it until the user allows it. The steps are in the [README](../README.md).

## Signing on your own Mac

macOS ties the permissions for the calendar and Apple Reminders to the app's signature. Without a certificate the signature changes with every build, so macOS probably asks again each time. A free certificate should fix that:

1. In Xcode, open Settings, Accounts, and add your Apple ID.
2. Choose Manage Certificates, then **+**, then Apple Development.

`scripts/build.sh` uses it for release builds as soon as it exists. macOS may ask once whether `codesign` may use the key.
