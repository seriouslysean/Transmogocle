# Data

`TransmogocleDB`, account-wide.

| Key | Holds |
|---|---|
| `schema` | Saved data layout number (1) |
| `enabled` | Enable Transmogocle. Absent means on |
| `marks` | Mark Appearances: `uncollected`, `other` or `all`. Absent, or a value no stop has, means `uncollected` |
| `log` | The toolkit's log, one text a session |
| `logLevel` | The kind of build that wrote the log: `release`, `beta` or `working` |
| `characters` | How many characters the log has numbered |

`TransmogocleCharDB`, for each character.

| Key | Holds |
|---|---|
| `schema` | Saved data layout number (1) |
| `characterSettings` | Character Specific Settings. False means the character uses the account's options |
| `settings` | The character's own `enabled` and `marks`, once it has had its own |
| `character` | This character's number in the log |

- A beta's and a release's log write a character's number in place of its name. A working build's log names the character and numbers none.
- A working-build save may still hold `ownedChecks`, the checkbox "Mark Appearances" replaced. Nothing reads it. Only a working-build save holds it, so no step drops it.
