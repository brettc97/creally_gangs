-- SERVER-SIDE DEATH/KILL INTEGRATION EXAMPLE
-- Use this from your death resource if it provides killer server id and victim server id.
-- qbx_medical may not expose the exact killer/victim pair in a single server event on your build,
-- so this should be wired to the exact death/kill event your server actually uses.

local killerSrc = killerServerId
local victimSrc = victimServerId

exports['creally_gangs']:RegisterKillDeath(killerSrc, victimSrc)

-- Optional turf override:
-- exports['creally_gangs']:RegisterKillDeath(killerSrc, victimSrc, 'kts_forum_drive')
