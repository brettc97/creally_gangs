local GangBlockCornerSelling = {
    enabled = true,
    debug = false,

    -- Buyer spawn cadence while the radial-menu cornerselling session is active.
    spawnIntervalSeconds = 45,
    spawnChance = 100,

    spawnMinDistance = 18.0,
    spawnMaxDistance = 32.0,

    approachDistance = 2.0,
    maxLifetimeSeconds = 120,
    despawnAfterSaleSeconds = 8,

    -- Walking farther than this from where cornerselling was toggled on cancels the session.
    maxDistanceFromStart = 75.0,

    -- Leaving an eligible gang-owned Block cancels the session.
    stopWhenBlockStateInvalid = true,

    models = {
        `a_m_m_skater_01`,
        `a_m_y_skater_01`,
        `a_m_y_stbla_02`,
        `a_m_y_stwhi_02`,
        `a_f_y_hipster_02`
    }
}

local activeBuyer = nil
local activeOffer = nil
local lastSpawn = 0
local playerLoaded = false
local wasLoadedLastTick = false
local wasDeadLastTick = false

-- This is now the important session flag.
-- It is only enabled by the radial-menu qbx_drugs cornerselling event.
local sessionActive = false
local sessionStartCoords = nil

local function notify(description, type)
    lib.notify({
        title = 'Corner Selling',
        description = description,
        type = type or 'inform'
    })
end

local function debugPrint(message)
    if GangBlockCornerSelling.debug then
        print(('[qbx_drugs gangblock] %s'):format(message))
    end
end

local function cleanupBuyer(delay)
    delay = delay or 0

    local buyer = activeBuyer

    activeBuyer = nil
    activeOffer = nil

    if not buyer or not DoesEntityExist(buyer) then return end

    pcall(function()
        exports.ox_target:removeLocalEntity(buyer)
    end)

    CreateThread(function()
        if delay > 0 then
            Wait(delay * 1000)
        end

        if DoesEntityExist(buyer) then
            ClearPedTasks(buyer)
            TaskWanderStandard(buyer, 10.0, 10)
            Wait(3000)
        end

        if DoesEntityExist(buyer) then
            DeleteEntity(buyer)
        end
    end)
end

local function stopSession(reason, showNotify)
    if not sessionActive and not activeBuyer then return end

    debugPrint(('stopping session: %s'):format(reason or 'unknown'))

    sessionActive = false
    sessionStartCoords = nil
    activeOffer = nil
    lastSpawn = 0

    cleanupBuyer(0)

    if showNotify then
        notify(reason or 'Corner selling stopped.', 'inform')
    end
end

local function startSession(reason)
    if sessionActive then
        stopSession('Corner selling stopped.', true)
        return
    end

    local ped = PlayerPedId()
    if not ped or ped == 0 or IsEntityDead(ped) or IsPedDeadOrDying(ped, true) then
        notify('You cannot start corner selling right now.', 'error')
        return
    end

    sessionActive = true
    sessionStartCoords = GetEntityCoords(ped)

    -- Allow the first buyer to spawn immediately after toggle if all checks pass.
    lastSpawn = -(GangBlockCornerSelling.spawnIntervalSeconds * 1000)

    notify('Corner selling started.', 'success')
    debugPrint(('starting session: %s'):format(reason or 'radial toggle'))
end

local function setPlayerLoaded(value, reason)
    value = value == true

    if playerLoaded == value then return end

    playerLoaded = value
    debugPrint(('playerLoaded = %s (%s)'):format(tostring(playerLoaded), reason or 'unknown'))

    if not playerLoaded then
        stopSession('Corner selling stopped: player unloaded.', false)
    end
end

local function isStateLoggedIn()
    if LocalPlayer and LocalPlayer.state then
        local stateValue = LocalPlayer.state.isLoggedIn

        if stateValue ~= nil then
            return stateValue == true
        end
    end

    return playerLoaded == true
end

local function isPlayerDeadOrDying()
    local ped = PlayerPedId()
    if not ped or ped == 0 then return true end

    return IsEntityDead(ped) or IsPedDeadOrDying(ped, true)
end

local function canRunBuyerLoop()
    if not GangBlockCornerSelling.enabled then return false end
    if not sessionActive then return false end
    if not isStateLoggedIn() then return false end
    if not NetworkIsPlayerActive(PlayerId()) then return false end

    local ped = PlayerPedId()
    if not ped or ped == 0 then return false end
    if IsEntityDead(ped) or IsPedDeadOrDying(ped, true) then return false end
    if IsPedInAnyVehicle(ped, false) then return false end

    return true
end

local function handlePlayerDeath(reason)
    stopSession('Corner selling stopped: you died.', true)
    debugPrint(('death detected: %s'):format(reason or 'unknown'))
end

local function handlePlayerRespawn(reason)
    debugPrint(('respawn detected: %s'):format(reason or 'unknown'))
    -- Do not restart session here. Player must toggle radial menu again.
    cleanupBuyer(0)
end

local function loadModel(model)
    if not IsModelInCdimage(model) then
        debugPrint(('model is not in cdimage: %s'):format(model))
        return false
    end

    RequestModel(model)

    local timeout = GetGameTimer() + 5000

    while not HasModelLoaded(model) do
        Wait(10)

        if GetGameTimer() > timeout then
            debugPrint(('model load timed out: %s'):format(model))
            return false
        end
    end

    return true
end

local function getSpawnCoords()
    local ped = PlayerPedId()
    local playerCoords = GetEntityCoords(ped)

    for _ = 1, 15 do
        local angle = math.random() * math.pi * 2.0
        local distance = math.random(
            math.floor(GangBlockCornerSelling.spawnMinDistance),
            math.floor(GangBlockCornerSelling.spawnMaxDistance)
        )

        local x = playerCoords.x + math.cos(angle) * distance
        local y = playerCoords.y + math.sin(angle) * distance
        local z = playerCoords.z + 5.0

        local foundGround, groundZ = GetGroundZFor_3dCoord(x, y, z, false)

        if foundGround then
            return vec3(x, y, groundZ)
        end
    end

    local fallback = GetOffsetFromEntityInWorldCoords(ped, 0.0, 22.0, 0.0)
    return vec3(fallback.x, fallback.y, fallback.z)
end

local function walkAwayAndDespawn()
    cleanupBuyer(GangBlockCornerSelling.despawnAfterSaleSeconds)
end

local function addBuyerTarget(buyer, offer)
    exports.ox_target:addLocalEntity(buyer, {
        {
            name = 'qbx_drugs_gangblock_sell',
            icon = 'fa-solid fa-hand-holding-dollar',
            label = ('Sell %sx %s for $%s'):format(
                offer.amount,
                offer.chosen.label or offer.chosen.item,
                offer.total
            ),
            distance = 2.0,
            onSelect = function()
                if not activeBuyer or not DoesEntityExist(activeBuyer) then return end

                if not sessionActive or not isStateLoggedIn() or isPlayerDeadOrDying() then
                    cleanupBuyer(0)
                    return
                end

                TriggerServerEvent(
                    'qb-drugs:server:sellCornerDrugs',
                    offer.idx,
                    offer.amount,
                    offer.total
                )

                TaskStartScenarioInPlace(activeBuyer, 'WORLD_HUMAN_STAND_IMPATIENT', 0, true)
                walkAwayAndDespawn()
            end
        },
        {
            name = 'qbx_drugs_gangblock_decline',
            icon = 'fa-solid fa-xmark',
            label = 'Decline offer',
            distance = 2.0,
            onSelect = function()
                notify('You declined the offer.', 'inform')
                cleanupBuyer(1)
            end
        }
    })
end

local function spawnBuyer(offer)
    if activeBuyer and DoesEntityExist(activeBuyer) then
        debugPrint('spawn blocked: active buyer already exists')
        return false
    end

    if not canRunBuyerLoop() then
        debugPrint('spawn blocked: session/player state invalid')
        return false
    end

    local spawnCoords = getSpawnCoords()
    if not spawnCoords then
        notify('Could not find buyer spawn coords.', 'error')
        return false
    end

    local model = GangBlockCornerSelling.models[math.random(1, #GangBlockCornerSelling.models)]
    if not loadModel(model) then
        notify('Could not load buyer model.', 'error')
        return false
    end

    local playerPed = PlayerPedId()

    local buyer = CreatePed(
        4,
        model,
        spawnCoords.x,
        spawnCoords.y,
        spawnCoords.z,
        0.0,
        true,
        true
    )

    SetModelAsNoLongerNeeded(model)

    if not DoesEntityExist(buyer) then
        notify('Buyer ped failed to spawn.', 'error')
        return false
    end

    SetEntityAsMissionEntity(buyer, true, true)
    SetBlockingOfNonTemporaryEvents(buyer, true)
    SetPedFleeAttributes(buyer, 0, false)
    SetPedCombatAttributes(buyer, 17, true)
    SetPedCanRagdoll(buyer, true)

    activeBuyer = buyer
    activeOffer = offer

    TaskGoToEntity(
        buyer,
        playerPed,
        -1,
        GangBlockCornerSelling.approachDistance,
        1.0,
        1073741824,
        0
    )

    addBuyerTarget(buyer, offer)

    notify('Someone nearby looks interested in buying.', 'inform')
    debugPrint(('spawned buyer at %.2f %.2f %.2f'):format(spawnCoords.x, spawnCoords.y, spawnCoords.z))

    CreateThread(function()
        local started = GetGameTimer()

        while activeBuyer == buyer and DoesEntityExist(buyer) do
            Wait(1000)

            if not sessionActive or not isStateLoggedIn() then
                cleanupBuyer(0)
                break
            end

            if isPlayerDeadOrDying() then
                handlePlayerDeath('active buyer monitor')
                break
            end

            if #(GetEntityCoords(buyer) - GetEntityCoords(PlayerPedId())) > 80.0 then
                cleanupBuyer(0)
                break
            end

            if GetGameTimer() - started > GangBlockCornerSelling.maxLifetimeSeconds * 1000 then
                cleanupBuyer(0)
                break
            end
        end
    end)

    return true
end

local function getState()
    local ok, state = pcall(function()
        return lib.callback.await('qb-drugs:server:getGangBlockCornerState', false)
    end)

    if not ok then
        return nil, state
    end

    return state
end

local function trySpawnFromOffer(ignoreState)
    if not canRunBuyerLoop() then
        debugPrint('trySpawnFromOffer blocked: not active/loaded/valid')
        return false
    end

    if not ignoreState then
        local state, err = getState()

        if not state then
            debugPrint(('state callback failed: %s'):format(err or 'unknown'))
            return false
        end

        if not state.allowed then
            debugPrint(('not allowed: %s | multiplier %s'):format(state.reason or 'no reason', state.multiplier or 'nil'))
            return false
        end
    end

    local ok, offer = pcall(function()
        return lib.callback.await('qb-drugs:server:getDrugOffer', false)
    end)

    if not ok then
        notify(('getDrugOffer failed: %s'):format(offer), 'error')
        return false
    end

    if offer and offer.chosen and offer.amount and offer.total then
        return spawnBuyer(offer)
    end

    notify('No drug offer available. Make sure you have a sellable drug item.', 'error')
    stopSession('Corner selling stopped: no sellable drugs.', false)
    return false
end

-- IMPORTANT:
-- This listens to the existing qbx_drugs/radial menu event.
-- Toggling the radial menu starts/stops this gang-block buyer session.
RegisterNetEvent('qb-drugs:client:cornerselling', function()
    if sessionActive then
        stopSession('Corner selling stopped.', true)
    else
        startSession('qb-drugs:client:cornerselling')
    end
end)

-- QB/QBX compatibility events.
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    setPlayerLoaded(true, 'QBCore:Client:OnPlayerLoaded')
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    setPlayerLoaded(false, 'QBCore:Client:OnPlayerUnload')
end)

RegisterNetEvent('qbx_core:client:playerLoaded', function()
    setPlayerLoaded(true, 'qbx_core:client:playerLoaded')
end)

RegisterNetEvent('qbx_core:client:playerLoggedOut', function()
    setPlayerLoaded(false, 'qbx_core:client:playerLoggedOut')
end)

RegisterNetEvent('qbx_core:client:playerUnloaded', function()
    setPlayerLoaded(false, 'qbx_core:client:playerUnloaded')
end)

-- Death/respawn compatibility hooks.
AddEventHandler('baseevents:onPlayerDied', function()
    handlePlayerDeath('baseevents:onPlayerDied')
end)

AddEventHandler('baseevents:onPlayerKilled', function()
    handlePlayerDeath('baseevents:onPlayerKilled')
end)

RegisterNetEvent('hospital:client:RespawnAtHospital', function()
    handlePlayerRespawn('hospital:client:RespawnAtHospital')
end)

RegisterNetEvent('qbx_medical:client:playerDied', function()
    handlePlayerDeath('qbx_medical:client:playerDied')
end)

RegisterNetEvent('qbx_medical:client:playerRevived', function()
    handlePlayerRespawn('qbx_medical:client:playerRevived')
end)

-- State bag fallback for servers that use LocalPlayer.state.isLoggedIn.
AddStateBagChangeHandler('isLoggedIn', nil, function(bagName, key, value)
    local myServerId = GetPlayerServerId(PlayerId())
    if bagName ~= ('player:%s'):format(myServerId) then return end

    setPlayerLoaded(value == true, 'statebag:isLoggedIn')
end)

CreateThread(function()
    Wait(5000)

    if LocalPlayer and LocalPlayer.state and LocalPlayer.state.isLoggedIn ~= nil then
        setPlayerLoaded(LocalPlayer.state.isLoggedIn == true, 'initial statebag')
    else
        -- Fallback for servers that do not expose isLoggedIn.
        setPlayerLoaded(NetworkIsPlayerActive(PlayerId()), 'initial network active')
    end

    print('[qbx_drugs gangblock] interruptible client loaded. Use radial cornerselling to start. Debug: /gbcs_state')

    while true do
        Wait(3000)

        local loadedNow = isStateLoggedIn()

        if wasLoadedLastTick and not loadedNow then
            stopSession('Corner selling stopped: player unloaded.', false)
        end

        wasLoadedLastTick = loadedNow

        local deadNow = isPlayerDeadOrDying()

        if loadedNow and deadNow and not wasDeadLastTick then
            handlePlayerDeath('death monitor')
        elseif loadedNow and not deadNow and wasDeadLastTick then
            handlePlayerRespawn('death monitor')
        end

        wasDeadLastTick = deadNow

        if not sessionActive then
            goto continue
        end

        if sessionStartCoords then
            local dist = #(GetEntityCoords(PlayerPedId()) - sessionStartCoords)
            if dist > GangBlockCornerSelling.maxDistanceFromStart then
                stopSession('Corner selling stopped: you moved too far away.', true)
                goto continue
            end
        end

        if not canRunBuyerLoop() then
            goto continue
        end

        if GangBlockCornerSelling.stopWhenBlockStateInvalid then
            local state = getState()

            if not state or not state.allowed then
                stopSession('Corner selling stopped: you left the Block.', true)
                goto continue
            end
        end

        if activeBuyer and DoesEntityExist(activeBuyer) then goto continue end

        local now = GetGameTimer()
        if now - lastSpawn < GangBlockCornerSelling.spawnIntervalSeconds * 1000 then
            goto continue
        end

        if math.random(1, 100) > GangBlockCornerSelling.spawnChance then
            lastSpawn = now
            goto continue
        end

        lastSpawn = now
        trySpawnFromOffer(true)

        ::continue::
    end
end)

RegisterCommand('gbcs_debug', function()
    GangBlockCornerSelling.debug = not GangBlockCornerSelling.debug
    notify(('Debug %s'):format(GangBlockCornerSelling.debug and 'enabled' or 'disabled'), 'inform')
end, false)

RegisterCommand('gbcs_state', function()
    local state, err = getState()

    if not state then
        notify(('Session: %s | Loaded: %s | Dead: %s | State failed: %s'):format(
            tostring(sessionActive),
            tostring(isStateLoggedIn()),
            tostring(isPlayerDeadOrDying()),
            err or 'unknown'
        ), 'error')
        return
    end

    local dist = 0.0
    if sessionStartCoords then
        dist = #(GetEntityCoords(PlayerPedId()) - sessionStartCoords)
    end

    notify(('Session: %s | Loaded: %s | Dead: %s | Dist: %.1f | Allowed: %s | Multiplier: %s | Reason: %s'):format(
        tostring(sessionActive),
        tostring(isStateLoggedIn()),
        tostring(isPlayerDeadOrDying()),
        dist,
        tostring(state.allowed),
        tostring(state.multiplier),
        state.reason or 'none'
    ), state.allowed and 'success' or 'error')
end, false)

RegisterCommand('gbcs_forcespawn', function()
    if not sessionActive then
        notify('Corner selling is not active. Toggle it from the radial menu first.', 'error')
        return
    end

    if not isStateLoggedIn() then
        notify('Cannot force spawn: player is not loaded.', 'error')
        return
    end

    lastSpawn = GetGameTimer()
    trySpawnFromOffer(true)
end, false)

RegisterCommand('gbcs_stop', function()
    stopSession('Corner selling stopped.', true)
end, false)

RegisterCommand('gbcs_cleanup', function()
    cleanupBuyer(0)
    notify('Cleaned up active buyer.', 'inform')
end, false)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    cleanupBuyer(0)
end)
