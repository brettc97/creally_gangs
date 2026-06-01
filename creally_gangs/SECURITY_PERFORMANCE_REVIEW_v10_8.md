# Security / Performance Review - v1.0.8

## Scope

This update only changes the default Protection Money payout destination.

## Behavior

`Config.ProtectionMoney.depositToGangBalance` is now false, so money is paid to the collecting player.

Collection remains server-authoritative and still checks:
- gang membership,
- required grade,
- distance to collection spot,
- Block ownership,
- available Protection Money balance.

## Risk

No new client-trusted payout values were introduced.
The server still determines the available amount and resets it after successful payout.
