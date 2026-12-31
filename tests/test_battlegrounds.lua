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
-- Skyborne: la víctima es siempre del otro bando, con el número de raza de ese bando.
local who, kills, scores, carrying = "Alliance", 50, nil, nil
mock.client({
    UnitFactionGroup = function() return who end,
    GetPlayerInfoByGUID = function() return nil, "WARRIOR", nil, "Skyborne" end,
    GetPVPLifetimeStats = function() return kills end,
    C_UnitAuras = { GetPlayerAuraBySpellID = function() return carrying end },
    C_UIWidgetManager = {
        GetTopCenterWidgetSetID = function() return 1 end,
        GetAllWidgetsBySetID = function() return scores and { { widgetID = 1, widgetType = 0 }, { widgetID = 2, widgetType = 0 } } or {} end,
        GetIconAndTextWidgetVisualizationInfo = function(id) return { text = scores[id] .. "/3", orderIndex = id } end,
    },
})
Battle.KillingBlow("Player-1-0002")
who = "Horde"
Battle.KillingBlow("Player-1-0002")
who = "Alliance"
assert(Count.Get("hitrace:96") == 1 and Count.Get("hitrace:95") == 1 and Count.Get("hitclass:1") == 2)

-- Tres capturas sin morir: la última llega con la partida ya acabada.
instance, duration, scores = 489, 0, { 0, 0 }
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(3)
for capture = 1, 3 do
    carrying = {}
    mock.event("UNIT_AURA", "player")
    mock.pass(30)
    carrying, scores = nil, { capture, 0 }
    if capture == 3 then
        info = { name = "Jugador", faction = ALLIANCE, killingBlows = 0, deaths = 0, stats = {} }
        mock.event("PVP_MATCH_COMPLETE", ALLIANCE, 600)
    end
    mock.event("UNIT_AURA", "player")
    mock.pass(3)
end
assert(Count.Get("best:ws:deathlesscaps") == 3, Count.Get("best:ws:deathlesscaps"))
assert(Count.Get("fastcapture") == 1 and Count.Get("won:ws:shutout") == 1)

-- Recargar con la partida terminada no la vuelve a contar.
duration = 600
mock.event("PLAYER_ENTERING_WORLD", false, true)
assert(Battle.Current().done)
mock.event("PVP_MATCH_COMPLETE", ALLIANCE, 600)
mock.pass(3)
assert(Count.Get("won:ws:shutout") == 1)

-- Marcador que no se puede leer: no se inventa una captura.
instance, info = 0, nil
mock.event("PLAYER_ENTERING_WORLD")
instance, duration, scores = 489, 0, nil
mock.event("PLAYER_ENTERING_WORLD")
carrying = {}
mock.event("UNIT_AURA", "player")
mock.pass(5)
carrying = nil
mock.event("UNIT_AURA", "player")
mock.pass(3)
assert(not Battle.Current().caps)

-- Muertes con honor: el primer total y los saltos grandes no son muertes nuevas.
instance, duration = 30, 0
mock.client({ C_Map = { GetBestMapForUnit = function() return nil end } })
mock.event("PLAYER_ENTERING_WORLD")
NS.World.InArea = function(area) return area == 3057 end
kills = 90
mock.event("PLAYER_PVP_KILLS_CHANGED")
assert(not Battle.Current().quarry)
NS.Read.ready = false
kills = 92
mock.event("PLAYER_PVP_KILLS_CHANGED")
assert(not Battle.Current().quarry)
NS.Read.ready = true
kills = 95
mock.event("PLAYER_PVP_KILLS_CHANGED")
assert(Battle.Current().quarry == 3)
mock.clean()
