-- The page's questions, and what happens to a run when the player closes the phone or goes down.
lib.locale()

local RES = GetCurrentResourceName()

--- Asks the server. A question that fails or is never answered counts as "no", so it cannot lock the page.
local function ask(name, ...)
    local ok, data, why = pcall(lib.callback.await, name, false, ...)
    if ok and data then return data end
    return false, ok and why or 'error'
end

-- ---------- the run ----------
Run = {}
local running = nil                  -- the run that is open, a new table for each

--- The run is over without a result. The server hears it from here, so it does not matter whether the page still exists.
function Run.Stop()
    if not running then return end
    running = nil
    TriggerServerEvent('cdr_pocket:abandon')
end

--- Phone or app closed in the middle of a run: a pause. The page and the server both end a pause that lasts too long.
function Run.Hidden()
    if running then TriggerServerEvent('cdr_pocket:pause', true) end
end

RegisterNetEvent('cdr_pocket:call', function() Phone.Send('call') end)

local function begin()
    local run = {}
    running = run
    CreateThread(function()                             -- looks twice a second, and only while a run is open
        local away = 0
        while running == run do
            away = Phone.Shown() and 0 or away + 1
            if away > 600 then return Run.Stop() end    -- five minutes out of sight: the server has given the run up too, and sd-phone has thrown the page away
            if Bridge.IsDown() then
                Run.Stop()
                Phone.Send('shut')
            end
            Wait(500)
        end
    end)
end

-- ---------- language ----------
local function words()
    local ok, key = pcall(lib.getLocaleKey)
    key = ok and key or GetConvar('ox:locale', 'en')
    return { lang = LoadResourceFile(RES, ('locales/%s.json'):format(key)) and key or 'en', strings = lib.getLocales() }
end
AddEventHandler('ox_lib:setLocale', function() Phone.Send('words', words()) end)

-- ---------- NUI callbacks: every one is answered ----------
RegisterNUICallback('ready', function(_, cb)
    Run.Stop()                                          -- the page is new, so a run of the old page is lost
    local saved, w = GetResourceKvpString('cdr_pocket_settings'), words()
    cb({ lang = w.lang, strings = w.strings, settings = saved and json.decode(saved) or {}, defaults = Config.Interface, visible = Phone.Visible() })
end)

RegisterNUICallback('saveSettings', function(d, cb)
    cb(1)
    if type(d) == 'table' then SetResourceKvp('cdr_pocket_settings', json.encode(d)) end
end)

-- questions for the server. The page gets { ok, data, why }
local function answer(cb, data, why) cb({ ok = data and true or false, data = data, why = why }) end
RegisterNUICallback('play', function(_, cb)
    local data, why = ask('cdr_pocket:play')
    if data then begin() end
    answer(cb, data, why)
end)
RegisterNUICallback('submit', function(d, cb)
    running = nil
    answer(cb, ask('cdr_pocket:submit', d.token, d.log))
end)
RegisterNUICallback('board', function(d, cb) answer(cb, ask('cdr_pocket:board', d.period)) end)
RegisterNUICallback('pause', function(d, cb) cb(1); TriggerServerEvent('cdr_pocket:pause', d.on == true) end)
RegisterNUICallback('abandon', function(_, cb) cb(1); Run.Stop() end)
