# creally_gangs v10.2 it-drugs integration review

## What changed

The duplicate built-in farming/processing gameplay from v10 was removed/disabled.

creally_gangs now provides an integration layer for it-drugs:

- access checks
- traphouse location checks
- traphouse doorlock controls
- Respect rewards
- logs
- drug sale price multiplier

## Security

- it-drugs actions must call creally_gangs server exports from server-side code.
- Do not trust client-triggered events for giving Respect or money.
- CanUseITDrugs validates gang membership and traphouse proximity server-side.
- ApplyDrugSaleBonus calculates multiplier server-side from player location, gang, and turf ownership.

## Performance

- No new server loops.
- No duplicate farming/processing targets are needed.
- The traphouse target is a simple access/control point only.
- Respect changes happen only when it-drugs calls the integration exports.
