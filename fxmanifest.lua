fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'cdr_pocket'
author 'Cedar Scripts'
description 'Skyline Crew as a phone app: a stacking game for LB Phone and sd-phone. Scores checked by the server, leaderboards, shared with cdr_skyline. Qbox / QBCore / ESX / standalone. EN / IT / AR (RTL) / DE / FR / ES / PT-BR / TR / PL / NL. Support: discord.gg/N7MJxzhPAS'
version '1.0.1'
license 'MIT'

dependencies {
    'ox_lib',
    'oxmysql',
}

ox_libs {
    'locale',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/phone.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'core/engine.js',
    'core/skyline.js',
    'server/verifier.js',
    'server/glue.js',
    'bridge/server.lua',
    'server/db.lua',
    'server/plays.lua',
    'server/admin.lua',
}

-- No ui_page on purpose: the phone loads the page in its own frame. With a ui_page it would also lie over the game all the time.
files {
    'locales/*.json',
    'core/*.js',
    'web/index.html',
    'web/css/*.css',
    'web/js/*.js',
    'web/fonts/*.woff2',
    'web/img/*',
}
