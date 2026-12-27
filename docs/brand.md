# Brand

VitaBuddy should look like it came with the Mac. Follow Apple's [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/): system controls, system colours, the system font and SF Symbols.

## Colours

Colours are defined only in [Theme.swift](../Sources/VitaBuddy/Theme.swift). They are Apple's named system colours, so day and night mode switch by themselves. **Use the names in code, never the hex values:** Apple changes the values between macOS versions. The hex values below were read on macOS 27.3 and are for design tools.

| Use | System colour | Day | Night |
| --- | --- | --- | --- |
| Drip | `systemCyan` to `systemBlue` | `#00C0E8` to `#0088FF` | `#3CD3FE` to `#0091FF` |
| Mochi | `systemYellow` to `systemOrange`, ears `systemPink` | by macOS | by macOS |
| Sprout | `systemOrange` to `systemBrown`, leaves `systemGreen` | by macOS | by macOS |
| Balloon | `systemRed` | by macOS | by macOS |
| Yes button | `systemBlue`, white text | `#0088FF` | `#0091FF` |
| Ring around the chosen character | `controlAccentColor` | set by the user | set by the user |
| Settings list | `controlBackgroundColor`, border `separatorColor` | by macOS | by macOS |
| No button | `labelColor` at 10% | light grey | dark grey |
| Cheeks | `systemPink` at 45% | `#FF2D55` | `#FF375F` |
| App icon | bell `systemYellow` to `systemOrange`, on `systemCyan` to `systemBlue` | fixed | fixed |
| Bubble | `controlBackgroundColor` | `#FFFFFF` | `#1E1E1E` |
| Later link | `linkColor` | by macOS | by macOS |
| History chart | yes `systemBlue`, other answers `systemGray` at 50%, goal line `secondaryLabelColor` | by macOS | by macOS |
| Preview background | `quaternarySystemFill` | black at 3% | white at 3% |
| Bubble border | `separatorColor` | black at 10% | white at 12% |
| Title | `labelColor` | black at 85% | white at 85% |
| Detail text | `secondaryLabelColor` | black at 50% | white at 55% |

The eyes, mouth, shine and tear are fixed black or white, because they always sit on a bright body.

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

Drip is a water drop, Mochi a cat and Sprout a potted plant. They share short legs, thin arms, pink cheeks and one face, so they look like a family.

| Mood | Looks like |
| --- | --- |
| Neutral | Open eyes, small smile, waves while asking |
| Happy | Closed smiling eyes, open mouth, jumps with arms up |
| Sad | Slanted brows, frown, a tear, droops and walks slowly. Mochi's ears and Sprout's leaves droop too |

The app icon is a happy bell, because the app is about reminders of every kind. It wears the same face as the characters. `scripts/icon.sh` draws it again.

## Wording

Short, warm and plain. The characters may be sad, but never scold or blame.
