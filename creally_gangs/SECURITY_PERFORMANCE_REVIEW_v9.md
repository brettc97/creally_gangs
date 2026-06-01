# Security and Performance Review - creally_gangs v0.9.0

## Security review

### Server-side authority

The new systems do not trust client-side rank, gang, price, item, or distance data.

Server-side checks are present for:

- black market access
- black market purchase item/rank/price
- gang upgrade purchase and boss rank
- gang war declaration and boss rank
- police raid eligibility
- stash access
- turf capture access
- offline roster management

### Money handling

Black market purchases remove dirty money server-side before adding the item. If the inventory add fails, a refund is attempted.

Gang upgrades and war declarations use an atomic SQL balance update:

```sql
UPDATE creally_gang_data SET balance = balance - ? WHERE name = ? AND balance >= ?
```

This prevents two simultaneous purchases from overspending the same gang balance.

### SQL injection

New SQL queries use parameterized placeholders for user-controlled values.

The offline roster module already uses configurable table/column names. Those are config-controlled, not player-controlled.

### Abuse prevention

Black market purchases validate distance to the market server-side.

Boss-only systems validate boss grade server-side.

War declaration blocks:

- same-gang wars
- invalid defender gang
- duplicate active war
- cooldown after previous war
- insufficient online members
- insufficient gang balance

Raid polish blocks:

- insufficient police online
- missing required raid item when enabled
- unauthorized jobs
- too far from stash

### Remaining security notes

1. `qbx_drugs` still trusts the client-provided sale price in the original drug script. That should be hardened separately by recalculating sale price server-side.
2. Death/kill influence is only as trustworthy as the death event source. Keep the kill bridge server-side.
3. If `black_money` is not a valid qbx_core money type on your server, use `Config.Economy.mode = 'item'` or verify the fallback item exists.
4. Gang war score depends on the death bridge. If baseevents reports killer IDs incorrectly, wire qbx_medical directly instead.

## Performance review

### Loops

The resource uses low-frequency loops only:

- passive turf income loop: every 60 seconds
- war expiry loop: every 60 seconds

There are no server-side per-frame loops.

### Database writes

Writes happen only on actions:

- stash deposit/withdraw
- turf influence change
- turf payout
- boss withdrawal
- upgrade purchase
- war declaration/score/end
- roster edits
- black market purchases

Stash logging includes a short cooldown per player/gang/action/item to reduce spam from rapid item movement.

### Client target zones

Black market and existing interaction zones are ox_target zones, not manual marker loops.

### Cache usage

Gang data, turf data, upgrades, and active wars are cached server-side and only persisted on action changes.

### Potential performance considerations

1. Stash logs can grow quickly on busy servers. Consider pruning old `creally_gang_logs` rows after 30-90 days.
2. War event logs can grow during high-population wars. Consider periodic pruning.
3. If you add many gangs/turfs, target zones remain okay, but avoid dozens of overlapping large turf radii.
4. Passive income and war loops are fine at 60 seconds. Do not reduce them to sub-10-second intervals.

## Recommended next hardening

1. Recalculate qbx_drugs sale price server-side.
2. Add Discord webhook rate-limiting if webhook logs are enabled later.
3. Add optional per-player black market purchase cooldown.
4. Add gang-war kill anti-farm rule, such as one score per killer/victim pair every 5 minutes.
