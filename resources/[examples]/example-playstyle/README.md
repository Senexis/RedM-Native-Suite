# Playstyle Example

Red Dead Online's Defensive and Offensive playstyles, run in the example and shown with Native
Playstyle's passive icon. native-playstyle only shows the icon (a handle with `visible` and
`state`) and posts the game's tickers when asked; everything else is here, written for a server
to copy:

- `client/playstyle.lua`: the five modes, the delays, the game's passive flag, revoking Defensive
  when the player hurts another player, the tickers and sounds, and remembering the playstyle in
  the KVP.
- `server/main.lua`: every player's mode in their state bag (`Player(source).state.playstyle`),
  and the server's switches.
- `config.lua`: the delays and what each part does.

## Setup

```
ensure native-lib
ensure native-playstyle
ensure example-playstyle
```

## Commands

| Command | What it does |
| --- | --- |
| `/playstyle` | Prints the commands in the F8 console. |
| `/playstyle defensive` | Asks for Defensive: the icon pulses, then stays after 30 seconds. |
| `/playstyle offensive` | Asks for Offensive: the icon pulses, then hides after 30 seconds. During the 30 seconds to Defensive, it cancels them. |
| `/playstyle instant` | Switches to the other playstyle at once. |
| `/playstyle revoke` | Takes Defensive away: the icon shows red for 3 seconds. |
| `/playstyle block` | Turns on or off blocking every switch. |
| `/playstyle icon <style>` | Shows the icon as `pending`, `defensive` or `revoked`, or hides it with `off`. `reset` shows the playstyle again. |
| `/playstyle state` | Prints the mode, the time left and the icon. |
| `/playstyles` | Lists every player's playstyle, from the server. |
| `/playstyle_server <defensive\|offensive\|revoke>` | Switches you from the server. Add `force` to go through a block. |
