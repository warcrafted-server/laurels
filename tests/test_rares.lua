-- Raros que faltan de un logro: se apunta dónde se ven y se guía de un sitio conocido al siguiente.
local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
Trailwise = nil
mock.clock = 1000
local at, instance, units, vignettes = { -9900, -190, 0, 0 }, "none", {}, {}
mock.client({ UnitLevel = function() return 25 end, geterrorhandler = function() return error end,
    time = function() return math.floor(mock.clock) end,
    UnitGUID = function(unit) return units[unit] end,
    UnitPosition = function() if at then return at[1], at[2], at[3], at[4] end end,
    IsInInstance = function() return instance ~= "none", instance end,
    GetInstanceInfo = function() return "", instance end,
    UnitFactionGroup = function() return "Alliance" end,
    CreateVector2D = function(x, y) return { x = x, y = y } end,
    C_Map = { GetBestMapForUnit = function() return 7 end,
        GetWorldPosFromMapPos = function(map, where) return map == 7 and 0, { x = where.x * 100, y = where.y * 100 } end },
    C_VignetteInfo = { GetVignetteInfo = function(id) return vignettes[id] end,
        GetVignettePosition = function(id, map) return vignettes[id] and map == 7 and vignettes[id].at end },
})
local NS = mock.loadAddon("Laurels")
local A, R, Rares = NS.Achievements, NS.Route, NS.Rares
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(5)
local function guid(npc) return "Creature-0-1-0-1-" .. npc .. "-0000000001" end

-- Todo sitio de fábrica es de un raro de los logros y está bien escrito.
local sites = 0
for npc, list in pairs(NS.Data.rares) do
    assert(NS.Data.rare[NS.Data.kill[npc]], "raro sin logro: " .. npc)
    for _, place in ipairs(list) do assert(#place == 3) sites = sites + 1 end
end
assert(sites > 0)

-- Un logro con un raro conocido y otro que nadie ha situado.
local entry, known, unknown
for _, one in ipairs(NS.Data.achievements) do
    if A.Mine(one) and #one[9] > 1 then
        known, unknown = nil, nil
        for _, rule in ipairs(one[9]) do
            local key = Rares.Is(rule) and tonumber(rule[2]:match("%d+"))
            if key and NS.Data.kill[key] == key then
                local list = NS.Data.rares[key]
                if list and #list > 1 then known = known or key elseif not list then unknown = unknown or key end
            end
        end
        if known and unknown then entry = one break end
    end
end
assert(entry)
local list = NS.Data.rares[known]
at = { list[1][2] + 5, list[1][3], 0, list[1][1] }
local first = assert(Rares.Stop(entry, "rare:" .. known))
assert(first.rare and first.name and first.place[4] == list[1][2], "el sitio más cercano")
assert(not Rares.Stop(entry, "rare:" .. unknown) and not Rares.Stop(entry, "door:33") and not Rares.Stop(entry, 12))
local function line(npc)
    for index, rule in ipairs(entry[9]) do
        if rule[2] == "kill:" .. npc then return NS.AchievementsPage.Details(entry)[index] end
    end
end
assert(line(known).stop and not line(known).unseen and not line(unknown).stop and line(unknown).unseen)

-- Se apunta al verlo, una vez por sitio, y nunca dentro de una mazmorra ni si es una mascota.
local function places(npc) return LaurelsDB.rares and LaurelsDB.rares[npc] or {} end
units.target = guid(unknown):gsub("Creature", "Pet")
mock.event("PLAYER_TARGET_CHANGED")
instance = "party"
units.target = guid(unknown)
mock.event("PLAYER_TARGET_CHANGED")
assert(#places(unknown) == 0)
instance = "none"
at = { -5000, 100, 0, 0 }
mock.event("PLAYER_TARGET_CHANGED")
units.nameplate1 = guid(unknown)
at = { -5020, 110, 0, 0 }
mock.event("NAME_PLATE_UNIT_ADDED", "nameplate1")
assert(#places(unknown) == 1 and places(unknown)[1][2] == -5000 and line(unknown).stop)
at = { -5200, 100, 0, 0 }
mock.event("NAME_PLATE_UNIT_ADDED", "nameplate1")
assert(#places(unknown) == 2 and places(unknown)[1][2] == -5200, "lo último visto, primero")
-- El aviso del minimapa da el sitio del raro, no el del jugador.
vignettes.v1 = { objectGUID = guid(unknown), name = "Raro", at = { x = -40, y = 3 } }
mock.event("VIGNETTE_MINIMAP_UPDATED", "v1", true)
assert(places(unknown)[1][2] == -4000 and places(unknown)[1][3] == 300)
vignettes.v1.at = nil
mock.event("VIGNETTE_MINIMAP_UPDATED", "v1", true)
assert(#places(unknown) == 3)
for step = 1, 9 do
    at = { -5200 - step * 100, 100, 0, 0 }
    mock.event("PLAYER_TARGET_CHANGED")
end
assert(#places(unknown) == 6)
units.target = guid(3)
mock.event("PLAYER_TARGET_CHANGED")
assert(not LaurelsDB.rares[3], "lo que no es un raro no se guarda")
units.target, units.nameplate1 = nil, nil
LaurelsDB.rares[unknown] = nil

-- Guía como parada de Trailwise: si allí no está, al siguiente sitio.
local stops, uids = {}, 0
Trailwise = { Get = function() end, Has = function() return true end, Guest = function() end, Follow = function() end,
    Stop = function() end, SetTail = function() end }
function Trailwise:AddStop(map, north, west, opts)
    uids = uids + 1
    stops[uids] = { map = map, north = north, west = west, opts = opts }
    return uids
end
function Trailwise:HasStop(uid) return stops[uid] ~= nil, false end
function Trailwise:RemoveStop(uid) stops[uid] = nil end
local function only()
    local found
    for _, stop in pairs(stops) do assert(not found) found = stop end
    return found
end
at = { list[1][2] + 200, list[1][3] + 200, 0, list[1][1] }
local goal = Rares.Stop(entry, "rare:" .. known)
assert(R.Point(entry, goal) and only().north == goal.place[4] and R.Covers(entry, "rare:" .. known))
at = { goal.place[4] + 5, goal.place[5], 0, goal.place[3] }
-- Mientras se le ve o se pelea con él, se queda.
units.target = guid(known)
mock.event("PLAYER_TARGET_CHANGED")
mock.pass(90)
assert(only().north == goal.place[4])
units.target = nil
LaurelsDB.rares[known] = nil
mock.pass(90)
assert(only() and (only().north ~= goal.place[4] or only().west ~= goal.place[5]), "no estaba: al siguiente")
-- Vistos todos, se acaba; y volver a pulsarlo empieza otra vez.
for _ = 1, #list do
    local stop = only()
    if not stop then break end
    at = { stop.north, stop.west, 0, stop.map }
    mock.pass(30)
end
assert(not only() and not next(LaurelsCharDB.marks) and not R.Active())
assert(R.Point(entry, assert(Rares.Stop(entry, "rare:" .. known))) and only())
-- Al derrotarlo se quita.
at = { 0, 0, 0, 0 }
NS.Count.Add("kill:" .. known, 1)
mock.pass(5)
assert(not only() and not Rares.Stop(entry, "rare:" .. known) and not line(known).stop and not line(known).unseen)
Trailwise = nil

-- El diario compartido está en las opciones y en el menú del minimapa.
assert(NS.Campfire and NS.CampfireDo and LaurelsDB.campfire)
mock.clean()
