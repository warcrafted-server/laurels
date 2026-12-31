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
Trailwise, MenuUtil = nil, nil
mock.clean()
