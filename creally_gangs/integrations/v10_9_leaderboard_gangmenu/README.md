# v1.0.9 Leaderboard + /gangmenu

## Added

A member-facing gang menu:

```txt
/gangmenu
```

This opens:

```txt
My Stats
Gang Leaderboard
Blocks
Boss Menu, if the player has boss access
```

## Stats tracked

Per gang member:

```txt
Rival Gang Member Kills
Drugs Sold
Drug Deals
Blocks Taken
```

The UI displays turf captures as:

```txt
Blocks Taken
```

## How stats are recorded

### Rival Gang Member Kills

Recorded when:

```lua
CG.RegisterKillDeath(killerSrc, victimSrc, turfName)
```

is called and the killer/victim are in different configured gangs.

### Drugs Sold

Recorded when:

```lua
exports['creally_gangs']:RegisterDrugSale(src, amount)
```

is called.

The qbx_drugs companion patch now passes the sale amount into this export:

```lua
exports['creally_gangs']:RegisterDrugSale(src, amount)
```

If your live qbx_drugs file still calls `RegisterDrugSale(src)` without amount, stats will still count each sale as 1 drug sold.

### Blocks Taken

Recorded when a player successfully finishes a Block capture.

## SQL

The table is created automatically on resource start:

```sql
creally_gang_member_stats
```

It is also included in `sql/creally_gangs.sql`.

## Admin test command

```txt
/cg_addstat [id] [rival_kills|drug_sales|drugs_sold|blocks_taken] [amount]
```

Example:

```txt
/cg_addstat 1 drugs_sold 25
/cg_addstat 1 rival_kills 1
/cg_addstat 1 blocks_taken 1
```
