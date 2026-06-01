CG = CG or {}

local function getTurfConfig(turfName)
    return Config.Turfs[turfName]
end

local function saveTurf(turfName)
    local turf = CG.Cache.turfs[turfName]
    if not turf then return end

    MySQL.update.await(
        'UPDATE creally_turfs SET owner_gang = ?, influence = ?, last_payout = ?, last_capture = ? WHERE name = ?',
        {
            turf.owner,
            json.encode(turf.influence or {}),
            turf.lastPayout or os.time(),
            turf.lastCapture or 0,
            turfName
        }
    )
end

function CG.FindTurfByCoords(coords)
    for turfName, data in pairs(Config.Turfs) do
        if #(coords - data.center) <= data.radius then
            return turfName
        end
    end

    return nil
end

function CG.FindPlayerTurf(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return nil end

    return CG.FindTurfByCoords(GetEntityCoords(ped))
end

function CG.GetTurfOwner(turfName)
    local turf = CG.Cache.turfs[turfName]
    return turf and turf.owner or nil
end

function CG.IsTurfOwnedBy(turfName, gangName)
    return CG.GetTurfOwner(turfName) == gangName
end

function CG.AddTurfInfluence(turfName, gangName, amount, eventType, actorCitizenId)
    if not Config.Modules.turfs then return false end
    if not turfName or not gangName or not Config.Gangs[gangName] then return false end

    local config = getTurfConfig(turfName)
    local turf = CG.Cache.turfs[turfName]
    if not config or not turf then return false end

    amount = tonumber(amount) or 0
    if amount == 0 then return false end

    turf.influence = turf.influence or {}
    local respectConfig = CG.GetTurfRespectConfig(turfName)
    local max = respectConfig.max or 100
    turf.influence[gangName] = math.max(0, math.min(max, (tonumber(turf.influence[gangName]) or 0) + amount))

    local bestGang, bestValue = nil, -1
    for name, value in pairs(turf.influence) do
        value = tonumber(value) or 0
        if value > bestValue then
            bestGang = name
            bestValue = value
        end
    end

    if not (config.capture and config.capture.requireCaptureToFlip) then
        if bestGang and bestValue >= max then
            turf.owner = bestGang
            turf.lastCapture = os.time()
        end
    end

    saveTurf(turfName)

    MySQL.insert.await(
        'INSERT INTO creally_turf_events (turf, gang, actor_citizenid, event_type, amount) VALUES (?, ?, ?, ?, ?)',
        { turfName, gangName, actorCitizenId, eventType or 'influence', amount }
    )

    return true
end

function CG.RegisterDrugSale(src, amount, turfName)
    local gang = CG.GetPlayerGang(src)
    if not gang then return false, 'no_gang' end

    turfName = turfName or CG.FindPlayerTurf(src)
    if not turfName then return false, 'not_in_turf' end

    local respectConfig = CG.GetTurfRespectConfig(turfName)
    local gain = amount or respectConfig.drugSaleGain or 2
    CG.AddTurfInfluence(turfName, gang.name, gain, 'drug_sale', CG.GetCitizenId(src))

    if CG.RecordDrugSaleStat then
        CG.RecordDrugSaleStat(src, amount or 1)
    end

    return true
end

function CG.RegisterKillDeath(killerSrc, victimSrc, turfName)
    killerSrc = tonumber(killerSrc)
    victimSrc = tonumber(victimSrc)

    if not killerSrc or not victimSrc then return false, 'invalid_players' end

    local killerGang = CG.GetPlayerGang(killerSrc)
    local victimGang = CG.GetPlayerGang(victimSrc)

    local victimPed = GetPlayerPed(victimSrc)
    if not turfName and victimPed and victimPed ~= 0 then
        turfName = CG.FindTurfByCoords(GetEntityCoords(victimPed))
    end

    if not turfName then return false, 'not_in_turf' end

    local turfConfig = Config.Turfs[turfName]
    if not turfConfig then return false, 'invalid_turf' end

    if killerGang and victimGang and killerGang.name ~= victimGang.name and CG.RecordRivalKillStat then
        CG.RecordRivalKillStat(killerSrc, victimSrc)
    end

    if killerGang then
        CG.AddTurfInfluence(
            turfName,
            killerGang.name,
            (CG.GetTurfRespectConfig(turfName).killGain or 5),
            'kill',
            CG.GetCitizenId(killerSrc)
        )
    end

    if victimGang then
        CG.AddTurfInfluence(
            turfName,
            victimGang.name,
            -((CG.GetTurfRespectConfig(turfName).deathLoss or 3)),
            'death',
            CG.GetCitizenId(victimSrc)
        )
    end

    return true
end

function CG.StartCapture(src, turfName)
    local turfConfig = getTurfConfig(turfName)
    local turf = CG.Cache.turfs[turfName]
    if not turfConfig or not turf then
        CG.Notify(src, 'Invalid block.', 'error')
        return
    end

    if not turfConfig.capture.enabled then
        CG.Notify(src, 'This block cannot be captured.', 'error')
        return
    end

    if CG.Distance(src, turfConfig.center) > turfConfig.radius then
        CG.Notify(src, 'You are not inside this block.', 'error')
        return
    end

    local gang = CG.GetPlayerGang(src)
    if not gang then
        CG.Notify(src, 'You are not in a gang.', 'error')
        return
    end

    if gang.grade < (turfConfig.capture.requiredGrade or 0) then
        CG.Notify(src, 'Your rank cannot start a block capture.', 'error')
        return
    end

    if turf.owner == gang.name then
        CG.Notify(src, 'Your gang already controls this block.', 'error')
        return
    end

    local now = os.time()
    if turf.lastCapture and now - turf.lastCapture < turfConfig.capture.cooldownSeconds then
        local remaining = turfConfig.capture.cooldownSeconds - (now - turf.lastCapture)
        CG.Notify(src, ('This block is on cooldown for %s more seconds.'):format(remaining), 'error')
        return
    end

    local count = CG.GetOnlineGangCount(gang.name)

    if count < (turfConfig.capture.minGangMembersOnline or 1) then
        CG.Notify(src, 'Not enough gang members are available for a capture.', 'error')
        return
    end

    local captureDuration = turfConfig.capture.durationSeconds
    if CG.GetGangUpgradeBonuses then
        local reduction = CG.GetGangUpgradeBonuses(gang.name).captureSecondsReduction or 0
        local minDuration = Config.Upgrades.options.captureSpeed.minDurationSeconds or 180
        captureDuration = math.max(minDuration, captureDuration - reduction)
    end

    local token = ('%s:%s:%s:%s'):format(src, turfName, gang.name, math.random(111111, 999999))
    CG.Cache.captures[token] = {
        source = src,
        turf = turfName,
        gang = gang.name,
        started = now,
        duration = captureDuration
    }

    CG.DispatchTurfCapture(src, turfName)
    TriggerClientEvent('creally_gangs:client:startCapture', src, token, turfName, turfConfig.label, captureDuration)
end

RegisterNetEvent('creally_gangs:server:startCapture', function(turfName)
    CG.StartCapture(source, turfName)
end)

RegisterNetEvent('creally_gangs:server:finishCapture', function(token, success)
    local src = source
    local capture = CG.Cache.captures[token]
    if not capture or capture.source ~= src then
        CG.Notify(src, 'Invalid capture session.', 'error')
        return
    end

    CG.Cache.captures[token] = nil

    if not success then
        CG.Notify(src, 'Capture cancelled.', 'error')
        return
    end

    local turfConfig = Config.Turfs[capture.turf]
    local turf = CG.Cache.turfs[capture.turf]
    if not turfConfig or not turf then return end

    if os.time() - capture.started < math.max(capture.duration - 5, 1) then
        CG.Notify(src, 'Capture finished too quickly.', 'error')
        return
    end

    if CG.Distance(src, turfConfig.center) > turfConfig.radius then
        CG.Notify(src, 'You left the block.', 'error')
        return
    end

    local gang = CG.GetPlayerGang(src)
    if not gang or gang.name ~= capture.gang then
        CG.Notify(src, 'You are no longer in the capturing gang.', 'error')
        return
    end

    turf.owner = capture.gang
    turf.influence = {}
    turf.influence[capture.gang] = (CG.GetTurfRespectConfig(capture.turf).defaultOwnerValue or 75)
    turf.lastCapture = os.time()

    saveTurf(capture.turf)

    if CG.RecordBlockTakenStat then
        CG.RecordBlockTakenStat(src)
    end

    CG.Log(capture.gang, 'turf_capture', ('Captured block %s.'):format(turfConfig.label), CG.GetCitizenId(src))
    TriggerClientEvent('creally_gangs:client:turfUpdated', -1, capture.turf, turf.owner, turf.influence)
    CG.Notify(src, ('Your gang captured %s.'):format(turfConfig.label), 'success')
end)

function CG.StartPassiveIncomeLoop()
    CreateThread(function()
        while true do
            Wait(60000)

            local now = os.time()

            for turfName, turfConfig in pairs(Config.Turfs) do
                local income = CG.GetTurfProtectionConfig(turfName)
                local turf = CG.Cache.turfs[turfName]

                if income and income.enabled and turf and turf.owner then
                    local lastPayout = turf.lastPayout or now

                    if now - lastPayout >= income.intervalSeconds then
                        turf.lastPayout = now
                        local payoutAmount = income.amount
                        if CG.GetGangUpgradeBonuses then
                            payoutAmount = payoutAmount + (CG.GetGangUpgradeBonuses(turf.owner).passiveIncome or 0)
                        end
                        CG.AddGangBalance(turf.owner, payoutAmount, 'passive_turf_income')
                        saveTurf(turfName)
                    end
                end
            end
        end
    end)
end


local function formatTimestamp(timestamp)
    timestamp = tonumber(timestamp) or 0
    if timestamp <= 0 then return 'Never' end
    return os.date('%Y-%m-%d %H:%M:%S', timestamp)
end

local function getOwnerLabel(owner)
    if not owner then return 'None' end
    return Config.Gangs[owner] and Config.Gangs[owner].label or owner
end

function CG.GetTurfStatus(turfName)
    local config = Config.Turfs[turfName]
    local turf = CG.Cache.turfs[turfName]
    if not config or not turf then return nil end

    local now = os.time()
    local capture = config.capture or {}
    local cooldownSeconds = capture.cooldownSeconds or 0
    local lastCapture = tonumber(turf.lastCapture) or 0
    local cooldownRemaining = 0

    if lastCapture > 0 and cooldownSeconds > 0 then
        cooldownRemaining = math.max(0, cooldownSeconds - (now - lastCapture))
    end

    local income = CG.GetTurfProtectionConfig(turfName) or {}
    local lastPayout = tonumber(turf.lastPayout) or 0
    local interval = tonumber(income.intervalSeconds) or 0
    local nextPayoutRemaining = 0

    if income.enabled and interval > 0 then
        if lastPayout <= 0 then
            nextPayoutRemaining = interval
        else
            nextPayoutRemaining = math.max(0, interval - (now - lastPayout))
        end
    end

    local influenceRows = {}
    local maxInfluence = (CG.GetTurfRespectConfig(turfName) and CG.GetTurfRespectConfig(turfName).max) or 100
    local seen = {}

    for gangName, gangConfig in pairs(Config.Gangs) do
        local value = 0
        if turf.influence and turf.influence[gangName] ~= nil then
            value = tonumber(turf.influence[gangName]) or 0
        end

        if value > 0 or turf.owner == gangName then
            influenceRows[#influenceRows + 1] = {
                name = gangName,
                label = gangConfig.label or gangName,
                value = value,
                max = maxInfluence,
                owner = turf.owner == gangName
            }
            seen[gangName] = true
        end
    end

    for gangName, value in pairs(turf.influence or {}) do
        if not seen[gangName] then
            influenceRows[#influenceRows + 1] = {
                name = gangName,
                label = getOwnerLabel(gangName),
                value = tonumber(value) or 0,
                max = maxInfluence,
                owner = turf.owner == gangName
            }
        end
    end

    table.sort(influenceRows, function(a, b)
        if a.owner ~= b.owner then return a.owner end
        return (a.value or 0) > (b.value or 0)
    end)

    return {
        name = turfName,
        label = config.label,
        owner = turf.owner,
        ownerLabel = getOwnerLabel(turf.owner),
        influence = influenceRows,
        capture = {
            enabled = capture.enabled == true,
            ready = cooldownRemaining <= 0,
            cooldownRemaining = cooldownRemaining,
            cooldownSeconds = cooldownSeconds,
            durationSeconds = capture.durationSeconds or 0,
            requiredGrade = capture.requiredGrade or 0,
            minGangMembersOnline = capture.minGangMembersOnline or 1,
            lastCapture = lastCapture,
            lastCaptureText = formatTimestamp(lastCapture)
        },
        passiveIncome = {
            enabled = income.enabled == true,
            amount = income.amount or 0,
            intervalSeconds = interval,
            nextPayoutRemaining = nextPayoutRemaining,
            lastPayout = lastPayout,
            lastPayoutText = formatTimestamp(lastPayout)
        }
    }
end

function CG.GetGangTurfStatuses(gangName)
    local results = {}

    for turfName in pairs(Config.Turfs) do
        local status = CG.GetTurfStatus(turfName)
        if status then
            local include = status.owner == gangName

            if not include then
                for _, row in ipairs(status.influence or {}) do
                    if row.name == gangName and (row.value or 0) > 0 then
                        include = true
                        break
                    end
                end
            end

            if include then
                results[#results + 1] = status
            end
        end
    end

    table.sort(results, function(a, b)
        return (a.label or a.name) < (b.label or b.name)
    end)

    return results
end

lib.callback.register('creally_gangs:server:getTurfData', function(src, turfName)
    if not turfName or not Config.Turfs[turfName] then
        return nil, 'Invalid block.'
    end

    local status = CG.GetTurfStatus(turfName)
    if not status then
        return nil, 'Turf data is not loaded yet.'
    end

    local events = MySQL.query.await(
        'SELECT gang, actor_citizenid, event_type, amount, created_at FROM creally_turf_events WHERE turf = ? ORDER BY id DESC LIMIT 8',
        { turfName }
    )

    status.events = events or {}
    return status
end)

