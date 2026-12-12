# Asset rights register

## Live provider imagery and attribution

Provider-supplied photos are displayed with the credit supplied by the provider in `imageCredit`. The app identifies the listing source on its detail page. Geoapify place results use OpenStreetMap data and must show “Map data © OpenStreetMap contributors”. Viator and event links may be affiliate links; the app discloses this beside the action and in Profile under “About links”. These UI credits do not replace the provider's current terms review or any production asset clearance recorded below.

**Status: prototype-only register. Nothing here clears an asset for production.**
Reviewed 2026-12-04 from the files on PR #43 (`feature/issue-41-design-exploration`, commit `639f348`) and the licence terms read that day. This is an engineering record, not legal advice.

## Rules

1. **Production blocked by default.** An asset may be used in the shipped app only when its row says *Cleared* and the record in this file cites the evidence. Clearing a row also needs the user's reserved licensing decision, which is recorded in `DECISIONS.md`.
2. **Copyright permission is not clearance.** The Unsplash License grants copyright use. It excludes recognisable people, trademarks, logos, brands and works of art that appear in a photo (Unsplash Terms §5). Those need separate permission, or the photo must not show them.
3. **No cleared claims without evidence.** A row moves to *Cleared* only with a licence record and, where a person or property is recognisable, a signed release or confirmed property permission.

## Terms verified on 2026-12-04

| Source | What was read | Key terms for a distributed app |
|---|---|---|
| Unsplash License (`unsplash.com/license`) | Full page | Commercial use permitted. Attribution not required, though appreciated. Images cannot be sold without significant modification. Compiling images to replicate a similar or competing service is not allowed. |
| Unsplash Terms (`unsplash.com/terms`) | Full text, 21 sections | §5: the licence does not include recognisable people, trademarks, logos or brands, or works of art in an image, and the user may need permission from those rights holders. §8: no use for ML or AI training datasets, and none for identifying natural persons. §12: Unsplash may change the Terms on 7 days' notice. §14: the user indemnifies Unsplash for third-party rights claims. §15–16: no warranty; Unsplash's liability is capped. No model or property release wording was found. |
| Unsplash guidelines | **Not read.** No link to a guidelines page was found on the Licence or Terms pages. | Unknown. Check before any production use. |
| SIL Open Font License 1.1 (`openfontlicense.org`) | Official text in full; FAQ read to about 40,000 of 71,000 characters | Fonts may be bundled and redistributed with commercial apps. The copyright notice and licence text must accompany the font. An About or licence screen counts for apps. Reserved Font Name applies only where a name is declared. Trademarks are not granted. |
| Google Fonts glossary | **Not read.** Only the page title came back. | The OFL is taken from the copyright lines and licence files in the font folders, not from Google Fonts. |

## Required notices

| Asset type | Notice required for a distributed app | Notes |
|---|---|---|
| Unsplash photos | None required by the Unsplash License. | Attribution is optional and appreciated, for example "Photo by [photographer] on Unsplash". Clearance for people, property, artworks and marks is separate (see rules). |
| OFL fonts (DM Sans, Hanken Grotesk, DM Mono; Manrope and Instrument Serif if adopted) | The copyright line and the OFL licence text must accompany the font. An About or licence screen in the app satisfies this. | No Reserved Font Name declared, so no name restriction applies. |
| Repository-authored marks and art | None from third parties. | Trademark clearance is separate and not on record. |
| Georgia | Not bundled. | Platform licence question, not an app notice. |

This table records what each licence asks for. It is not legal clearance.

## Fonts

| Font | File | Used by | Copyright line (from file) | Licence file | Reserved Font Name | Status |
|---|---|---|---|---|---|---|
| DM Sans | `assets/fonts/DMSans[opsz,wght].ttf` | Shipped app (on `main`) | The DM Sans Project Authors | `assets/fonts/OFL-DMSans.txt` | None declared | **Licence permits production use.** Keep the notice in the app's licence screen. Evidence on file. |
| Hanken Grotesk | `assets/fonts/HankenGrotesk[wght].ttf` | Shipped app (on `main`) | The Hanken Grotesk Project Authors | `assets/fonts/OFL-HankenGrotesk.txt` | None declared | **Licence permits production use.** Keep the notice in the app's licence screen. Evidence on file. |
| DM Mono | `assets/fonts/DMMono-Regular.ttf`, `assets/fonts/DMMono-Medium.ttf` | Shipped app (on `main`) | The DM Mono Project Authors | `assets/fonts/OFL-DMMono.txt` | None declared | **Licence permits production use.** Keep the notice in the app's licence screen. Evidence on file. |
| Space Grotesk | `concept-4-refined/assets/space-grotesk.ttf` | Prototype (PR #43) | The Space Grotesk Project Authors | `space-grotesk-OFL.txt` | None declared | Prototype only. Not in the app (removed from the app in #59, see below). |
| Manrope | `concept-4-refined/assets/manrope.ttf` | Prototype (PR #43) | The Manrope Project Authors | `manrope-OFL.txt` | None declared | Prototype only. Not in the app. Licence permits production use if it is adopted. |
| Instrument Serif | `concept-4-refined/assets/instrument-serif.ttf` | Prototype (PR #43) | The Instrument Serif Project Authors | `instrument-serif-OFL.txt` | None declared | Prototype only. Not in the app. Licence permits production use if it is adopted. |
| Georgia | Not bundled | Named in `EXPLORATION.md` as a device font for prototype serif fallback | Proprietary (per `EXPLORATION.md`) | None | — | Not distributed. Using device-installed Georgia in the app is a separate platform-licence question. **Uncertain.** Do not bundle. |

Removed from the app: **Inter** (`Inter[opsz,wght].ttf`, `OFL-Inter.txt`) and **Space Grotesk** (`SpaceGrotesk[wght].ttf`, `OFL-SpaceGrotesk.txt`) were removed from the theme, `assets/fonts/` and `pubspec.yaml` by the Stitch foundation (#59, PR #70, commit `d7312b5`) on 2026-12-04. They no longer ship and need no notice in the app.

## Photographs (Unsplash License)

The photo sources and authors are taken from `docs/design/EXPLORATION.md`. The source links were **not re-checked** on the Unsplash site. The visual column is my own check of the 960 px files on PR #43. I did not check EXIF data or run a reverse-image search.

Status key: **Blocked** means a visible person or artwork needs a release or permission, or the image must be replaced. **Uncertain** means a visible mark or signage needs a decision or a crop. **Lower risk** means no recognisable people or legible marks were seen, but the file still needs a sign-off before use.

| File | Source and author (per EXPLORATION.md) | What is visible that Unsplash §5 excludes | Production status | Proposed replacement |
|---|---|---|---|---|
| `climb.jpg` | Beta Boulders | A clearly recognisable young woman's face and body on a climbing wall, with sponsor-style panel marks. | **Blocked.** Needs a signed model release, or replacement. | Commissioned climbing photo with a model release, or the illustration fallback. |
| `dance.jpg` | Carrie Borden | A costumed woman in a window frame. The face is partly visible. Likely identifiable. | **Blocked.** Needs a model release, or replacement. | Commissioned candid dancing photo with a release (the production note asks for everyday clothes). |
| `zine.jpg` | Darien Attridge | A partly visible face at the top edge, a wristwatch that may be a branded product, and craft materials. | **Blocked** until the face and watch are cropped out or a release is held. | Commissioned craft photo with a release, or a crop that excludes people. |
| `gallery.jpg` | Sou Jest | Framed paintings on the walls. These are artworks, and their artists are unidentified. A silhouetted person, not identifiable. | **Blocked.** Artwork needs permission or removal. | Commissioned gallery photo with no artworks visible, or the illustration fallback. |
| `shelves.jpg` | Uran Wang | Legible book covers and spines, which are copyrighted artwork. A hand and arm, no face. | **Blocked** until covers are cleared or a shelf photo with unreadable spines is used. | Commissioned bookshop or library photo with no legible covers. |
| `blue-hour.jpg` | MAK | Two distant pedestrians (not identifiable). A Japanese-language parking business sign and a parking sign with a company name. | **Uncertain.** Signage names a business. Needs a crop or replacement. | Commissioned street photo with no business signage. |
| `listening-bar.jpg` | Alice Kotlyarenko | A turntable and lamp. No legible logo seen, but the turntable model is a product. | **Uncertain.** Confirm no trademark is legible. | Commissioned still life, or a crop that avoids product marks. |
| `bakery.jpg` | hello aesthe | A printed mark on the cup, and a book. No people. | **Uncertain.** Confirm the cup mark is not a brand. | Commissioned food photo with plain crockery. |
| `tasting.jpg` | Zac Cain | A table set for guests, with food and glassware. No people, no legible marks seen. | **Lower risk.** Sign-off still needed. | Keep if the sign-off passes, or commission a similar still life. |

The refined concept also has `bakery.jpg`, `blue-hour.jpg` and `zine.jpg` (re-encoded, same sources). They carry the same status.

**Screenshots** in `design/prototypes/screenshots/round-2/` (removed on 2026-12-04) show these photos. They take the highest status of the photos they show, so they stay out of production.

## Marks and artwork (repository-authored)

| Asset | Source | Status |
|---|---|---|
| `concept-4-cobalt-v2/assets/loop.svg`, `side-door.svg` | Repository-authored, per `EXPLORATION.md` | Authorship is recorded in the repo's history. **Uncertain** for production use as a mark, because no trademark search exists. |
| `concept-4-refined/assets/detour.svg`, `door.svg` | Repository-authored, per `EXPLORATION.md` | Same. The name "Detour" has no trademark clearance record. **Uncertain.** |
| `shared/art.js`, `scenes.js`, `app.js` artwork | Repository-authored, per `EXPLORATION.md` | Authorship per the repo. Not independently checked. Prototype only. |
| The name "Sidequest" | Used across the repo's docs and app | No trademark search on record. **Uncertain.** The user decides. |

## Production gate

Until every photo row is *Cleared* or replaced, the shipped app must not use any file from `design/`. The Flutter app's `pubspec.yaml` does not list any of these files as assets. Keep it that way: do not add them to `pubspec.yaml` or to an asset folder without updating this register first.

## Open items for the user

1. Decide whether production photos are commissioned, cleared from a library, or replaced by the illustration fallback. The licence decision is reserved to the user.
2. Decide the trademark position for the name and the marks, with a search if needed.
3. Read the Unsplash guidelines and the Google Fonts licence page, neither of which has been read.
4. Check the source links and authors on the Unsplash site before any clearance.

## Update 2026-12-04: Stitch design and replacement photos

- **Fonts (cleared, SIL OFL 1.1):** `DMSans[opsz,wght].ttf`, `HankenGrotesk[wght].ttf`, `DMMono-Regular.ttf`, `DMMono-Medium.ttf`, with licence texts `OFL-DMSans.txt`, `OFL-HankenGrotesk.txt`, `OFL-DMMono.txt` in `assets/fonts/`. Inter and Space Grotesk were later removed in #59 (2026-12-04); see "Fonts" above.
- **Logo:** `design/brand/sidequest-loop.svg` is repository-authored. Trademark clearance is open.
- **Stitch screen images:** hosted on Google's image CDN, no licence on record. Not used in the app.
- **Host avatars:** initials only, no portraits.

## Unsplash replacement photos (accepted 2026-12-04)

Downloaded through the Unsplash API with the user's access key (the key is kept outside the repo). Each download used the API's download trigger. Each photo was checked by eye for recognisable people, legible trademarks and artworks before it was accepted. Licence: Unsplash License (no attribution required; credits kept here as a courtesy).

| File in `assets/images/` | Unsplash id | Photographer | Use | Check result |
|---|---|---|---|---|
| `pottery-wheel.jpg` | `_g41T51ECR4` | Tuan Nguyen | Activity cards and detail hero for the pottery activity | Hands only, no face, no legible marks. Accepted. |
| `listening-bar.jpg` | `UaSpWm8pTOc` | Dorien Monnens | Listening bar activity | No people. Background lettering is blurred and not legible. The turntable is an unbranded product in frame. Accepted. |
| `pour-over.jpg` | `a0v-gPTSopg` | Marie G. | Coffee and pastry activity | No people, no legible marks. Accepted. |
| `lake-kayaks.jpg` | `k2qL6WKbV0E` | Michiel Rosendahl Waldeck | Kayak activity (the Stitch kayak card) | Added 2026-12-07 (#73). Two empty kayaks on a rocky lake shore, with paddles and a cloth. No people. Checked at 2400 px: no legible brand or text on either hull, the paddle blades or the cloth. A faded safety sticker on the left hull is unreadable even at full size. No artworks. Download triggered through the API (`links.download_location`). Saved at 1080 × 810. Accepted. |

Replaced: `lake-mountains.jpg` (`tYFGrdP1jrc`, Katelyn G) was the kayak card's waterside stand-in. Removed from `assets/images/` on 2026-12-07 when `lake-kayaks.jpg` replaced it (#73).

Rejected:
- `PuvcYLKXLQg` (kayak racks): legible brand names on the kayaks (PERFECT, HALAO, BORNEO). Excluded by Terms §5.
- `dvuHNTJxIsg` (espresso): a red label on the machine is partly legible. Not used.
- Kayak search on 2026-12-07 (#73), API queries "kayak", "kayak lake", "kayak on water", "empty kayak", "kayak shore", "canoe kayak dock". Most results show people paddling and were skipped. Candidates without people that were checked by eye and rejected:
  - `WYmqmY5G5uc`: legible "Crescent Kayaks" and "Splash" on the hulls.
  - `AslEILhfEj8`: legible "Sand Sea Resort" with a phone number, and "feelfree".
  - `JXjguM-G8ic`: legible "Mission" on the hulls.
  - `Y2segikai5g`: legible "Ocean Kayak" and "Tetra".
  - `VZ65W7xNDIE`: legible "ITIWIT", and people on the beach.
  - `6z5O9gIzn7Y`: lettering on the hull and the paddle.
  - `pyY-_SVXKQY`: two distant paddleboarders. Not chosen.
  - `i85UtQ4VL3Y`: clean (three orange kayaks on a sea beach), but a sea scene. The card is a lake paddle, so `k2qL6WKbV0E` was chosen.

Still open:
- The Stitch photos on Google's CDN stay excluded (above).
- The Loop mark and the name "Sidequest" still need trademark clearance.
