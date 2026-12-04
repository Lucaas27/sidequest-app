# Notice: software factory tooling

The files under `factory/` (scripts, tests, `config.json`, `checks.sh`, the
dashboard) and `.claude/agents/` and `.claude/skills/factory/` are adapted from
ZazenCodes Software Factory v2.

- Upstream: https://github.com/zazencodes/zazencodes-season-3
- Commit: `f5907928e6421be6957d6b82676102f0756d3ce2`
- Path: `src/software-factory-claude-code-v2/`
- Licence: GNU General Public License, version 3. The full text is in
  `factory/LICENSE-upstream-GPL-3.0`.

This tooling is development infrastructure. It is not part of the Sidequest app:
the Flutter build does not bundle `factory/`, `.claude/` or `design/` (see
`pubspec.yaml` and `docs/design/ASSET_RIGHTS.md`). Nothing under `factory/` is
shipped to users.

Before any of this tooling is included in a distributed build, or copied into
code the app ships, the user must review the GPLv3 obligations for that
distribution. Those obligations are not decided here.
