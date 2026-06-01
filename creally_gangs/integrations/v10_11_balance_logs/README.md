# v1.0.11 Dirty Money Deposit + Logs Tab

## Added: Deposit Dirty Money

Gang members can now deposit their carried dirty money into the gang balance.

Available from:

```txt
/gangmenu → Gang Balance → Deposit Dirty Money
Boss Menu → Gang Balance → Deposit Dirty Money
```

Withdraw remains boss-only.

Deposit uses the existing dirty-money adapter:

```lua
CG.RemoveDirtyMoney(src, amount, 'gang_balance_deposit')
```

Then adds to the gang ledger:

```lua
CG.AddGangBalance(gangName, amount, 'deposit_dirty_money')
```

## Changed: Logs moved to their own tab

The boss menu no longer gets filled with recent logs.

Instead use:

```txt
Boss Menu → Gang Logs
```

This opens a dedicated logs submenu with the latest 50 gang log entries.

## New callbacks/events

```lua
creally_gangs:server:getGangBalanceData
creally_gangs:server:depositDirtyMoneyToGang
creally_gangs:server:withdrawGangBalanceCb
creally_gangs:server:getGangLogs
creally_gangs:client:openGangBalance
```
