local _, NS = ...
-- Ruta por las subzonas que faltan de un logro de exploración. El camino lo pone Trailwise si está instalado; sin él no
-- hay botón y lo demás funciona igual.
NS.Route = {}
local Route = NS.Route
local Read, Places, Achievements = NS.Read, NS.Places, NS.Achievements
local OWNER, STEP = "laurels", 2
local CLOSE, PATIENCE = 25, 16 -- a estas yardas y tras estos segundos sin descubrirse, se pasa a la siguiente

local active          -- { entry, list = paradas en orden, tried = { [zona] = true }, since }
local ticker
local listeners = {}

local function navigator()
    local nav = Trailwise
    if type(nav) ~= "table" or not nav.Follow or not nav.Stop or not nav.SetTail then return end
    -- Las versiones sin Guest dejan que su ruta de misiones se lleve la guía.
    if not nav.Guest and nav.Get and nav:Get("route") then return end
    return nav
end
local function changed() for _, fn in ipairs(listeners) do fn() end end
function Route.OnChange(fn) listeners[#listeners + 1] = fn end
function Route.Active(entry) return active ~= nil and (entry == nil or active.entry == entry) end

-- nil: no se ofrece; "go", "stop" o "far" (en otro continente, o aquí no hay posición).
function Route.State(entry)
    if Route.Active(entry) then return "stop" end
    local nav = navigator()
    local missing = nav and Places.Missing(entry)
    if not missing or not missing[1] then return end
    local world, here = missing[1].place[3], Places.Here()
    if world == here then return (not nav.Has or nav:Has(world)) and "go" or nil end
    return here and nav.Get and nav:Get("links") and nav.Has and nav:Has(world) and "go" or "far"
end

---------------------------------------------------------------- orden: la más cercana cada vez, y se deshacen los cruces
local function between(a, b) return Places.Between(a.place[4], a.place[5], b.place[4], b.place[5]) end
function Route.Order(list, north, west)
    local start, left, out = { place = { 0, 0, 0, north, west } }, {}, {}
    for index, stop in ipairs(list) do left[index] = stop end
    local at = start
    while left[1] do
        local best = 1
        for index = 2, #left do if between(at, left[index]) < between(at, left[best]) then best = index end end
        at = table.remove(left, best)
        out[#out + 1] = at
    end
    local better = true
    while better do
        better = false
        for i = 1, #out - 1 do
            for j = i + 1, #out do
                local before, after = out[i - 1] or start, out[j + 1]
                local now = between(before, out[i]) + (after and between(out[j], after) or 0)
                local new = between(before, out[j]) + (after and between(out[i], after) or 0)
                if new < now - 1 then
                    local a, b = i, j
                    while a < b do out[a], out[b] = out[b], out[a] a, b = a + 1, b - 1 end
                    better = true
                end
            end
        end
    end
    return out
end

---------------------------------------------------------------- guía
local function finish(nav)
    active, LaurelsCharDB.route = nil, nil
    if ticker then ticker:Cancel() ticker = nil end
    if nav then
        if nav.owner == OWNER then nav:SetTail() end
        nav:Stop(OWNER)
    end
    changed()
end
function Route.Stop() if active then finish(navigator() or Trailwise) end end

local function guide(nav)
    local stop, tail = active.list[1], {}
    local place = stop.place
    nav:Follow(place[3], place[4], place[5], { owner = OWNER, title = stop.name,
        detail = NS.L.ROUTE_LEFT:format((Achievements.Text(active.entry)), #active.list) })
    if nav.owner ~= OWNER then return end
    for index = 2, math.min(#active.list, 8) do
        local after = active.list[index].place
        if after[3] ~= place[3] then break end
        tail[#tail + 1] = { after[4], after[5] }
    end
    nav:SetTail(tail)
end

-- Lo que queda, sin lo descubierto ni lo que no se dejó descubrir.
local function remaining()
    local left, list = {}, {}
    for _, one in ipairs(Places.Missing(active.entry)) do left[one.place[2]] = one end
    for _, stop in ipairs(active.list) do
        if left[stop.place[2]] and not active.tried[stop.place[2]] then list[#list + 1] = stop end
    end
    return list
end

local function stuck(nav, world, north, west)
    local place = active.list[1].place
    if world ~= place[3] then active.since = nil return false end
    local close = Places.Between(north, west, place[4], place[5]) <= CLOSE
    -- El centro puede no ser accesible: entonces vale el final del camino.
    if not close and nav.Remaining and Places.Between(north, west, place[4], place[5]) <= math.max(place[6], place[7], CLOSE) then
        local yards = nav:Remaining()
        close = type(yards) == "number" and yards <= CLOSE / 2
    end
    if not close then active.since = nil return false end
    active.since = active.since or GetTime()
    return GetTime() - active.since >= PATIENCE
end

local function tick()
    if not Read.ready then return end
    if not active then
        -- Al volver a entrar sigue la que había; en una mazmorra se espera a salir.
        local entry = Achievements.byId[LaurelsCharDB.route]
        if not Places.Here() then return end
        Read.Begin()
        if not entry or not Route.Start(entry) then finish() end
        return
    end
    local nav = navigator()
    if not nav then return finish() end
    if nav.owner ~= OWNER and nav.owner ~= "corpse" then return finish(nav) end
    local world, north, west = Places.Here()
    if not world then return end
    Read.Begin()
    local first = active.list[1]
    if stuck(nav, world, north, west) then active.tried[first.place[2]] = true end
    local list = remaining()
    if not list[1] then return finish(nav) end
    if #list == #active.list then return end
    active.list = list
    if list[1] ~= first then
        active.since = nil
        if list[1].place[3] == world then active.list = Route.Order(list, north, west) end
    end
    guide(nav)
    changed()
end
local function watch() ticker = ticker or C_Timer.NewTicker(STEP, tick) end

function Route.Start(entry)
    if Route.State(entry) ~= "go" then return false end
    local _, north, west = Places.Here()
    active = { entry = entry, list = Route.Order(Places.Missing(entry), north, west), tried = {} }
    LaurelsCharDB.route = entry[1]
    guide(navigator())
    watch()
    changed()
    return true
end
function Route.Toggle(entry)
    if Route.Active(entry) then return Route.Stop() end
    Route.Start(entry)
end

NS.Events:On("PLAYER_ENTERING_WORLD", function() if LaurelsCharDB.route then watch() end end)
