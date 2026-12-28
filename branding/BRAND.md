# CodeLock brand guide

## Logo

The mark is a two-tone shield holding a padlock with three code dots. The shield
says protection, the padlock says vault, and the dots are the passcode in the
name "CodeLock". It uses flat colour only, with no text and no effects.

| File | Use |
| --- | --- |
| `logo/codelock_mark.svg`, `codelock_mark_1024.png` | Main logo, on light or dark |
| `logo/codelock_app_icon.svg` | App icon with its ink background |
| `logo/play_store_icon_512.png` | Play Store listing icon |
| `logo/adaptive_foreground.svg`, `adaptive_background.svg` | Android adaptive icon layers |
| `logo/codelock_mark_mono_white.svg`, `codelock_mark_mono_ink.svg` | One-colour uses |
| `drawable-*/ic_stat_codelock.png` | Notification icon, mdpi to xxxhdpi |
| `drawable-*/ic_launcher_monochrome.png` | Android 13 themed icon |
| `drawable-*/splash_logo.png` | Launch screen |

Keep clear space of a quarter of the shield's width on every side. Do not use
the full-colour mark below 20 px; use the one-colour mark. Do not add shadows,
outlines, gradients or text to it, and do not recolour the shield.

## Colour

| Name | Hex | Use |
| --- | --- | --- |
| Vault Ink | `#0B1626` | Dark background, icon background |
| Ink Raised | `#12243A` | Raised dark surfaces |
| Code Green | `#00D285` | Logo, accents on dark |
| Deep Green | `#00A86B` | Logo shade side |
| Action Green | `#00805A` | Buttons, links and accents on light |
| Cloud | `#F5F7FA` | Light background |
| Slate | `#475569` | Secondary text on light |
| Amber | `#FFB020` dark, `#B45309` light | Warnings |
| Red | `#FF7A7C` dark, `#D92D3A` light | Errors and deletion |

Code Green on white fails the WCAG text contrast minimum (about 2:1), so light
screens use Action Green (about 5:1) for text and buttons.

## Typography

The app uses the device's system font (Roboto on most Android phones), so it
stays readable in every language and follows the text size setting.

| Role | Size | Weight |
| --- | --- | --- |
| Screen title | 20 | 700 |
| Card headline | 18 to 19 | 700 |
| Row title | 16 | 600 |
| Body | 14 to 15 | 400 to 500 |
| Label | 12.5 to 13 | 500 to 600 |

Use sentence case. Do not go below 12 for text people need to read.

## Regenerating the assets

    node branding/generate_assets.js "<path to Edge or Chrome>" "<temp folder>"
