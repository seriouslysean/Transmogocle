# Development

## Setup

- Copy a build into the game with `scripts/deploy-mac` or `scripts/deploy-deck`, never a link. Each runs the checks first and stamps the copied TOC with the commit and time.
- A new addon folder shows in the game after a restart. After that, `/reload` loads each copy.

## Checks

- `scripts/check` runs the toolkit's shared module check. CI runs the same.
- A pre-push hook in the machine's own git config runs it at each push. Run it by hand first where there is none.

## Working build

- `Troubleshooting.lua` holds the probes. The TOC's debug block keeps it out of every tagged build.
- Its `-- question` lines name what each probe is there to answer.
- `Core.lua` starts the log and gives the settings on its `state` line.
- `Marks.lua` times each surface's pass with `Timed`. A release calls the pass itself.

## Development commands

- `/transmogocle help` lists them. A tagged build has none.
- `/boltgrip log` shows each addon's lines from this session, and `log all` adds the saved sessions. `log clear` removes the saved sessions and keeps this session's first line. A working build then writes its `builds` line again. The log is written at `/reload` or logout.
