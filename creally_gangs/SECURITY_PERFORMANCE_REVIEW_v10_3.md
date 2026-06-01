# creally_gangs v10.3 Blocks map review

## Security

The block map is read-only on the client. Ownership/color data comes from the server cache through an ox_lib callback.

No new money, inventory, rank, or SQL mutation path was added.

## Performance

Client blips are created on resource start and refreshed only when:
- the resource starts,
- ownership updates,
- `/cg_refreshblocks` is used.

No per-frame loops were added.

Each block uses up to two blips:
- radius blip
- center label blip

For a small/moderate number of blocks this is safe. If you add dozens/hundreds of blocks later, disable center blips or reduce radius alpha for clarity/performance.
