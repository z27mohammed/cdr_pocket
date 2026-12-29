-- Framework bridge: who is the player and what is he called. Edit freely.
Bridge = {}

local function started(name) return GetResourceState(name) == 'started' end

local fw, QBCore, ESX
if started('qbx_core') then
    fw = 'qbx'
elseif started('qb-core') then
    fw = 'qb'; QBCore = exports['qb-core']:GetCoreObject()
elseif started('es_extended') then
    fw = 'esx'; ESX = exports.es_extended:getSharedObject()
end

Bridge.framework = fw or 'standalone'

local function qbPlayer(src)
    if fw == 'qbx' then return exports.qbx_core:GetPlayer(src) end
    if fw == 'qb' then return QBCore.Functions.GetPlayer(src) end
end

function Bridge.GetIdentifier(src)
    if fw == 'esx' then
        local x = ESX.GetPlayerFromId(src)
        return x and x.identifier
    elseif fw then
        local p = qbPlayer(src)
        return p and p.PlayerData.citizenid
    end
    return GetPlayerIdentifierByType(tostring(src), 'license')
end

function Bridge.GetName(src)
    local mode, first, last = Config.Names, nil, nil
    if mode ~= 'player' then
        if fw == 'esx' then
            local x = ESX.GetPlayerFromId(src)
            first, last = (x and x.getName() or ''):match('^(%S+)%s*(.*)$')
        elseif fw then
            local p = qbPlayer(src)
            local c = p and p.PlayerData.charinfo
            if c then first, last = c.firstname, c.lastname end
        end
    end
    if first and first ~= '' then
        if mode == 'initials' then
            local function initial(s) return s and s ~= '' and utf8.len(s) and utf8.char(utf8.codepoint(s, 1)) .. '.' or nil end
            local a, b = initial(first), initial(last)
            return a and b and ('%s %s'):format(a, b) or a or '?'
        end
        return ((('%s %s'):format(first, last or '')):gsub('%s+$', ''))
    end
    return GetPlayerName(tostring(src)) or ('#' .. tostring(src))
end
