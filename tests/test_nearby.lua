local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
mock.clock = 1000
local units, plates, vignettes = {}, {}, {}
local combat, zone, instance = false, 1, "none"
mock.client({ UnitLevel = function() return 25 end, geterrorhandler = function() return error end,
    UnitGUID = function(unit) return units[unit] and units[unit].guid end,
    UnitName = function(unit) return units[unit] and units[unit].name end,
    UnitIsDead = function(unit) return units[unit] and units[unit].dead or false end,
    UnitPlayerControlled = function(unit) return units[unit] and units[unit].pet or false end,
    InCombatLockdown = function() return combat end,
    GetInstanceInfo = function() return "x", instance end,
    C_Map = { GetBestMapForUnit = function() return zone end },
    C_NamePlate = { GetNamePlateForUnit = function(unit) return plates[unit] end },
    C_VignetteInfo = { GetVignetteInfo = function(guid) return vignettes[guid] end },
})
local NS = mock.loadAddon("Laurels")
local A, L = NS.Achievements, NS.L
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")

local function guid(id, kind) return (kind or "Creature") .. "-0-1-0-1-" .. id .. "-0000000000" end
local function appear(unit, id, name, more)
    units[unit] = { guid = guid(id), name = name }
    for key, value in pairs(more or {}) do units[unit][key] = value end
    plates[unit] = plates[unit] or CreateFrame("Frame", nil, UIParent)
    mock.event("NAME_PLATE_UNIT_ADDED", unit)
    mock.pass(1)
end
local function leave(unit)
    mock.event("NAME_PLATE_UNIT_REMOVED", unit)
    units[unit] = nil
end
local function notice()
    for _, frame in ipairs(mock.frames) do if frame.Amount and frame.step and frame.shown then return frame end end
end
local function marked(unit)
    for _, frame in ipairs(mock.frames) do if frame.Pulse and frame.shown and frame.parent == plates[unit] then return frame end end
end

-- Lo que ya estaba a la vista al entrar se avisa cuando el addon termina de leer.
appear("nameplate1", 1412, "Ardilla")
mock.pass(40)
local mark = marked("nameplate1")
assert(mark and mark.name == A.Text(A.byId[1206]) and mark.lines[1] == L.TIP_LOVE and #mark.lines == 3 and mark.mouseClicks == false)
mock.pass(120)
assert(not notice(), "el aviso se va solo")

-- Una vez por tipo y zona, aunque haya más; la marca sí sale.
appear("nameplate2", 1412, "Ardilla")
assert(marked("nameplate2") and not notice())
leave("nameplate2")
assert(not marked("nameplate2"))

-- Otra criatura: aviso con el nombre y el logro.
appear("nameplate3", 2098, "Carnero")
local small = notice()
assert(small and small.step == L.NEARBY:format("Carnero") and small.name == A.Text(A.byId[1206]) and small.text == L.TIP_LOVE)

-- Al hacerlo se quita la marca.
NS.Count.Best("love:2098", 1)
mock.pass(2)
assert(not marked("nameplate3") and marked("nameplate1"))
mock.pass(10)
assert(not notice())

-- Menos de un minuto después no avisa; al cumplirse, sí.
local love
for npc, key in pairs(NS.Data.love) do if key ~= NS.Data.love[1412] and key ~= NS.Data.love[2098] then love = love or npc end end
appear("nameplate4", love, "Otra")
assert(marked("nameplate4") and not notice())
local seen
for _ = 1, 70 do mock.pass(1); seen = seen or notice() and notice().step end
assert(seen == L.NEARBY:format("Otra"), tostring(seen))
mock.pass(70)

-- En otra zona vuelve a avisar, pero no en combate: espera a que acabe.
zone, combat = 2, true
appear("nameplate5", 1412, "Ardilla")
assert(not notice())
combat = false
leave("nameplate1"); leave("nameplate3"); leave("nameplate4")
mock.event("PLAYER_REGEN_ENABLED")
mock.pass(1)
assert(notice() and notice().step == L.NEARBY:format("Ardilla"))
mock.pass(120)

-- Muertas, mascotas de jugadores y lo que no cuenta: nada.
zone = 3
leave("nameplate5")
appear("nameplate6", 1412, "Ardilla", { dead = true })
appear("nameplate7", 1412, "Ardilla", { pet = true })
appear("nameplate8", 999999, "Nadie")
assert(not notice() and not marked("nameplate6") and not marked("nameplate7") and not marked("nameplate8"))
for index = 6, 8 do leave("nameplate" .. index) end

-- En una mazmorra, ni aviso ni marca.
instance = "party"
appear("nameplate9", 1412, "Ardilla")
assert(not notice() and not marked("nameplate9"))
leave("nameplate9")
instance = "none"

-- Raro en el minimapa: avisa aunque no tenga placa. Muerto, no.
local rare
for npc, key in pairs(NS.Data.kill) do if NS.Data.rare[key] then rare = rare or npc end end
vignettes.v1 = { objectGUID = guid(rare), name = "Raro", isDead = true }
mock.event("VIGNETTE_MINIMAP_UPDATED", "v1", true)
mock.pass(1)
assert(not notice())
vignettes.v1.isDead = false
mock.event("VIGNETTE_MINIMAP_UPDATED", "v1", true)
mock.pass(1)
assert(notice() and notice().step == L.NEARBY:format("Raro"))
mock.event("VIGNETTE_MINIMAP_UPDATED", "v1", false)
mock.pass(120)

-- Objeto al alcance.
units.softinteract = { guid = guid(180905, "GameObject"), name = "Jarra festiva" }
mock.event("PLAYER_SOFT_INTERACT_CHANGED")
mock.pass(1)
assert(notice() and notice().step == L.NEARBY:format("Jarra festiva") and notice().text == L.TIP_MUG)
units.softinteract = nil
mock.event("PLAYER_SOFT_INTERACT_CHANGED")
mock.pass(120)

-- La casilla quita el aviso y las marcas, y al volver a ponerla salen.
zone = 4
NS.Settings:Set("alerts.nearby", false)
appear("nameplate1", 1412, "Ardilla")
assert(not notice() and not marked("nameplate1"))
NS.Settings:Set("alerts.nearby", true)
mock.pass(1)
assert(notice() and marked("nameplate1"))
mock.clean()
