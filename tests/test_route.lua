-- Ruta de exploración con Trailwise instalado, con una versión antigua y sin él.
local mock = dofile("tests/wowmock.lua")
LaurelsDB, LaurelsCharDB = nil, nil
Trailwise = nil
mock.clock = 1000
local at, discovered = { -5600, -500, 0, 0 }, {}
mock.client({ UnitLevel = function() return 25 end, geterrorhandler = function() return error end,
    time = function() return math.floor(mock.clock) end,
    UnitPosition = function() if at then return at[1], at[2], at[3], at[4] end end,
    GetAchievementInfo = function(id) return id, "logro", 10, false end,
    GetAchievementNumCriteria = function(id) return id == 627 and 2 or 0 end,
    GetAchievementCriteriaInfo = function(id, index)
        if id ~= 627 then return end
        if index == 1 then return "Kharanos", 43, discovered[1] or false, 1, 1, "", 0, 101 end
        return "Las Cuevas", 43, discovered[2] or false, 1, 1, "", 0, 104
    end,
    C_Map = { GetBestMapForUnit = function() return 1 end, GetAreaInfo = function(id) return "zona" .. id end },
    UnitFactionGroup = function() return "Alliance" end,
})
local NS = mock.loadAddon("Laurels")
local A, P, R = NS.Achievements, NS.Places, NS.Route
mock.event("ADDON_LOADED", "Laurels")
mock.event("PLAYER_LOGIN")
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(5)
local entry
for _, one in ipairs(NS.Data.achievements) do
    if one[9][1][1] == "zone" and one[9][1][2] == 627 and A.Mine(one) then entry = one end
end
assert(entry and #P.Missing(entry) == 2)

-- Sin Trailwise no hay botón, y pulsarlo no haría nada.
assert(R.State(entry) == nil)
R.Toggle(entry)
assert(not R.Active() and not LaurelsCharDB.route)

local options, follows = { route = false, links = false }, {}
local function navigator()
    local nav = {}
    function nav:Get(key) return options[key] end
    function nav:Has() return true end
    function nav:Guest() return self.owner ~= nil and self.owner ~= "route" end
    function nav:Follow(map, north, west, opts)
        self.owner = opts.owner
        follows[#follows + 1] = { map, north, west, title = opts.title, detail = opts.detail }
    end
    function nav:SetTail(list) self.tail = list end
    function nav:Stop(owner) if self.owner == owner then self.owner = nil end end
    function nav:Remaining() return self.left end
    return nav
end
Trailwise = navigator()
Trailwise.Guest, options.route = nil, true
assert(R.State(entry) == nil, "una versión antigua con su ruta encendida se llevaría la guía")
options.route = false
assert(R.State(entry) == "go")
Trailwise = navigator()
options.route = true
assert(R.State(entry) == "go")

-- Orden: la más cercana primero; con más paradas, sin cruces.
local function stop(id, north, west) return { place = { id, id, 0, north, west, 10, 10 }, name = "s" .. id } end
local order = R.Order({ stop(1, 300, 0), stop(2, 100, 0), stop(3, 200, 0) }, 0, 0)
assert(order[1].name == "s2" and order[2].name == "s3" and order[3].name == "s1")
assert(#R.Order({}, 0, 0) == 0)

-- En otro continente o sin posición se explica, y no arranca.
at[4] = 1
assert(R.State(entry) == "far")
R.Toggle(entry)
assert(not R.Active())
at[4] = 0
at = nil
assert(R.State(entry) == "far")
at = { -5600, -500, 0, 0 }

local changes = 0
R.OnChange(function() changes = changes + 1 end)
R.Toggle(entry)
assert(R.State(entry) == "stop" and Trailwise.owner == "laurels" and changes == 1)
assert(LaurelsCharDB.route == entry[1] and #follows == 1 and #Trailwise.tail == 1)
local first = follows[1]
assert(first.detail == NS.L.ROUTE_LEFT:format((A.Text(entry)), 2), first.detail)
mock.pass(10)
assert(#follows == 1, "sin cambios no se vuelve a pedir")

-- Mientras guía a esa zona no hay además aviso de cercanía para el mismo logro.
at = { first[2], first[3], 0, 0 }
local near = P.Near()
assert(not near or near.line.entry ~= entry)

-- Al descubrirla pasa a la otra.
discovered[first.title == "Kharanos" and 1 or 2] = true
mock.pass(3)
assert(#follows == 2 and follows[2].title ~= first.title and #Trailwise.tail == 0)

-- Un sitio que no se deja descubrir no la atasca.
at = { follows[2][2], follows[2][3], 0, 0 }
mock.pass(10)
assert(R.Active(), "da tiempo a que se descubra")
mock.pass(12)
assert(not R.Active() and Trailwise.owner == nil and not LaurelsCharDB.route)

-- El jugador vuelve a su ruta de misiones: la nuestra se retira sin tocarla.
discovered = {}
at = { -5600, -500, 0, 0 }
R.Toggle(entry)
Trailwise.owner, Trailwise.tail = "route", { "suya" }
mock.pass(3)
assert(not R.Active() and Trailwise.owner == "route" and Trailwise.tail[1] == "suya")

-- Pararla a mano, y seguirla al volver a entrar.
R.Toggle(entry)
R.Toggle(entry)
assert(not R.Active() and Trailwise.owner == nil and Trailwise.tail == nil and not LaurelsCharDB.route)
LaurelsCharDB.route = entry[1]
at = nil
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(8)
assert(not R.Active() and LaurelsCharDB.route, "dentro de una mazmorra espera")
at = { -5600, -500, 0, 0 }
mock.pass(3)
assert(R.Active(entry))

-- El botón de la ficha y el del menú.
NS.Host.Open("achievements")
local texts = {}
MenuUtil = { CreateContextMenu = function(_, fill)
    fill(nil, { CreateTitle = function() end, CreateDivider = function() end, CreateButton = function(_, text, fn) texts[text] = fn end })
end }
NS.Menu.Open()
texts[NS.L.ROUTE_STOP]()
assert(not R.Active())
texts = {}
NS.Menu.Open()
assert(not texts[NS.L.ROUTE_STOP])

-- Un solo punto: va a esa zona, sin las demás, y termina al descubrirla.
local missing = P.Missing(entry)
local far = missing[2]
assert(R.CanPoint(far) and R.Point(entry, far) and R.State(entry) == "stop" and R.Points(entry, far) and not R.Points(entry, missing[1]))
local last = follows[#follows]
assert(last.title == far.name and last[2] == far.place[4] and last.detail == (A.Text(entry)) and #Trailwise.tail == 0)
assert(R.Covers(entry, far.place[2]) and not R.Covers(entry, missing[1].place[2]))
assert(LaurelsCharDB.routeStop == far.place[2])
R.Point(entry, far)
assert(not R.Active(), "volver a pulsarlo lo quita")
R.Point(entry, missing[1])
R.Point(entry, far)
assert(R.Points(entry, far) and Trailwise.owner == "laurels", "otro punto sustituye al anterior")
discovered[far.row == NS.Read.Zone(627).rows[1] and 1 or 2] = true
mock.pass(3)
assert(not R.Active() and Trailwise.owner == nil and not LaurelsCharDB.routeStop)
discovered = {}
NS.Read.Begin()

-- La entrada de una mazmorra: se quita al llegar.
local dungeon = A.byId[628]
assert(R.State(dungeon) == "door")
R.Toggle(dungeon)
assert(R.State(dungeon) == "stop" and follows[#follows][2] == P.Door(dungeon).place[4])
at = { follows[#follows][2] + 10, follows[#follows][3], 0, 0 }
mock.pass(3)
assert(not R.Active() and Trailwise.owner == nil)
at = { -5600, -500, 0, 0 }

-- Con un Trailwise que admite paradas, cada punto es una suya: puede haber varias y no se le quita la guía a nadie.
local stops, uids, reached = {}, 0, {}
function Trailwise:AddStop(map, north, west, opts)
    uids = uids + 1
    stops[uids] = { map = map, north = north, west = west, opts = opts }
    return uids
end
function Trailwise:HasStop(uid) return stops[uid] ~= nil, stops[uid] ~= nil and stops[uid].guided end
function Trailwise:RemoveStop(uid, arrived) stops[uid], reached[uid] = nil, arrived or false end
local function count() local n = 0 for _ in pairs(stops) do n = n + 1 end return n end
missing = P.Missing(entry)
local near
near, far = missing[1], missing[2]
Trailwise.owner = "route"
assert(R.Point(entry, near) and R.Point(entry, far) and R.Point(dungeon, P.Door(dungeon)) and count() == 3)
assert(Trailwise.owner == "route" and not LaurelsCharDB.route)
assert(stops[1].opts.title == near.name and stops[1].opts.detail == (A.Text(entry)) and stops[1].opts.icon == (entry[5] or 134400)
    and stops[1].opts.from == "Laurels" and stops[1].north == near.place[4])
assert(R.Points(entry, near) and R.Points(entry, far) and R.Active(entry) and R.Covers(entry, far.place[2]))
assert(R.State(entry) == "go" and R.State(dungeon) == "stop", "con puntos sueltos, la ficha sigue ofreciendo la ruta entera")
mock.pass(3)
assert(count() == 3)
-- Quitarla en Trailwise la quita aquí, y pulsarla otra vez la quita allí.
stops[1] = nil
mock.pass(3)
assert(not R.Points(entry, near) and R.Points(entry, far))
R.Toggle(dungeon)
assert(count() == 1 and R.State(dungeon) == "door" and reached[3] == false)
-- La mazmorra, al llegar.
R.Toggle(dungeon)
at = { P.Door(dungeon).place[4] + 10, P.Door(dungeon).place[5], 0, 0 }
mock.pass(3)
assert(reached[4] == true and count() == 1)
-- Allí sin que se descubra, se da por vista pasado un rato.
at = { far.place[4] + 5, far.place[5], 0, 0 }
mock.pass(10)
assert(count() == 1)
mock.pass(12)
assert(count() == 0 and reached[2] == true and not R.Active() and not next(LaurelsCharDB.marks))
at = { -5600, -500, 0, 0 }
-- Descubierta.
R.Point(entry, near)
discovered[near.name == NS.Read.Zone(627).rows[1].label and 1 or 2] = true
mock.pass(3)
assert(count() == 0 and not R.Active())
discovered = {}
NS.Read.Begin()
-- La ruta entera sustituye a los puntos de su logro, y un punto nuevo la termina.
R.Point(entry, far)
R.Toggle(entry)
assert(count() == 0 and Trailwise.owner == "laurels" and R.State(entry) == "stop" and Trailwise.tail[1].title)
R.Point(entry, far)
assert(count() == 1 and Trailwise.owner == nil and R.State(entry) == "go")
R.Stop()
assert(count() == 0 and not R.Active())
-- Lo guardado vuelve al entrar, también el punto de una versión anterior; lo que ya no falta se olvida.
LaurelsCharDB.marks = { [entry[1] .. "|" .. near.place[2]] = true, [entry[1] .. "|999999"] = true,
    [dungeon[1] .. "|" .. P.Door(dungeon).place[2]] = true }
LaurelsCharDB.route, LaurelsCharDB.routeStop = entry[1], far.place[2]
mock.event("PLAYER_ENTERING_WORLD")
mock.pass(5)
assert(count() == 3 and R.Points(entry, near) and R.Points(entry, far) and R.State(dungeon) == "stop" and not LaurelsCharDB.route)
assert(not LaurelsCharDB.marks[entry[1] .. "|999999"])
R.Stop()
assert(count() == 0 and not next(LaurelsCharDB.marks))

-- Sin Trailwise se usa la marca del mapa del juego, y solo se quita si sigue siendo la nuestra.
Trailwise = nil
assert(not R.CanPoint(far) and R.State(dungeon) == nil and not R.Point(entry, far), "un cliente sin marca no lo ofrece")
local pin, tracked
function CreateVector2D(x, y) return { x = x, y = y } end
UiMapPoint = { CreateFromCoordinates = function(map, x, y) return { uiMapID = map, position = { x = x, y = y } } end }
C_Map.GetMapPosFromWorldPos = function(_, where) return 1426, { x = where.x / 20000 + 0.5, y = where.y / 20000 + 0.5 } end
C_Map.CanSetUserWaypointOnMap = function() return true end
C_Map.SetUserWaypoint = function(point) pin = point end
C_Map.GetUserWaypoint = function() return pin end
C_Map.ClearUserWaypoint = function() pin = nil end
C_SuperTrack = { SetSuperTrackedUserWaypoint = function(on) tracked = on end }
assert(R.State(entry) == nil and R.State(dungeon) == "door", "la ruta entera sigue siendo de Trailwise")
far = P.Missing(entry)[2]
assert(R.Point(entry, far) and pin and pin.uiMapID == 1426 and tracked)
mock.pass(3)
assert(R.Points(entry, far))
R.Point(entry, far)
assert(not pin and not R.Active())
R.Point(entry, far)
pin = UiMapPoint.CreateFromCoordinates(1, 0.2, 0.2)
mock.pass(3)
assert(not R.Active() and pin.uiMapID == 1, "la marca que pone el jugador no se toca")
R.Point(entry, far)
discovered = { true, true }
mock.pass(3)
assert(not R.Active() and not pin)
discovered = {}
NS.Read.Begin()

-- En la página: cada zona que falta se pulsa.
local lines = NS.AchievementsPage and NS.AchievementsPage.Details(entry) or {}
assert(#lines == 2 and lines[1].stop and lines[2].stop)
NS.Host.Open("achievements")
NS.AchievementsPage.Open(entry[1])
local function lineAt(name)
    for _, frame in ipairs(mock.frames) do if frame.Pin and frame.shown and frame.full == name then return frame end end
end
local line = assert(lineAt(far.name), "la zona que falta está en la ficha abierta")
assert(line.stop and line.Pin.shown and not line.Dot.shown and not line.guiding)
line:RunScript("OnEnter")
assert(GameTooltip.lines[2] == NS.L.LINE_MARK)
line:RunScript("OnClick")
line = lineAt(far.name)
assert(R.Active(entry) and pin and line.guiding)
line:RunScript("OnClick")
assert(not R.Active() and not pin and not lineAt(far.name).guiding)
C_SuperTrack, CreateVector2D, UiMapPoint = nil, nil, nil
Trailwise, MenuUtil = nil, nil
mock.clean()
