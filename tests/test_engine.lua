local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
local level, stats, said = 25, { [98] = "60" }, {}
mock.clock = 1000
mock.client({
    UnitLevel = function() return level end,
    GetStatistic = function(id, index)
        if index then return nil, nil, ({ [21] = { 98, 593, 347 }, [22] = { 60 } })[id][index] end
        return stats[id] or "--"
    end,
    GetStatisticsCategoryList = function() return { 22, 21 } end,
    GetCategoryInfo = function(id) return id == 21 and "Misiones" or "Muertes", -1 end,
    GetCategoryNumAchievements = function(id) return id == 21 and 3 or 1 end,
    GetAchievementInfo = function(id) return id, ({ [98] = "Misiones completadas", [60] = "Muertes totales", [347] = "Comida ingerida", [593] = "Interna" })[id] end,
    GetAchievementNumCriteria = function() return 0 end,
    GetAchievementCriteriaInfo = function() return nil, nil, nil, 0 end,
})
local NS = mock.loadAddon("Laurels")
NS.Say = function(text) said[#said + 1] = text end
local A, Count, Rules = NS.Achievements, NS.Count, NS.Rules
local toasts = {}
A.OnEarned(function(entry) toasts[#toasts + 1] = entry[1] end)

-- Cada logro tiene categoría, textos y requisitos que el motor sabe comprobar.
local categories, seen = {}, {}
for _, category in ipairs(NS.Data.categories) do categories[category[1]] = true end
for _, category in ipairs(NS.Data.categories) do assert(not category[2] or categories[category[2]], category[1]) end
for _, entry in ipairs(NS.Data.achievements) do
    local id = entry[1]
    assert(not seen[id] and categories[entry[2]], id)
    seen[id] = true
    assert(#entry[7][1] > 0 and #entry[7][2] > 0 and #entry[8][1] > 0 and #entry[8][2] > 0, id)
    assert(#entry[9] > 0, id)
    for _, rule in ipairs(entry[9]) do
        assert(Rules.Checks[rule[1]], id .. " " .. tostring(rule[1]))
        assert(rule[1] ~= "ach" or A.byId[rule[2]], id)
    end
    assert(not entry[6] or A.byId[entry[6]], id)
end
assert(#NS.Data.achievements == 369)

-- La primera vez: lo ya cumplido se reconoce callado, sin fecha y con un solo mensaje.
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")
assert(not NS.Read.ready)
mock.pass(4)
assert(NS.Read.ready)
mock.pass(10)
assert(A.EarnedAt(6) == 0 and A.EarnedAt(7) == 0 and A.EarnedAt(8) == nil)
assert(A.EarnedAt(503) == 0 and A.EarnedAt(504) == nil)
assert(#toasts == 0 and #said == 0 and not LaurelsCharDB.settled)
mock.pass(20)
assert(LaurelsCharDB.settled and #toasts == 0 and #said == 1, #said)

-- Después: con fecha y aviso, una sola vez.
level = 30
mock.event("PLAYER_LEVEL_UP", 30)
mock.pass(3)
assert(A.EarnedAt(8) == 1000 and #toasts == 1 and toasts[1] == 8)
mock.event("PLAYER_LEVEL_UP", 30)
mock.pass(3)
assert(#toasts == 1)

-- Un logro que llega con una versión nueva y ya se cumplía tampoco avisa.
LaurelsCharDB.earned[8], LaurelsCharDB.known[8] = nil, nil
A.Mark("level")
mock.pass(3)
assert(A.EarnedAt(8) == 0 and #toasts == 1 and #said == 2)

-- Totales y progreso.
local earned, total, points, all = A.Totals()
assert(earned >= 4 and total > earned and all > points and points >= 40)
local someEarned, some = A.Totals("character")
assert(someEarned >= 3 and some < total)
local rows, done, need, met = A.Progress(A.byId[504])
assert(rows[1].have == 60 and rows[1].need == 100 and not met and done <= need)
assert(#A.Recent(2) == 2)

-- Contadores.
Count.Add("prueba") Count.Add("prueba", 4)
assert(Count.Get("prueba") == 5)
Count.Best("prueba:mejor", 7) Count.Best("prueba:mejor", 3)
assert(Count.Get("prueba:mejor") == 7)
Count.Distinct("food", 1) Count.Distinct("food", 1) Count.Distinct("food", 2)
assert(Count.Get("distinct:food") == 2)

-- Últimos progresos: lo que ya se llevaba no sale; cada paso nuevo, una vez, arriba y con su nombre.
local steps = {}
A.OnStep(function(entry, line, label) steps[#steps + 1] = { entry[1], label, line.have } end)
assert(LaurelsCharDB.stepsReady)
mock.client({ C_Item = { GetItemNameByID = function(id) return ({ [77] = "Jarra festiva" })[id] end } })
Count.Distinct("drink", 77)
mock.pass(3)
local top = A.Steps(5)[1]
assert(top.id == 1833 and top.have == 1 and top.need == 25 and top.at == 1000)
assert(A.StepLabel(top) == "Jarra festiva" and #steps >= 1 and steps[#steps][2] == "Jarra festiva")
local before = #A.Steps(30)
local told = #steps
Count.Distinct("drink", 77)
A.Mark("count")
mock.pass(3)
assert(#A.Steps(30) == before and #steps == told)
-- Un nombre que el cliente aún no tiene no rompe nada: sale el logro solo.
Count.Distinct("drink", 78)
mock.pass(3)
assert(A.Steps(1)[1].have == 2 and A.StepLabel(A.Steps(1)[1]) == nil and #A.Steps(30) == before and #steps == told)
-- Una lista de requisitos: el paso es el requisito; de lo guardado no se baja.
local many
for _, entry in ipairs(NS.Data.achievements) do
    if #entry[9] > 2 and entry[9][1][1] == "count" and entry[9][1][3] == 1 and not A.Previous(entry) and A.Mine(entry) and not A.EarnedAt(entry[1]) and A.Label(entry[9][1]) ~= "" then many = entry break end
end
Count.Add(many[9][1][2])
mock.pass(3)
local found
for _, line in ipairs(A.Steps(30)) do if line.id == many[1] then found = line end end
assert(found and found.have == 1 and A.StepLabel(found) == A.Label(many[9][1]))
LaurelsCharDB.counters[many[9][1][2]] = nil
A.Mark("count")
mock.pass(3)
Count.Add(many[9][1][2])
mock.pass(3)
assert(A.Steps(1)[1] == found or A.Steps(1)[1].id ~= many[1], "no se repite")
told = #steps

-- Un contador que llega a su meta da el logro.
for _ = 1, 5 do Count.Add("dungeonquest") end
mock.pass(3)
assert(A.EarnedAt(4956) == 1000)

-- Jefes: solo los derrotados.
mock.event("ENCOUNTER_END", 1096, "Jefe", 1, 5, 0)
assert(Count.Get("boss:1096") == 0)
mock.event("ENCOUNTER_END", 1096, "Jefe", 1, 5, 1)
assert(Count.Get("boss:1096") == 1)

-- Tiradas: por necesidad, un 100 y de calidad superior.
local quality = 2
mock.client({ C_Item = { GetItemInfo = function() return "x", nil, quality end } })
mock.event("LOOT_ITEM_ROLL_WON", "item:1", 1, 1, 100)
assert(Count.Get("roll:need") == 0)
quality = 3
mock.event("LOOT_ITEM_ROLL_WON", "item:1", 1, 1, 99)
assert(Count.Get("roll:need") == 0)
mock.event("LOOT_ITEM_ROLL_WON", "item:1", 1, 1, 100)
assert(Count.Get("roll:need") == 1 and Count.Get("roll:greed") == 0)

-- Altura de caída: más tiempo, más altura; saltar resta.
assert(NS.World.FallHeight(3) > NS.World.FallHeight(2))
assert(NS.World.FallHeight(2, true) < NS.World.FallHeight(2))
assert(math.abs(NS.World.FallHeight(1) - 9.645) < 0.01)
assert(NS.World.NpcID("Creature-0-1-2-3-11949-00AB") == 11949)
assert(NS.World.NpcID("Player-1-00AB") == nil)

-- Estadísticas: orden, ocultas, vacías y las que cuenta el addon.
local S = NS.Statistics
local list = S.Categories()
assert(#list == 2)
local quests
for _, category in ipairs(list) do if category.id == 21 then quests = category end end
assert(#quests.rows == 2, "la 593 es interna")
assert(S.Value(98) == "60" and S.Value(60) == "--" and S.Value(347) == "--")
Count.Add("food", 3)
assert(S.Value(347) == "3")
assert(#S.Search("ingerida") == 1 and #S.Search("ingerida")[1].rows == 1)
assert(#S.Search("no existe") == 0)

assert(NS.Data.hiddenStatistics[753], "la media diaria llega como total")

-- Criaturas raras: cada una suma siempre a lo suyo y una sola vez a la serie.
local function rare(npc, n) mock.event("PARTY_KILL", "Player-1-00AB", ("Creature-0-1-2-3-%d-%04d"):format(npc, n)) end
rare(5865, 1)
rare(5865, 2)
assert(Count.Get("kill:5865") == 2 and Count.Get("distinct:rares") == 1)
rare(3398, 3)
rare(1412, 4)
assert(Count.Get("distinct:rares") == 2 and Count.Get("kill:1412") == 1)
for key in pairs(NS.Data.rare) do rare(key, 5) end
mock.pass(3)
assert(A.EarnedAt(900001) and A.EarnedAt(900005) and A.EarnedAt(910017))
-- Al conseguirlo deja de ser un progreso.
assert(LaurelsCharDB.steps[900001] == nil)
for _, line in ipairs(LaurelsCharDB.log) do assert(not A.EarnedAt(line.id)) end

-- Las alimañas que faltaban en la lista oficial.
assert(NS.Data.love[2914] == 2914 and NS.Data.love[1412] == 1412)

-- Varita de Halloween: se reconoce por el disfraz que deja, una sola vez.
mock.client({ C_UnitAuras = { GetPlayerAuraBySpellID = function(id) return id == 24709 and {} or nil end } })
mock.event("UNIT_AURA", "player")
mock.event("UNIT_AURA", "player")
assert(Count.Get("use:20397") == 1 and Count.Get("use:20398") == 0)

-- El oro viene en cobre; si llega como texto con monedas no se adivina.
stats[328] = "1234567"
assert(NS.Read.Stat(328) == 1234567)
stats[328] = "123|TInterface:0|t"
assert(NS.Read.Stat(328) == 0)

-- Al salir el cliente da ceros: ya no se lee.
mock.event("PLAYER_LEAVING_WORLD")
assert(not NS.Read.ready)
mock.clean()
