# creally_gangs v10 security/performance review

## Summary

v10 adds traphouses, Protection Money collection, Respect/tagging, and turf drug sale price multipliers.

## Security notes

### Server-side validation included

- Traphouse farming validates gang, grade, distance, cooldown, and inventory result.
- Traphouse processing validates gang, grade, distance, recipe, item counts, removes inputs server-side, checks output carry capacity before removing inputs, then removes inputs and adds outputs server-side.
- Protection Money collection validates gang, grade, collection spot distance, turf ownership, and available balance.
- Tagging validates gang, distance, item requirement, cooldown, and turf.
- Drug sale multiplier is exported server-side and validates gang/turf ownership on the server.

### Existing external risk

qbx_drugs still has the known risk of trusting the client-sent `price` unless you harden the qbx_drugs sale event. v10 only provides a multiplier export; it does not fix qbx_drugs price trust by itself.

### Compatibility choice

The DB field remains `influence` while UI/config uses Respect. This avoids breaking existing turf rows.

## Performance notes

- Protection Money loop runs every 60 seconds and checks configured turfs only.
- Traphouse, tagging, and protection actions are event-driven.
- No per-frame server loops were added.
- Client target zones are created once on resource start.
- Existing stash logs still use ox_inventory hooks and cooldown throttling.

## Recommended follow-up

- Add Discord logging for traphouse processing and Protection Money collection.
- Harden qbx_drugs by recalculating sale price server-side.
- Add per-gang traphouse upgrade effects if desired.
