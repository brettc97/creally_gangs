# v1.0.7 Protection Money Collection Fix

## Fixed

Protection Money collection previously used a fire-and-forget server event:

```lua
TriggerServerEvent('creally_gangs:server:collectProtectionMoney', spotName, row.turf)
```

If the server rejected the collection or notification delivery failed, the click could appear to do nothing.

This version changes the UI to use a callback:

```lua
creally_gangs:server:collectProtectionMoneyCb
```

The server now returns a success/failure message directly to the client, and the client shows the notification locally.

## Also improved

- Collection menu refreshes after a collection attempt.
- Rows are disabled when nothing is available yet.
- Menu explains whether money goes to gang balance or the collecting player.
- The `creally_protection_money` SQL table is created automatically on resource start.
- Duplicate `/cg_addprotection` command in `server/admin.lua` was removed.
- `/cg_protection` client command added for quick menu testing near a collection spot.

## Test

1. Make sure KTS owns the Block:

```txt
/cg_turfowner kts_forum_drive kts
```

2. Add test money:

```txt
/cg_addprotection kts_forum_drive kts 15000
```

3. Stand at the KTS collection spot and open the target:

```txt
371.88, -2044.10, 21.19
```

4. Click the available row.

With default config:

```lua
depositToGangBalance = true
```

the collected money goes to the gang balance, not your pocket.
