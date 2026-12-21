# Configuration

Server owners set timings and interrupts in `native-documents/config.lua`.

| Setting | Default | Meaning |
| --- | --- | --- |
| `Config.loadTimeoutMs` | `10000` | How long the journal's flow block and pictures may take to load; past it the document closes with `"error"`. |
| `Config.showTimeoutMs` | `5000` | How long the player may take to take the document out; past it the document closes with `"error"`. |
| `Config.putAwayTimeoutMs` | `3000` | How long putting the document away may run before the player's tasks are cleared. |
| `Config.notifyDurationMs` | `4000` | How long the notice stays that tells the player why a document doesn't open or closed. |

## Library settings

`config.lua` calls the method of each [library setting](/lib/guide/settings) the resource
changes; every other one keeps the library's default. Its [interrupts](/lib/guide/interrupts)
are the `"menu"` preset. An open's `interrupts` option changes them for that open; a document
opened with `read = false` checks none.

## Convars

| Convar | Meaning |
| --- | --- |
| `native_documents_debug 1` | Turns on debug warnings. |
| `native_documents_trace 1` | Prints each document's steps to the F8 console. |
| `native_documents_damage_check` | How damage is noticed: `event` (default), `natives` or `health`. |
| `native_documents_combat_check` | What counts as combat: `enemies` (default), `game` or `either`. |

Set them with `setr` in `server.cfg`, or in the client console.
