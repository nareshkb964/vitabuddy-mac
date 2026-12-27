# Brand

VitaBuddy should look like it came with the Mac: Apple system colours, the system font and SF Symbols.

## Colours

Colours are defined only in [Theme.swift](../Sources/VitaBuddy/Theme.swift). They are Apple's named system colours, so day and night mode switch by themselves. **Use the names in code, never the hex values:** Apple changes the values between macOS versions. The hex values below were read on macOS 27.3 and are for design tools.

| Use | System colour | Day | Night |
| --- | --- | --- | --- |
| Drip | `systemCyan` to `systemBlue` | `#00C0E8` to `#0088FF` | `#3CD3FE` to `#0091FF` |
| Mochi | `systemYellow` to `systemOrange`, ears `systemPink` | by macOS | by macOS |
| Sprout | `systemOrange` to `systemBrown`, leaves `systemGreen` | by macOS | by macOS |
| Balloon | `systemRed` | by macOS | by macOS |
| Yes button | `systemBlue`, white text | `#0088FF` | `#0091FF` |
| Chosen chips and cards | `systemBlue`, white text | `#0088FF` | `#0091FF` |
| No button and other chips | `labelColor` at 10% | light grey | dark grey |
| Cheeks | `systemPink` at 45% | `#FF2D55` | `#FF375F` |
| Bubble | `controlBackgroundColor` | `#FFFFFF` | `#1E1E1E` |
| Later link | `linkColor` | by macOS | by macOS |
| Preview background | `quaternarySystemFill` | black at 3% | white at 3% |
| Bubble border | `separatorColor` | black at 10% | white at 12% |
| Title | `labelColor` | black at 85% | white at 85% |
| Detail text | `secondaryLabelColor` | black at 50% | white at 55% |

The eyes, mouth, shine and tear are fixed black or white, because they always sit on a bright body.

## Day and night mode

The app follows the system setting. Check every visual change in both modes; [testing.md](testing.md) shows how to render them.

## Type and shape

- System font through text styles: `headline` for the title, `subheadline` for detail
- Settings: text goes in visible boxes with the label above, and common choices are chips that take one click. Never make a stepper the only quick way to change a number
- Bubble corners of 16 pt, and capsule buttons
- Menu-bar icon: SF Symbols `drop.fill`, or `drop` while paused

## Characters

Drip is a water drop, Mochi a cat and Sprout a potted plant. They share short legs, thin arms, pink cheeks and one face, so they look like a family.

| Mood | Looks like |
| --- | --- |
| Neutral | Open eyes, small smile, waves while asking |
| Happy | Closed smiling eyes, open mouth, jumps with arms up |
| Sad | Slanted brows, frown, a tear, droops and walks slowly. Mochi's ears and Sprout's leaves droop too |

The app icon is a happy Drip. `scripts/icon.sh` draws it again.

## Wording

Short, warm and plain. The characters may be sad, but never scold or blame.
