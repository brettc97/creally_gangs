-- SERVER-SIDE QBX_DRUGS PATCH EXAMPLE
-- Place this after the sale succeeds and after money/items are paid to the player.
-- Search qbx_drugs server files for where AddMoney or payout happens.

exports['creally_gangs']:RegisterDrugSale(source)

-- Optional if you want fixed turf/influence override:
-- exports['creally_gangs']:RegisterDrugSale(source, 1, 'kts_forum_drive')
