local _, NS = ...
-- Lugares fijos que cuentan para un logro pendiente: subzonas por descubrir, entradas de mazmorra y ciudades.
-- Las posiciones salen de Data/Places.lua; la del jugador, del cliente (dentro de una estancia no la da).
NS.Places = {}
local Places = NS.Places
local Read, Rules, World, Achievements = NS.Read, NS.Rules, NS.World, NS.Achievements
local safe, call, api = Read.Safe, Read.Call, Read.Api
local floor, max, abs, sqrt = math.floor, math.max, math.abs, math.sqrt
local EDGE, DOOR = 120, 80 -- yardas hasta el borde de la subzona y hasta la entrada
local DAY = 24 * 60 * 60
local FISHING = 356

function Places.Here()
    local north, west, _, world = call(UnitPosition, "player")
    north, west, world = safe(north), safe(west), safe(world)
    if north and west and world then return world, north, west end
end
function Places.Between(north, west, toNorth, toWest)
    return sqrt((toNorth - north) ^ 2 + (toWest - west) ^ 2)
end
-- «120 yd NE»: el oeste crece hacia la izquierda del mapa.
function Places.Toward(north, west, toNorth, toWest)
    local yards = Places.Between(north, west, toNorth, toWest)
    local index = floor(math.atan2(west - toWest, toNorth - north) / (math.pi / 4) + 0.5) % 8 + 1
    return max(10, floor(yards / 10 + 0.5) * 10), index
end

---------------------------------------------------------------- lo que falta de cada logro de exploración
local function pending(entry)
    return entry and Achievements.Mine(entry) and not Achievements.EarnedAt(entry[1])
end
local function zoneRule(entry)
    local rule = entry[9][1]
    return #entry[9] == 1 and rule[1] == "zone" and NS.Data.places[rule[2]] and rule or nil
end
local function areaName(id) return safe(call(api("C_Map", "GetAreaInfo"), id)) end
-- Subzonas sin descubrir, con su nombre: { place, name }. Vacío si no tiene sitios en el mapa.
function Places.Missing(entry)
    local rule, list = zoneRule(entry), {}
    if not rule or not pending(entry) then return list end
    local asset, label = {}, {}
    for _, row in ipairs(Read.Zone(rule[2]).rows) do
        if row.asset then asset[row.asset] = row end
        label[row.label] = row
    end
    for _, place in ipairs(NS.Data.places[rule[2]]) do
        local name = areaName(place[2])
        local row = asset[place[1]] or name and label[name]
        if row and not row.done then
            list[#list + 1] = { place = place, name = row.label ~= "" and row.label or name, row = row }
        end
    end
    return list
end

-- Entrada de la mazmorra de un logro pendiente: la más cercana si tiene varias, o la que se pide.
function Places.Door(entry, key)
    if not pending(entry) then return end
    local world, north, west = Places.Here()
    local best, least
    for _, door in ipairs(NS.Data.entrances) do
        for _, id in ipairs(door[6]) do
            if id == entry[1] and (key == nil or key == "door:" .. door[5]) then
                local yards = door[1] == world and Places.Between(north, west, door[2], door[3]) or math.huge
                if not best or yards < least then best, least = door, yards end
            end
        end
    end
    return best and { place = { 0, "door:" .. best[5], best[1], best[2], best[3], 0, 0 }, door = true,
        name = NS.L._active == NS.L._esES and best[4] or best[5] }
end

---------------------------------------------------------------- lo ya avisado, por personaje y durante un día
local function told(key)
    local at = (LaurelsCharDB.toldPlaces or {})[key]
    return at ~= nil and time() - at < DAY
end
function Places.Tell(key)
    local saved = LaurelsCharDB.toldPlaces or {}
    LaurelsCharDB.toldPlaces = saved
    for old, at in pairs(saved) do if time() - at >= DAY then saved[old] = nil end end
    saved[key] = time()
end

---------------------------------------------------------------- lo que hay cerca
local function lineFor(entry, amount, todo)
    local name, desc = Achievements.Text(entry)
    return { entry = entry, icon = entry[5], name = name, progress = amount, todo = todo or desc }
end
local function toEdge(place, north, west)
    return sqrt(max(0, abs(north - place[4]) - place[6]) ^ 2 + max(0, abs(west - place[5]) - place[7]) ^ 2)
end
local zones -- por mundo: { place, entry }
local function index()
    zones = {}
    for _, entry in ipairs(NS.Data.achievements) do
        local rule = zoneRule(entry)
        for _, place in ipairs(rule and NS.Data.places[rule[2]] or {}) do
            zones[place[3]] = zones[place[3]] or {}
            table.insert(zones[place[3]], { place = place, entry = entry })
        end
    end
end
local function nearZone(world, north, west)
    local close = {}
    for _, one in ipairs(zones[world] or {}) do
        if toEdge(one.place, north, west) <= EDGE and pending(one.entry) and not told("zone:" .. one.place[2])
            and not (NS.Route and NS.Route.Covers(one.entry, one.place[2])) then
            close[#close + 1] = { one = one, yards = Places.Between(north, west, one.place[4], one.place[5]) }
        end
    end
    table.sort(close, function(a, b) return a.yards < b.yards end)
    for _, item in ipairs(close) do
        local entry, place = item.one.entry, item.one.place
        for _, missing in ipairs(Places.Missing(entry)) do
            if missing.place == place then
                local yards, way = Places.Toward(north, west, place[4], place[5])
                local where = NS.L["WAY_" .. way]
                return { key = "zone:" .. place[2], name = missing.name,
                    line = lineFor(entry, NS.L.PLACE_FAR:format(yards, where), NS.L.TIP_PLACE:format(yards, where)) }
            end
        end
    end
end
local function nearDoor(world, north, west)
    for _, door in ipairs(NS.Data.entrances) do
        local key = "door:" .. door[5]
        if door[1] == world and Places.Between(north, west, door[2], door[3]) <= DOOR and not told(key) then
            for _, id in ipairs(door[6]) do
                local entry = Achievements.byId[id]
                if pending(entry) then return { key = key, name = NS.L._active == NS.L._esES and door[4] or door[5], line = lineFor(entry) } end
            end
        end
    end
end
local cities
local function nearCity()
    local city = World.City()
    if not city then return end
    if not cities then
        cities = {}
        for _, entry in ipairs(NS.Data.achievements) do
            for _, rule in ipairs(entry[9]) do
                local what, map = tostring(rule[2]):match("^(%a+):(%d+)$")
                if what == "fishcity" or what == "citykill" then
                    table.insert(cities, { map = tonumber(map), what = what, entry = entry, rule = rule })
                end
            end
        end
    end
    for _, one in ipairs(cities) do
        local key = one.what .. ":" .. city
        if one.map == city and pending(one.entry) and not told(key) and (one.what ~= "fishcity" or (Read.Skill(FISHING) or 0) > 0) then
            local have, need, met = Rules.Check(one.rule[1], one.rule[2], one.rule[3])
            if not met then
                return { key = key, name = Achievements.Label(one.rule), here = true,
                    line = lineFor(one.entry, need > 1 and have .. "/" .. need or nil, one.what == "fishcity" and NS.L.TIP_FISH or nil) }
            end
        end
    end
end
function Places.Near()
    if not Read.ready then return end
    if not zones then index() end
    Read.Begin()
    local world, north, west = Places.Here()
    return world and (nearZone(world, north, west) or nearDoor(world, north, west)) or nearCity()
end
