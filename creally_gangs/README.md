# creally_gangs v0.2.0

QBX-native gang system starter configured for your KTS setup.

## Your current config

- KTS stash: `vec3(387.79, -2044.77, 22.44)`
- KTS boss menu: `vec3(371.15, -2041.11, 21.19)`
- KTS turf center: `vec3(346.66, -2050.21, 20.64)`
- KTS turf radius: `10.0`
- Stash slots: `100`
- Stash weight: `500000`
- Capture time: `10 minutes`
- Capture cooldown: `20 minutes`
- Minimum gang members online: `2`
- Required capture grade: `2`
- Drug sale Respect: `1`
- Kill Respect: `2`
- Death loss: `2`
- Passive income: `$15000` every `24 hours`
- Shared garage: disabled
- ox_doorlock: placeholder enabled, needs your door IDs

## Important dirty money note

You entered `black_money`, so the config uses:

```lua
Config.Economy = {
    mode = 'qbx_money',
    moneyType = 'black_money',
    item = 'black_money',
    fallbackToItem = true
}
```

If your qbx_core does not support `black_money` as a money type, the resource will try to give an ox_inventory item named `black_money`.

## Install

1. Drop `creally_gangs` into your resources.
2. Run `sql/creally_gangs.sql`.
3. Ensure it after dependencies:

```cfg
ensure oxmysql
ensure ox_lib
ensure qbx_core
ensure ox_inventory
ensure ox_target
ensure ps-dispatch
ensure creally_gangs
```

4. Add admin ACE:

```cfg
add_ace group.admin creallygangs.admin allow
```

## Test commands

```txt
/cg_setgang [id] kts 4
/cg_info
/cg_turfowner kts_forum_drive kts
```

Example:

```txt
/cg_setgang 1 kts 4
```

## Admin commands

```txt
/cg_setgang [id] [gang] [grade]
/cg_removegang [id]
/cg_turfowner [turf] [gang|none]
/cg_info
```

## Exports

```lua
exports['creally_gangs']:GetPlayerGang(source)
exports['creally_gangs']:HasGang(source, 'kts')
exports['creally_gangs']:HasGangPermission(source, 'stash')
exports['creally_gangs']:GetTurfOwner('kts_forum_drive')
exports['creally_gangs']:IsTurfOwnedBy('kts_forum_drive', 'kts')
exports['creally_gangs']:AddTurfRespect('kts_forum_drive', 'kts', 5, 'custom_event')
exports['creally_gangs']:RegisterDrugSale(source)
exports['creally_gangs']:RegisterKillDeath(killerSource, victimSource)
exports['creally_gangs']:AddGangBalance('kts', 15000, 'admin_bonus')
exports['creally_gangs']:CanAccessGangDoor(source, 'kts')
```

## Still needed

1. Your exact KTS rank labels.
2. Your exact `qbx_drugs` payout event/function so the export can be placed in the correct file.
3. Your exact death/kill event from qbx_medical/qbx_ambulancejob/baseevents.
4. Your ox_doorlock KTS door IDs or door config.

## Notes

This version fixes the Lua shorthand issue from v0.1.0 and uses Qbox group exports to read gang membership/grade.


## v0.3.0 boss menu management

Added online boss management:

```txt
Invite nearby player
View online members
Promote online member
Demote online member
Kick online member
```

This is intentionally online-only for now. Offline member management should be added later with a careful database adapter after confirming your exact qbx_core players table structure.

## Admin ACE simplification

The admin commands are now registered with `restricted = false`, so they only use:

```cfg
add_ace group.admin creallygangs.admin allow
```

You no longer need separate `command.cg_setgang` ACE entries unless you change the commands back to restricted.


## v0.3.1 SetGang safety fix

`/cg_setgang`, `/cg_removegang`, invite, kick, promote, and demote now call `CG.SetPlayerGang()`.
This first checks that the target player is online and then uses `player.Functions.SetGang()` instead of blindly calling the qbx_core export.
This prevents qbx_core `player.lua` nil-player errors when the wrong server ID is used or the target disconnects.


## v0.4.0 block status UI

Added live block status data and menus:

```txt
Boss Menu > Blocks
Check Block target option
Current owner
Respect by gang
Capture cooldown remaining
Capture duration / required grade / member requirement
Passive income amount
Next payout countdown
Recent block Respect events
```

This reads from the server cache/database, not the default config owner, so `/cg_turfowner` changes show correctly in-game.


## v0.5.0 qbx_drugs integration pass

Added:

```txt
integrations/qbx_drugs/patch_snippet.lua
integrations/qbx_drugs/cornerselling.lua
integrations/qbx_drugs/README.md
/cg_testdrugsale [amount]
/cg_addRespect [turf] [gang] [amount] [reason]
```

### qbx_drugs hook

After a successful corner sale, qbx_drugs can call:

```lua
exports['creally_gangs']:RegisterDrugSale(source)
```

This adds the configured `drugSaleGain` Respect to the turf the player is standing in.

### Admin/debug testing

```txt
/cg_testdrugsale
/cg_testdrugsale 5
/cg_addRespect kts_forum_drive kts 1 drug_test
```

These commands are admin-only through:

```cfg
add_ace group.admin creallygangs.admin allow
```

Use these to test block Respect without needing a real drug sale.


## v0.6.0 combined stash logs + death Respect pass

Added in one combined build:

```txt
Automatic ox_inventory stash deposit logs
Automatic ox_inventory stash withdrawal logs
baseevents:onPlayerKilled bridge
server-side death/kill bridge event
/cg_testkill [killerId] [victimId]
```

### Stash logs

Moves into/out of configured gang stashes are logged into:

```sql
creally_gang_logs
```

Boss menu recent logs will show:

```txt
stash_deposit
stash_withdraw
```

### Death Respect

If `baseevents` is running and your death system triggers it, kills inside a configured turf will affect block Respect:

```txt
killer gang: +killGain
victim gang: -deathLoss
```

Current KTS values:

```txt
killGain = 2
deathLoss = 2
```

### Manual death integration

If your medical/death system does not use baseevents, add this server-side where killer/victim are known:

```lua
TriggerEvent('creally_gangs:server:registerKillDeath', killerSrc, victimSrc, nil, 'qbx_medical')
```

or:

```lua
exports['creally_gangs']:RegisterKillDeath(killerSrc, victimSrc)
```

### Test command

```txt
/cg_testkill [killerId] [victimId]
```

Both players need to be online. The victim needs to be inside a configured turf unless you pass a turf name through code.


## v0.7.0 ox_doorlock gang doors pass

Added:

```txt
client/doorlock.lua
server/doorlock.lua
integrations/ox_doorlock/README.md
/cg_neardoor
/cg_doorstate [gang] [0|1]
Boss Menu > Gang Doors
Police raid auto-unlock for configured doors
```

### KTS setup

Use `/doorlock` to create/edit KTS doors and add group `kts` with the minimum grade you want.

Then stand near each configured door and run:

```txt
/cg_neardoor
```

Add the printed IDs here:

```lua
Config.Gangs.kts.doorlocks.ids = { 12, 13 }
```

Bosses can then lock/unlock doors from the gang boss menu.


## v0.8.0 offline member management

Added:

```txt
Boss Menu > Full Roster
Online/offline member list
Promote offline member
Demote offline member
Kick offline member
Configurable Qbox player_groups table names
```

Offline management uses Qbox's persistent group table by default:

```lua
Config.OfflineMembers = {
    playerGroupsTable = 'player_groups',
    playersTable = 'players',
    groupType = 'gang'
}
```

Safety rules:

```txt
Bosses cannot kick/promote/demote themselves
Bosses cannot manage equal or higher ranks
Bosses cannot promote someone to their own grade by default
Online members are updated through QBX player functions
Offline members are updated directly in player_groups
```

If the roster menu reports a table/column error, check your Qbox SQL schema and adjust `Config.OfflineMembers`.


## v0.8.1 offline roster schema hotfix

Changed offline roster default from `player_groups.name` to `player_groups.group`, which is the common Qbox schema shape.

Added configurable columns:

```lua
Config.OfflineMembers.citizenIdColumn = 'citizenid'
Config.OfflineMembers.groupColumn = 'group'
Config.OfflineMembers.typeColumn = 'type'
Config.OfflineMembers.gradeColumn = 'grade'
Config.OfflineMembers.playersCitizenIdColumn = 'citizenid'
Config.OfflineMembers.charInfoColumn = 'charinfo'
```

Added debug command:

```txt
/cg_rosterschema
```

If the roster still fails, run that command and copy the server-console output. Full SQL errors are now printed to server console instead of only showing a short ox_lib notification.


## v0.9.0 expansion layer

Added together:

```txt
Gang black market
Gang upgrades
Gang wars
Police raid polish
Security/performance review document
```

New SQL tables:

```txt
creally_gang_upgrades
creally_gang_wars
creally_gang_war_events
```

Run the updated SQL file before using v0.9.0:

```txt
sql/creally_gangs.sql
```

New config sections:

```txt
Config.BlackMarket
Config.Upgrades
Config.Wars
Config.RaidPolish
```

New files:

```txt
server/blackmarket.lua
server/upgrades.lua
server/wars.lua
server/raid_polish.lua
client/blackmarket.lua
client/upgrades.lua
client/wars.lua
client/raid_polish.lua
SECURITY_PERFORMANCE_REVIEW_v9.md
```

Important: since only KTS exists right now, Gang Wars will not have a valid enemy gang until a second gang is added to `Config.Gangs`.


## v10 Traphouse / Respect / Protection Money pass

See `integrations/v10_traphouse_respect/README.md` and `SECURITY_PERFORMANCE_REVIEW_v10.md`.


## v1.0.1 hotfix

Fixed client-side Protection Money error:

```txt
attempt to index a nil value (global 'os')
```

The server now calculates `secondsUntilNext`; the client no longer calls `os.time()`.


## v1.0.2 it-drugs integration

Removed/disabled built-in traphouse farming and processing gameplay.

creally_gangs now expects `it-drugs` to handle planting, harvesting, processing, and NPC selling. This resource provides:

```txt
it-drugs access checks
traphouse proximity requirements
Respect rewards from it-drugs actions
drug sale turf multiplier
traphouse door controls
```

See:

```txt
integrations/it-drugs/README.md
SECURITY_PERFORMANCE_REVIEW_v10_2.md
```


## v1.0.3 Blocks minimap layer

Added minimap/map colored block blips.

Player-facing terminology now uses:

```txt
Blocks
Respect
Protection Money
```

Internal database/exports may still use `turf` / `influence` for compatibility.

KTS is configured as red for testing:

```lua
Config.BlockMap.gangColors = {
    kts = 1
}
```

Refresh command:

```txt
/cg_refreshblocks
```


## v1.0.4 companion qbx_drugs patch

Added ready-to-copy qbx_drugs companion files under:

```txt
integrations/qbx_drugs/server/cornerselling.lua
integrations/qbx_drugs/client/gangblock_cornerselling.lua
integrations/qbx_drugs/GANG_BLOCK_CORNERSELLING_INSTALL.md
```

These files are not loaded by creally_gangs. Copy them into qbx_drugs to activate the walking buyer behavior.


## v1.0.5 Square Block Map Overlays

Block map visuals now use square/rectangle `AddBlipForArea` overlays instead of circular `AddBlipForRadius` zones.

KTS is configured as a red 75x75 square for testing:

```lua
mapArea = {
    shape = 'square',
    width = 75.0,
    height = 75.0,
    rotation = 0.0
}
```

This is visual-only and does not change gameplay radius/capture/selling logic.


## v1.0.6 Traphouse UI + Allies / Enemies

Fixed the boss-menu **Gang Traphouses** option. It now opens a proper traphouse list and detail menu.

Added a boss-menu **Allies / Enemies** option. Bosses can mark configured gangs as Ally, Enemy, or Neutral.

Also corrected the malformed `fxmanifest.lua` line from the v10.5 package and removed client-side `os.time()` from the wars UI.


## v1.0.7 Protection Money Collection Fix

Fixed Protection Money collection appearing to do nothing.

The collection UI now uses a callback, displays success/failure locally, refreshes the menu after collection, disables rows with no money available, and auto-creates the `creally_protection_money` table.


## v1.0.8 Player Protection Money Payout

Protection Money now pays the player who collects it by default:

```lua
Config.ProtectionMoney.depositToGangBalance = false
```

Set it back to `true` if you want collections to deposit into the gang balance instead.


## v1.0.9 Leaderboard + /gangmenu

Added `/gangmenu`.

Gang members can now view:
- My Stats
- Gang Leaderboard
- Blocks
- Boss Menu, if they have boss access

Tracked member stats:
- Rival Gang Member Kills
- Drugs Sold
- Drug Deals
- Blocks Taken

Stats are stored in `creally_gang_member_stats`, which is created automatically on resource start.


## v1.0.10 Gang Creator NUI + Commands

Added admin-only gang creation.

Commands:
- `/creategang` opens the NUI creator.
- `/gangcreator` opens the NUI creator.
- `/creategang [gang_id] [Label]` quick-creates a gang at your current location.

Created gangs are persisted in `creally_created_gangs` and reloaded on resource restart.


## v1.0.11 Dirty Money Deposit + Logs Tab

Added **Deposit Dirty Money** to the gang balance menu. Members can deposit dirty money into the gang balance from `/gangmenu`; withdrawals remain boss-only.

Moved boss-menu logs into their own **Gang Logs** tab instead of populating the main boss menu.


## v1.0.12 Boss Menu Syntax Fix

Fixed a `client/menu.lua` syntax issue from v1.0.11 where an extra `end` closed the boss menu event before `lib.registerContext`.

Also confirmed **Gang Logs** is now its own boss-menu tab.


## v1.0.13 Clean Menu Rebuild

Rebuilt `client/menu.lua` cleanly to fix the broken boss menu syntax from v1.0.11/v1.0.12.

This keeps:
- Boss Menu
- Gang Balance deposit/withdraw submenu
- Gang Logs tab
- Traphouses
- Allies / Enemies
- Blocks
- Leaderboard
