local function relationIcon(relation)
    if relation == 'ally' then return 'handshake' end
    if relation == 'enemy' then return 'skull-crossbones' end
    return 'scale-balanced'
end

local function relationType(relation)
    if relation == 'ally' then return 'success' end
    if relation == 'enemy' then return 'error' end
    return 'inform'
end

local function openRelationActions(gangName, target)
    local menuId = ('creally_gangs_relation_actions_%s_%s'):format(gangName, target.name)

    local options = {
        {
            title = 'Current Relation',
            description = ('Your stance: %s | Their stance toward you: %s'):format(
                target.relationLabel or 'Neutral',
                target.reverseRelationLabel or 'Neutral'
            ),
            icon = relationIcon(target.relation),
            disabled = true
        },
        {
            title = 'Mark as Ally',
            description = 'Treat this gang as friendly from your gang side.',
            icon = 'handshake',
            disabled = target.relation == 'ally',
            onSelect = function()
                TriggerServerEvent('creally_gangs:server:setGangRelation', gangName, target.name, 'ally')
                SetTimeout(300, function()
                    TriggerEvent('creally_gangs:client:openGangRelations', gangName)
                end)
            end
        },
        {
            title = 'Mark as Enemy',
            description = 'Treat this gang as hostile from your gang side.',
            icon = 'skull-crossbones',
            disabled = target.relation == 'enemy',
            onSelect = function()
                TriggerServerEvent('creally_gangs:server:setGangRelation', gangName, target.name, 'enemy')
                SetTimeout(300, function()
                    TriggerEvent('creally_gangs:client:openGangRelations', gangName)
                end)
            end
        },
        {
            title = 'Set Neutral',
            description = 'Remove your gang relation toward this gang.',
            icon = 'scale-balanced',
            disabled = target.relation == 'neutral',
            onSelect = function()
                TriggerServerEvent('creally_gangs:server:setGangRelation', gangName, target.name, 'neutral')
                SetTimeout(300, function()
                    TriggerEvent('creally_gangs:client:openGangRelations', gangName)
                end)
            end
        }
    }

    lib.registerContext({
        id = menuId,
        title = target.label or target.name,
        menu = 'creally_gangs_relations_' .. gangName,
        options = options
    })

    lib.showContext(menuId)
end

RegisterNetEvent('creally_gangs:client:openGangRelations', function(gangName)
    local data, err = lib.callback.await('creally_gangs:server:getGangRelations', false, gangName)

    if not data then
        lib.notify({
            title = 'Allies / Enemies',
            description = err or 'Unable to load gang relations.',
            type = 'error',
            position = Config.Notifications.position
        })
        return
    end

    local options = {}

    for _, target in ipairs(data.relations or {}) do
        local extra = ''

        if target.relation == 'ally' and target.reverseRelation == 'ally' then
            extra = ' | Mutual'
        elseif target.reverseRelation ~= 'neutral' then
            extra = (' | They mark you: %s'):format(target.reverseRelationLabel or target.reverseRelation)
        end

        options[#options + 1] = {
            title = target.label or target.name,
            description = ('Relation: %s%s'):format(target.relationLabel or 'Neutral', extra),
            icon = relationIcon(target.relation),
            onSelect = function()
                openRelationActions(gangName, target)
            end
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'No other gangs configured',
            description = 'Add another gang to Config.Gangs to manage allies and enemies.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_relations_' .. gangName,
        title = (data.gangLabel or gangName) .. ' Allies / Enemies',
        menu = 'creally_gangs_boss_' .. gangName,
        options = options
    })

    lib.showContext('creally_gangs_relations_' .. gangName)
end)
