CG = CG or {}
CG.Cache.relations = CG.Cache.relations or {}
local relationsTableReady = false

local function ensureRelationsTable()
    if relationsTableReady then return end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `creally_gang_relations` (
            `gang` VARCHAR(64) NOT NULL,
            `target_gang` VARCHAR(64) NOT NULL,
            `relation` VARCHAR(32) NOT NULL DEFAULT 'neutral',
            `updated_by` VARCHAR(64) DEFAULT NULL,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`gang`, `target_gang`),
            INDEX `idx_target_relation` (`target_gang`, `relation`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]], {})

    relationsTableReady = true
end

local function relationBossAccess(src, gangName)
    local gang = CG.GetPlayerGang(src)
    if not gang or gang.name ~= gangName then
        return false, 'You are not in this gang.'
    end

    local gangConfig = Config.Gangs[gangName]
    if not gangConfig then
        return false, 'Invalid gang.'
    end

    local minGrade = (gangConfig.bossMenu and gangConfig.bossMenu.minGrade) or gangConfig.bossGrade or 4
    if gang.grade < minGrade then
        return false, 'You are not allowed to manage relations.'
    end

    return true, gang, gangConfig
end

local function normalizeRelation(relation)
    relation = tostring(relation or 'neutral'):lower()

    if relation == 'ally' or relation == 'allied' or relation == 'allies' then
        return 'ally'
    end

    if relation == 'enemy' or relation == 'hostile' or relation == 'enemies' then
        return 'enemy'
    end

    return 'neutral'
end

local function relationLabel(relation)
    relation = normalizeRelation(relation)

    if relation == 'ally' then return 'Ally' end
    if relation == 'enemy' then return 'Enemy' end

    return 'Neutral'
end

function CG.LoadGangRelations()
    ensureRelationsTable()

    CG.Cache.relations = {}

    local rows = MySQL.query.await('SELECT gang, target_gang, relation FROM creally_gang_relations', {})

    for _, row in ipairs(rows or {}) do
        CG.Cache.relations[row.gang] = CG.Cache.relations[row.gang] or {}
        CG.Cache.relations[row.gang][row.target_gang] = normalizeRelation(row.relation)
    end
end

function CG.GetGangRelation(gangName, targetGang)
    if not gangName or not targetGang or gangName == targetGang then
        return 'neutral'
    end

    if not relationsTableReady then
        ensureRelationsTable()
    end

    local cached = CG.Cache.relations and CG.Cache.relations[gangName] and CG.Cache.relations[gangName][targetGang]
    if cached then return cached end

    return 'neutral'
end

function CG.AreGangEnemies(gangA, gangB)
    return CG.GetGangRelation(gangA, gangB) == 'enemy'
        or CG.GetGangRelation(gangB, gangA) == 'enemy'
end

function CG.AreGangAllies(gangA, gangB)
    -- Treat ally as mutual only if both gangs choose ally.
    return CG.GetGangRelation(gangA, gangB) == 'ally'
        and CG.GetGangRelation(gangB, gangA) == 'ally'
end

local function setRelation(gangName, targetGang, relation, actorCitizenId)
    ensureRelationsTable()

    relation = normalizeRelation(relation)

    if not Config.Gangs[gangName] or not Config.Gangs[targetGang] then
        return false, 'Invalid gang.'
    end

    if gangName == targetGang then
        return false, 'A gang cannot set a relation with itself.'
    end

    if relation == 'neutral' then
        MySQL.update.await(
            'DELETE FROM creally_gang_relations WHERE gang = ? AND target_gang = ?',
            { gangName, targetGang }
        )
    else
        MySQL.insert.await([[
            INSERT INTO creally_gang_relations (gang, target_gang, relation, updated_by)
            VALUES (?, ?, ?, ?)
            ON DUPLICATE KEY UPDATE relation = VALUES(relation), updated_by = VALUES(updated_by)
        ]], { gangName, targetGang, relation, actorCitizenId })
    end

    CG.Cache.relations[gangName] = CG.Cache.relations[gangName] or {}

    if relation == 'neutral' then
        CG.Cache.relations[gangName][targetGang] = nil
    else
        CG.Cache.relations[gangName][targetGang] = relation
    end

    return true, relation
end

lib.callback.register('creally_gangs:server:getGangRelations', function(src, gangName)
    if Config.Modules.relations == false then
        return nil, 'Gang relations are disabled.'
    end

    local ok, gangOrReason = relationBossAccess(src, gangName)
    if not ok then
        return nil, gangOrReason
    end

    ensureRelationsTable()

    if not CG.Cache.relations then
        CG.LoadGangRelations()
    end

    local relations = {}

    for targetGang, gangConfig in pairs(Config.Gangs or {}) do
        if targetGang ~= gangName then
            local relation = CG.GetGangRelation(gangName, targetGang)
            local reverse = CG.GetGangRelation(targetGang, gangName)

            relations[#relations + 1] = {
                name = targetGang,
                label = gangConfig.label or targetGang,
                relation = relation,
                relationLabel = relationLabel(relation),
                reverseRelation = reverse,
                reverseRelationLabel = relationLabel(reverse)
            }
        end
    end

    table.sort(relations, function(a, b)
        if a.relation == b.relation then
            return a.label < b.label
        end

        local order = { enemy = 1, ally = 2, neutral = 3 }
        return (order[a.relation] or 99) < (order[b.relation] or 99)
    end)

    return {
        gang = gangOrReason,
        gangLabel = Config.Gangs[gangName] and Config.Gangs[gangName].label or gangName,
        relations = relations
    }
end)

RegisterNetEvent('creally_gangs:server:setGangRelation', function(gangName, targetGang, relation)
    local src = source

    if Config.Modules.relations == false then
        CG.Notify(src, 'Gang relations are disabled.', 'error')
        return
    end

    local ok, gangOrReason = relationBossAccess(src, gangName)
    if not ok then
        CG.Notify(src, gangOrReason, 'error')
        return
    end

    local actor = CG.GetCitizenId(src)
    local setOk, result = setRelation(gangName, targetGang, relation, actor)

    if not setOk then
        CG.Notify(src, result or 'Failed to update relation.', 'error')
        return
    end

    local targetLabel = Config.Gangs[targetGang] and Config.Gangs[targetGang].label or targetGang
    local label = relationLabel(result)

    CG.Log(gangName, 'relation_' .. result, ('Set %s as %s.'):format(targetLabel, label), actor)
    CG.Notify(src, ('Set %s as %s.'):format(targetLabel, label), 'success')
end)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    CreateThread(function()
        Wait(1000)
        if MySQL and MySQL.query then
            ensureRelationsTable()
            CG.LoadGangRelations()
        end
    end)
end)
