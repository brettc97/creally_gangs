CG = CG or {}
CG.StashLogCooldowns = CG.StashLogCooldowns or {}
CG.StashHookRegistered = CG.StashHookRegistered or false

local function getGangByStashId(stashId)
    if not stashId then return nil end

    for gangName, gang in pairs(Config.Gangs) do
        if gang.stash and gang.stash.id == stashId then
            return gangName, gang
        end
    end

    return nil
end

local function getSlotName(slot)
    if type(slot) ~= 'table' then return 'unknown' end
    return slot.name or slot.item or slot.label or 'unknown'
end

local function getSlotLabel(slot)
    if type(slot) ~= 'table' then return 'Unknown Item' end

    if slot.label then return slot.label end
    local name = slot.name or slot.item
    if not name then return 'Unknown Item' end

    local ok, items = pcall(function()
        return exports[Config.InventoryResource]:Items()
    end)

    if ok and items and items[name] and items[name].label then
        return items[name].label
    end

    return name
end

local function getMovedItem(payload, action)
    local slot = payload.fromSlot
    if action == 'deposit' and type(payload.toSlot) == 'table' then
        slot = payload.toSlot
    end

    local name = getSlotName(slot)
    local label = getSlotLabel(slot)
    local count = tonumber(payload.count or payload.amount or (type(slot) == 'table' and slot.count) or 1) or 1

    return name, label, count
end

local function cooldownKey(src, gangName, action, itemName)
    return ('%s:%s:%s:%s'):format(src or 0, gangName or 'none', action or 'move', itemName or 'unknown')
end

local function canLog(src, gangName, action, itemName)
    local cooldownMs = Config.StashLogs.cooldownMs or 750
    if cooldownMs <= 0 then return true end

    local key = cooldownKey(src, gangName, action, itemName)
    local now = GetGameTimer()
    local last = CG.StashLogCooldowns[key] or 0

    if now - last < cooldownMs then
        return false
    end

    CG.StashLogCooldowns[key] = now
    return true
end

local function logStashMove(payload, action, gangName)
    if not Config.Modules.stashLogs or not Config.StashLogs.enabled then return end
    if action == 'deposit' and not Config.StashLogs.logDeposits then return end
    if action == 'withdraw' and not Config.StashLogs.logWithdrawals then return end

    local src = tonumber(payload.source)
    if not src or src <= 0 then return end

    local itemName, itemLabel, count = getMovedItem(payload, action)
    if not canLog(src, gangName, action, itemName) then return end

    local verb = action == 'deposit' and 'deposited into' or 'withdrew from'
    local message = ('%s %s %sx %s gang stash.'):format(GetPlayerName(src) or ('ID ' .. src), verb, count, itemLabel)

    CG.Log(gangName, 'stash_' .. action, message, CG.GetCitizenId(src))

    if Config.Debug then
        CG.Debug(('[stash log] %s | %s | %s x%s'):format(gangName, action, itemName, count))
    end
end

local function isPlayerInventory(value, src)
    if value == src then return true end
    if value == tostring(src) then return true end
    if value == ('player:%s'):format(src) then return true end
    return false
end

local function handleSwapItems(payload)
    if type(payload) ~= 'table' then return true end

    local src = tonumber(payload.source)
    local fromInv = payload.fromInventory
    local toInv = payload.toInventory

    if not src or not fromInv or not toInv then
        return true
    end

    local toGang = getGangByStashId(toInv)
    local fromGang = getGangByStashId(fromInv)

    if toGang and isPlayerInventory(fromInv, src) then
        logStashMove(payload, 'deposit', toGang)
        return true
    end

    if fromGang and isPlayerInventory(toInv, src) then
        logStashMove(payload, 'withdraw', fromGang)
        return true
    end

    return true
end

function CG.RegisterStashLogs()
    if CG.StashHookRegistered then return end
    if not Config.Modules.stashLogs or not Config.StashLogs.enabled then return end

    if GetResourceState(Config.InventoryResource) ~= 'started' then
        CG.Debug('ox_inventory is not started; stash hooks will be attempted later.')
        return
    end

    local ok, err = pcall(function()
        exports[Config.InventoryResource]:registerHook('swapItems', handleSwapItems, {
            print = false
        })
    end)

    if not ok then
        print(('[creally_gangs] Failed to register ox_inventory stash log hook: %s'):format(err))
        return
    end

    CG.StashHookRegistered = true
    CG.Debug('Registered ox_inventory stash log hook.')
end
