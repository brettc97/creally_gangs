# Security / Performance Review - v1.0.9

## Leaderboard

Stats are server-authoritative.

The client can only request to view stats. It cannot submit leaderboard values.

Stats are recorded from existing server-side events/functions:

```lua
CG.RegisterKillDeath
CG.RegisterDrugSale
creally_gangs:server:finishCapture
```

The admin-only `/cg_addstat` command requires the existing `creallygangs.admin` ACE.

## /gangmenu

`/gangmenu` uses server callbacks to verify the player is in a configured gang.

Boss menu access remains gated by existing boss-grade checks.

## SQL

The stats table uses a primary key of:

```sql
(citizenid, gang)
```

This keeps stats separated if a character changes gangs.
