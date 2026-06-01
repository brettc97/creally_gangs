# creally_gangs v0.9.0 Expansion Layer

This build adds these systems together:

- Gang black market
- Gang upgrades
- Gang wars
- Police raid polish

## SQL

Run the updated:

```txt
sql/creally_gangs.sql
```

This adds:

```txt
creally_gang_upgrades
creally_gang_wars
creally_gang_war_events
```

## Black market

Config: `Config.BlackMarket`

Purchases use the player's dirty money adapter from `Config.Economy`.

Every purchase is revalidated server-side:

- resource/module enabled
- market location exists
- player is within 5 meters
- player is in the required gang
- player has required rank
- dirty money is removed server-side
- item is given server-side
- refund attempted if inventory add fails

## Gang upgrades

Config: `Config.Upgrades`

Bosses spend the gang ledger balance from turf income.

Included upgrades:

- Stash Expansion
- Turf Income
- Capture Crew
- Hideout Security

## Gang wars

Config: `Config.Wars`

Bosses can declare war from the boss menu. Kills between active war gangs add score through the existing death bridge.

You currently only have KTS configured, so the menu will not have a valid enemy gang until you add a second gang.

## Police raid polish

Config: `Config.RaidPolish`

Adds:

- minimum police online
- optional warrant/raid item requirement
- dispatch cooldown
- security upgrade increases raid duration
- raid can unlock/relock configured gang doors
