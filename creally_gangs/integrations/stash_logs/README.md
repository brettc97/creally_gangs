# Stash audit logs

v0.6.0 adds ox_inventory `swapItems` hook support.

It logs to:

```sql
creally_gang_logs
```

Actions:

```txt
stash_deposit
stash_withdraw
```

The hook watches gang stash IDs from:

```lua
Config.Gangs[gangName].stash.id
```

Current KTS stash:

```lua
gang_kts_stash
```

No Discord webhook is active yet. Logs are database/boss-menu only.
