# cdr_pocket: free phone game for LB Phone and sd-phone (FiveM: Qbox, QBCore, ESX)

Skyline Crew as an app on the player's phone. A crane swings a floor over the tower, a tap drops it, and what hangs over is cut off. The server works out every score itself and keeps the leaderboards.

<p><img src=".github/media/game.jpg" width="32%" alt="Skyline Crew on a phone: a crane swings a floor over a tower of coloured floors"> <img src=".github/media/records.jpg" width="32%" alt="The leaderboard of the app with ten players"> <img src=".github/media/arabic.jpg" width="32%" alt="The app in Arabic, right to left"></p>

*UI renders: the real page in a phone frame of our own.*

![A run: the crane drops one floor after the other](.github/media/clip.gif)

> **v1.0.1, free.** Made by Cedar Scripts. Support, feedback and bug reports: https://discord.gg/N7MJxzhPAS

**[▶ Play it in your browser](https://z27mohammed.github.io/cedar-demos/pocket/)**

- **Phones:** [LB Phone](https://lbscripts.com/) or [sd-phone](https://github.com/Samuels-Development/sd-phone), whichever runs
- **Frameworks:** Qbox, QBCore, ESX (auto-detected), or none
- **Languages:** English, Italiano, العربية (full RTL layout), Deutsch, Français, Español, Português (Brasil), Türkçe, Polski, Nederlands. Better wording? Tell us on [Discord](https://discord.gg/N7MJxzhPAS)
- **Dependencies:** [ox_lib](https://github.com/overextended/ox_lib), [oxmysql](https://github.com/overextended/oxmysql), one of the two phones
- **License:** MIT, free

## Features
- **The game:** one button. Tap anywhere on the picture. The space bar works too when the phone passes keys on. Four clean drops in a row make the floor wider again, from floor 12 on the wind can turn the crane
- **Scores the server works out itself:** the page sends the taps of a run, never a score. The server plays them again with the same game and refuses runs that are faster than real time, far too slow or used twice
- **Leaderboards:** today, this week, all time, and every player's own best
- **One list with the arcade cabinets:** if [cdr_skyline](https://github.com/z27mohammed/cdr_skyline) (free) runs on your server, phone and cabinets share their leaderboards
- **It behaves like a phone app:** an incoming call pauses the run, closing the app stops picture and sound, and a player who goes down loses the run. The status bar and the home bar of the phone stay free and readable, in its light and dark setting
- Each player sets volume, music and less motion, saved on his PC. Sound and music are made by the page, there are no audio files
- No price, no money: this script never touches a player's account
- No loop on the client while no run is open, and nothing is loaded before a player opens the app

## Install
**[Download cdr_pocket.zip](https://github.com/z27mohammed/cdr_pocket/releases/latest/download/cdr_pocket.zip)**, unpack it into your resources and keep the name `cdr_pocket`.

**With LB Phone**, in server.cfg:
```cfg
ensure ox_lib
ensure oxmysql
# your framework
ensure lb-phone
ensure cdr_pocket
add_ace group.admin cdr_pocket.admin allow
```

**With sd-phone**, in server.cfg:
```cfg
ensure ox_lib
ensure oxmysql
# your framework
ensure sd-phone
ensure cdr_pocket
add_ace group.admin cdr_pocket.admin allow
```
You do not need the lb-phone names of sd-phone (`sd_phone_lbcompat`), the app uses the exports of sd-phone itself.

Start it **after your framework**. The order of phone, cdr_pocket and cdr_skyline does not matter: the app adds itself when the phone starts, also after a restart of the phone.

Language: `setr ox:locale "en"` (or `it`, `ar`, `de`, `fr`, `es`, `pt-br`, `tr`, `pl`, `nl`) in server.cfg.

The app is on every phone at once. With `defaultApp = false` in config.lua players get it from the app store of the phone.

The tables (`cdr_pocket_scores`, `cdr_pocket_best`) are created at the first start.

## What was tested
- **sd-phone 1.1.6:** on a real Qbox server with the phone installed, and the app inside the phone's own interface in a browser: icon, opening, playing, an incoming call, closing, light and dark, smallest and biggest size.
- **LB Phone:** it is a paid script that we do not own. The app uses only its [documented exports and events](https://lbscripts.com/docs/phone/custom-apps/) and was tested against a stand-in that behaves as the documentation says. If something is off on your server, please tell us on [Discord](https://discord.gg/N7MJxzhPAS).
- The server part on Qbox, QBCore and ESX.

## One leaderboard with the cabinets
With `Boards.shared = 'auto'` the app uses the tables of cdr_skyline as soon as that script runs. The server console says which list is in use. Runs that are already in a list of its own stay there, they are not moved. The other side sees a new run after 30 seconds at the latest. When you take cdr_skyline off your server, the app has a list of its own again from the next start on. `Boards.shared = false` always keeps the two apart.

## Removing runs
`/pocketadmin` in the chat, or `pocketadmin` in the server console, lists the best runs with their numbers and the flagged ones. `pocketadmin remove 123` deletes run 123. If it was the player's best, his next best run that is still stored takes its place. Flagged runs: presses that are too short or all equal, slow motion, or a score far above everybody else. A flag is a hint, not proof.

## Config
| Setting | What it does |
|---|---|
| `App.identifier` | the name the phone remembers the app by. Do not change it later |
| `App.name`, `App.developer` | what players read under the icon and in the app store |
| `App.defaultApp` | `true` = on every phone, `false` = from the app store of the phone |
| `App.icon`, `App.images` | icon and pictures for the app store: files of this script or full https addresses |
| `AdminAce`, `AdminCommand` | the right and the name of the admin command |
| `Names` | name on the leaderboards: character, FiveM name or initials |
| `Boards` | shared list, places shown, after how many days single runs are deleted (when the script starts). All-time bests are kept |
| `Interface` | volume, music and less motion before a player changes them |

**Another look:** colours and fonts are at the top of `web/css/tokens.css`, the inks of the game are in `web/js/label.js`, the drawing is in `web/js/scene.js`. Leave `core/` as it is, or change it for players and server at the same time: both play the same files.

## For developers
**Server event** (local, `AddEventHandler`), once for every run the server has checked, while the player is still online:
```lua
-- in a server file of your own script. Not RegisterNetEvent: then no client can send it
AddEventHandler('cdr_pocket:server:runVerified', function(src, score, floors, run)
    -- run: identifier, name, best (is it his new best?), seconds, flags ('' = nothing unusual)
    if floors >= 30 and run.flags == '' then
        exports.qbx_core:AddMoney(src, 'cash', 50, 'skyline-crew')                                      -- Qbox
        -- exports['qb-core']:GetCoreObject().Functions.GetPlayer(src).Functions.AddMoney('cash', 50)   -- QBCore
        -- exports.es_extended:getSharedObject().GetPlayerFromId(src).addMoney(50)                      -- ESX
    end
end)
```
Players can play wherever they are and as often as they like, so limit what you give per day.

**Server exports**
```lua
exports.cdr_pocket:GetBest(src)              -- all-time best of a player who is online, 0 = none
exports.cdr_pocket:GetLeaderboard('day')     -- 'day' | 'week' | 'all' -> { { place, name, score }, ... }, up to 25
```

## Troubleshooting
- **No app on the phone:** the server console says when neither `lb-phone` nor `sd-phone` is running. The folder of the phone must have exactly that name. If the phone refuses the app, the reason is in the F8 console of the player.
- **The app is there but not on the home screen:** with `defaultApp = false` it has to be downloaded in the app store of the phone first.
- **The lists show FiveM names instead of character names:** the script started before your framework and runs without one. Start it after the framework.
- **The run is gone after closing the phone:** sd-phone throws the page of an app away when it is closed, so the run ends. A call only pauses it. On LB Phone a call to a whole company is not announced to scripts until somebody answers, so it does not pause the run; neither does the alarm clock of the phone.
- **"You are not allowed to do this":** the `add_ace` line is missing, or your player is not in `group.admin`.
- **"Today" starts at the wrong hour:** days and weeks follow the clock of the server.

## Support
Discord: https://discord.gg/N7MJxzhPAS (#support, #bug-reports). English, Italiano, العربية.

Changelog: [CHANGELOG.md](CHANGELOG.md)

License: MIT. The fonts Lalezar, Jost and Tajawal are under the SIL Open Font License, see `web/fonts/`. LB Phone and sd-phone are scripts of their own authors, nothing of them is in here.

## More from Cedar Scripts
**The same game on arcade cabinets, free:** [cdr_skyline](https://github.com/z27mohammed/cdr_skyline). Phones and cabinets share one leaderboard. **[Play it in your browser](https://z27mohammed.github.io/cedar-demos/skyline/)**

It is also one of the eight games of [Cedar Arcade](https://cedar-scripts.tebex.store/package/7930388), our paid arcade (€24.99 plus VAT) with tickets, prizes and tournaments. **[Play 2 more of its games in your browser](https://z27mohammed.github.io/cedar-demos/arcade/)** · [Docs](https://github.com/z27mohammed/cdr_arcade-docs) · [Film](https://youtu.be/5OnKwcf_hT8)

- **Free:** [cdr_chess](https://github.com/z27mohammed/cdr_chess), chess at a table, others can watch live. **[Play it in your browser](https://z27mohammed.github.io/cedar-demos/chess/)**
- **Free:** [cdr_boombox](https://github.com/z27mohammed/cdr_boombox), a boombox everybody nearby hears, with its own music. **[Hear it in your browser](https://z27mohammed.github.io/cedar-demos/boombox/)**
- **Free:** [cdr_chat](https://github.com/z27mohammed/cdr_chat), a chat theme with three looks and /me /do /ooc. **[Try it in your browser](https://z27mohammed.github.io/cedar-demos/chat/)**
- **Free:** [cdr_fireworks](https://github.com/z27mohammed/cdr_fireworks), firework show designer with a New Year countdown. **[Try it in your browser](https://z27mohammed.github.io/cedar-demos/fireworks/)**
- **Free:** [cdr_loading](https://github.com/z27mohammed/cdr_loading), a loading screen you can play. **[Play it in your browser](https://z27mohammed.github.io/cedar-demos/loading/)**
- **Free:** [cdr_hud](https://github.com/z27mohammed/cdr_hud), a clean HUD. **[Try it in your browser](https://z27mohammed.github.io/cedar-demos/hud/)**
- **Free:** [cdr_deathscreen](https://github.com/z27mohammed/cdr_deathscreen), [cdr_busking](https://github.com/z27mohammed/cdr_busking)

**All demos on one road:** [scroll to drive past every script](https://z27mohammed.github.io/cedar-demos/).
