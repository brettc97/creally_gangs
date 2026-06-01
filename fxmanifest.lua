fx_version 'cerulean'
game 'gta5'

lua54 'yes'

version '1.0.13'

name 'creally_gangs'
author 'Eli Wade'
description 'QBX-native gang system with Blocks, Respect, Protection Money, traphouses, allies/enemies, tagging, upgrades, wars, ox_inventory, ox_target, ox_lib, and oxmysql.'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/util.lua',
    'server/balance.lua',
    'server/leaderboard.lua',
    'server/gang_creator.lua',
    'server/dispatch.lua',
    'server/stash.lua',
    'server/stash_logs.lua',
    'server/turf.lua',
    'server/blocks.lua',
    'server/protection_money.lua',
    'server/traphouse.lua',
    'server/relations.lua',
    'server/tagging.lua',
    'server/death.lua',
    'server/doorlock.lua',
    'server/offline_members.lua',
    'server/blackmarket.lua',
    'server/upgrades.lua',
    'server/wars.lua',
    'server/raid_polish.lua',
    'server/menu.lua',
    'server/admin.lua',
    'server/exports.lua',
    'server/init.lua'
}

client_scripts {
    'client/main.lua',
    'client/dispatch.lua',
    'client/doorlock.lua',
    'client/blocks.lua',
    'client/leaderboard.lua',
    'client/balance.lua',
    'client/gang_creator.lua',
    'client/traphouse.lua',
    'client/relations.lua',
    'client/menu.lua',
    'client/target.lua',
    'client/protection_money.lua',
    'client/tagging.lua',
    'client/blackmarket.lua',
    'client/upgrades.lua',
    'client/wars.lua',
    'client/raid_polish.lua'
}

dependencies {
    'qbx_core',
    'ox_lib',
    'oxmysql',
    'ox_inventory',
    'ox_target',
    'ox_doorlock'
}


ui_page 'web/gang_creator/index.html'

files {
    'web/gang_creator/index.html',
    'web/gang_creator/style.css',
    'web/gang_creator/script.js'
}
