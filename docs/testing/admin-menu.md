# Admin menu

Round 3 of the admin menu example (`/admin_menu`). Round 1 (2026-11-30) passed most of sections
A to J alone, the retests of its fixes passed after a relaunch, and round 2 passed Coordinates >
Back, `wagon02x`, the player peak, Show Position and the inspector's text, the horse and vehicle
steps (Spawn Vehicle after its fix), the weapons, Guarma, Resources' search and Super Run, then
Freeze Time, Noclip and Freecam; see [in-game-results.md](../notes/in-game-results.md) (Admin menu
1 to 4). This round has the halves
not seen yet and what is still not run: the second player (K), the permissions (M), most toggles
(L) and a few single steps.

Many natives are called by name for the first time here: for every step of B, E and L, say
whether nothing happened at all.

**K needs a second player** (a second RedM client on another account, not an admin). Section M
needs the server console.

Setup as in the [README](README.md) (the `adminmenu` ace and the two `add_principal` lines).

Note: after a chat command the chat panel stays up at the top left and covers the core's
notices, so round 1 missed several (AD88's "Report #N sent", AD94's reply, AD95's "closed your
report"). Type commands in F8 where you can, or wait for the chat panel to fade before reading a
notice.

## Halves not seen yet

| Id | Do | Question |
| --- | --- | --- |
| AD67 | Play Animation's default, Play; then Yourself > Cancel Animation | Cancel stops it? (The idle played.) |
| AD70b | `/admin_menu inspect` on a horse, aim at something | Print and Delete show? (Round 2: on foot only; the text and the red line showed.) |
| AD82 | after two hours on, or as long as you can, Players > your row > Info | Session like "1 h 6 min" or "45 min", exactly two hours as "2 h" (no "0 min")? |

## Not run yet

| Id | Do | Question |
| --- | --- | --- |
| AD4 | type `/admin_menu ` in chat, by hand | Suggestions for `noclip`, `freecam`, `inspect` and `help`? (The F8 half passed; the test driver's chat typing always sends Enter.) |
| AD34 | Teleport; with the menu open, set a waypoint on the map, come back | The row enables by itself; Teleport lands you at the waypoint on the ground? |
| AD43 | just after joining (no horse ridden), Bring Horse | "You have no horse nearby that you rode." red? |
| AD61 | spawn a ped and a chair (section F), Range 50 m, All, hold Clear | Both go; you and your horse stay? |
| AD68 | Developer, Interior and Scenario, sitting on a chair (a scenario) | Scenario names it, and both update every second; Print writes them to F8? (Interior read 68098 inside the Valentine station and Outside on a balcony.) |
| AD77 | Players, Sort Name, Distance, Session; Direction on each | Direction turns the order around and the tooltip follows? |
| AD78 | Players, sorted by Session, search your name | Sort shows Relevance; clear the search: Session again? |

## Kept between restarts

| Id | Do | Question |
| --- | --- | --- |
| RM11 | Developer, Format to another format; close, `/admin_menu`, Developer. With the second player (section K): their row, Moderation, Ban Length to 1 Week, Back, then Moderation again | Format kept its choice? Ban Length still on 1 Week? |

## K. Two players

The second player is not an admin and does not have the permission.

| Id | Do | Question |
| --- | --- | --- |
| AD108 | `/admin_menu` | Subtitle "2 Players Online", Players shows a **2** number badge? |
| AD109 | Players, their row, Info | Their Health, Stamina, Dead Eye, Speed and Distance show within two seconds and follow them? |
| AD110 | Filter Nearby; have them walk farther than 100 m and back | They leave and come back on the list within a second or two, the Filter row keeping focus? |
| AD111 | Sort Distance, have them move | The list keeps itself in order as distances update (once a second), distances in your units? |
| AD112 | their row, Actions | Teleport, Heal, Freeze, Spectate, Send Message, Weapons, Moderation, Troll? Teleport > Go to Player: you land next to them? |
| AD113 | walk away, Bring Player; then Send Back | They land next to you, told who brought them; Send Back returns them? |
| AD114 | no waypoint, Send to Waypoint; then set one elsewhere | Grayed with "Set a waypoint on the map first." red; then they land at your waypoint, told you sent them? |
| AD115 | have them drive a wagon, Ride Along | You sit in a free seat? |
| AD116 | Freeze: Enable, then Disable | They can't move, then can; they are told; the row follows? |
| AD117 | Spectate | SPECTATING follows them with live stats; Stop Spectating (or Back) puts you back? |
| AD118 | Send Message `Hi` | They see your name and "Hi"? |
| AD119 | Weapons > Give Weapon > Repeaters > Carbine Repeater; then hold Remove Weapons | They get a carbine; then lose all? |
| AD120 | Troll | Sixteen trolls, Make Drunk to Kill (Bolas before Kill), each held? Haunt, Jump Scare, Buck Off (on a horse) do what they say? Bolas wraps them and they fall, nobody seen throwing? |
| AD121 | World, Player Blips: Enable | A blip "[id] name" follows them, also with the menu closed? |
| AD122 | Player Names: Enable, then off and on a few times | "[id] name" over their head near you, not far away; goes away every time, no `SCRIPT ERROR` (such as native 839bfd7d7e49fe09)? |
| AD123 | World, Weather Snow; have them rejoin | They see snow, also after rejoining? Set Natural. |
| AD124 | they type `/report <your id>` and `Testing` | Reported Player shows you, Reporter them? |
| AD125 | Moderation, Warn them with a reason | A "WARNING" shard with your name and reason? |
| AD126 | Moderation, Kick, type a reason | A dialog "Kick <name>?" with the reason; Kick drops them with "Kicked by" your name and the reason; they can rejoin? |
| AD127 | Moderation, Ban: step to 1 Hour, Ban, type a reason | A dialog "Ban <name> for 1 Hour?"; confirm drops them with the ban message (reason, your name, when it ends, ban number)? The lengths read "1 Hour", "1 Day", "3 Days", "1 Week" with the right plural? |
| AD128 | have them try to join | Refused with the same ban message? |
| AD129 | Server, Bans; hold Lift | Listed with about "1 Hour" left; lifted, they can join? |
| AD130 | Server, Closed to New Players: Enable; have them rejoin | Refused with "closed to new players"? Disable. |
| AD131 | Server, Whitelist: Enable on the Requests tab; have them try to join | Refused; you get "asks to join the whitelisted server"; Requests lists them? |
| AD132 | Allow their request, have them join | They get in and are on Allowed? Disable the whitelist. |
| AD133 | their Moderation, Admin: Enable | Admin reads Yes, they can open `/admin_menu` within a few seconds? |
| AD134 | Admin: Disable | They lose it again? |
| AD135 | have them leave; Players, Recent, their row | Their name; Actions has Moderation only; Info has Play Time, First Seen, Last Seen ("just now"), Identifiers? Recent shows times like "5 min ago"? |
| AD136 | (them back on) Server, Kick Everyone, a reason, confirm | They are dropped and you stay? |
| AD137 | the first menu's subtitle alone again | "1 Player Online"; with them "2 Players Online"? |

## L. Toggles

Round 1 passed No Ragdoll (AD140), Hide HUD (AD153), the Horse & Vehicle toggles' layout (AD154)
and the horse toggles' badge (AD163); round 2 Super Run (AD139). Turn each toggle off again
after its step unless it says otherwise. Tabs switch with the game's tab buttons.

| Id | Do | Question |
| --- | --- | --- |
| AD138 | Yourself, Toggles, Body, Full Bars on; run until stamina drops, get hurt a little | Health and stamina bars (the outer parts) fill again right away, dead eye too? |
| AD141 | Steep Slopes; walk up a hill you would slide down | You keep climbing? |
| AD142 | Super Punch; punch an NPC | One punch knocks them out or worse? |
| AD143 | Endless Eagle Eye; use Eagle Eye | It stays on, tracks shown; turning the toggle off ends it? |
| AD144 | Always Clean; roll in mud or water | You stay clean and dry? |
| AD145 | Weapons tab: Infinite Ammo, Infinite Clip; fire a revolver without stopping | Ammo never runs out; never reloads? |
| AD146 | Perfect Aim; shoot from the hip | No spread? |
| AD147 | Clean Weapons; a dirty weapon | Clean within a second? |
| AD148 | Others tab: Invisible | Nobody sees you (ask the second player if you have one)? |
| AD149 | Ignored; start a fight near NPCs | NPCs and lawmen leave you alone? |
| AD150 | No Hogtying; the second player knocks you down and tries to hogtie you | No hogtie prompt for them? |
| AD151 | No Melee; the second player or an NPC attacks with fists or a knife | They can't grab, punch or take you down? |
| AD152 | Auto Teleport; set a waypoint | You are taken there? |
| AD155 | riding: Horse God Mode, shoot it | No damage? |
| AD156 | Horse Super Run; gallop | Far faster? |
| AD157 | Full Bars and Full Cores; gallop far | Stamina and health stay full? |
| AD158 | Always Clean; mud or a river | Stays clean? |
| AD159 | No Ragdoll; ride into a tree at full speed | It doesn't fall? |
| AD160 | Steep Slopes; ride up a steep slope | It keeps climbing? |
| AD161 | Always Calm; near a bear or gunfire | It doesn't panic or buck you off? |
| AD162 | Flaming Hooves; gallop; then off | A trail of fire; it stops? |
| AD164 | a wagon: Vehicle God Mode, shoot it and its horses | Neither takes damage? |
| AD165 | Super Drive; Super Brake | Speeds up far faster; stops at once? |
| AD166 | Stay Hitched; crash hard | The horses never come loose? |
| AD167 | every toggle off, on, and off again | No `SCRIPT ERROR`, everything back to normal? |


## M. Permissions

| Id | Do | Question |
| --- | --- | --- |
| AD168 | server console `remove_ace group.admin adminmenu allow`, then `/admin_menu` | It opens with all eight rows grayed; Players reads "You need the adminmenu permission on this server." in red? |
| AD169 | Select on it, then move over the other rows | Nothing happens; every prompt but Back grayed; each row the same red reason? |
| AD170 | close, `/admin_menu noclip` | The notice "You need the adminmenu permission on this server." and no Noclip? |
| AD171 | `add_ace group.admin adminmenu allow`, `/admin_menu` | Within a second the rows are live (a short gray flash at first is fine: how long)? Players reads "Online and Recent"? |
| AD172 | open Players, Yourself, Teleport and World | Everything works as before (Waypoint grayed only without a waypoint)? |
| AD173 | with the menu **open**, `remove_ace group.admin adminmenu allow` | The menu stays as it is; close and reopen: grayed again? `add_ace` it back and reopen: normal? |
| AD174 | (second player) they `/admin_menu` and leave it open | All rows grayed with the red reason? |
| AD175 | you: their Moderation, Admin: Enable | On their screen, without closing, the rows turn live within a second or two, Players reads "Online and Recent", and Players fills in when they open it? |
| AD176 | Admin: Disable | Their rows gray again, with the red reason? |

## N. Flying and menus

| Id | Do | Question |
| --- | --- | --- |
| AD177 | Yourself > Noclip from the menu | Noclip stays on as the menu closes (it did not turn itself off at once)? |
| AD178 | while flying, `/admin_menu` | The menu opens, Noclip is off: you stand on the ground, solid and visible, and E mounts a horse, F enters a wagon? |
| AD179 | `/admin_menu noclip`, then Esc (pause menu) and back | Noclip off, the notice "Noclip off, as a menu opened", controls normal? |
| AD180 | `/admin_menu noclip`, then the satchel (B), the player menu, the catalog and a ledger or journal | Each turns Noclip off as it opens? |
| AD181 | `/admin_menu noclip`, then the weapon wheel (Tab) | Noclip off? (Say whether you want the wheel to leave it on.) |
| AD182 | AD178 to AD180 with Freecam | The view returns to the player, who can move, each time? |
| AD183 | Noclip on, then `restart example-admin-menu` in F8; again with Freecam | You are on the ground, solid, visible, can move, the view is yours and no fly prompts stay? |

## Questions

- For B, E and L: any step where nothing happened at all (natives called by name for the first
  time)?
- **AD171:** how long the gray flash lasted, if you saw one.
- Is anything from txAdmin, vorp_admin, rsg-adminmenu or qbr-adminmenu missing that you want?
- Do the confirm dialogs (kick, ban, delete) read well, and is "Hold to confirm." on the rows
  that still hold (Remove Weapons, Die, Clear, Lift, the trolls) the split you want?
