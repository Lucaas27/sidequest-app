# Decision (2026-12-15): Web builds drop the unused Lucide weight fonts

Recorded 1970-01-01 by the software factory, job `56a2e96e-9596-4570-91d4-a172a86fb94d`.

## Context

lucide_icons_flutter lists seven fonts, the app uses only the plain Lucide one, and the browser downloads every listed font before the first screen. The six weight fonts were 1.34 MB sent.

## Decision

web-preview.yml runs scripts/web/prune_unused_fonts.mjs on build/web after the build, then again with --check. The script refuses to prune if main.dart.js mentions Lucide100 to Lucide600. A Flutter test fails if lib/ imports a Lucide weight icon set.

## Consequences

Do not import lucide_icons_100.dart to lucide_icons_600.dart or lucide_icons_weights.dart. If a weight font is ever needed, remove it from the script first. Native builds are unchanged.
