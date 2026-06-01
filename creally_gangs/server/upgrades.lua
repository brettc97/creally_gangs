CG = CG or {}
CG.Cache.upgrades = CG.Cache.upgrades or {}

local function ensureUpgradeCache(gangName)
    CG.Cache.upgrades[gangName] = CG.Cache.upgrades[gangName] or {}

    for upgradeName in pairs(Config.Upgrades.options or {}) do
        if CG.Cache.upgrades[gangName][upgradeName] == nil then
            CG.Cache.upgrades[gangName][upgradeName] = 0
        end
    end

    return CG.Cache.upgrades[gangName]
end

function CG.LoadGangUpgrades()
    CG.Cache.upgrades = {}

    for gangName in pairs(Config.Gangs) do
        ensureUpgradeCache(gangName)
    end

    local rows = MySQL.query.await('SELECT gang, upgrade, level FROM creally_gang_upgrades', {})
    for _, row in ipairs(rows or {}) do
        if Config.Gangs[row.gang] and Config.Upgrades.options[row.upgrade] then
            ensureUpgradeCache(row.gang)[row.upgrade] = tonumber(row.level) or 0
        end
    end
end

function CG.GetGangUpgrades(gangName)
    return ensureUpgradeCache(gangName)
end

function CG.GetUpgradeLevel(gangName, upgradeName)
    return tonumber(ensureUpgradeCache(gangName)[upgradeName]) or 0
end

function CG.GetGangUpgradeBonuses(gangName)
    local stashLevel = CG.GetUpgradeLevel(gangName, 'stash')
    local incomeLevel = CG.GetUpgradeLevel(gangName, 'passiveIncome')
    local captureLevel = CG.GetUpgradeLevel(gangName, 'captureSpeed')
    local securityLevel = CG.GetUpgradeLevel(gangName, 'security')

    local stashCfg = Config.Upgrades.options.stash
    local incomeCfg = Config.Upgrades.options.passiveIncome
    local captureCfg = Config.Upgrades.options.captureSpeed
    local securityCfg = Config.Upgrades.options.security

    return {
        stashSlots = stashLevel * ((stashCfg and stashCfg.perLevel.slots) or 0),
        stashWeight = stashLevel * ((stashCfg and stashCfg.perLevel.weight) or 0),
        passiveIncome = incomeLevel * ((incomeCfg and incomeCfg.perLevel.amount) or 0),
        captureSecondsReduction = captureLevel * ((captureCfg and captureCfg.perLevel.seconds) or 0),
        raidSecondsIncrease = securityLevel * ((securityCfg and securityCfg.perLevel.raidSeconds) or 0)
    }
end

local function bossAccess(src, gangName)
    local gang = CG.GetPlayerGang(src)
    if not gang or gang.name ~= gangName then
        return false, 'You are not in this gang.'
    end

    local gangConfig = Config.Gangs[gangName]
    local minGrade = gangConfig and gangConfig.bossMenu and (gangConfig.bossMenu.minGrade or gangConfig.bossGrade or 4) or 4
    if gang.grade < minGrade then
        return false, 'Only gang bosses can manage upgrades.'
    end

    return true, gang
end

function CG.GetUpgradeCost(upgradeName, nextLevel)
    local upgrade = Config.Upgrades.options[upgradeName]
    if not upgrade then return nil end

    local costs = upgrade.costs or {}
    return tonumber(costs[nextLevel]) or nil
end

lib.callback.register('creally_gangs:server:getUpgradeData', function(src, gangName)
    if not Config.Modules.upgrades or not Config.Upgrades.enabled then
        return nil, 'Gang upgrades are disabled.'
    end

    local ok, result = bossAccess(src, gangName)
    if not ok then return nil, result end

    local current = ensureUpgradeCache(gangName)
    local options = {}

    for upgradeName, data in pairs(Config.Upgrades.options) do
        local level = tonumber(current[upgradeName]) or 0
        local maxLevel = data.maxLevel or Config.Upgrades.maxLevel or 5
        local nextLevel = level + 1

        options[#options + 1] = {
            name = upgradeName,
            label = data.label,
            description = data.description,
            level = level,
            maxLevel = maxLevel,
            nextCost = level < maxLevel and CG.GetUpgradeCost(upgradeName, nextLevel) or nil
        }
    end

    table.sort(options, function(a, b) return a.label < b.label end)

    return {
        gang = CG.Cache.gangs[gangName],
        options = options,
        bonuses = CG.GetGangUpgradeBonuses(gangName)
    }
end)

RegisterNetEvent('creally_gangs:server:buyUpgrade', function(gangName, upgradeName)
    local src = source

    if not Config.Modules.upgrades or not Config.Upgrades.enabled then
        CG.Notify(src, 'Gang upgrades are disabled.', 'error')
        return
    end

    if not Config.Gangs[gangName] or not Config.Upgrades.options[upgradeName] then
        CG.Notify(src, 'Invalid upgrade request.', 'error')
        return
    end

    local ok, gang = bossAccess(src, gangName)
    if not ok then
        CG.Notify(src, gang, 'error')
        return
    end

    local upgrade = Config.Upgrades.options[upgradeName]
    local currentLevel = CG.GetUpgradeLevel(gangName, upgradeName)
    local maxLevel = upgrade.maxLevel or Config.Upgrades.maxLevel or 5
    if currentLevel >= maxLevel then
        CG.Notify(src, 'This upgrade is already maxed.', 'error')
        return
    end

    local nextLevel = currentLevel + 1
    local cost = CG.GetUpgradeCost(upgradeName, nextLevel)
    if not cost then
        CG.Notify(src, 'This upgrade has no configured cost.', 'error')
        return
    end

    local paid, reason = CG.TryRemoveGangBalance(gangName, cost, 'upgrade_' .. upgradeName, CG.GetCitizenId(src))
    if not paid then
        CG.Notify(src, ('Unable to buy upgrade: %s'):format(reason or 'unknown'), 'error')
        return
    end

    MySQL.insert.await([[
        INSERT INTO creally_gang_upgrades (gang, upgrade, level)
        VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE level = VALUES(level)
    ]], { gangName, upgradeName, nextLevel })

    ensureUpgradeCache(gangName)[upgradeName] = nextLevel
    CG.Log(gangName, 'upgrade_purchase', ('Purchased %s level %s for $%s.'):format(upgrade.label, nextLevel, cost), CG.GetCitizenId(src))

    if upgradeName == 'stash' and CG.RegisterStashes then
        CG.RegisterStashes()
    end

    CG.Notify(src, ('Purchased %s level %s.'):format(upgrade.label, nextLevel), 'success')
end)
