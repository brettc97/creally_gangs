CG = CG or {}

local gangCreatorTableReady = false

local function ensureGangCreatorTable()
    if gangCreatorTableReady then return end

    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `creally_created_gangs` (
            `name` VARCHAR(64) NOT NULL,
            `label` VARCHAR(128) NOT NULL,
            `payload` LONGTEXT NOT NULL,
            `created_by` VARCHAR(64) DEFAULT NULL,
            `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
            `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
            PRIMARY KEY (`name`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
    ]], {})

    gangCreatorTableReady = true
end

local function clampNumber(value, min, max, fallback)
    value = tonumber(value)

    if value == nil then
        value = fallback
    end

    if value == nil then
        value = min or 0
    end

    if min ~= nil and value < min then value = min end
    if max ~= nil and value > max then value = max end

    return value
end

local function cleanGangName(value)
    value = tostring(value or ''):lower()
    value = value:gsub('%s+', '_')
    value = value:gsub('[^a-z0-9_]', '')
    value = value:gsub('_+', '_')
    value = value:gsub('^_+', ''):gsub('_+$', '')

    return value
end

local function safeLabel(value, fallback)
    value = tostring(value or ''):gsub('[\r\n\t]', ' ')
    value = value:gsub('%s+', ' ')
    value = value:gsub('^%s+', ''):gsub('%s+$', '')

    if value == '' then
        value = fallback
    end

    return value
end

local function coordTable(value, fallback)
    fallback = fallback or { x = 0.0, y = 0.0, z = 0.0 }

    if type(value) == 'vector3' or type(value) == 'vector4' then
        return {
            x = value.x + 0.0,
            y = value.y + 0.0,
            z = value.z + 0.0
        }
    end

    if type(value) == 'table' then
        return {
            x = clampNumber(value.x or value[1], -10000.0, 10000.0, fallback.x or 0.0),
            y = clampNumber(value.y or value[2], -10000.0, 10000.0, fallback.y or 0.0),
            z = clampNumber(value.z or value[3], -10000.0, 10000.0, fallback.z or 0.0)
        }
    end

    if type(value) == 'string' then
        local x, y, z = value:match('([%-%.%d]+)%s*,%s*([%-%.%d]+)%s*,%s*([%-%.%d]+)')
        if x and y and z then
            return {
                x = clampNumber(x, -10000.0, 10000.0, fallback.x or 0.0),
                y = clampNumber(y, -10000.0, 10000.0, fallback.y or 0.0),
                z = clampNumber(z, -10000.0, 10000.0, fallback.z or 0.0)
            }
        end
    end

    return {
        x = fallback.x or 0.0,
        y = fallback.y or 0.0,
        z = fallback.z or 0.0
    }
end

local function toVec3(coords)
    coords = coordTable(coords)
    return vec3(coords.x, coords.y, coords.z)
end

local function vecToTable(coords)
    return {
        x = coords.x + 0.0,
        y = coords.y + 0.0,
        z = coords.z + 0.0
    }
end

local function offsetCoords(coords, x, y, z)
    return {
        x = (coords.x or 0.0) + (x or 0.0),
        y = (coords.y or 0.0) + (y or 0.0),
        z = (coords.z or 0.0) + (z or 0.0)
    }
end

local function sanitizeHexColor(value)
    value = tostring(value or '#151515')
    if not value:match('^#%x%x%x%x%x%x$') then
        return '#151515'
    end

    return value
end

local function currentPlayerCoords(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then
        return { x = 0.0, y = 0.0, z = 0.0 }
    end

    return vecToTable(GetEntityCoords(ped))
end

local function creatorDefaults()
    return Config.GangCreator and Config.GangCreator.defaults or {}
end

local function qbxUpsertGang(gangName, gangConfig)
    local ok, err = pcall(function()
        exports[Config.CoreResource]:UpsertGangData(gangName, {
            label = gangConfig.label
        })

        for grade, rank in pairs(Config.SharedRanks or {}) do
            exports[Config.CoreResource]:UpsertGangGrade(gangName, grade, {
                name = rank.name,
                isboss = rank.isBoss == true,
                bankAuth = rank.bankAuth == true
            })
        end
    end)

    if not ok then
        print(('[creally_gangs] Failed to upsert Qbox gang %s: %s'):format(gangName, err))
    end

    return ok
end

local function seedGangAndBlock(payload)
    local gangName = payload.name
    local gangConfig = payload.gang
    local turfName = payload.turfName
    local turfConfig = payload.turf

    MySQL.insert.await([[
        INSERT INTO creally_gang_data (name, label, color)
        VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE label = VALUES(label), color = VALUES(color)
    ]], { gangName, gangConfig.label, gangConfig.color })

    local influence = {}
    if turfConfig.owner then
        influence[turfConfig.owner] = turfConfig.influence and turfConfig.influence.defaultOwnerValue or 75
    end

    MySQL.insert.await([[
        INSERT INTO creally_turfs (name, label, owner_gang, influence, last_payout)
        VALUES (?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE label = VALUES(label), owner_gang = VALUES(owner_gang)
    ]], {
        turfName,
        turfConfig.label,
        turfConfig.owner,
        json.encode(influence),
        os.time()
    })

    CG.Cache.gangs[gangName] = CG.Cache.gangs[gangName] or {
        name = gangName,
        rep = 0,
        balance = 0
    }

    CG.Cache.gangs[gangName].label = gangConfig.label
    CG.Cache.gangs[gangName].color = gangConfig.color

    CG.Cache.turfs[turfName] = CG.Cache.turfs[turfName] or {
        name = turfName,
        lastPayout = os.time(),
        lastCapture = 0
    }

    CG.Cache.turfs[turfName].label = turfConfig.label
    CG.Cache.turfs[turfName].owner = turfConfig.owner
    CG.Cache.turfs[turfName].influence = influence
end

local function applyCreatedGangPayload(payload)
    if type(payload) ~= 'table' or not payload.name or not payload.gang or not payload.turf then
        return false, 'Invalid gang payload.'
    end

    local gangName = payload.name

    Config.Gangs[gangName] = payload.gang
    Config.Gangs[gangName].bossMenu.coords = toVec3(Config.Gangs[gangName].bossMenu.coords)
    Config.Gangs[gangName].bossMenu.size = toVec3(Config.Gangs[gangName].bossMenu.size)
    Config.Gangs[gangName].stash.coords = toVec3(Config.Gangs[gangName].stash.coords)
    Config.Gangs[gangName].stash.size = toVec3(Config.Gangs[gangName].stash.size)

    Config.Turfs[payload.turfName] = payload.turf
    Config.Turfs[payload.turfName].center = toVec3(Config.Turfs[payload.turfName].center)

    if Config.BlockMap and Config.BlockMap.gangColors then
        Config.BlockMap.gangColors[gangName] = tonumber(payload.blockColor) or tonumber(payload.gang.blockColor) or 40
    end

    if payload.protectionSpotName and payload.protectionSpot then
        Config.ProtectionMoney = Config.ProtectionMoney or { enabled = true, spots = {} }
        Config.ProtectionMoney.spots = Config.ProtectionMoney.spots or {}
        Config.ProtectionMoney.spots[payload.protectionSpotName] = payload.protectionSpot
        Config.ProtectionMoney.spots[payload.protectionSpotName].coords = toVec3(Config.ProtectionMoney.spots[payload.protectionSpotName].coords)
        Config.ProtectionMoney.spots[payload.protectionSpotName].size = toVec3(Config.ProtectionMoney.spots[payload.protectionSpotName].size)
    end

    if payload.traphouseName and payload.traphouse then
        Config.Traphouses = Config.Traphouses or { enabled = true, houses = {} }
        Config.Traphouses.houses = Config.Traphouses.houses or {}
        Config.Traphouses.houses[payload.traphouseName] = payload.traphouse
        Config.Traphouses.houses[payload.traphouseName].center = toVec3(Config.Traphouses.houses[payload.traphouseName].center)

        if Config.Traphouses.houses[payload.traphouseName].farm then
            Config.Traphouses.houses[payload.traphouseName].farm.coords = toVec3(Config.Traphouses.houses[payload.traphouseName].farm.coords)
            Config.Traphouses.houses[payload.traphouseName].farm.size = toVec3(Config.Traphouses.houses[payload.traphouseName].farm.size)
        end

        if Config.Traphouses.houses[payload.traphouseName].processing then
            Config.Traphouses.houses[payload.traphouseName].processing.coords = toVec3(Config.Traphouses.houses[payload.traphouseName].processing.coords)
            Config.Traphouses.houses[payload.traphouseName].processing.size = toVec3(Config.Traphouses.houses[payload.traphouseName].processing.size)
        end
    end

    qbxUpsertGang(gangName, Config.Gangs[gangName])
    seedGangAndBlock(payload)

    return true
end

local function clientPayload(payload)
    return {
        name = payload.name,
        label = payload.label,
        gang = payload.gang,
        turfName = payload.turfName,
        turf = payload.turf,
        protectionSpotName = payload.protectionSpotName,
        protectionSpot = payload.protectionSpot,
        traphouseName = payload.traphouseName,
        traphouse = payload.traphouse,
        blockColor = payload.blockColor
    }
end

local function buildGangPayload(src, input, quick)
    local defaults = creatorDefaults()
    input = input or {}

    local baseCoords = currentPlayerCoords(src)

    local gangName = cleanGangName(input.name or input.gangName)
    if gangName == '' or gangName == 'none' then
        return nil, 'Invalid gang name. Use letters, numbers, and underscores only.'
    end

    if Config.Gangs[gangName] then
        return nil, 'That gang already exists.'
    end

    local label = safeLabel(input.label, gangName:upper())
    local color = sanitizeHexColor(input.color or '#151515')
    local blockColor = clampNumber(input.blockColor, 1, 85, 40)

    local bossCoords = coordTable(input.bossCoords, baseCoords)
    local stashCoords = coordTable(input.stashCoords, offsetCoords(baseCoords, 1.5, 0.0, 0.0))
    local blockCoords = coordTable(input.blockCoords, baseCoords)
    local protectionCoords = coordTable(input.protectionCoords, offsetCoords(baseCoords, 2.0, 0.0, 0.0))
    local traphouseCoords = coordTable(input.traphouseCoords, offsetCoords(baseCoords, 4.0, 0.0, 0.0))

    local turfName = cleanGangName(input.turfName or (gangName .. '_block'))
    if turfName == '' then turfName = gangName .. '_block' end

    if Config.Turfs[turfName] then
        return nil, 'That Block ID already exists.'
    end

    local protectionSpotName = cleanGangName(input.protectionSpotName or (gangName .. '_protection'))
    local traphouseName = cleanGangName(input.traphouseName or (gangName .. '_traphouse'))

    local createProtection = input.createProtection ~= false
    local createTraphouse = input.createTraphouse ~= false

    local blockRadius = clampNumber(input.blockRadius, 5.0, 500.0, defaults.blockRadius or 75.0)
    local blockMapWidth = clampNumber(input.blockMapWidth, 5.0, 750.0, defaults.blockMapWidth or blockRadius * 2.0)
    local blockMapHeight = clampNumber(input.blockMapHeight, 5.0, 750.0, defaults.blockMapHeight or blockMapWidth)

    local payload = {
        version = 1,
        name = gangName,
        label = label,
        color = color,
        blockColor = blockColor,

        gang = {
            label = label,
            color = color,
            blockColor = blockColor,
            bossGrade = clampNumber(input.bossGrade, 0, 10, defaults.bossGrade or 4),

            blip = {
                enabled = false,
                sprite = 84,
                color = blockColor,
                scale = 0.75
            },

            bossMenu = {
                enabled = true,
                coords = bossCoords,
                size = { x = 1.5, y = 1.5, z = 2.0 },
                rotation = clampNumber(input.bossRotation, 0.0, 360.0, 0.0),
                minGrade = clampNumber(input.bossMinGrade, 0, 10, defaults.bossMinGrade or 4)
            },

            stash = {
                enabled = true,
                id = 'gang_' .. gangName .. '_stash',
                label = label .. ' Stash',
                coords = stashCoords,
                size = { x = 1.5, y = 1.5, z = 2.0 },
                rotation = clampNumber(input.stashRotation, 0.0, 360.0, 0.0),
                slots = clampNumber(input.stashSlots, 10, 500, defaults.stashSlots or 100),
                weight = clampNumber(input.stashWeight, 10000, 5000000, defaults.stashWeight or 500000),
                minGrade = clampNumber(input.stashMinGrade, 0, 10, defaults.stashMinGrade or 1),

                policeRaid = {
                    enabled = true,
                    progressSeconds = 30,
                    jobs = Config.Police and Config.Police.jobs or { police = 0 }
                }
            },

            doorlocks = {
                enabled = true,
                ids = {},
                minGrade = 0,
                allowBossControls = true,
                lockOnStart = false,
                policeCanRaid = true
            }
        },

        turfName = turfName,
        turf = {
            label = safeLabel(input.turfLabel, label .. ' Block'),
            owner = gangName,
            center = blockCoords,
            radius = blockRadius,

            mapArea = {
                shape = 'square',
                width = blockMapWidth,
                height = blockMapHeight,
                rotation = clampNumber(input.blockRotation, 0.0, 360.0, 0.0)
            },

            capture = {
                enabled = true,
                durationSeconds = clampNumber(input.captureDurationSeconds, 30, 3600, defaults.captureDurationSeconds or 600),
                cooldownSeconds = clampNumber(input.captureCooldownSeconds, 0, 86400, defaults.captureCooldownSeconds or 1200),
                minGangMembersOnline = clampNumber(input.captureMinGangMembersOnline, 1, 20, defaults.captureMinGangMembersOnline or 2),
                requiredGrade = clampNumber(input.captureRequiredGrade, 0, 10, defaults.captureRequiredGrade or 2),
                requireCaptureToFlip = true
            },

            passiveIncome = {
                enabled = true,
                amount = clampNumber(input.passiveIncomeAmount, 0, 10000000, defaults.protectionAmount or 15000),
                intervalSeconds = clampNumber(input.passiveIncomeIntervalSeconds, 60, 604800, defaults.protectionIntervalSeconds or 86400)
            },

            influence = {
                max = 100,
                defaultOwnerValue = 75,
                drugSaleGain = 1,
                killGain = 2,
                deathLoss = 2
            },

            sellPriceBonus = {
                enabled = true,
                multiplier = 1.15
            }
        }
    }

    if createProtection then
        payload.protectionSpotName = protectionSpotName
        payload.protectionSpot = {
            label = 'Collect Protection Money',
            gang = gangName,
            coords = protectionCoords,
            size = { x = 1.5, y = 1.5, z = 2.0 },
            rotation = 0.0,
            minGrade = clampNumber(input.protectionMinGrade, 0, 10, defaults.protectionMinGrade or 3)
        }
    end

    if createTraphouse then
        payload.traphouseName = traphouseName
        payload.traphouse = {
            label = label .. ' Trap House',
            gang = gangName,
            center = traphouseCoords,

            doorlocks = {
                enabled = true,
                ids = {},
                minGrade = 0,
                bossControls = true,
                policeCanRaid = true
            },

            farm = {
                enabled = false,
                coords = offsetCoords(traphouseCoords, 0.0, 1.5, 0.0),
                size = { x = 2.0, y = 2.0, z = 2.0 },
                rotation = 0.0,
                minGrade = 0,
                durationSeconds = 8,
                cooldownSeconds = 60,
                reward = {
                    item = 'weed_leaf',
                    min = 1,
                    max = 3
                }
            },

            processing = {
                enabled = false,
                coords = offsetCoords(traphouseCoords, 0.0, -1.5, 0.0),
                size = { x = 2.0, y = 2.0, z = 2.0 },
                rotation = 0.0,
                minGrade = 1,
                durationSeconds = 10,
                recipes = {}
            }
        }
    end

    return payload
end

local function persistGang(payload, actor)
    ensureGangCreatorTable()

    MySQL.insert.await([[
        INSERT INTO creally_created_gangs (name, label, payload, created_by)
        VALUES (?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE label = VALUES(label), payload = VALUES(payload), created_by = VALUES(created_by)
    ]], {
        payload.name,
        payload.label,
        json.encode(payload),
        actor
    })
end

function CG.LoadCreatedGangs()
    if not Config.Modules.gangCreator and not (Config.GangCreator and Config.GangCreator.enabled) then
        return
    end

    ensureGangCreatorTable()

    local rows = MySQL.query.await('SELECT name, payload FROM creally_created_gangs ORDER BY created_at ASC', {})

    for _, row in ipairs(rows or {}) do
        local ok, payload = pcall(json.decode, row.payload or '{}')
        if ok and type(payload) == 'table' then
            local applied, reason = applyCreatedGangPayload(payload)
            if not applied then
                print(('[creally_gangs] Failed to apply created gang %s: %s'):format(row.name, reason or 'unknown'))
            end
        end
    end
end

function CG.GetCreatedGangClientPayloads()
    ensureGangCreatorTable()

    local rows = MySQL.query.await('SELECT payload FROM creally_created_gangs ORDER BY created_at ASC', {})
    local payloads = {}

    for _, row in ipairs(rows or {}) do
        local ok, payload = pcall(json.decode, row.payload or '{}')
        if ok and type(payload) == 'table' then
            payloads[#payloads + 1] = clientPayload(payload)
        end
    end

    return payloads
end

local function createGang(src, input, quick)
    if not CG.IsAdmin(src) then
        return false, 'You are not allowed to use the gang creator.'
    end

    if Config.GangCreator and Config.GangCreator.enabled == false then
        return false, 'Gang creator is disabled.'
    end

    local payload, reason = buildGangPayload(src, input or {}, quick)
    if not payload then
        return false, reason
    end

    local applied, applyReason = applyCreatedGangPayload(payload)
    if not applied then
        return false, applyReason or 'Could not apply gang.'
    end

    persistGang(payload, CG.GetCitizenId(src))
    CG.RegisterStashes()

    TriggerClientEvent('creally_gangs:client:syncCreatedGang', -1, clientPayload(payload))
    TriggerClientEvent('creally_gangs:client:refreshBlocks', -1)

    CG.Log(payload.name, 'gang_created', ('Gang %s was created by admin.'):format(payload.label), CG.GetCitizenId(src))

    return true, ('Created gang %s.'):format(payload.label), clientPayload(payload)
end

lib.callback.register('creally_gangs:server:canUseGangCreator', function(src)
    return CG.IsAdmin(src) == true
end)

lib.callback.register('creally_gangs:server:createGangFromNui', function(src, input)
    return createGang(src, input or {}, false)
end)

lib.callback.register('creally_gangs:server:quickCreateGang', function(src, input)
    return createGang(src, input or {}, true)
end)

lib.callback.register('creally_gangs:server:getCreatedGangClientData', function(src)
    return CG.GetCreatedGangClientPayloads()
end)

function CG.CreateGangFromData(src, input)
    return createGang(src or 0, input or {}, false)
end

exports('CreateGangFromData', function(src, input)
    return CG.CreateGangFromData(src or 0, input or {})
end)
