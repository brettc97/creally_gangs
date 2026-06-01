local function formatNumber(amount)
    amount = tonumber(amount) or 0
    local left, num, right = string.match(tostring(math.floor(amount)), '^([^%d]*%d)(%d*)(.-)$')
    return left .. (num:reverse():gsub('(%d%d%d)', '%1,'):reverse()) .. right
end

local function notify(description, type)
    lib.notify({
        title = 'Gang Menu',
        description = description,
        type = type or 'inform',
        position = Config.Notifications.position
    })
end

local function openMyStats()
    local stats, err = lib.callback.await('creally_gangs:server:getMyStats', false)

    if not stats then
        notify(err or 'Unable to load your gang stats.', 'error')
        return
    end

    local options = {
        {
            title = stats.displayName or 'My Stats',
            description = ('%s | %s'):format(stats.gangLabel or 'Gang', stats.rankLabel or 'Member'),
            icon = 'id-card',
            disabled = true
        },
        {
            title = 'Rival Gang Member Kills',
            description = formatNumber(stats.rivalKills or 0),
            icon = 'skull-crossbones',
            disabled = true
        },
        {
            title = 'Drugs Sold',
            description = formatNumber(stats.drugsSold or 0),
            icon = 'cannabis',
            disabled = true
        },
        {
            title = 'Drug Deals',
            description = formatNumber(stats.drugSales or 0),
            icon = 'hand-holding-dollar',
            disabled = true
        },
        {
            title = 'Blocks Taken',
            description = formatNumber(stats.blocksTaken or 0),
            icon = 'flag',
            disabled = true
        },
        {
            title = 'Leaderboard Score',
            description = formatNumber(stats.score or 0),
            icon = 'ranking-star',
            disabled = true
        }
    }

    lib.registerContext({
        id = 'creally_gangs_my_stats',
        title = 'My Gang Stats',
        menu = 'creally_gangs_member_menu',
        options = options
    })

    lib.showContext('creally_gangs_my_stats')
end

local function openGangLeaderboard()
    local data, err = lib.callback.await('creally_gangs:server:getGangLeaderboard', false, 25)

    if not data then
        notify(err or 'Unable to load leaderboard.', 'error')
        return
    end

    local options = {}

    for _, member in ipairs(data.members or {}) do
        options[#options + 1] = {
            title = ('#%s %s'):format(member.rank or '?', member.displayName or 'Unknown'),
            description = ('Kills: %s | Drugs Sold: %s | Blocks Taken: %s'):format(
                formatNumber(member.rivalKills or 0),
                formatNumber(member.drugsSold or 0),
                formatNumber(member.blocksTaken or 0)
            ),
            icon = 'ranking-star',
            metadata = {
                { label = 'Score', value = formatNumber(member.score or 0) },
                { label = 'Drug Deals', value = formatNumber(member.drugSales or 0) },
                { label = 'Citizen ID', value = member.citizenid or 'Unknown' }
            }
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'No stats yet',
            description = 'Drug sales, rival kills, and Blocks Taken will appear here.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_leaderboard',
        title = (data.gangLabel or 'Gang') .. ' Leaderboard',
        menu = 'creally_gangs_member_menu',
        options = options
    })

    lib.showContext('creally_gangs_leaderboard')
end

local function openMyBlocks(blocks)
    local options = {}

    for _, block in ipairs(blocks or {}) do
        local owner = block.ownerLabel or block.owner or 'None'
        local desc = ('Owner: %s'):format(owner)

        if block.capture then
            desc = desc .. (block.capture.ready and ' | Capture ready' or ' | Capture cooldown')
        end

        options[#options + 1] = {
            title = block.label or block.name,
            description = desc,
            icon = block.owner and 'map-location-dot' or 'map',
            onSelect = function()
                TriggerEvent('creally_gangs:client:checkTurf', block.name)
            end
        }
    end

    if #options == 0 then
        options[#options + 1] = {
            title = 'No Blocks',
            description = 'Your gang does not currently own or have Respect in any Blocks.',
            icon = 'circle-info',
            disabled = true
        }
    end

    lib.registerContext({
        id = 'creally_gangs_member_blocks',
        title = 'Gang Blocks',
        menu = 'creally_gangs_member_menu',
        options = options
    })

    lib.showContext('creally_gangs_member_blocks')
end

local function openGangMenu()
    local data, err = lib.callback.await('creally_gangs:server:getGangMenuData', false)

    if not data then
        notify(err or 'You are not in a gang.', 'error')
        return
    end

    local gang = data.gang or {}
    local options = {
        {
            title = data.gangLabel or gang.name or 'Gang',
            description = ('Rank: %s | Grade: %s'):format(data.rankLabel or 'Member', tostring(gang.grade or 0)),
            icon = 'users',
            disabled = true
        },
        {
            title = 'My Stats',
            description = 'View your rival kills, drugs sold, and Blocks Taken',
            icon = 'chart-simple',
            onSelect = openMyStats
        },
        {
            title = 'Gang Leaderboard',
            description = 'Compare gang member stats',
            icon = 'ranking-star',
            onSelect = openGangLeaderboard
        },
        {
            title = 'Gang Balance',
            description = 'Deposit dirty money into the gang balance',
            icon = 'sack-dollar',
            onSelect = function()
                TriggerEvent('creally_gangs:client:openGangBalance', gang.name, 'creally_gangs_member_menu')
            end
        },
        {
            title = 'Blocks',
            description = ('%s Block(s) owned or contested'):format(#(data.blocks or {})),
            icon = 'map-location-dot',
            onSelect = function()
                openMyBlocks(data.blocks or {})
            end
        }
    }

    if data.canBoss then
        options[#options + 1] = {
            title = 'Boss Menu',
            description = 'Open management options',
            icon = 'user-tie',
            onSelect = function()
                TriggerEvent('creally_gangs:client:openBossMenu', gang.name)
            end
        }
    end

    lib.registerContext({
        id = 'creally_gangs_member_menu',
        title = 'Gang Menu',
        options = options
    })

    lib.showContext('creally_gangs_member_menu')
end

RegisterCommand('gangmenu', function()
    openGangMenu()
end, false)

RegisterNetEvent('creally_gangs:client:openGangMenu', openGangMenu)
RegisterNetEvent('creally_gangs:client:openMyGangStats', openMyStats)
RegisterNetEvent('creally_gangs:client:openGangLeaderboard', openGangLeaderboard)
