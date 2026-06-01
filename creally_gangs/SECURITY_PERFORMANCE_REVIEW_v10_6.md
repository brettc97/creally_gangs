# Security / Performance Review - v1.0.6

## Traphouse UI

The new traphouse boss-menu callback verifies:
- the source player is in the requested gang,
- the source player has boss-menu grade,
- only configured traphouses for that gang are returned.

Door lock changes still use the existing server-side grade checks.

## Allies / Enemies

Relation changes are server-authoritative and require boss-menu access.

The client can request a relation change, but the server verifies:
- actor gang,
- boss grade,
- valid target gang,
- target is not the same gang.

Relations are stored in a small keyed table:

```sql
PRIMARY KEY (gang, target_gang)
```

No per-frame logic was added.

## Performance

Traphouse and relation menus are callback-driven only when opened.

The relation table is cached on resource start and updated when bosses change relations.

## Compatibility

Relations are one-sided by storage:
- KTS can mark another gang as enemy without changing the other gang's stance.
- Mutual alliance requires both gangs to mark each other as ally.

Helper exports are provided for future war/block/protection logic.
