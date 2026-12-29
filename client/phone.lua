-- The phones: LB Phone and sd-phone. The app adds itself to whichever runs, also when the phone starts later or restarts.
-- Only their documented exports are used:
--   https://lbscripts.com/docs/phone/exports/client-exports/#custom-apps
--   https://docs.samueldev.shop/resources/phone/custom-apps
Phone = {}

local RES = GetCurrentResourceName()
local PHONES = {
    ['lb-phone'] = {
        add = function(app) return exports['lb-phone']:AddCustomApp(app) end,
        remove = function(id) return exports['lb-phone']:RemoveCustomApp(id) end,
        send = function(id, m) return exports['lb-phone']:SendCustomAppMessage(id, m) end,
    },
    ['sd-phone'] = {
        add = function(app) app.devices = { 'phone' }; return exports['sd-phone']:addCustomApp(app) end,      -- not on the tablet
        remove = function(id) return exports['sd-phone']:removeCustomApp(id) end,
        send = function(id, m) return exports['sd-phone']:sendCustomAppMessage(id, m) end,
    },
}
local jobs, added = {}, {}

--- To the page. Nothing happens when no phone has the app.
function Phone.Send(action, data)
    for name in pairs(added) do pcall(PHONES[name].send, Config.App.identifier, { action = action, data = data }) end
end

-- ---------- is the app on the screen? ----------
local inApp, phoneOpen = nil, true   -- nil = the phone has not said anything yet
local shown = false

function Phone.Shown() return shown end

--- For a page that has just been loaded.
function Phone.Visible()
    if inApp == nil then inApp = true end      -- a page is only loaded because somebody opened the app
    shown = inApp and phoneOpen
    return shown
end

local function look()
    local on = inApp and phoneOpen or false
    if on == shown then return end
    shown = on
    Phone.Send(on and 'show' or 'hide')
    if not on then Run.Hidden() end
end

RegisterNetEvent('lb-phone:phoneToggled', function(open) phoneOpen = open and true or false; look() end)

-- ---------- add and remove ----------
local function url(file)
    return file:find('^https?://') and file or ('https://cfx-nui-%s/%s'):format(RES, file)
end

local function definition()
    local c, images = Config.App, {}
    for i, file in ipairs(c.images) do images[i] = url(file) end
    return {
        identifier = c.identifier, name = c.name, developer = c.developer, description = locale('goal'),
        defaultApp = c.defaultApp, game = true, size = 400, icon = url(c.icon), images = images,
        ui = RES .. '/web/index.html',
        fixBlur = true,              -- the page is sized in rem, so the phone may draw it in its real size
        onOpen = function() inApp, phoneOpen = true, true; look() end,
        onClose = function() inApp = false; look() end,
    }
end

local function add(name)
    local job = {}
    jobs[name] = job
    CreateThread(function()
        local why
        for _ = 1, 30 do
            Wait(1000)               -- the exports of a phone exist a moment after it is "started"
            if jobs[name] ~= job then return end
            local ran, ok, err = pcall(PHONES[name].add, definition())
            if jobs[name] ~= job then return end
            if ran and ok then added[name] = true; return end
            why = not ran and ok or err
        end
        print(('^1[cdr_pocket] %s did not take the app: %s^7'):format(name, tostring(why)))
    end)
end

-- not onResourceStart: sd-phone sends that event in the name of lb-phone too
AddEventHandler('onClientResourceStart', function(name)
    if PHONES[name] then add(name) end
end)

AddEventHandler('onClientResourceStop', function(name)
    if not PHONES[name] then return end
    jobs[name], added[name] = nil, nil
    inApp, shown = nil, false
    Run.Stop()                       -- the page is gone with the phone
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    for phone in pairs(added) do pcall(PHONES[phone].remove, Config.App.identifier) end
end)

--- sd-phone "provides" lb-phone, so GetResourceState says 'started' for that name too. Only a real folder of that name counts.
local function runs(name)
    for i = 0, GetNumResources() - 1 do
        if GetResourceByFindIndex(i) == name then return GetResourceState(name) == 'started' and GetResourceMetadata(name, 'sd_phone_shim', 0) ~= 'yes' end
    end
    return false
end

for name in pairs(PHONES) do
    if runs(name) then add(name) end
end
