# Security / Performance Review - v1.0.10

## Gang Creator

Gang creation is admin-only.

Server checks:
- existing `Config.AdminAce`
- gang ID sanitization
- duplicate gang IDs
- duplicate Block IDs
- coordinate clamping
- numeric clamping for stash/block settings

The NUI cannot directly create a gang. It sends the form to a server callback, and the server validates/builds the final payload.

## Persistence

Created gangs are stored in `creally_created_gangs` as JSON payloads.

The payload is only written by admin-only server callbacks.

## Runtime Sync

After creation, the server:
- applies the gang into Config runtime tables
- upserts Qbox gang data/grades
- seeds gang/turf SQL
- registers stashes
- syncs dynamic zones to clients
- refreshes Block map overlays

## Cheat Risk

Normal players cannot use `/creategang` unless they have the admin ACE.

The created gang payload is server-built; clients do not provide arbitrary Lua code or raw Config tables.
