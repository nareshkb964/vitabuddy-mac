# Brand

VitaBuddy should look like it came with the Mac: Apple system colours, the system font and SF Symbols.

## Colours

Colours are defined only in [Theme.swift](../Sources/VitaBuddy/Theme.swift). They are Apple's named system colours, so day and night mode switch by themselves. **Use the names in code, never the hex values:** Apple changes the values between macOS versions. The hex values below were read on macOS 27.3 and are for design tools.

| Use | System colour | Day | Night |
| --- | --- | --- | --- |
| Body, top | `systemCyan` | `#00C0E8` | `#3CD3FE` |
| Body, bottom; arms and legs | `systemBlue` | `#0088FF` | `#0091FF` |
| Yes button | `systemBlue`, white text | `#0088FF` | `#0091FF` |
| No button | `labelColor` at 10% | light grey | dark grey |
| Cheeks | `systemPink` at 45% | `#FF2D55` | `#FF375F` |
| Bubble | `controlBackgroundColor` | `#FFFFFF` | `#1E1E1E` |
| Bubble border | `separatorColor` | black at 10% | white at 12% |
| Title | `labelColor` | black at 85% | white at 85% |
| Detail text | `secondaryLabelColor` | black at 50% | white at 55% |

The eyes, mouth, shine and tear are fixed black or white, because they always sit on the blue body.

## Day and night mode

The settings window uses standard system controls and needs no colours of its own. The app follows the system setting. Check every visual change in both modes; [testing.md](testing.md) shows how to render them.

## Type and shape

- System font through text styles: `headline` for the title, `subheadline` for detail
- Bubble corners of 16 pt, and capsule buttons
- Menu-bar icon: SF Symbols `drop.fill`, or `drop` while paused

## Drip

A round water drop with short legs, thin arms and pink cheeks.

| Mood | Looks like |
| --- | --- |
| Neutral | Open eyes, small smile, waves while asking |
| Happy | Closed smiling eyes, open mouth, jumps with arms up |
| Sad | Slanted brows, frown, a tear, droops and walks slowly |

## Wording

Short, warm and plain. Drip may be sad, but never scolds or blames.
