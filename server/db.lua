-- Tables and small database helpers. Every query is parameterised. {scores} and {best} stand for the tables in use:
-- those of cdr_skyline when that script runs (one leaderboard for cabinets and phones), else our own. Both have the same shape.
-- The collation is written out, so the tables are the same on MySQL 8, MariaDB 10 and MariaDB 11.
DB = { ready = false, prefix = nil }

local OWN, CABINETS = 'cdr_pocket', 'cdr_skyline'
local tables = {
    [[CREATE TABLE IF NOT EXISTS {scores} (
        `id` INT NOT NULL AUTO_INCREMENT, `identifier` VARCHAR(80) NOT NULL, `name` VARCHAR(80) NOT NULL,
        `score` INT NOT NULL, `floors` INT NOT NULL, `at` INT NOT NULL, `flags` VARCHAR(40) NOT NULL DEFAULT '',
        PRIMARY KEY (`id`), KEY `board` (`at`), KEY `person` (`identifier`, `score`), KEY `flagged` (`flags`)) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
    -- the best run of each player. Stays when the single run is deleted after Config.Boards.keepDays
    [[CREATE TABLE IF NOT EXISTS {best} (
        `identifier` VARCHAR(80) NOT NULL, `name` VARCHAR(80) NOT NULL, `score` INT NOT NULL, `at` INT NOT NULL, `score_id` INT NOT NULL,
        PRIMARY KEY (`identifier`), KEY `board` (`score`)) DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci]],
}

local function sql(q, prefix) return (q:gsub('{(%l+)}', '`' .. (prefix or DB.prefix) .. '_%1`')) end
function DB.Query(q, v, list) return MySQL.query.await(sql(q, list), v) or {} end
function DB.Scalar(q, v, list) return MySQL.scalar.await(sql(q, list), v) end
function DB.Insert(q, v, list) return MySQL.insert.await(sql(q, list), v) end
function DB.Update(q, v, list) return MySQL.update.await(sql(q, list), v) end

local function wanted()
    return Config.Boards.shared == 'auto' and GetResourceState(CABINETS) == 'started' and CABINETS or OWN
end

local busy = false
local function choose()
    if busy then return end
    busy = true
    while DB.prefix ~= wanted() do                     -- cdr_skyline may start while the tables are being made
        local prefix = wanted()
        for i = 1, #tables do MySQL.query.await(sql(tables[i], prefix)) end
        DB.prefix = prefix
        Boards.Clear()
        print(('[cdr_pocket] leaderboards: %s'):format(prefix == CABINETS and 'shared with cdr_skyline' or 'own list'))
    end
    busy = false
end

MySQL.ready(function()
    choose()
    if DB.prefix == OWN and Config.Boards.keepDays > 0 then           -- shared tables are tidied up by cdr_skyline
        DB.Update('DELETE FROM {scores} WHERE at < ?', { os.time() - Config.Boards.keepDays * 86400 })
    end
    DB.ready = true
end)

-- Only when it starts, never when it stops: while cdr_skyline restarts, runs must not land in another list.
AddEventHandler('onServerResourceStart', function(name)
    if name == CABINETS and DB.prefix then choose() end
end)

--- Unix time of the last midnight / the last Monday, server time.
function DB.Since(period)
    local d = os.date('*t')
    local back = period == 'week' and (d.wday + 5) % 7 or 0
    return os.time({ year = d.year, month = d.month, day = d.day - back, hour = 0 })
end
