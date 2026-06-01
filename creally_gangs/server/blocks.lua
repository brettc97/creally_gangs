CG = CG or {}

local function getGangBlockColor(gangName)
    if not gangName then
        return Config.BlockMap.neutralColor or 40
    end

    if Config.BlockMap.gangColors and Config.BlockMap.gangColors[gangName] then
        return Config.BlockMap.gangColors[gangName]
    end

    if Config.Gangs[gangName] and Config.Gangs[gangName].blockColor then
        return Config.Gangs[gangName].blockColor
    end

    return Config.BlockMap.neutralColor or 40
end

local function getBlockMapArea(turfConfig)
    local radius = turfConfig.radius or 50.0
    local mapArea = turfConfig.mapArea or {}

    local width = mapArea.width or Config.BlockMap.defaultWidth or (radius * 2.0)
    local height = mapArea.height or Config.BlockMap.defaultHeight or width

    if (mapArea.shape or Config.BlockMap.shape) == 'square' then
        local size = mapArea.size or math.max(width, height)
        width = size
        height = size
    end

    return {
        shape = mapArea.shape or Config.BlockMap.shape or 'square',
        width = width + 0.0,
        height = height + 0.0,
        rotation = (mapArea.rotation or 0.0) + 0.0
    }
end

function CG.GetBlockMapData()
    local blocks = {}

    for turfName, turfConfig in pairs(Config.Turfs or {}) do
        local live = CG.Cache.turfs and CG.Cache.turfs[turfName] or nil
        local owner = live and live.owner or turfConfig.owner

        if Config.BlockMap.showUnownedBlocks or owner then
            blocks[#blocks + 1] = {
                name = turfName,
                label = turfConfig.label or turfName,
                owner = owner,
                ownerLabel = owner and Config.Gangs[owner] and Config.Gangs[owner].label or nil,
                center = turfConfig.center,
                radius = turfConfig.radius or 50.0,
                mapArea = getBlockMapArea(turfConfig),
                color = getGangBlockColor(owner)
            }
        end
    end

    return blocks
end

lib.callback.register('creally_gangs:server:getBlockMapData', function(src)
    if not Config.BlockMap or not Config.BlockMap.enabled then
        return {}
    end

    return CG.GetBlockMapData()
end)
