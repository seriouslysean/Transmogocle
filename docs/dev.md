# Development

## Setup

- Turn on the pre-push hook once per clone with `git config core.hooksPath .githooks`, unless the machine's own pre-push hook already runs `scripts/check`.
- Copy a build into the game with `scripts/deploy-mac` or `scripts/deploy-deck`, never a link. Each runs the checks first and stamps the copied TOC with the commit and time.
- A new addon folder shows in the game after a restart. After that, `/reload` loads each copy.

## Checks

- `scripts/check` runs the toolkit's shared module check. The pre-push hook and CI run the same.

## Working build

- `Troubleshooting.lua` holds the probes. The TOC's debug block keeps it out of every tagged build.
- Its `-- question` lines name what each probe is there to answer.
- `Core.lua` starts the log and gives the settings on its session line.
- `Marks.lua` times each surface's pass with `Timed`. A release calls the pass itself.

## Development commands

- `/transmogocle help` lists them. A tagged build has none.
- `/boltgrip log` shows each addon's lines from this session, `log all` adds the saved sessions, and `log clear` empties them. The log is written at `/reload` or logout.
