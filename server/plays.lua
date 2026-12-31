-- One run, from the tap on Play to the leaderboard. The only score this file ever uses is the one the server worked out itself.
Plays, Boards = {}, {}

local RES = GetCurrentResourceName()
local active = {}                    -- src -> { token, identifier, name }
local waiting = {}                   -- token -> promise
local lastTry = {}                   -- src -> game timer, one start every 1.5 s
local hits = {}                      -- src -> what -> { at, n }
local boardCache = {}

local function verifier() return exports[RES] end

--- Counts a request. True when the player sent more than max of this kind in five seconds.
function Plays.TooMany(src, what, max)
    local t, mine = GetGameTimer(), hits[src] or {}
    local h = mine[what]
    hits[src] = mine
    if not h or t - h.at > 5000 then h = { at = t, n = 0 }; mine[what] = h end
    h.n = h.n + 1
    return h.n > max
end

--- Ends a run that is not handed in.
function Plays.Drop(src)
    if not active[src] then return end
    active[src] = nil
    verifier():vCancel(src)
end

function Plays.Active(src) return active[src] ~= nil end

--- For the leaderboard: one line, 40 letters at most.
local function shortName(name)
    name = tostring(name):gsub('%c', ' ')
    if not utf8.len(name) then return '?' end
    return utf8.len(name) > 40 and name:sub(1, utf8.offset(name, 41) - 1) or name
end

-- ---------- start ----------
function Plays.Start(src)
    local identifier, t = Bridge.GetIdentifier(src), GetGameTimer()
    if not identifier or not DB.ready then return false, 'error' end
    if t - (lastTry[src] or -5000) < 1500 then return false, 'too_quick' end
    lastTry[src] = t
    Plays.Drop(src)
    local s = verifier():vStart(src)
    active[src] = { token = s.token, identifier = identifier, name = shortName(Bridge.GetName(src)) }
    return { token = s.token, seed = s.seed }
end
lib.callback.register('cdr_pocket:play', Plays.Start)

RegisterNetEvent('cdr_pocket:abandon', function() Plays.Drop(source) end)

RegisterNetEvent('cdr_pocket:pause', function(on)
    local src = source
    if active[src] and not Plays.TooMany(src, 'pause', 20) then verifier():vPause(src, on == true) end
end)

-- ---------- calls ----------
-- Both phones lay an incoming call over the app without telling it: the run would go on where nobody sees it. So it is paused.
-- Documented events: https://lbscripts.com/docs/phone/exports/server-events/#calls and https://docs.samueldev.shop/resources/phone/events-server
local function ring(party)
    local src = type(party) == 'table' and tonumber(party.source)
    if src and src > 0 then TriggerClientEvent('cdr_pocket:call', src) end        -- also without a run: the music has to stop
end
for _, name in ipairs({ 'lb-phone:newCall', 'lb-phone:callAnswered', 'sd-phone:server:call:started', 'sd-phone:server:call:answered' }) do
    AddEventHandler(name, function(call)
        if type(call) ~= 'table' then return end
        ring(call.callee)
        for _, party in ipairs(type(call.targets) == 'table' and call.targets or {}) do ring(party) end      -- calls to a company or a group
    end)
end

-- ---------- finish ----------
-- Local event from server/glue.js. It is not a net event, so clients cannot send it.
AddEventHandler('cdr_pocket:int:verified', function(token, r)
    local p = waiting[token]
    waiting[token] = nil
    if p then p:resolve(r) end
end)

--- 'far' = more than five times the second best of all other players. A hint that finds programs which play perfectly.
local function farAhead(identifier, score, list)
    local other = DB.Scalar('SELECT score FROM {best} WHERE identifier <> ? ORDER BY score DESC LIMIT 1 OFFSET 1', { identifier }, list)
    return other ~= nil and score > other * 5
end

local function rankOf(score, list) return (DB.Scalar('SELECT COUNT(*) FROM {best} WHERE score > ?', { score }, list) or 0) + 1 end

local function best(identifier, list) return DB.Scalar('SELECT score FROM {best} WHERE identifier = ?', { identifier }, list) or 0 end

function Plays.Submit(src, token, log)
    local run = active[src]
    if not run or token ~= run.token or type(log) ~= 'string' then return false, 'no_session' end
    active[src] = nil                                  -- spent now, whatever happens next
    local now, p = os.time(), promise.new()
    waiting[token] = p
    local why = verifier():vSubmit(src, token, log)
    local r = not why and Citizen.Await(p)
    if why or not r.ok then
        waiting[token] = nil
        print(('^3[cdr_pocket] run refused (%s): %s^7'):format(why or r.reason, run.name))
        return false, why or 'refused'
    end
    -- from here on only the stored identity is used: the player may have left, and the next one may have his id
    local list = DB.prefix                              -- cdr_skyline may start meanwhile: a run goes into one list as a whole
    if farAhead(run.identifier, r.score, list) then r.flags = r.flags == '' and 'far' or r.flags .. ',far' end
    local id = DB.Insert('INSERT INTO {scores} (identifier, name, score, floors, at, flags) VALUES (?, ?, ?, ?, ?, ?)', { run.identifier, run.name, r.score, r.floors, now, r.flags }, list)
    local isBest = r.score > best(run.identifier, list)
    if isBest then
        DB.Update('INSERT INTO {best} (identifier, name, score, at, score_id) VALUES (?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE name = VALUES(name), score = VALUES(score), at = VALUES(at), score_id = VALUES(score_id)',
            { run.identifier, run.name, r.score, now, id }, list)
    end
    Boards.Clear()
    local rank = rankOf(r.score, list)
    if Config.Debug then print(('[cdr_pocket] %s: %d points, %d floors, %d s %s'):format(run.name, r.score, r.floors, r.active, r.flags)) end
    if Bridge.GetIdentifier(src) ~= run.identifier then return false, 'error' end
    TriggerEvent('cdr_pocket:server:runVerified', src, r.score, r.floors, { identifier = run.identifier, name = run.name, best = isBest, seconds = r.active, flags = r.flags })
    return { score = r.score, floors = r.floors, best = isBest, rank = rank }
end
lib.callback.register('cdr_pocket:submit', Plays.Submit)

-- ---------- leaderboards ----------
local PERIODS = { day = true, week = true, all = true }

function Boards.Clear() boardCache = {} end
AddEventHandler('cdr_skyline:server:runVerified', Boards.Clear)      -- a run at a cabinet, for the shared list

local function read(period)
    if period == 'all' then
        return DB.Query('SELECT identifier, name, score, at, score_id AS id FROM {best} ORDER BY score DESC, at ASC LIMIT 25')
    else
        local since = DB.Since(period)
        return DB.Query('SELECT s.identifier, MAX(s.name) AS name, s.score, MIN(s.at) AS at, MIN(s.id) AS id FROM {scores} s JOIN (SELECT identifier, MAX(score) AS top FROM {scores} WHERE at >= ? AND score > 0 GROUP BY identifier) b ON b.identifier = s.identifier AND b.top = s.score WHERE s.at >= ? GROUP BY s.identifier, s.score ORDER BY s.score DESC, at ASC LIMIT 25', { since, since })
    end
end

local asking = {}                    -- period -> the question the database has not answered yet

--- One question per period at a time, whoever comes meanwhile waits for the same answer. After 30 seconds without an answer
--- it counts as failed, so a lost one cannot hold up the list for ever.
local function ask(period)
    local q = { cache = boardCache, answer = promise.new() }
    asking[period] = q
    local function done(ok, rows)
        if asking[period] ~= q then return end
        asking[period] = nil
        if not ok then return q.answer:reject(rows) end
        q.cache[period] = { at = GetGameTimer(), rows = rows }        -- into the cache of the question: cleared meanwhile = not kept
        q.answer:resolve(rows)
    end
    CreateThread(function() done(pcall(read, period)) end)
    SetTimeout(30000, function() done(false, 'the database did not answer') end)
    return q
end

--- The best run of each player. @return { identifier, name, score, at, id }[]
function Boards.Top(period)
    local q = asking[period]
    if q and q.cache ~= boardCache then            -- a run was saved after this question: its answer is too old for whoever asks now
        pcall(Citizen.Await, q.answer)
        q = asking[period]
    end
    local hit = boardCache[period]
    if not q and hit and GetGameTimer() - hit.at < 30000 then return hit.rows end
    return Citizen.Await((q or ask(period)).answer)
end

function Boards.Request(src, period)
    local identifier = DB.ready and Bridge.GetIdentifier(src)
    if not identifier or not PERIODS[period] then return false, 'error' end
    if Plays.TooMany(src, 'board', 15) then return false, 'too_quick' end
    local rows = {}
    for i, r in ipairs(Boards.Top(period)) do
        if i > Config.Boards.size then break end
        rows[i] = { place = i, name = r.name, score = r.score, at = r.at, me = r.identifier == identifier }
    end
    local mine = best(identifier)
    local rank = mine > 0 and rankOf(mine) or 0
    if period == 'all' then for _, x in ipairs(rows) do if x.me then rank = x.place end end end      -- equal scores: the place he sees in the list
    if Bridge.GetIdentifier(src) ~= identifier then return false, 'error' end
    return { rows = rows, mine = mine, rank = rank }
end
lib.callback.register('cdr_pocket:board', Boards.Request)

AddEventHandler('playerDropped', function()
    local src = source
    Plays.Drop(src)
    lastTry[src], hits[src] = nil, nil
end)

-- ---------- for other scripts ----------
--- All-time best of a player who is online, 0 when he has none.
exports('GetBest', function(src)
    local identifier = DB.ready and Bridge.GetIdentifier(src)
    return identifier and best(identifier) or 0
end)

--- period: 'day' | 'week' | 'all'. @return { place, name, score }[]
exports('GetLeaderboard', function(period)
    local out = {}
    if not DB.ready or not PERIODS[period] then return out end
    for i, r in ipairs(Boards.Top(period)) do out[i] = { place = i, name = r.name, score = r.score } end
    return out
end)
