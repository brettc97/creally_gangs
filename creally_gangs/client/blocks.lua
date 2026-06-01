local blockBlips = {}

local function removeBlipSafe(blip)
    if blip and DoesBlipExist(blip) then
        RemoveBlip(blip)
    end
end

local function clearBlockBlips()
    for _, data in pairs(blockBlips) do
        removeBlipSafe(data.area)
        removeBlipSafe(data.radius)
        removeBlipSafe(data.center)
    end

    blockBlips = {}
end

local function blockLabel(block)
    local prefix = Config.BlockMap.labelPrefix or 'Block'
    local label = block.label or block.name or 'Unknown'

    if Config.BlockMap.showOwnerInLabel and block.ownerLabel then
        return ('%s: %s [%s]'):format(prefix, label, block.ownerLabel)
    end

    if Config.BlockMap.showOwnerInLabel and not block.owner then
        return ('%s: %s [Unowned]'):format(prefix, label)
    end

    return ('%s: %s'):format(prefix, label)
end

local function getAreaDimensions(block)
    local area = block.mapArea or {}
    local radius = block.radius or 50.0

    local width = area.width or Config.BlockMap.defaultWidth or (radius * 2.0)
    local height = area.height or Config.BlockMap.defaultHeight or width

    if (area.shape or Config.BlockMap.shape) == 'square' then
        local size = area.size or math.max(width, height)
        width = size
        height = size
    end

    return width + 0.0, height + 0.0, (area.rotation or 0.0) + 0.0
end

local function createAreaBlip(block)
    local width, height, rotation = getAreaDimensions(block)

    local area = AddBlipForArea(
        block.center.x,
        block.center.y,
        block.center.z,
        width,
        height
    )

    SetBlipRotation(area, math.floor(rotation))
    SetBlipColour(area, block.color or Config.BlockMap.neutralColor or 40)
    SetBlipAlpha(area, Config.BlockMap.areaAlpha or Config.BlockMap.radiusAlpha or 95)
    SetBlipDisplay(area, Config.BlockMap.display or 4)
    SetBlipHighDetail(area, true)

    return area
end

local function createRadiusBlip(block)
    local radius = AddBlipForRadius(block.center.x, block.center.y, block.center.z, block.radius + 0.0)
    SetBlipColour(radius, block.color or Config.BlockMap.neutralColor or 40)
    SetBlipAlpha(radius, Config.BlockMap.radiusAlpha or Config.BlockMap.areaAlpha or 95)
    SetBlipDisplay(radius, Config.BlockMap.display or 4)
    SetBlipHighDetail(radius, true)

    return radius
end

local function createBlockBlip(block)
    local data = {}

    if Config.BlockMap.areaBlips then
        data.area = createAreaBlip(block)
    elseif Config.BlockMap.radiusBlips then
        data.radius = createRadiusBlip(block)
    end

    if Config.BlockMap.centerBlips then
        local center = AddBlipForCoord(block.center.x, block.center.y, block.center.z)
        SetBlipSprite(center, Config.BlockMap.centerSprite or 310)
        SetBlipScale(center, Config.BlockMap.centerScale or 0.72)
        SetBlipColour(center, block.color or Config.BlockMap.neutralColor or 40)
        SetBlipAlpha(center, Config.BlockMap.centerAlpha or 255)
        SetBlipDisplay(center, Config.BlockMap.display or 4)
        SetBlipAsShortRange(center, false)

        BeginTextCommandSetBlipName('STRING')
        AddTextComponentString(blockLabel(block))
        EndTextCommandSetBlipName(center)

        data.center = center
    end

    blockBlips[block.name] = data
end

local function refreshBlockBlips()
    if not Config.BlockMap or not Config.BlockMap.enabled then
        clearBlockBlips()
        return
    end

    local blocks = lib.callback.await('creally_gangs:server:getBlockMapData', false)
    clearBlockBlips()

    for _, block in ipairs(blocks or {}) do
        if block.center and block.radius then
            createBlockBlip(block)
        end
    end
end

CreateThread(function()
    Wait(2500)
    refreshBlockBlips()
end)

RegisterNetEvent('creally_gangs:client:turfUpdated', function()
    if Config.BlockMap and Config.BlockMap.enabled then
        SetTimeout(1000, refreshBlockBlips)
    end
end)

RegisterNetEvent('creally_gangs:client:refreshBlocks', function()
    refreshBlockBlips()
end)

RegisterCommand('cg_refreshblocks', function()
    refreshBlockBlips()
    if lib and lib.notify then
        lib.notify({
            title = 'Blocks',
            description = 'Block map overlays refreshed.',
            type = 'success'
        })
    end
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    clearBlockBlips()
end)
