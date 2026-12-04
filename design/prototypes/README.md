# Sidequest prototypes

**Proposed.** Open [the comparison page](index.html) from a browser or at the root of the private Tailscale preview when the Product Manager starts it. The top controls switch the concept and show sample states across all six screens. Tap **Open full screen** to try the selected concept on its own.

- [Editorial lifestyle](concept-1-editorial/index.html) opens like a small lifestyle magazine. Filters unfold below the main action.
- [Urban adventure](concept-2-urban/index.html) uses route graphics and mission tickets. Filters stay on the page.
- [Modern discovery](concept-3-discovery/index.html) uses a scene as the invitation and opens filters in a bottom sheet.

- [Contemporary Adventure v1](concept-4-contemporary/index.html) pairs illustrated activities with mood shortcuts, bottom tabs and a focused Reveal. Use **Preview an active quest** below the idea cards to compare both home states.

Try setting a time, budget and mood, then tap **Find a quest**. **Surprise me** uses time and budget. Save and skip a quest, then open Saved to check the bookmark. Accept a quest to see its active state. Save, active and completion state are kept in memory until reload and are independent for each concept.

The prototypes run from static files with relative paths and use the same nine local quests. See the [design notes and asset inventory](../../docs/design/EXPLORATION.md).

## Verification status (Cobalt v2)

Acceptance for this prototype is local browser verification at 375, 390 and 430 CSS px (screenshots, every interaction, no horizontal overflow, safe-area handling in code). Cobalt v2 loads `concept-4-contemporary/style.css` and `concept-4-refined/style.css` first, which supply its safe-area handling through `env(safe-area-inset-*)`: top on the prototype toolbar, left and right through `--left` and `--right`, and bottom on the tab bar, the action bar and the filter sheet. The page declares `viewport-fit=cover`. Actual iPhone Safari behaviour (safe areas on device, touch and scroll feel, device fonts) is **UNVERIFIED** by browser tools. It does not block acceptance.

## iPhone review

**Proposed.** Open the comparison at 375, 390 and 430 CSS px widths where devices are available. Check that the switcher sits below the notch, the frame scrolls to the last action, and the Discover and Reveal titles stay readable. Open each concept full screen, test the three filter controls and try Save, Skip and Accept. In Modern, open and dismiss the filter sheet and check that it scrolls independently. Rotate once to verify the landscape insets.

For Contemporary Adventure, test from Safari and from **Add to Home Screen**. Check tab position, selected icons and labels, the preview active toggle, filter sheet drag and Cancel, and reachability of the Reveal actions. On the shortest screen, scroll to the mission while the actions stay visible.

## Contemporary Adventure visual refinement

**Proposed.** Open [the visual study](concept-4-refined/index.html), or select A, B or C from the comparison. The dark **Visual study** toolbar switches treatments without resetting the current quest. Use **Active demo** there to show Continue Quest. Compare the same Discover or Reveal screen for Tangerine, Cobalt & orange, and Oxblood.

On iPhone, check the top toolbar and tab bar around the notch and home indicator, the bottom sheet drag and Cancel, photo crops in the two cards, legibility of the metadata, and the bottom actions while the mission scrolls. Check that changing art direction preserves the displayed quest and that Saved still shows the bookmarked quest.

See the [Chromium captures and viewport checks](screenshots/README.md) for round 2.

## Cobalt & orange v2

**Proposed.** Choose **B · Cobalt & orange v2** in the comparison or [open it full screen](concept-4-cobalt-v2/index.html). Switch **Loop** and **Side Door** in the dark brand toolbar. **Active demo** still shows Continue Quest.

In the private iPhone preview, compare the hero and both marks with the earlier B. Check the photo crops on the two featured cards and several reveals, especially climbing and dance. Check the mood labels and filter sheet, then scroll the mission and confirm Accept, bookmark and Show me another stay above the home indicator. No round-three screens were rendered during development.
