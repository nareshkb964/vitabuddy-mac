# Brand

VitaBuddy should look like it came with the Mac. Follow Apple's [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/): system controls, system colours, the system font and SF Symbols.

## Colours

Colours are defined only in [Theme.swift](../Sources/VitaBuddy/Theme.swift). They are Apple's named system colours, so day and night mode switch by themselves. **Use the names in code, never the hex values:** Apple changes the values between macOS versions. The hex values below were read on macOS 27.3 and are for design tools.

| Use | System colour | Day | Night |
| --- | --- | --- | --- |
| Balloon | `systemRed` | by macOS | by macOS |
| Yes button | `systemBlue`, white text | `#0088FF` | `#0091FF` |
| Ring around the chosen character | `controlAccentColor` | set by the user | set by the user |
| Settings list | `controlBackgroundColor`, border `separatorColor` | by macOS | by macOS |
| No button | `labelColor` at 10% | light grey | dark grey |
| App icon | bell `systemYellow` to `systemOrange`, on `systemCyan` to `systemBlue` | fixed | fixed |
| Bubble | `controlBackgroundColor` | `#FFFFFF` | `#1E1E1E` |
| Later link | `linkColor` | by macOS | by macOS |
| History chart | yes `systemBlue`, other answers `systemGray` at 50%, goal line `secondaryLabelColor` | by macOS | by macOS |
| Preview background | `quaternarySystemFill` | black at 3% | white at 3% |
| Bubble border | `separatorColor` | black at 10% | white at 12% |
| Title | `labelColor` | black at 85% | white at 85% |
| Detail text | `secondaryLabelColor` | black at 50% | white at 55% |

The characters are pictures with their own colours, the same by day and night. The face on the app icon is fixed black.

## Day and night mode

The app follows the system setting. Check every visual change in both modes; [testing.md](testing.md) shows how to render them.

## Type and shape

- System font through text styles: `headline` for the title, `subheadline` for detail
- Bubble corners of 16 pt, and capsule buttons
- Menu-bar icon: the bell of the app icon in one colour, filled with a smile. While paused it is an outline with closed eyes. Drawn in [Bell.swift](../Sources/VitaBuddy/Bell.swift)
- Menu commands have an SF Symbol; reminders and status lines do not

## Settings window

Only the characters and their bubble have a style of their own. Everything else is a standard Mac control, in its standard size:

| For | Use |
| --- | --- |
| Panes | Icons in the toolbar. The window takes the open pane's name, and keeps its size when switching. It opens at 1000 × 640 pt, which is also the smallest, and can be resized or full screen. Rows stay in the middle, at most 620 pt wide. A preview stays beside its form |
| Rows | A grouped form, with the label on the left and the control on the right |
| Text | The label, then a box that fills the rest of the row: 26 pt high, 6 pt corners, `textBackgroundColor`, a thin `separatorColor` border, and a 2 pt accent ring while typing. No lines between fields. Grey text shows what an empty field means |
| One of several choices | A pop-up menu |
| Time between visits | A slider in steps of 5 minutes up to 4 hours, and a field for any other number |
| Daily goal | A pop-up menu of common values, with **Custom** showing a field and stepper |
| Days | A pop-up menu, with **Custom** showing one button per day |
| A time of day | A slider in steps of 15 minutes, and a time field for the exact minute |
| On or off | A switch |
| The list | A bordered list with **+** and **−** below it |
| Choosing a character | Pictures with a ring in the accent colour, as for Appearance in System Settings |

Use title case for menu items, buttons and section titles, and sentence case for row labels.

## Characters

Pictures supplied by the owner, in [assets](../assets), all in one soft 3D style:

| Name | Is |
| --- | --- |
| Drip | A water drop in sneakers, the default |
| Bolt | A robot |
| Bunny | A kid in a bunny hoodie |
| Uncle | An uncle with a glass of water |
| Momo | A red panda, stretching |
| Maya | A girl with headphones |

Each has five pictures, and the app moves them:

| Moment | Picture | Movement |
| --- | --- | --- |
| Walking in or out sideways, at any height | Two steps, turned the way it goes | Legs close and open again, arms swap, the body rises and rocks |
| Asking | Neutral, facing the user | Breathes, sways, and does two small hops every few seconds |
| Yes | Happy | Jumps, squashed on the ground and long in the air |
| No | Sad | Sinks a little, then leaves rocking from foot to foot |
| Coming down from the top, or up to a high spot | Neutral, happy or sad | Hangs from a balloon and swings |

The app icon is a happy bell, because the app is about reminders of every kind. `scripts/icon.sh` draws it again.

## Wording

Short, warm and plain. The characters may be sad, but never scold or blame.
