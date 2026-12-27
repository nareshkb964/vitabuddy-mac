# VitaBuddy

A macOS menu-bar app with a small animated character that walks onto your screen and reminds you to drink water, stretch, or anything else you like.

## Install

1. Download `VitaBuddy-<version>.dmg` from the [releases folder](releases) or from [GitHub Releases](https://github.com/nareshkb964/vitabuddy-mac/releases), open it and drag VitaBuddy to Applications. It needs macOS 14 or later, on an Apple or Intel Mac.
2. Open VitaBuddy. macOS blocks it the first time, because the app is not notarized by Apple yet.
3. Go to System Settings, Privacy & Security, scroll down and click **Open Anyway**.

## Build it yourself

```bash
scripts/setup.sh
scripts/build.sh --run
```

Look for the bell icon in the menu bar and choose **Remind Me Now** to meet your buddy, or **Settings…** to make it your own.

Working on the code? Start with [AGENTS.md](AGENTS.md).
