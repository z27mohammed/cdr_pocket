Config = {}

-- Language: `setr ox:locale "en"` in server.cfg, or "it", "ar", "de", "fr", "es", "pt-br", "tr", "pl", "nl".

Config.Debug = false                  -- true: prints every checked run to the server console

------------------------------------------------------------------------------------------------------------------------
-- The app on the phone. Works with LB Phone and sd-phone, whichever runs.
------------------------------------------------------------------------------------------------------------------------
Config.App = {
    identifier = 'cdr_pocket',        -- the phone remembers under this name who has the app installed: do not change it later
    name = 'Skyline Crew',            -- shown under the icon
    developer = 'Cedar Scripts',
    defaultApp = true,                -- true: on every phone at once. false: players get it from the app store of the phone
    icon = 'web/img/icon.png',        -- a file of this script or a full https:// address
    images = {                        -- pictures on the page in the app store, {} = none
        'web/img/store-1.jpg',
        'web/img/store-2.jpg',
    },
}

------------------------------------------------------------------------------------------------------------------------
-- Admins: list runs and remove them from the leaderboards. Also works in the server console.
------------------------------------------------------------------------------------------------------------------------
Config.AdminAce = 'cdr_pocket.admin'  -- server.cfg: add_ace group.admin cdr_pocket.admin allow
Config.AdminCommand = 'pocketadmin'

------------------------------------------------------------------------------------------------------------------------
-- Leaderboards
------------------------------------------------------------------------------------------------------------------------
Config.Names = 'character'            -- 'character' | 'player' (FiveM name) | 'initials' (J. D.)
Config.Boards = {
    shared = 'auto',                  -- 'auto': one list with the cabinets of cdr_skyline when that script runs. false: always a list of its own
    size = 10,                        -- places shown (5 to 25)
    keepDays = 60,                    -- single runs older than this many days are deleted when the script starts (8 or more, for the weekly list), 0 = never. All-time bests are kept. With a shared list the setting of cdr_skyline counts
}

------------------------------------------------------------------------------------------------------------------------
-- Interface defaults (each player can change them; saved on their PC)
------------------------------------------------------------------------------------------------------------------------
Config.Interface = {
    volume = 60,                      -- 0 to 100
    music = 50,
    reducedMotion = false,
}
