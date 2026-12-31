local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
local HORDE, ALLIANCE = 0, 1
local instance, points, info, duration = 30, {}, nil, 0
mock.clock = 1000
mock.client({
    UnitGUID = function() return "Player-1-0001" end,
    IsInInstance = function() return instance ~= 0, instance ~= 0 and "pvp" or "none" end,
    GetInstanceInfo = function() return "Campo", instance ~= 0 and "pvp" or "none", 0, "", 40, 0, false, instance end,
    C_AreaPoiInfo = {
        GetAreaPOIForMap = function() local ids = {} for id in pairs(points) do ids[#ids + 1] = id end return ids end,
        GetAreaPOIInfo = function(_, id) return { areaPoiID = id } end,
    },
    C_PvP = {
        GetActiveMatchDuration = function() return duration end,
        GetActiveMatchWinner = function() return nil end,
        GetScoreInfoByPlayerGuid = function() return info end,
        GetScoreInfo = function() return nil end,
    },
})
local NS = mock.loadAddon("Laurels")
local Battle, Count = NS.Battle, NS.Count
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")

assert(Battle.ParseScore("Bases: 4  1.450/2.000") == 1450)
assert(Battle.ParseScore("Bases: 4  1,450/2,000") == 1450)
assert(Battle.ParseScore("Recursos: 0/2000") == 0)
assert(Battle.ParseScore("sin cifras") == nil)

-- Alterac perfecto: torres propias en pie y las cuatro contrarias destruidas.
local function perfect() return { [1249] = true, [1250] = true, [1251] = true, [1347] = true, [1377] = true, [1405] = true, [1362] = true, [1528] = true } end
assert(Battle.Perfect(perfect(), ALLIANCE, false))
assert(not Battle.Perfect(perfect(), ALLIANCE, true))
assert(not Battle.Perfect(perfect(), HORDE, false))
local set = perfect() set[1249] = nil
assert(not Battle.Perfect(set, ALLIANCE, false))
set = perfect() set[1528] = nil
assert(not Battle.Perfect(set, ALLIANCE, false))

local function play(where, stats, winner, seconds, deaths)
    instance, duration = where, 0
    mock.event("PLAYER_ENTERING_WORLD")
    assert(Battle.Current(), where)
    mock.pass(10)
    info = { name = "Jugador", faction = ALLIANCE, killingBlows = 6, deaths = deaths or 1, honorableKills = 12, damageDone = 500, healingDone = 900, stats = stats }
    mock.event("PVP_MATCH_COMPLETE", winner, seconds)
    mock.pass(3)
    mock.event("PVP_MATCH_COMPLETE", winner, seconds)
    mock.pass(3)
    info, instance = nil, 0
    mock.event("PLAYER_LEAVING_WORLD")
    mock.event("PLAYER_ENTERING_WORLD")
    mock.pass(5)
    assert(not Battle.Current() and LaurelsCharDB.match == nil)
end

-- Valle de Alterac ganado en cinco minutos, perfecto.
points = perfect()
play(30, { { pvpStatID = 61, pvpStatValue = 3 }, { pvpStatID = 64, pvpStatValue = 2 } }, ALLIANCE, 300)
assert(Count.Get("won:av:minutes:6") == 1, "una sola vez por partida")
assert(Count.Get("won:av:perfect") == 1)
assert(Count.Get("best:av:towers_assaulted") == 3 and Count.Get("total:av:towers_defended") == 2)
assert(Count.Get("best:honorkills") == 12 and Count.Get("best:damageorheal") == 900)
assert(Count.Get("best:deathless") == 0)

-- Perdido: ni minutos ni perfecto.
play(30, {}, HORDE, 300, 0)
assert(Count.Get("won:av:minutes:6") == 1 and Count.Get("won:av:perfect") == 1)
assert(Count.Get("best:deathless") == 6)

-- Cuenca de Arathi y Garganta Grito de Guerra.
points = {}
play(529, { { pvpStatID = 122, pvpStatValue = 4 }, { pvpStatID = 123, pvpStatValue = 2 } }, ALLIANCE, 350)
assert(Count.Get("best:ab:assaults") == 4 and Count.Get("best:ab:assaults_and_defenses") == 2 and Count.Get("won:ab:minutes:6") == 1)
play(489, { { pvpStatID = 44, pvpStatValue = 5 } }, ALLIANCE, 420)
assert(Count.Get("best:ws:returns") == 5 and Count.Get("won:ws:minutes:7") == 0, "han de ser menos de 7 minutos")
mock.clean()
