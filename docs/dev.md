# Development

## Setup

- Turn on the pre-push hook once per clone: `git config core.hooksPath .githooks`.
- Copy a build into the game with `scripts/deploy-mac` or `scripts/deploy-deck`, never a link. Each runs the checks first and stamps the copied TOC with the commit and time.
- A new addon folder shows in the game after a restart. After that, `/reload` loads each copy.

## Checks

- `scripts/check` runs the toolkit's shared module check. The pre-push hook and CI run the same.

## Working build

- `Troubleshooting.lua` sits in debug blocks. A checkout runs all of it.
- A tagged build is a tester build (toolkit `docs/rules.md`, "Tester build"). It keeps the lines in `module.testerKeep`, which lists none, and the kit's `state` line.
- `Appearance.lua` traces one line for each way it disagrees with the game on a shared look, and one for each source type the player can't collect.
- `Marks.lua` times each surface's pass and traces the roll items each roll pass marks.

## Development commands

- `/transmogocle help` lists them. A tagged build has none.
- `/boltgrip log` shows each addon's run, `log all` every addon's lines, and `log clear` empties them. The log is written at `/reload` or logout.
