local _, NS = ...
-- Campos de batalla. El marcador es secreto mientras se juega: se lee al terminar.
NS.Battle = {}
local Battle, Read, Count, World = NS.Battle, NS.Read, NS.Count, NS.World
local safe, call, api = Read.Safe, Read.Call, Read.Api

local HORDE, ALLIANCE = 0, 1
local KINDS = { [30] = "av", [489] = "ws", [529] = "ab" }
local MAPS = { av = 1459, ws = 1460, ab = 1461 }
-- Puntos de interés del mapa: su número dice de quién es cada cosa.
local BASES = {
    [1610] = ALLIANCE, [1615] = ALLIANCE, [1620] = ALLIANCE, [1625] = ALLIANCE, [1630] = ALLIANCE,
    [1611] = HORDE, [1616] = HORDE, [1621] = HORDE, [1626] = HORDE, [1631] = HORDE,
}
local BASE_AREAS = { 3420, 3421, 3422, 3423, 3424 }
local MINES = { [ALLIANCE] = { 1099, 1358 }, [HORDE] = { 1383, 1102 } }
-- Torres: en pie y destruida.
local TOWERS = {
    [ALLIANCE] = { { 1249, 1355 }, { 1250, 1352 }, { 1251, 1380 }, { 1347, 1389 } },
    [HORDE] = { { 1252, 1377 }, { 1254, 1405 }, { 1255, 1362 }, { 1527, 1528 } },
}
local CAPTAINS = { [11949] = ALLIANCE, [11947] = HORDE }
local FIELD_OF_STRIFE = 3057
local HALLS = { [ALLIANCE] = 2959, [HORDE] = 2978 }
local FLAG_ROOMS = { [ALLIANCE] = 3321, [HORDE] = 3320 }
-- La bandera que lleva cada bando es la del contrario.
local CARRIES = { [ALLIANCE] = 23333, [HORDE] = 23335 }
local STAT = {
    captures = 42, returns = 44, towers_assaulted = 61, graveyards_assaulted = 63, towers_defended = 64,
    graveyards_defended = 65, bases_assaulted = 122, bases_defended = 123,
}
local CLASSES = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }
local RACES = { Human = 1, Orc = 2, Dwarf = 3, NightElf = 4, Scourge = 5, Tauren = 6, Gnome = 7, Troll = 8 }

local match

local function side()
    local mine = safe(call(GetBattlefieldArenaFaction))
    if mine == HORDE or mine == ALLIANCE then return mine end
    return Read.Faction() == "Alliance" and ALLIANCE or HORDE
end
local function enemy(of) return of == ALLIANCE and HORDE or ALLIANCE end
local function has(set, id) return set[id] == true end

---------------------------------------------------------------- estado del mapa
local function pois()
    local set = {}
    for _, id in ipairs(call(api("C_AreaPoiInfo", "GetAreaPOIForMap"), MAPS[match.kind]) or {}) do
        id = safe(id)
        if id then set[id] = true end
    end
    return set
end

-- Marcador de arriba: el de la Alianza va primero.
function Battle.ParseScore(text)
    text = safe(text)
    if type(text) ~= "string" then return nil end
    local have = text:match("([%d%.,]+)%s*/%s*[%d%.,]+")
    return have and tonumber((have:gsub("[%.,]", "")))
end
local function teamScores()
    local list = {}
    local set = safe(call(api("C_UIWidgetManager", "GetTopCenterWidgetSetID")))
    local widgets = set and call(api("C_UIWidgetManager", "GetAllWidgetsBySetID"), set) or {}
    for _, widget in ipairs(widgets) do
        local id = safe(widget.widgetID)
        if safe(widget.widgetType) == 0 then
            local info = call(api("C_UIWidgetManager", "GetIconAndTextWidgetVisualizationInfo"), id)
            local value = type(info) == "table" and Battle.ParseScore(info.text)
            if value then list[#list + 1] = { value, safe(info.orderIndex) or #list } end
        elseif safe(widget.widgetType) == 3 then
            local info = call(api("C_UIWidgetManager", "GetDoubleStatusBarWidgetVisualizationInfo"), id)
            local left, right = type(info) == "table" and safe(info.leftBarValue), type(info) == "table" and safe(info.rightBarValue)
            if left and right then return { [ALLIANCE] = left, [HORDE] = right } end
        end
    end
    if #list < 2 then return nil end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    return { [ALLIANCE] = list[1][1], [HORDE] = list[2][1] }
end

local function readScore()
    local score = teamScores()
    if not score then return end
    match.score = { mine = score[match.side], theirs = score[enemy(match.side)] }
    match.behind = math.max(match.behind or 0, match.score.theirs - match.score.mine)
end
local function watch()
    if not match or match.done then return end
    match.seen = math.max(match.seen or 0, safe(call(api("C_PvP", "GetActiveMatchDuration"))) or 0)
    if match.kind == "ab" then
        local held = 0
        for id in pairs(pois()) do if BASES[id] == match.side then held = held + 1 end end
        match.held = held
    end
    readScore()
end

-- Alterac perfecto: ninguna torre propia caída, las cuatro contrarias destruidas o tomadas y el capitán vivo.
function Battle.Perfect(set, mine, captainDied)
    if captainDied then return false end
    for _, tower in ipairs(TOWERS[mine]) do if not has(set, tower[1]) then return false end end
    for _, tower in ipairs(TOWERS[enemy(mine)]) do
        if has(set, tower[1]) then return false end
    end
    local down = 0
    for _, tower in ipairs(TOWERS[enemy(mine)]) do if has(set, tower[2]) then down = down + 1 end end
    return down == 4
end

---------------------------------------------------------------- final de la partida
local function statsOf(info)
    local values = {}
    for _, stat in ipairs(type(info) == "table" and safe(info.stats) or {}) do
        local id = safe(stat.pvpStatID)
        if id then values[id] = safe(stat.pvpStatValue) or 0 end
    end
    return values
end

local function finish(winner, seconds)
    local info = call(api("C_PvP", "GetScoreInfoByPlayerGuid"), safe(call(UnitGUID, "player")))
    if type(info) ~= "table" or not safe(info.name) then return false end
    local mine = safe(info.faction)
    if mine ~= HORDE and mine ~= ALLIANCE then mine = match.side end
    local stats, kind = statsOf(info), match.kind
    local function value(name) return stats[STAT[name]] or 0 end
    local won = winner == mine
    local kills, deaths = safe(info.killingBlows) or 0, safe(info.deaths) or 0

    Count.Best("best:honorkills", safe(info.honorableKills) or 0)
    Count.Best("best:damageorheal", math.max(safe(info.damageDone) or 0, safe(info.healingDone) or 0))
    if deaths == 0 then Count.Best("best:deathless", kills) end
    if Read.Level() >= Read.MaxLevel() then Count.Add("bgmaxlevel") end

    if kind == "av" then
        for _, name in ipairs({ "graveyards_assaulted", "graveyards_defended", "towers_assaulted", "towers_defended" }) do
            Count.Best("best:av:" .. name, value(name))
        end
        if value("graveyards_assaulted") > 0 then Count.Add("total:av:graveyards_assaulted", value("graveyards_assaulted")) end
        if value("towers_defended") > 0 then Count.Add("total:av:towers_defended", value("towers_defended")) end
        if won then
            local set = pois()
            if has(set, MINES[mine][1]) and has(set, MINES[mine][2]) then Count.Add("won:av:twomines") end
            if not match.late and Battle.Perfect(set, mine, match.captainDied) then Count.Add("won:av:perfect") end
            if seconds > 0 and seconds <= 360 then Count.Add("won:av:minutes:6") end
        end
    elseif kind == "ab" then
        Count.Best("best:ab:assaults", value("bases_assaulted"))
        Count.Best("best:ab:defenses", value("bases_defended"))
        Count.Best("best:ab:assaults_and_defenses", math.min(value("bases_assaulted"), value("bases_defended")))
        if won then
            local score = match.score
            if score and score.mine > 0 then
                if score.theirs == 0 then Count.Add("won:ab:shutout") end
                if score.mine - score.theirs <= 50 and score.mine > score.theirs then Count.Add("won:ab:close:50") end
            end
            if (match.behind or 0) >= 500 then Count.Add("won:ab:comeback:500") end
            if match.held == 5 then Count.Add("won:ab:fivebases") end
            if seconds > 0 and seconds <= 360 then Count.Add("won:ab:minutes:6") end
        end
    else
        Count.Best("best:ws:returns", value("returns"))
        if won then
            local captures = { [HORDE] = 0, [ALLIANCE] = 0 }
            for index = 1, safe(call(GetNumBattlefieldScores)) or 0 do
                local other = call(api("C_PvP", "GetScoreInfo"), index)
                local team = type(other) == "table" and safe(other.faction)
                if captures[team] then captures[team] = captures[team] + (statsOf(other)[STAT.captures] or 0) end
            end
            -- El marcador de arriba manda: quien captura y se va deja de salir en la lista.
            local ours = match.score and match.score.mine or captures[mine]
            local theirs = match.score and match.score.theirs or captures[enemy(mine)]
            if math.max(ours, captures[mine]) >= 3 and math.max(theirs, captures[enemy(mine)]) == 0 then Count.Add("won:ws:shutout") end
            if seconds > 0 and seconds < 420 then Count.Add("won:ws:minutes:7") end
        end
    end
    return true
end

local function completed(_, winner, seconds)
    if not match or match.done then return end
    watch()
    match.done = true
    winner = safe(winner) or safe(call(api("C_PvP", "GetActiveMatchWinner")))
    seconds = safe(seconds) or match.seen or 0
    local current, tries = match, 0
    local function attempt()
        if match ~= current or finish(winner, seconds) then return end
        tries = tries + 1
        if tries == 1 then call(RequestBattlefieldScoreData) end
        if tries < 20 then C_Timer.After(0.5, attempt) end
    end
    attempt()
end

---------------------------------------------------------------- mientras se juega
local lifetime
local function honorKills(count)
    local city, owner = World.City()
    if city then
        if owner == Read.Faction() then Count.Add("homekill", count) else Count.Add("citykill:" .. city, count) end
    end
    if not match then return end
    if match.kind == "av" then
        if World.InArea(FIELD_OF_STRIFE) then
            match.quarry = (match.quarry or 0) + count
            Count.Best("best:av:quarry", match.quarry)
        end
        if safe(call(IsIndoors)) and World.InArea(HALLS[match.side]) then Count.Add("hallkill", count) end
    elseif match.kind == "ab" then
        match.bases = match.bases or {}
        local least
        for _, area in ipairs(BASE_AREAS) do
            if World.InArea(area) then match.bases[area] = (match.bases[area] or 0) + count end
            least = math.min(least or math.huge, match.bases[area] or 0)
        end
        Count.Best("best:ab:basekills", least)
    end
end
local function killsChanged()
    local total = safe(call(GetPVPLifetimeStats))
    if not total then return end
    -- Un salto grande, o uno antes de tener los datos, es el cliente cargando el total, no muertes nuevas.
    if Read.ready and lifetime and total > lifetime and total - lifetime <= 10 then honorKills(total - lifetime) end
    lifetime = total
end

function Battle.KillingBlow(guid)
    local _, class, _, race = call(GetPlayerInfoByGUID, guid)
    class, race = safe(class), safe(race)
    class = class and CLASSES[class]
    -- Los Skyborne son de los dos bandos, con un número cada uno: la víctima es del contrario.
    if race == "Skyborne" then race = Read.Faction() == "Alliance" and 96 or 95 else race = race and RACES[race] end
    if class then Count.Add("hitclass:" .. class) end
    if race then Count.Add("hitrace:" .. race) end
    if not match then return end
    match.streak = (match.streak or 0) + 1
    Count.Best("best:deathless", match.streak)
    if match.kind == "ws" and match.carrier == guid then
        match.carrier = nil
        Count.Add("carrierkill")
        if World.InArea(FLAG_ROOMS[match.side]) then
            match.room = (match.room or 0) + 1
            Count.Best("best:ws:roomcarriers", match.room)
        end
    end
end
function Battle.UnitDied(guid)
    if match and match.kind == "av" and CAPTAINS[World.NpcID(guid)] == match.side then match.captainDied = true end
end
function Battle.Died()
    if not match then return end
    match.streak, match.caps, match.flagAt = 0, 0, nil
    Count.Add("deaths:" .. match.kind)
end

local function auraOf(unit, spell)
    for index = 1, 40 do
        local aura = call(api("C_UnitAuras", "GetAuraDataByIndex"), unit, index, "HELPFUL")
        if type(aura) ~= "table" then break end
        if safe(aura.spellId) == spell then return true end
    end
    return false
end
local UNITS = { "target", "mouseover", "focus", "arena1", "arena2" }
for index = 1, 40 do UNITS[#UNITS + 1] = "nameplate" .. index end
local function findCarrier()
    local spell = CARRIES[enemy(match.side)]
    for _, unit in ipairs(UNITS) do
        if safe(call(UnitExists, unit)) and safe(call(UnitIsPlayer, unit)) and safe(call(UnitIsEnemy, "player", unit)) then
            local guid = safe(call(UnitGUID, unit))
            if guid then
                if auraOf(unit, spell) then match.carrier = guid
                elseif match.carrier == guid then match.carrier = nil end
            end
        end
    end
end
local function ownFlag()
    -- La tercera captura acaba la partida: se sigue mirando la bandera que ya se llevaba.
    if not match or match.kind ~= "ws" then return end
    local carrying = call(api("C_UnitAuras", "GetPlayerAuraBySpellID"), CARRIES[match.side]) ~= nil
    if carrying and not match.flagAt and not match.done then
        watch()
        match.flagAt, match.flagScore = GetTime(), match.score and match.score.mine
    elseif not carrying and match.flagAt then
        local current, took, before = match, GetTime() - match.flagAt, match.flagScore
        match.flagAt = nil
        C_Timer.After(1.5, function()
            if match ~= current then return end
            readScore()
            if not before or not match.score or match.score.mine <= before then return end
            match.caps = (match.caps or 0) + 1
            Count.Best("best:ws:deathlesscaps", match.caps)
            if took < 75 then Count.Best("fastcapture", 1) end
        end)
    end
end

---------------------------------------------------------------- entrada y salida
local serial = 0
local function tick(mine)
    if mine ~= serial or not match then return end
    if match.kind == "ws" and not match.done then findCarrier() end
    match.beat = (match.beat or 0) + 1
    if match.beat % 5 == 1 then watch() end
    C_Timer.After(1, function() tick(mine) end)
end
local function entered(_, _, reloading)
    serial = serial + 1
    lifetime = nil
    local _, instance = World.Instance()
    local kind = KINDS[instance]
    if not kind then
        match, LaurelsCharDB.match = nil, nil
        killsChanged()
        return
    end
    local duration = safe(call(api("C_PvP", "GetActiveMatchDuration"))) or 0
    -- Tras un /reload o al volver a entrar se sigue con la misma partida, si no es otra nueva del mismo campo.
    local saved = LaurelsCharDB.match
    local over = safe(call(api("C_PvP", "IsMatchComplete")))
    local same = saved and saved.kind == kind and time() - (saved.at or 0) < 7200
        and (reloading or duration >= (saved.seen or 0) and (not saved.done or over ~= false))
    if same then
        match = saved
        match.flagAt = nil
    else
        match = { kind = kind, side = side(), at = time(), late = duration > 60 }
        LaurelsCharDB.match = match
    end
    killsChanged()
    local mine = serial
    C_Timer.After(1, function() tick(mine) end)
end
function Battle.Current() return match end

NS.Events:On("PLAYER_ENTERING_WORLD", entered)
NS.Events:On("PVP_MATCH_COMPLETE", completed)
NS.Events:On("PLAYER_PVP_KILLS_CHANGED", killsChanged)
NS.Events:On("PLAYER_TARGET_CHANGED", function() if match and match.kind == "ws" and not match.done then findCarrier() end end)
NS.Events:On("UNIT_AURA", function(_, unit) if unit == "player" then ownFlag() end end)
