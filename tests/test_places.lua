-- Lugares que faltan (subzonas, entradas y ciudades) y jugadores que cuentan para un logro.
local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
mock.clock = 1000
local at, zone, instance, discovered, fishing = { -5130, 5000, 0, 0 }, 1, "none", {}, 0
local units, bag = {}, 0
mock.client({ UnitLevel = function() return 25 end, geterrorhandler = function() return error end,
    time = function() return math.floor(mock.clock) end,
    UnitPosition = function() if instance == "none" then return at[1], at[2], at[3], at[4] end end,
    GetInstanceInfo = function() return "x", instance end,
    InCombatLockdown = function() return false end,
    GetAchievementInfo = function(id) return id, "logro", 10, false end,
    GetAchievementNumCriteria = function(id) return id == 627 and 2 or 0 end,
    GetAchievementCriteriaInfo = function(id, index)
        if id ~= 627 then return end
        if index == 1 then return "Kharanos", 43, discovered[1] or false, 1, 1, "", 0, 101 end
        return "Las Cuevas", 43, discovered[2] or false, 1, 1, "", 0, 104
    end,
    C_Map = { GetBestMapForUnit = function() return zone end, GetAreaInfo = function(id) return "zona" .. id end },
    C_NamePlate = { GetNamePlateForUnit = function(unit) return units[unit] and units[unit].plate end },
    C_Item = { GetItemCount = function(id) return id == 22218 and bag or 0 end,
        GetItemNameByID = function() return "Puñado de pétalos de rosa" end },
    UnitGUID = function(unit) return units[unit] and "Player-1-" .. unit end,
    UnitName = function(unit) return units[unit] and units[unit].name end,
    UnitIsPlayer = function(unit) return units[unit] ~= nil end,
    UnitPlayerControlled = function(unit) return units[unit] ~= nil end,
    UnitRace = function(unit) return "x", "x", units[unit] and units[unit].race end,
    UnitClass = function(unit) return "x", "MAGE", units[unit] and units[unit].class end,
    UnitCanAttack = function(_, unit) return units[unit] and units[unit].enemy or false end,
    UnitFactionGroup = function() return "Alliance" end,
})
local NS = mock.loadAddon("Laurels")
local A, L, P = NS.Achievements, NS.L, NS.Places
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")
local function notice()
    for _, frame in ipairs(mock.frames) do if frame.Amount and frame.step and frame.shown then return frame end end
end
local function owner(kind, arg)
    for _, entry in ipairs(NS.Data.achievements) do
        for _, rule in ipairs(entry[9]) do if rule[1] == kind and rule[2] == arg and A.Mine(entry) then return entry end end
    end
end

-- Rumbo: el norte es +n y el oeste +w.
for index, to in ipairs({ { 100, 0 }, { 100, -100 }, { 0, -100 }, { -100, -100 }, { -100, 0 }, { -100, 100 }, { 0, 100 }, { 100, 100 } }) do
    local yards, way = P.Toward(0, 0, to[1], to[2])
    assert(way == index, index .. ":" .. way)
    assert(yards == (index % 2 == 1 and 100 or 140))
end

-- Todos los logros de exploración tienen sus sitios.
for _, entry in ipairs(NS.Data.achievements) do
    local rule = entry[9][1]
    if rule[1] == "zone" then assert(NS.Data.places[rule[2]], rule[2]) end
end
for _, door in ipairs(NS.Data.entrances) do
    for _, id in ipairs(door[6]) do assert(A.byId[id], id) end
end

mock.pass(40)
assert(not notice(), "lejos de todo no hay aviso")

-- Cerca de una subzona sin descubrir: nombre, logro, distancia y rumbo.
local zoneEntry = owner("zone", 627)
assert(#P.Missing(zoneEntry) == 2)
at = { -5130 - 197 - 60, 610, 0, 0 }
mock.pass(3)
local small = notice()
assert(small and small.step == L.NEARBY:format("Kharanos") and small.name == A.Text(zoneEntry), small and small.step)
assert(small.text == L.TIP_PLACE:format(260, L.WAY_1), small.text)
assert(LaurelsCharDB.toldPlaces["zone:133"])

-- El mismo sitio no se repite hasta el día siguiente, y lo descubierto, nunca.
mock.pass(200)
assert(not notice())
mock.clock = mock.clock + 24 * 3600
mock.pass(3)
assert(notice())
mock.pass(200)
discovered[1] = true
mock.clock = mock.clock + 24 * 3600
mock.pass(200)
assert(not notice() and #P.Missing(zoneEntry) == 1)

-- Puerta de una mazmorra con un jefe pendiente.
at = { -8762, 848, 0, 0 }
mock.pass(3)
small = notice()
assert(small and small.step == L.NEARBY:format("Stormwind Stockade") and small.name == A.Text(A.byId[633]), small and small.step)
mock.pass(200)
assert(LaurelsCharDB.toldPlaces["zone:133"] == nil, "lo caducado se borra")

-- Dentro de una estancia, nada; con la opción quitada, tampoco.
at, instance = { -11208, 1681, 0, 0 }, "party"
mock.pass(100)
assert(not notice())
instance = "none"
NS.Settings:Set("alerts.places", false)
mock.pass(100)
assert(not notice())
NS.Settings:Set("alerts.places", true)
mock.pass(3)
assert(notice().step == L.NEARBY:format("Deadmines"))
mock.pass(200)

-- Una ciudad donde queda pescar, solo si se sabe pescar.
at, zone = { 9000, 9000, 0, 0 }, 1453
mock.pass(3)
assert(not notice())
fishing = 1
local skill = NS.Read.Skill
NS.Read.Skill = function(id) return id == 356 and fishing or skill(id) end
mock.pass(3)
small = notice()
assert(small and small.text == L.TIP_FISH and small.step == "Stormwind", small and small.step)
mock.pass(200)
zone = 1

-- Jugadores: el enemigo que falta y, con pétalos en la bolsa, la raza y clase que faltan.
local function appear(unit, name, race, class, enemy)
    units[unit] = { name = name, race = race, class = class, enemy = enemy, plate = CreateFrame("Frame", nil, UIParent) }
    mock.event("NAME_PLATE_UNIT_ADDED", unit)
    mock.pass(1)
end
appear("nameplate1", "Amigo", 1, 8, false)
assert(not notice() and #NS.Tooltip.Lines("player", "1:8:0") == 0)
appear("nameplate2", "Rival", 2, 8, true)
small = notice()
assert(small and small.step == L.NEARBY:format("Rival") and small.name == A.Text(A.byId[245]) and small.text == L.TIP_KILL)
assert(#NS.Tooltip.Lines("player", "2:8:1") == 2)
local petals
for _, rule in ipairs(A.byId[1699][9]) do petals = petals or rule[2] end
local race, class = petals:match("^petals:(%d+):(%d+)$")
assert(#NS.Tooltip.Lines("player", race .. ":" .. class .. ":0") == 0)
mock.pass(3)
bag = 5
local lines = NS.Tooltip.Lines("player", race .. ":" .. class .. ":0")
assert(#lines == 1 and lines[1].entry[1] == 1699 and lines[1].todo:find("pétalos", 1, true))
mock.clean()
