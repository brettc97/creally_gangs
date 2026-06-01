CG = CG or {}
CG.Cache.wars = CG.Cache.wars or {}

local function bossAccess(src)
    local gang = CG.GetPlayerGang(src)
    if not gang then return false, 'You are not in a gang.' end

    if gang.grade < (Config.Wars.minBossGrade or 4) then
        return false, 'Only gang bosses can manage wars.'
    end

    return true, gang
end

function CG.LoadActiveWars()
    CG.Cache.wars = {}
    local now = os.time()

    local rows = MySQL.query.await('SELECT * FROM creally_gang_wars WHERE status = "active"', {})
    for _, row in ipairs(rows or {}) do
        if tonumber(row.ends_at) and tonumber(row.ends_at) <= now then
            CG.FinishWar(row.id)
        else
            CG.Cache.wars[tonumber(row.id)] = {
                id = tonumber(row.id),
                attacker = row.attacker,
                defender = row.defender,
                attackerScore = tonumber(row.attacker_score) or 0,
                defenderScore = tonumber(row.defender_score) or 0,
                startedAt = tonumber(row.started_at) or now,
                endsAt = tonumber(row.ends_at) or now
            }
        end
    end
end

function CG.GetActiveWarBetween(gangA, gangB)
    for _, war in pairs(CG.Cache.wars or {}) do
        if (war.attacker == gangA and war.defender == gangB) or (war.attacker == gangB and war.defender == gangA) then
            return war
        end
    end
    return nil
end

function CG.GetGangWars(gangName)
    local wars = {}
    for _, war in pairs(CG.Cache.wars or {}) do
        if war.attacker == gangName or war.defender == gangName then
            local copy = {}
            for k, v in pairs(war) do copy[k] = v end
            copy.remainingSeconds = math.max((tonumber(copy.endsAt) or os.time()) - os.time(), 0)
            wars[#wars + 1] = copy
        end
    end
    table.sort(wars, function(a, b) return a.endsAt < b.endsAt end)
    return wars
end

local function recentWarCooldown(gangA, gangB)
    local now = os.time()
    local cooldown = (Config.Wars.cooldownMinutes or 120) * 60

    local row = MySQL.single.await([[
        SELECT ended_at FROM creally_gang_wars
        WHERE status = "ended"
        AND ((attacker = ? AND defender = ?) OR (attacker = ? AND defender = ?))
        ORDER BY id DESC LIMIT 1
    ]], { gangA, gangB, gangB, gangA })

    if row and row.ended_at and now - tonumber(row.ended_at) < cooldown then
        return true, cooldown - (now - tonumber(row.ended_at))
    end

    return false
end

lib.callback.register('creally_gangs:server:getWarData', function(src)
    if not Config.Modules.wars or not Config.Wars.enabled then
        return nil, 'Gang wars are disabled.'
    end

    local ok, gang = bossAccess(src)
    if not ok then return nil, gang end

    local available = {}
    for gangName, gangData in pairs(Config.Gangs) do
        if gangName ~= gang.name then
            local relation = CG.GetGangRelation and CG.GetGangRelation(gang.name, gangName) or 'neutral'
            local relationLabel = 'Neutral'
            if relation == 'ally' then relationLabel = 'Ally' end
            if relation == 'enemy' then relationLabel = 'Enemy' end

            available[#available + 1] = {
                name = gangName,
                label = gangData.label,
                relation = relation,
                relationLabel = relationLabel
            }
        end
    end

    return {
        gang = gang,
        active = CG.GetGangWars(gang.name),
        available = available,
        declareCost = Config.Wars.declareCost,
        durationMinutes = Config.Wars.durationMinutes
    }
end)

RegisterNetEvent('creally_gangs:server:declareWar', function(defender)
    local src = source

    if not Config.Modules.wars or not Config.Wars.enabled then
        CG.Notify(src, 'Gang wars are disabled.', 'error')
        return
    end

    local ok, gang = bossAccess(src)
    if not ok then
        CG.Notify(src, gang, 'error')
        return
    end

    if not defender or not Config.Gangs[defender] or defender == gang.name then
        CG.Notify(src, 'Invalid enemy gang.', 'error')
        return
    end

    if CG.GetOnlineGangCount(gang.name) < (Config.Wars.minGangMembersOnline or 1) then
        CG.Notify(src, 'Not enough members online to declare war.', 'error')
        return
    end

    if CG.GetActiveWarBetween(gang.name, defender) then
        CG.Notify(src, 'A war with that gang is already active.', 'error')
        return
    end

    local cooling, remaining = recentWarCooldown(gang.name, defender)
    if cooling then
        CG.Notify(src, ('War cooldown remaining: %s seconds.'):format(remaining), 'error')
        return
    end

    local cost = tonumber(Config.Wars.declareCost) or 0
    if cost > 0 then
        local paid, reason = CG.TryRemoveGangBalance(gang.name, cost, 'war_declare', CG.GetCitizenId(src))
        if not paid then
            CG.Notify(src, ('Unable to declare war: %s'):format(reason or 'payment_failed'), 'error')
            return
        end
    end

    local now = os.time()
    local endsAt = now + ((Config.Wars.durationMinutes or 60) * 60)

    local id = MySQL.insert.await([[
        INSERT INTO creally_gang_wars (attacker, defender, started_at, ends_at)
        VALUES (?, ?, ?, ?)
    ]], { gang.name, defender, now, endsAt })

    CG.Cache.wars[id] = {
        id = id,
        attacker = gang.name,
        defender = defender,
        attackerScore = 0,
        defenderScore = 0,
        startedAt = now,
        endsAt = endsAt
    }

    CG.Log(gang.name, 'war_declared', ('Declared war on %s.'):format(Config.Gangs[defender].label), CG.GetCitizenId(src))
    CG.Log(defender, 'war_declared_against', ('War declared by %s.'):format(Config.Gangs[gang.name].label), CG.GetCitizenId(src))

    TriggerClientEvent('creally_gangs:client:notify', -1, ('Gang war started: %s vs %s'):format(Config.Gangs[gang.name].label, Config.Gangs[defender].label), 'inform', 'Gang War')
end)

function CG.AddWarKill(killerSrc, victimSrc)
    if not Config.Modules.wars or not Config.Wars.enabled then return false end

    local killerGang = CG.GetPlayerGang(killerSrc)
    local victimGang = CG.GetPlayerGang(victimSrc)

    if not killerGang or not victimGang or killerGang.name == victimGang.name then
        return false
    end

    local war = CG.GetActiveWarBetween(killerGang.name, victimGang.name)
    if not war then return false end

    local points = Config.Wars.points.kill or 1

    if war.attacker == killerGang.name then
        war.attackerScore = war.attackerScore + points
        MySQL.update.await('UPDATE creally_gang_wars SET attacker_score = attacker_score + ? WHERE id = ?', { points, war.id })
    else
        war.defenderScore = war.defenderScore + points
        MySQL.update.await('UPDATE creally_gang_wars SET defender_score = defender_score + ? WHERE id = ?', { points, war.id })
    end

    MySQL.insert.await(
        'INSERT INTO creally_gang_war_events (war_id, gang, actor_citizenid, event_type, points) VALUES (?, ?, ?, ?, ?)',
        { war.id, killerGang.name, CG.GetCitizenId(killerSrc), 'kill', points }
    )

    return true
end

function CG.FinishWar(warId)
    warId = tonumber(warId)
    local war = CG.Cache.wars[warId]
    if not war then
        local row = MySQL.single.await('SELECT * FROM creally_gang_wars WHERE id = ?', { warId })
        if not row then return false end
        war = {
            id = tonumber(row.id),
            attacker = row.attacker,
            defender = row.defender,
            attackerScore = tonumber(row.attacker_score) or 0,
            defenderScore = tonumber(row.defender_score) or 0
        }
    end

    local winner, loser = nil, nil
    if war.attackerScore > war.defenderScore then
        winner, loser = war.attacker, war.defender
    elseif war.defenderScore > war.attackerScore then
        winner, loser = war.defender, war.attacker
    end

    local now = os.time()
    MySQL.update.await('UPDATE creally_gang_wars SET status = "ended", ended_at = ? WHERE id = ?', { now, warId })
    CG.Cache.wars[warId] = nil

    if winner then
        CG.AddGangBalance(winner, Config.Wars.rewards.winnerGangBalance or 0, 'war_reward')
        CG.Log(winner, 'war_won', ('Won war against %s.'):format(Config.Gangs[loser] and Config.Gangs[loser].label or loser), nil)
        CG.Log(loser, 'war_lost', ('Lost war against %s.'):format(Config.Gangs[winner] and Config.Gangs[winner].label or winner), nil)
    else
        CG.Log(war.attacker, 'war_draw', ('War with %s ended in a draw.'):format(Config.Gangs[war.defender].label), nil)
        CG.Log(war.defender, 'war_draw', ('War with %s ended in a draw.'):format(Config.Gangs[war.attacker].label), nil)
    end

    return true
end

function CG.StartWarLoop()
    CreateThread(function()
        while true do
            Wait(60000)
            local now = os.time()
            for id, war in pairs(CG.Cache.wars or {}) do
                if war.endsAt <= now then
                    CG.FinishWar(id)
                end
            end
        end
    end)
end
