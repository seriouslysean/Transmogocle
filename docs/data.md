# Data

`TransmogocleDB`, account-wide.

| Key | Holds |
|---|---|
| `schema` | Saved data layout number (1) |
| `enabled` | Enable Transmogocle. Absent means on |
| `marks` | Mark Appearances: `uncollected`, `other` or `all`. Absent, or a value no stop has, means `uncollected` |

- A working-build save may still hold `ownedChecks`, the checkbox "Mark Appearances" replaced. Nothing reads it. Only the owner's working-build saves hold it, so no step drops it.
