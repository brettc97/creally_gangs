CG = CG or {}

local function formatTimestamp(timestamp)
    timestamp = tonumber(timestamp) or 0
    if timestamp <= 0 then return 'Never' end
    return os.date('%Y-%m-%d %H:%M:%S', timestamp)
end

local function secondsRemaining(targetTime, now)
    targetTime = tonumber(targetTime) or 0
    now = tonumber(now) or os.time()
    return math.max(targetTime - now, 0)
end

local function getAllInfluenceRows(turfConfig, turf)
    local rows = {}
    local seen = {}
    local maxInfluence = turfConfig.influence and turfConfig.influence.max or 100

    for gangName, gangConfig in pairs(Config.Gangs) do
        seen[gangName] = true
        rows[#rows + 1] = {
            gang = gangName,
            label = gangConfig.label or gangName,
            value = tonumber(turf.influence and turf.influence[gangName]) or 0,
            max = maxInfluence,
            owner = turf.owner == gangName
        }
    end

    for gangName, value in pairs(turf.influence or {}) do
        if not seen[gangName] then
            rows[#rows + 1] = {
                gang = gangName,
                label = gangName,
                value = tonumber(value) or 0,
                max = maxInfluence,
                owner = turf.owner == gangName
            }
        end
    end

    table.sort(rows, function(a, b)
        if a.value == b.value then
            return a.label < b.label
        end
        return a.value > b.value
    end)

    return rows
end

function CG.GetTurfStatus(turfName, includeEvents)
    local turfConfig = Config.Turfs[turfName]
    local turf = CG.Cache.turfs[turfName]
    if not turfConfig or not turf then return nil end

    local now = os.time()
    local capture = turfConfig.capture or {}
    local income = turfConfig.passiveIncome or {}
    local ownerLabel = 'None'

    if turf.owner and Config.Gangs[turf.owner] then
        ownerLabel = Config.Gangs[turf.owner].label or turf.owner
    elseif turf.owner then
        ownerLabel = turf.owner
    end

    local captureCooldownRemaining = 0
    if capture.cooldownSeconds and turf.lastCapture then
        captureCooldownRemaining = secondsRemaining((turf.lastCapture or 0) + capture.cooldownSeconds, now)
    end

    local nextPayoutRemaining = 0
    if income.enabled and income.intervalSeconds and turf.owner then
        nextPayoutRemaining = secondsRemaining((turf.lastPayout or now) + income.intervalSeconds, now)
    end

    local status = {
        name = turfName,
        label = turfConfig.label,
        owner = turf.owner,
        ownerLabel = ownerLabel,
        radius = turfConfig.radius,
        influence = getAllInfluenceRows(turfConfig, turf),
        maxInfluence = turfConfig.influence and turfConfig.influence.max or 100,
        capture = {
            enabled = capture.enabled == true,
            durationSeconds = capture.durationSeconds or 0,
            cooldownSeconds = capture.cooldownSeconds or 0,
            cooldownRemaining = captureCooldownRemaining,
            ready = captureCooldownRemaining <= 0,
            minGangMembersOnline = capture.minGangMembersOnline or 1,
            requiredGrade = capture.requiredGrade or 0,
            requireCaptureToFlip = capture.requireCaptureToFlip == true,
            lastCapture = turf.lastCapture or 0,
            lastCaptureText = formatTimestamp(turf.lastCapture)
        },
        passiveIncome = {
            enabled = income.enabled == true,
            amount = income.amount or 0,
            intervalSeconds = income.intervalSeconds or 0,
            nextPayoutRemaining = nextPayoutRemaining,
            lastPayout = turf.lastPayout or 0,
            lastPayoutText = formatTimestamp(turf.lastPayout)
        },
        events = {}
    }

    if includeEvents then
        local events = MySQL.query.await(
            'SELECT gang, actor_citizenid, event_type, amount, created_at FROM creally_turf_events WHERE turf = ? ORDER BY id DESC LIMIT 8',
            { turfName }
        )
        status.events = events or {}
    end

    return status
end

function CG.GetGangTurfStatuses(gangName)
    local rows = {}

    for turfName in pairs(Config.Turfs) do
        local status = CG.GetTurfStatus(turfName, false)
        if status then
            local hasInfluence = false
            for _, influence in ipairs(status.influence or {}) do
                if influence.gang == gangName and influence.value > 0 then
                    hasInfluence = true
                    break
                end
            end

            if status.owner == gangName or hasInfluence then
                rows[#rows + 1] = status
            end
        end
    end

    table.sort(rows, function(a, b)
        return a.label < b.label
    end)

    return rows
end

lib.callback.register('creally_gangs:server:getTurfData', function(src, turfName)
    if not Config.Turfs[turfName] then
        return nil, 'Invalid turf.'
    end

    -- Turf data is not sensitive; anyone at the target zone can inspect it.
    return CG.GetTurfStatus(turfName, true)
end)

lib.callback.register('creally_gangs:server:getGangTurfs', function(src, gangName)
    local gang = CG.GetPlayerGang(src)
    if not gang or gang.name ~= gangName then
        return nil, 'You are not in this gang.'
    end

    return CG.GetGangTurfStatuses(gangName)
end)
