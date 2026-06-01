# v1.0.8 Player Protection Money Payout

Protection Money now pays the collecting player directly by default.

```lua
Config.ProtectionMoney.depositToGangBalance = false
```

When false, collection uses:

```lua
CG.GiveDirtyMoney(src, amount, 'protection_money')
```

Depending on your config, that will pay the player's dirty-money item/account.

Set this back to true if you want collection money to go into the shared gang balance:

```lua
Config.ProtectionMoney.depositToGangBalance = true
```
