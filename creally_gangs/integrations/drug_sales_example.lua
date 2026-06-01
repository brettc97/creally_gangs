-- SERVER-SIDE EXAMPLE
-- Put this inside the server-side logic of your drug-sale script after a successful sale.
-- This does not give money by itself; it only increases turf influence.

local src = source
exports['creally_gangs']:RegisterDrugSale(src)

-- Optional override:
-- exports['creally_gangs']:RegisterDrugSale(src, 3, 'kts_forum_drive')
