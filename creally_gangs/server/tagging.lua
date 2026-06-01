CG = CG or {}
CG.TagCooldowns = CG.TagCooldowns or {}

local function getSpot(spotName)
    return Config.Tagging.spots and Config.Tagging.spots[spotName] or nil
end

RegisterNetEvent('creally_gangs:server:tagSpot', function(spotName)
    local src = source
    if not Config.Modules.tagging or not Config.Tagging.enabled then return end

    local spot = getSpot(spotName)
    if not spot then
        CG.Notify(src, 'Invalid tag spot.', 'error')
        return
    end

    if CG.Distance(src, spot.coords) > 5.0 then
        CG.Notify(src, 'You are too far from the tag spot.', 'error')
        return
    end

    local gang = CG.GetPlayerGang(src)
    if not gang then
        CG.Notify(src, 'You are not in a gang.', 'error')
        return
    end

    local cooldownKey = ('%s:%s'):format(gang.name, spotName)
    local now = os.time()
    local last = CG.TagCooldowns[cooldownKey] or 0

    if now - last < (Config.Tagging.cooldownSeconds or 300) then
        CG.Notify(src, ('This spot was tagged recently. Wait %ss.'):format((Config.Tagging.cooldownSeconds or 300) - (now - last)), 'error')
        return
    end

    if Config.Tagging.requireItem then
        local count = exports[Config.InventoryResource]:Search(src, 'count', Config.Tagging.item) or 0
        if count < 1 then
            CG.Notify(src, ('You need a %s.'):format(Config.Tagging.item), 'error')
            return
        end

        if Config.Tagging.removeItem then
            exports[Config.InventoryResource]:RemoveItem(src, Config.Tagging.item, 1)
        end
    end

    local turfName = spot.turf or CG.FindPlayerTurf(src)
    if not turfName then
        CG.Notify(src, 'No turf found for this tag.', 'error')
        return
    end

    CG.TagCooldowns[cooldownKey] = now

    local respect = CG.GetTurfRespectConfig(turfName)
    local gain = Config.Tagging.respectGain or (respect and respect.tagGain) or 5

    CG.AddTurfInfluence(turfName, gang.name, gain, 'tagging', CG.GetCitizenId(src))

    MySQL.insert.await(
        'INSERT INTO creally_gang_tags (tag_spot, turf, gang, actor_citizenid) VALUES (?, ?, ?, ?)',
        { spotName, turfName, gang.name, CG.GetCitizenId(src) }
    )

    CG.Log(gang.name, 'tagging', ('Tagged %s for +%s Respect.'):format(spot.label or spotName, gain), CG.GetCitizenId(src))
    CG.Notify(src, ('Tagged area. +%s Respect.'):format(gain), 'success')
end)
