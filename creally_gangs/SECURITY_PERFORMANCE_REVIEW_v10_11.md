# Security / Performance Review - v1.0.11

## Dirty Money Deposit

Deposit is server-authoritative.

The client chooses an amount, but the server verifies:
- the player is in the gang,
- amount is positive,
- dirty money can actually be removed using the configured adapter.

Only after successful removal does the server add the money to the gang balance.

If adding to the gang balance fails, the server attempts to refund the dirty money.

## Withdraw

Withdraw remains boss-only. The new callback uses the same checks as the previous event:
- player is in the gang,
- player meets boss grade,
- gang balance is sufficient,
- DB update succeeds before payout.

## Logs

Logs are boss-only through the same boss menu access check.

Moving logs to a submenu reduces main menu clutter and avoids loading logs on every boss menu open.
