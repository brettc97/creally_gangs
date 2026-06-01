CG = CG or {}
local memberStatsTableReady = false

local statColumns = {
    rival_kills = true,
    drug_sales = true,
    drugs_sold = true,
    blocks_taken = true
}

local function ensureMemberStatsTable()
    if memberStatsTableReady then return end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `creally_gang_member_stats` (
            `citizenid` VARCHAR(64) NOT NULL,
            `gang` VARCHAR(64) NOT NULL,
            `display_name` VARCHAR(128) DEFAULT NULL,
            `rival_kills` INT NOT NULL DEFAULT 0,
            `drug_sales` INT NOT NULL DEFAULT 0,
            `drugs_sold` INT NOT NULL DEFAULT 0,
            `blocks_taken` INT NOT NULL DEFAULT 0,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`citizenid`, `gang`),
            INDEX `idx_gang_score` (`gang`, `rival_kills`, `drugs_sold`, `blocks_taken`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]], {})

    memberStatsTableReady = true
end

local function getDisplayName(src)
    local data = CG.GetPlayerData(src)
    if not data then return CG.SafePlayerName(src) end

    local charinfo = data.charinfo or {}
    local first = charinfo.firstname or ''
    local last = charinfo.lastname or ''
    local full = (first .. ' ' .. last):gsub('^%s+', ''):gsub('%s+$', '')

    if full == '' then
        full = CG.SafePlayerName(src)
    end

    return full
end

local function ensureMemberRow(src, gangName)
    ensureMemberStatsTable()

    local citizenid = CG.GetCitizenId(src)
    if not citizenid or not gangName then return false end

    MySQL.insert.await([[
        INSERT INTO creally_gang_member_stats (citizenid, gang, display_name)
        VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE display_name = VALUES(display_name)
    ]], { citizenid, gangName, getDisplayName(src) })

    return true
end

function CG.RecordMemberStat(src, stat, amount, gangName)
    if Config.Modules.leaderboard == false then return false end
    if not statColumns[stat] then return false, 'invalid_stat' end

    amount = math.floor(tonumber(amount) or 0)
    if amount <= 0 then return false, 'invalid_amount' end

    local gang = gangName and { name = gangName } or CG.GetPlayerGang(src)
    if not gang or not gang.name then return false, 'no_gang' end

    local citizenid = CG.GetCitizenId(src)
    if not citizenid then return false, 'no_citizenid' end

    ensureMemberStatsTable()

    local displayName = getDisplayName(src)
    local query = ([[
        INSERT INTO creally_gang_member_stats (citizenid, gang, display_name, `%s`)
        VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE
            display_name = ?,
            `%s` = `%s` + ?,
            updated_at = CURRENT_TIMESTAMP
    ]]):format(stat, stat, stat)

    MySQL.insert.await(query, {
        citizenid,
        gang.name,
        displayName,
        amount,
        displayName,
        amount
    })

    return true
end

function CG.RecordDrugSaleStat(src, amount)
    local gang = CG.GetPlayerGang(src)
    if not gang then return false, 'no_gang' end

    amount = math.floor(tonumber(amount) or 1)
    if amount <= 0 then amount = 1 end

    CG.RecordMemberStat(src, 'drug_sales', 1, gang.name)
    CG.RecordMemberStat(src, 'drugs_sold', amount, gang.name)

    return true
end

function CG.RecordRivalKillStat(killerSrc, victimSrc)
    killerSrc = tonumber(killerSrc)
    victimSrc = tonumber(victimSrc)

    if not killerSrc or not victimSrc or killerSrc == victimSrc then
        return false, 'invalid_players'
    end

    local killerGang = CG.GetPlayerGang(killerSrc)
    local victimGang = CG.GetPlayerGang(victimSrc)

    if not killerGang or not victimGang then
        return false, 'missing_gang'
    end

    if killerGang.name == victimGang.name then
        return false, 'same_gang'
    end

    return CG.RecordMemberStat(killerSrc, 'rival_kills', 1, killerGang.name)
end

function CG.RecordBlockTakenStat(src)
    local gang = CG.GetPlayerGang(src)
    if not gang then return false, 'no_gang' end

    return CG.RecordMemberStat(src, 'blocks_taken', 1, gang.name)
end

local function rowToStats(row)
    row = row or {}

    local rivalKills = tonumber(row.rival_kills) or 0
    local drugSales = tonumber(row.drug_sales) or 0
    local drugsSold = tonumber(row.drugs_sold) or 0
    local blocksTaken = tonumber(row.blocks_taken) or 0

    return {
        citizenid = row.citizenid,
        gang = row.gang,
        displayName = row.display_name or 'Unknown',
        rivalKills = rivalKills,
        drugSales = drugSales,
        drugsSold = drugsSold,
        blocksTaken = blocksTaken,
        score = (rivalKills * 5) + drugsSold + (blocksTaken * 10),
        updatedAt = row.updated_at
    }
end

local function currentGangForStats(src)
    local gang = CG.GetPlayerGang(src)
    if not gang then
        return nil, 'You are not in a gang.'
    end

    if not Config.Gangs[gang.name] then
        return nil, 'Your gang is not configured.'
    end

    ensureMemberRow(src, gang.name)
    return gang
end

lib.callback.register('creally_gangs:server:getGangMenuData', function(src)
    local gang, reason = currentGangForStats(src)
    if not gang then return nil, reason end

    local gangConfig = Config.Gangs[gang.name] or {}
    local bossMinGrade = (gangConfig.bossMenu and gangConfig.bossMenu.minGrade) or gangConfig.bossGrade or 4

    return {
        gang = gang,
        gangLabel = gangConfig.label or gang.name,
        rankLabel = Config.SharedRanks[gang.grade] and Config.SharedRanks[gang.grade].label or tostring(gang.grade),
        canBoss = gang.grade >= bossMinGrade,
        bossMinGrade = bossMinGrade,
        blocks = CG.GetGangTurfStatuses and CG.GetGangTurfStatuses(gang.name) or {}
    }
end)

lib.callback.register('creally_gangs:server:getMyStats', function(src)
    local gang, reason = currentGangForStats(src)
    if not gang then return nil, reason end

    ensureMemberStatsTable()

    local row = MySQL.single.await(
        'SELECT * FROM creally_gang_member_stats WHERE citizenid = ? AND gang = ?',
        { CG.GetCitizenId(src), gang.name }
    )

    local stats = rowToStats(row)
    stats.gangLabel = Config.Gangs[gang.name] and Config.Gangs[gang.name].label or gang.name
    stats.rankLabel = Config.SharedRanks[gang.grade] and Config.SharedRanks[gang.grade].label or tostring(gang.grade)

    return stats
end)

lib.callback.register('creally_gangs:server:getGangLeaderboard', function(src, limit)
    local gang, reason = currentGangForStats(src)
    if not gang then return nil, reason end

    ensureMemberStatsTable()

    limit = math.floor(tonumber(limit) or 25)
    if limit < 1 then limit = 25 end
    if limit > 50 then limit = 50 end

    local rows = MySQL.query.await([[
        SELECT *,
            ((rival_kills * 5) + drugs_sold + (blocks_taken * 10)) AS total_score
        FROM creally_gang_member_stats
        WHERE gang = ?
        ORDER BY total_score DESC, rival_kills DESC, blocks_taken DESC, drugs_sold DESC, display_name ASC
        LIMIT ?
    ]], { gang.name, limit })

    local results = {}
    for i, row in ipairs(rows or {}) do
        local stats = rowToStats(row)
        stats.rank = i
        stats.score = tonumber(row.total_score) or stats.score
        results[#results + 1] = stats
    end

    return {
        gang = gang,
        gangLabel = Config.Gangs[gang.name] and Config.Gangs[gang.name].label or gang.name,
        members = results
    }
end)

RegisterCommand('cg_addstat', function(src, args)
    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    local target = tonumber(args[1])
    local stat = args[2]
    local amount = tonumber(args[3]) or 1

    if not target or not GetPlayerName(target) or not statColumns[stat] then
        CG.Notify(src, 'Usage: /cg_addstat [id] [rival_kills|drug_sales|drugs_sold|blocks_taken] [amount]', 'error')
        return
    end

    local ok, reason = CG.RecordMemberStat(target, stat, amount)
    CG.Notify(src, ok and 'Stat added.' or ('Could not add stat: ' .. tostring(reason)), ok and 'success' or 'error')
end, false)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    CreateThread(function()
        Wait(1000)
        if MySQL and MySQL.query then
            ensureMemberStatsTable()
        end
    end)
end)
