# Sidequest — Design System: Urban Adventure

> Go off script.

Status: **Existing implementation**. This is the historical baseline and is under reconsideration. It stays in force for the Flutter app until a replacement is selected: by the user, or by the software factory under the 2026-12-04 delegation (`CLAUDE.md`). The proposed new direction is in `docs/DESIGN_DIRECTION.md` (Proposed). Prototypes may challenge these rules, as set out in that document's "Prototypes and production rules" section. Documentation index: `docs/README.md`.

Contemporary urban lifestyle branding. Bold, editorial, asymmetric, a little playful. Light theme first.

## Principles

1. **Bold type leads.** Headlines carry the personality. Imagery is secondary.
2. **Asymmetry over symmetry.** Offset headlines, staggered cards, off-grid stickers.
3. **Sharp and soft together.** Sharp corners for cards and editorial blocks; rounded corners for controls.
4. **Playful, not cute.** Stickers, stamps, arrows and ticket edges add energy. Use one or two per screen.
5. **Flat.** No shadows and no gradients.

## Colour

| Token | Hex | Use |
|---|---|---|
| `cobalt` | `#3548EB` | Primary: headlines, primary buttons, active states, links |
| `tangerine` | `#FF7846` | Accent: stickers, stamps, highlights, Continue Quest card |
| `charcoal` | `#222222` | Body text, icons, dividers |
| `offWhite` | `#F4F1E9` | Page background |
| `surface` | `#FFFFFF` | Cards and sheets sitting on off-white (sparingly) |

**Pairings (WCAG)**

| Foreground on background | Contrast | Use |
|---|---|---|
| Charcoal on off-white | ~14:1 | Body text (AAA) |
| Cobalt on off-white | ~5.7:1 | Headlines and links (AA) |
| White on cobalt | ~6.4:1 | Primary button text (AA) |
| Charcoal on tangerine | ~6.1:1 | Accent text and stickers (AA) |
| White on tangerine | ~2.6:1 | **Do not use** |

Rules:

- Tangerine is never a text colour on off-white.
- Never place white text on tangerine.
- Use cobalt and tangerine together sparingly. A screen should lead with one of them.

## Typography

- **Headlines:** Space Grotesk, Bold (700). Tight leading.
- **Body and UI:** Inter, Regular (400), Medium (500), SemiBold (600).
- Bundle both fonts as assets. Do not fetch at runtime.

| Style | Font | Size / line height | Weight |
|---|---|---|---|
| Display | Space Grotesk | 44 / 44 | 700 |
| Title | Space Grotesk | 30 / 34 | 700 |
| Headline | Space Grotesk | 22 / 26 | 700 |
| Body | Inter | 16 / 24 | 400 |
| Body strong | Inter | 16 / 24 | 600 |
| Label | Inter | 14 / 20 | 500 |
| Caption | Inter | 12 / 16 | 500 |

Asymmetric type: allow headlines to break the left margin or run across two lines with different sizes, for example a large word followed by a smaller one. Keep the line length short.

## Spacing

4pt base scale: 4, 8, 12, 16, 24, 32, 48, 64.

- Screen margin: 20.
- Card padding: 16 to 20.
- Vertical rhythm between sections: 32 to 48.

## Shape and elevation

| Element | Corner radius |
|---|---|
| Quest cards, editorial blocks, sheets (top only) | 0 (sharp) |
| Buttons, chips, segmented controls, inputs | 999 (pill) or 14 |
| Stickers and stamps | Custom shapes, not radius-based |

No shadows. Separation comes from colour blocks and the ticket divider.

## Motifs

- **Ticket edge:** a perforated divider (dashed line with notches at the edges) across the bottom of quest cards. Use it to separate the quest from its bonus challenge.
- **Sticker:** a rotated, tangerine or cobalt label with a short word such as "New" or "Bonus". Maximum one per card.
- **Stamp:** a rotated outlined badge with the quest title or date. Used in the Quest Log on completion. Cobalt outline, sharp corners.
- **Arrow:** a simple, thick, hand-drawn-feel arrow pointing to the primary action. Maximum one per screen.
- **Imagery:** none in the MVP. Use type and colour blocks instead.

## Iconography

- One consistent outline set, stroke width 1.5 to 2, sharp joins.
- Charcoal by default, cobalt when active.
- Do not use Material's default icon set.
- Use the Lucide outline icon set (decided 2026-12-03). The Flutter package is pending approval; see the decision log in PRODUCT.md.

## Motion

- Card reveal: a short slide and fade (200 to 300 ms, ease-out).
- Skip: the current card slides off to one side. The next card enters from the other side.
- Completion stamp: scales in and settles with a slight rotation (300 ms).
- No bouncy or looping animations.

## Components

| Component | Notes |
|---|---|
| `QuestCard` | Reveal size. Sharp corners, ticket divider, title in Display, duration and cost pills |
| `QuestListTile` | Saved and Quest Log. Compact, title in Headline |
| `ContinueQuestCard` | Tangerine block with charcoal text and an arrow to the active quest |
| `MoodChip` | Pill. Selected: cobalt fill with white text. Unselected: charcoal outline |
| `DurationPill` / `CostIndicator` | Small pill or tag, Label style |
| `BonusChallengeBlock` | Sits below the ticket divider. Caption label "Bonus", body text |
| `PrimaryButton` | Cobalt fill, white text, pill |
| `AccentButton` | Tangerine fill, charcoal text, pill |
| `QuietButton` | Charcoal outline, charcoal text, pill |
| `SegmentedSelector` | Time and budget. Pill track, cobalt fill on selected segment |
| `Sticker` | Rotated label, tangerine or cobalt |
| `StampMark` | Rotated outlined badge for the Quest Log |
| `TicketDivider` | Perforated line with notches |
| `EmptyState` | Headline, one line of body, one action. Often includes a sticker |
| `ConfirmSheet` | Sharp top corners, headline, two actions |

## Accessibility

- Minimum text size 14 for interface text, 12 for captions only.
- Tap targets at least 48 × 48.
- Respect the system text scale up to 200 percent without clipping. Asymmetric layouts must reflow, not overlap.
- Do not convey state by colour alone. Pair selection with a fill or an icon.
- Support screen reader labels for stickers and stamps (they are decorative unless they carry information).

## Flutter implementation

- Define an explicit `ColorScheme` using the tokens above. Do not use `ColorScheme.fromSeed`.
- Define text styles in a `TextTheme` using Space Grotesk and Inter.
- Use a `ThemeExtension` for `TicketStyle` and `StickerStyle` tokens.
- Keep every colour, size and spacing value in `lib/core/theme/` so no widget hardcodes them.
