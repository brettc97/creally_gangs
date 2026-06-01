CG = CG or {}

local function getHouse(houseName)
    return Config.Traphouses and Config.Traphouses.houses and Config.Traphouses.houses[houseName] or nil
end

local function getPlayerHouse(src, gangName)
    local gang = CG.GetPlayerGang(src)
    if not gang then return nil, nil end
    if gangName and gang.name ~= gangName then return nil, gang end

    for houseName, house in pairs((Config.Traphouses and Config.Traphouses.houses) or {}) do
        if house.gang == gang.name then
            return houseName, house, gang
        end
    end

    return nil, nil, gang
end

local function isInsideHouse(src, house)
    if not house then return false end

    local center = house.center
        or (house.farm and house.farm.coords)
        or (house.processing and house.processing.coords)

    if not center then return false end

    local radius = (Config.ITDrugs and Config.ITDrugs.traphouseRadius) or 35.0
    return CG.Distance(src, center) <= radius
end

function CG.CanUseTraphouse(src, houseName, action)
    local house = getHouse(houseName)
    if not house then return false, 'Invalid traphouse.' end

    local ok, gang = CG.RequireGangGrade(src, house.gang, 0)
    if not ok then return false, gang end

    if not isInsideHouse(src, house) then
        return false, 'You are not inside this traphouse.'
    end

    return true, gang, house
end

function CG.CanUseITDrugs(src, action, context)
    if not Config.ITDrugs or not Config.ITDrugs.enabled then
        return true
    end

    action = action or 'unknown'
    context = context or {}

    local requireGang = false

    if action == 'plant' then
        requireGang = Config.ITDrugs.requireGangForPlanting
    elseif action == 'harvest' then
        requireGang = Config.ITDrugs.requireGangForHarvesting
    elseif action == 'process' then
        requireGang = Config.ITDrugs.requireGangForProcessing
    elseif action == 'sell' then
        requireGang = Config.ITDrugs.requireGangForSellingBonus
    end

    local gang = CG.GetPlayerGang(src)
    if requireGang and not gang then
        return false, 'You must be in a gang to do this.'
    end

    if action == 'process' and Config.ITDrugs.requireTraphouseForProcessing then
        if not gang then
            return false, 'You must be in a gang to process here.'
        end

        local houseName, house = getPlayerHouse(src, gang.name)
        if not house then
            return false, 'Your gang does not have a configured traphouse.'
        end

        if not isInsideHouse(src, house) then
            return false, 'You must be inside your gang traphouse to process.'
        end
    end

    return true, gang
end

local function addRespectForITDrugs(src, action, reason)
    if not Config.ITDrugs or not Config.ITDrugs.enabled then return end

    local gang = CG.GetPlayerGang(src)
    if not gang then return end

    local amount = 0
    if Config.ITDrugs.respect then
        amount = tonumber(Config.ITDrugs.respect[action]) or 0
    end

    if amount <= 0 then return end

    local turfName = CG.FindPlayerTurf(src)
    if not turfName then return end

    CG.AddTurfInfluence(turfName, gang.name, amount, reason or ('it_drugs_' .. action), CG.GetCitizenId(src))
end

function CG.RegisterITDrugsAction(src, action, context)
    context = context or {}

    local ok, gangOrReason = CG.CanUseITDrugs(src, action, context)
    if not ok then
        return false, gangOrReason
    end

    addRespectForITDrugs(src, action, 'it_drugs_' .. tostring(action))

    local gang = CG.GetPlayerGang(src)
    if gang then
        local shouldLog = false
        if action == 'plant' then shouldLog = Config.ITDrugs.logPlanting end
        if action == 'harvest' then shouldLog = Config.ITDrugs.logHarvesting end
        if action == 'process' then shouldLog = Config.ITDrugs.logProcessing end
        if action == 'sell' then shouldLog = Config.ITDrugs.logSelling end

        if shouldLog then
            CG.Log(
                gang.name,
                'it_drugs_' .. tostring(action),
                ('it-drugs action: %s | %s'):format(tostring(action), json.encode(context)),
                CG.GetCitizenId(src)
            )
        end
    end

    return true
end

-- Server event bridge for patched it-drugs code.
AddEventHandler('creally_gangs:server:itDrugsAction', function(src, action, context)
    if type(src) ~= 'number' then return end
    CG.RegisterITDrugsAction(src, action, context or {})
end)

RegisterNetEvent('creally_gangs:server:setTraphouseDoors', function(houseName, locked)
    local src = source
    local house = getHouse(houseName)
    if not house or not house.doorlocks or not house.doorlocks.enabled then return end

    local bossGrade = Config.Gangs[house.gang] and Config.Gangs[house.gang].bossGrade or 4
    local ok, reason = CG.RequireGangGrade(src, house.gang, bossGrade)
    if not ok then
        CG.Notify(src, reason, 'error')
        return
    end

    for _, doorId in ipairs(house.doorlocks.ids or {}) do
        TriggerEvent('ox_doorlock:setState', doorId, locked == true and 1 or 0)
    end

    CG.Notify(src, locked and 'Traphouse doors locked.' or 'Traphouse doors unlocked.', 'success')
end)


local function traphouseBossAccess(src, gangName)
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
        return false, 'You are not allowed to view this gang menu.'
    end

    return true, gang, gangConfig
end

local function traphouseCoordText(coords)
    if not coords then return 'Not configured' end
    return ('%.2f, %.2f, %.2f'):format(coords.x, coords.y, coords.z)
end

lib.callback.register('creally_gangs:server:getGangTraphouses', function(src, gangName)
    if not Config.Traphouses or not Config.Traphouses.enabled then
        return nil, 'Traphouses are disabled.'
    end

    local ok, gangOrReason = traphouseBossAccess(src, gangName)
    if not ok then
        return nil, gangOrReason
    end

    local houses = {}

    for houseName, house in pairs((Config.Traphouses and Config.Traphouses.houses) or {}) do
        if house.gang == gangName then
            local center = house.center
                or (house.farm and house.farm.coords)
                or (house.processing and house.processing.coords)

            local dist = center and math.floor(CG.Distance(src, center)) or nil
            local doorCount = house.doorlocks and house.doorlocks.ids and #house.doorlocks.ids or 0

            houses[#houses + 1] = {
                name = houseName,
                label = house.label or houseName,
                gang = house.gang,
                gangLabel = Config.Gangs[house.gang] and Config.Gangs[house.gang].label or house.gang,
                isOwnedByGang = house.gang == gangName,
                centerText = traphouseCoordText(center),
                distance = dist,
                inside = center and isInsideHouse(src, house) or false,
                doorCount = doorCount,
                doorControls = house.doorlocks and house.doorlocks.enabled and house.doorlocks.bossControls ~= false
            }
        end
    end

    table.sort(houses, function(a, b)
        return (a.label or a.name) < (b.label or b.name)
    end)

    return {
        gang = gangOrReason,
        gangLabel = Config.Gangs[gangName] and Config.Gangs[gangName].label or gangName,
        houses = houses
    }
end)
