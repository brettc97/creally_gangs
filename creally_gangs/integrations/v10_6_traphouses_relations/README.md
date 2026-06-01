# v1.0.6 Traphouse UI + Allies / Enemies

## Fixed: Gang Traphouses boss menu option

The boss menu had this action:

```lua
TriggerEvent('creally_gangs:client:openGangTraphouses', gangName)
```

…but no client event was registered for it. That is why clicking it silently did nothing.

This version adds:

```lua
creally_gangs:client:openGangTraphouses
creally_gangs:server:getGangTraphouses
```

The boss menu now opens a traphouse list and each traphouse can open its detail/door-control menu.

## Added: Allies / Enemies

Boss menu now includes:

```txt
Allies / Enemies
```

Bosses can set another configured gang as:

```txt
Ally
Enemy
Neutral
```

Relations are stored in:

```sql
creally_gang_relations
```

The table is created automatically on resource start, and is also included in `sql/creally_gangs.sql`.

## Exports

```lua
exports['creally_gangs']:GetGangRelation(gangA, gangB)
exports['creally_gangs']:AreGangAllies(gangA, gangB)
exports['creally_gangs']:AreGangEnemies(gangA, gangB)
```

`AreGangEnemies` returns true if either side marks the other as enemy.

`AreGangAllies` returns true only if both sides mark each other as ally.

## Also fixed

`fxmanifest.lua` was corrected back to:

```lua
fx_version 'cerulean'
```

The previous v10.5 package had a malformed `fx_` line.

`client/wars.lua` no longer uses `os.time()` client-side.
