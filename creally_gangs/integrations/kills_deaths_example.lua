-- SERVER-SIDE EXAMPLE
-- Call this from whatever script reliably knows killer server id and victim server id.
-- Keep this server-side. Do not trust client-only kill events for rewards or influence.

local killerSrc = killerServerId
local victimSrc = victimServerId

exports['creally_gangs']:RegisterKillDeath(killerSrc, victimSrc)

-- Optional turf override:
-- exports['creally_gangs']:RegisterKillDeath(killerSrc, victimSrc, 'kts_forum_drive')
