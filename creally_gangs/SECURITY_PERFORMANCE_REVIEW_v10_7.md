# Security / Performance Review - v1.0.7

## Protection Money

Collection is still fully server-authoritative.

The new client callback only asks the server to collect. The server verifies:

- Protection Money module is enabled
- player is in a gang
- collection spot exists
- collection spot belongs to the gang, if restricted
- player is within 5 units of the spot
- player has required grade
- gang owns the selected Block
- available balance is greater than zero

## Data

The SQL table is created automatically:

```sql
creally_protection_money
```

This reduces setup failure cases on fresh installs.

## Performance

No new loops were added.

Protection Money accrual still runs once per minute server-side and only iterates configured Blocks.
Menu collection is callback-driven.
