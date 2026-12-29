-- Admin command: list runs, remove a run. In the server console or in the chat, there only with the right Config.AdminAce.
lib.locale()

Admin = {}

function Admin.Allowed(src) return src == 0 or (IsPlayerAceAllowed(tostring(src), Config.AdminAce) and true or false) end

--- Deletes one run. Was it the player's best, his next best run takes its place. Works for old bests too, whose run was
--- deleted after Config.Boards.keepDays.
function Admin.RemoveRun(id)
    local who = DB.Scalar('SELECT identifier FROM {scores} WHERE id = ?', { id }) or DB.Scalar('SELECT identifier FROM {best} WHERE score_id = ?', { id })
    if not who then return false end
    DB.Update('DELETE FROM {scores} WHERE id = ?', { id })
    if DB.Update('DELETE FROM {best} WHERE identifier = ? AND score_id = ?', { who, id }) == 1 then
        DB.Update('INSERT IGNORE INTO {best} (identifier, name, score, at, score_id) SELECT identifier, name, score, at, id FROM {scores} WHERE identifier = ? AND score > 0 ORDER BY score DESC, id ASC LIMIT 1', { who })
    end
    Boards.Clear()
    return true
end

local text = locale                  -- for keys that arrive in a variable
local function flags(list)
    local out = {}
    for f in list:gmatch('%l+') do out[#out + 1] = text('flag_' .. f) end
    return table.concat(out, ', ')
end

--- The lines of an answer, for the console and the chat.
function Admin.Run(args)
    if not DB.ready then return { locale('error') } end
    if args[1] == 'remove' then
        local id = math.tointeger(tonumber(args[2]))
        return { id and id > 0 and id <= 2147483647 and Admin.RemoveRun(id) and locale('removed') or locale('gone') }
    end
    local out = { locale('ad_help', Config.AdminCommand) }
    for i, r in ipairs(Boards.Top('all')) do
        if i > 10 then break end
        out[#out + 1] = ('#%d  %s  %d'):format(r.id, r.name, r.score)
    end
    if #out == 1 then out[2] = locale('nobody_yet') end
    local flagged = DB.Query('SELECT id, name, score, flags FROM {scores} WHERE flags <> \'\' ORDER BY id DESC LIMIT 10')
    if #flagged > 0 then
        out[#out + 1] = locale('ad_flagged', #flagged)
        for _, r in ipairs(flagged) do out[#out + 1] = ('#%d  %s  %d  %s'):format(r.id, r.name, r.score, flags(r.flags)) end
        out[#out + 1] = locale('flag_info')
    end
    return out
end

RegisterCommand(Config.AdminCommand, function(src, args)
    local lines
    if not Admin.Allowed(src) then lines = { locale('no_access') }
    elseif src > 0 and Plays.TooMany(src, 'admin', 5) then lines = { locale('too_quick') }
    else lines = Admin.Run(args) end
    if src > 0 and #lines > 1 and not Admin.Allowed(src) then return end      -- the database took its time: somebody else may have this id now
    for _, line in ipairs(lines) do
        if src == 0 then print(line) else TriggerClientEvent('chat:addMessage', src, { args = { Config.App.name, line } }) end
    end
end, false)

-- Nobody has to look for the reason why there is no app.
CreateThread(function()
    Wait(20000)
    if GetResourceState('lb-phone') ~= 'started' and GetResourceState('sd-phone') ~= 'started' then
        print('^3[cdr_pocket] neither lb-phone nor sd-phone is running, so there is no app. It adds itself as soon as one of them starts.^7')
    end
end)
