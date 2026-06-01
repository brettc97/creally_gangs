CG = CG or {}

local protectionTableReady = false

local function ensureProtectionMoneyTable()
    if protectionTableReady then return end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `creally_protection_money` (
            `turf` VARCHAR(64) NOT NULL,
            `gang` VARCHAR(64) NOT NULL,
            `available` INT NOT NULL DEFAULT 0,
            `last_accrual` INT NOT NULL DEFAULT 0,
            PRIMARY KEY (`turf`, `gang`),
            INDEX `idx_gang` (`gang`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]], {})

    protectionTableReady = true
end

local function saveProtectionMoney(turfName, gangName, available, lastAccrual)
    ensureProtectionMoneyTable()

    MySQL.insert.await([[
        INSERT INTO creally_protection_money (turf, gang, available, last_accrual)
        VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE available = VALUES(available), last_accrual = VALUES(last_accrual)
    ]], { turfName, gangName, math.floor(tonumber(available) or 0), tonumber(lastAccrual) or os.time() })
end

local function getProtectionRow(turfName, gangName)
    ensureProtectionMoneyTable()

    local row = MySQL.single.await(
        'SELECT available, last_accrual FROM creally_protection_money WHERE turf = ? AND gang = ?',
        { turfName, gangName }
    )

    if row then
        return tonumber(row.available) or 0, tonumber(row.last_accrual) or os.time()
    end

    local now = os.time()
    saveProtectionMoney(turfName, gangName, 0, now)
    return 0, now
end

local function getCollectionSpot(spotName)
    if not Config.ProtectionMoney or not Config.ProtectionMoney.spots then return nil end
    return Config.ProtectionMoney.spots[spotName] or nil
end

local function getNearestCollectionSpot(src, gangName)
    local bestName, bestSpot, bestDistance

    for spotName, spot in pairs((Config.ProtectionMoney and Config.ProtectionMoney.spots) or {}) do
        if not spot.gang or spot.gang == gangName then
            local distance = CG.Distance(src, spot.coords)
            if distance <= 5.0 and (not bestDistance or distance < bestDistance) then
                bestName = spotName
                bestSpot = spot
                bestDistance = distance
            end
        end
    end

    return bestName, bestSpot, bestDistance
end

function CG.AccrueProtectionMoney(turfName)
    if not Config.Modules.protectionMoney or not Config.ProtectionMoney or not Config.ProtectionMoney.enabled then
        return
    end

    ensureProtectionMoneyTable()

    local turf = CG.Cache.turfs and CG.Cache.turfs[turfName]
    local turfConfig = Config.Turfs and Config.Turfs[turfName]
    if not turf or not turfConfig or not turf.owner then return end

    local protection = CG.GetTurfProtectionConfig(turfName)
    if not protection or not protection.enabled then return end

    local available, lastAccrual = getProtectionRow(turfName, turf.owner)
    local now = os.time()
    local interval = protection.intervalSeconds or 86400

    if now - lastAccrual < interval then return end

    local intervals = math.floor((now - lastAccrual) / interval)
    local addAmount = intervals * (protection.amount or 0)

    if CG.GetGangUpgradeBonuses then
        addAmount = addAmount + (intervals * (CG.GetGangUpgradeBonuses(turf.owner).passiveIncome or 0))
    end

    if addAmount <= 0 then return end

    available = available + addAmount
    lastAccrual = lastAccrual + (intervals * interval)

    saveProtectionMoney(turfName, turf.owner, available, lastAccrual)
    CG.Log(turf.owner, 'protection_accrued', ('Protection Money accrued from %s: $%s.'):format(turfConfig.label, addAmount), nil)
end

function CG.StartProtectionMoneyLoop()
    if not Config.Modules.protectionMoney or not Config.ProtectionMoney or not Config.ProtectionMoney.enabled then return end

    ensureProtectionMoneyTable()

    CreateThread(function()
        while true do
            Wait(60000)

            for turfName in pairs(Config.Turfs or {}) do
                CG.AccrueProtectionMoney(turfName)
            end
        end
    end)
end

lib.callback.register('creally_gangs:server:getProtectionMoneyData', function(src, spotName)
    if not Config.Modules.protectionMoney or not Config.ProtectionMoney or not Config.ProtectionMoney.enabled then
        return nil, 'Protection Money is disabled.'
    end

    ensureProtectionMoneyTable()

    local gang = CG.GetPlayerGang(src)
    if not gang then return nil, 'You are not in a gang.' end

    local rows = {}
    local spot = spotName and getCollectionSpot(spotName) or nil
    local canUseSpot = false
    local spotReason = nil

    if spotName then
        if not spot then
            spotReason = 'Invalid collection spot.'
        elseif spot.gang and spot.gang ~= gang.name then
            spotReason = 'This collection spot does not belong to your gang.'
        elseif CG.Distance(src, spot.coords) > 5.0 then
            spotReason = 'You are too far from the collection spot.'
        elseif gang.grade < (spot.minGrade or Config.ProtectionMoney.minGrade or 3) then
            spotReason = 'Your rank cannot collect Protection Money.'
        else
            canUseSpot = true
        end
    else
        local nearestName, nearestSpot = getNearestCollectionSpot(src, gang.name)
        if nearestName and nearestSpot then
            spotName = nearestName
            spot = nearestSpot
            canUseSpot = gang.grade >= (spot.minGrade or Config.ProtectionMoney.minGrade or 3)
            if not canUseSpot then
                spotReason = 'Your rank cannot collect Protection Money.'
            end
        else
            spotReason = 'You are not near a collection spot.'
        end
    end

    for turfName, turf in pairs(CG.Cache.turfs or {}) do
        if turf.owner == gang.name then
            CG.AccrueProtectionMoney(turfName)

            local available, lastAccrual = getProtectionRow(turfName, gang.name)
            local protection = CG.GetTurfProtectionConfig(turfName)
            local interval = protection and protection.intervalSeconds or 86400
            local nextAt = (lastAccrual or os.time()) + interval

            rows[#rows + 1] = {
                turf = turfName,
                label = Config.Turfs[turfName] and Config.Turfs[turfName].label or turfName,
                available = available,
                amount = protection and protection.amount or 0,
                intervalSeconds = interval,
                nextAt = nextAt,
                secondsUntilNext = math.max(nextAt - os.time(), 0),
                canCollect = canUseSpot and available > 0,
                collectDisabledReason = available <= 0 and 'No money available yet.' or spotReason,
                spotName = spotName
            }
        end
    end

    table.sort(rows, function(a, b) return a.label < b.label end)

    return {
        rows = rows,
        spotName = spotName,
        canUseSpot = canUseSpot,
        spotReason = spotReason,
        depositToGangBalance = Config.ProtectionMoney.depositToGangBalance == true
    }
end)

local function collectProtectionMoney(src, spotName, turfName)
    if not Config.Modules.protectionMoney or not Config.ProtectionMoney or not Config.ProtectionMoney.enabled then
        return false, 'Protection Money is disabled.'
    end

    ensureProtectionMoneyTable()

    local gang = CG.GetPlayerGang(src)
    if not gang then
        return false, 'You are not in a gang.'
    end

    if not turfName or not Config.Turfs[turfName] then
        return false, 'Invalid Block.'
    end

    local spot = getCollectionSpot(spotName)

    if not spot then
        local nearestName, nearestSpot = getNearestCollectionSpot(src, gang.name)
        spotName = nearestName
        spot = nearestSpot
    end

    if not spot then
        return false, 'Invalid collection spot.'
    end

    if spot.gang and spot.gang ~= gang.name then
        return false, 'This collection spot does not belong to your gang.'
    end

    if CG.Distance(src, spot.coords) > 5.0 then
        return false, 'You are too far from the collection spot.'
    end

    if gang.grade < (spot.minGrade or Config.ProtectionMoney.minGrade or 3) then
        return false, 'Your rank cannot collect Protection Money.'
    end

    local turf = CG.Cache.turfs and CG.Cache.turfs[turfName]
    if not turf or turf.owner ~= gang.name then
        return false, 'Your gang does not own that Block.'
    end

    CG.AccrueProtectionMoney(turfName)

    local available, lastAccrual = getProtectionRow(turfName, gang.name)
    if available <= 0 then
        return false, 'There is no Protection Money to collect yet.'
    end

    saveProtectionMoney(turfName, gang.name, 0, lastAccrual)

    if Config.ProtectionMoney.depositToGangBalance then
        CG.AddGangBalance(gang.name, available, 'protection_money')
        CG.Log(gang.name, 'protection_collected', ('Collected $%s Protection Money from %s into gang balance.'):format(available, Config.Turfs[turfName].label), CG.GetCitizenId(src))
        return true, ('Collected $%s Protection Money into gang balance.'):format(available), available
    end

    local moneyOk, reason = CG.GiveDirtyMoney(src, available, 'protection_money')
    if not moneyOk then
        saveProtectionMoney(turfName, gang.name, available, lastAccrual)
        return false, ('Could not pay Protection Money: %s'):format(reason or 'unknown')
    end

    CG.Log(gang.name, 'protection_collected', ('Collected $%s Protection Money from %s.'):format(available, Config.Turfs[turfName].label), CG.GetCitizenId(src))
    return true, ('Collected $%s Protection Money.'):format(available), available
end

lib.callback.register('creally_gangs:server:collectProtectionMoneyCb', function(src, spotName, turfName)
    return collectProtectionMoney(src, spotName, turfName)
end)

RegisterNetEvent('creally_gangs:server:collectProtectionMoney', function(spotName, turfName)
    local src = source
    local ok, message = collectProtectionMoney(src, spotName, turfName)
    CG.Notify(src, message or (ok and 'Protection Money collected.' or 'Could not collect Protection Money.'), ok and 'success' or 'error')
end)

RegisterCommand('cg_addprotection', function(src, args)
    if not CG.IsAdmin(src) then
        CG.Notify(src, 'You are not allowed to use this command.', 'error')
        return
    end

    ensureProtectionMoneyTable()

    local turfName = args[1]
    local gangName = args[2]
    local amount = tonumber(args[3])

    if not turfName or not Config.Turfs[turfName] or not gangName or not Config.Gangs[gangName] or not amount then
        CG.Notify(src, 'Usage: /cg_addprotection [turf] [gang] [amount]', 'error')
        return
    end

    local available, lastAccrual = getProtectionRow(turfName, gangName)
    saveProtectionMoney(turfName, gangName, available + amount, lastAccrual)
    CG.Notify(src, ('Added $%s Protection Money for %s.'):format(amount, gangName), 'success')
end, false)

AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end

    CreateThread(function()
        Wait(1000)
        if MySQL and MySQL.query then
            ensureProtectionMoneyTable()
        end
    end)
end)
