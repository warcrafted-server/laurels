local _, NS = ...
-- Guía hasta lo que falta de un logro: todas las subzonas seguidas, o un solo punto (una subzona, un raro o la entrada
-- de una mazmorra). El camino lo pone Trailwise si está instalado; sin él, un solo punto se marca en el mapa del juego.
-- Los puntos sueltos son paradas de Trailwise (`marks`): puede haber varios y conviven con su ruta de misiones. La ruta
-- entera de un logro, y los puntos con un Trailwise que no admite paradas, van de invitados (`active`), de uno en uno.
NS.Route = {}
local Route = NS.Route
local Read, Places, Achievements, Rares = NS.Read, NS.Places, NS.Achievements, NS.Rares
local OWNER, STEP = "laurels", 2
local CLOSE, PATIENCE = 25, 16 -- a estas yardas y tras estos segundos sin descubrirse, se pasa a la siguiente

-- { entry, list = paradas en orden, tried = { [zona] = true }, since, one = zona o entrada si es un solo punto,
--   mark = { mapa, x, y } si va con la marca del juego }
local active
local marks = {} -- ["logro|zona"] = { entry, stop, uid, since }; en LaurelsCharDB.marks quedan las claves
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
local function guiding(entry) return active ~= nil and (entry == nil or active.entry == entry) end
local function keyOf(entry, area) return entry[1] .. "|" .. area end
local function markOf(entry, doors)
    for _, mark in pairs(marks) do
        if (entry == nil or mark.entry == entry) and (not doors or mark.stop.door) then return mark end
    end
end
function Route.Active(entry) return guiding(entry) or markOf(entry) ~= nil end
function Route.Covers(entry, area)
    return marks[keyOf(entry, area)] ~= nil or guiding(entry) and (active.one == nil or active.one == area)
end
function Route.Points(entry, stop)
    return marks[keyOf(entry, stop.place[2])] ~= nil or guiding(entry) and active.one == stop.place[2]
end

---------------------------------------------------------------- un solo punto
local function reachable(world)
    local nav, here = navigator(), Places.Here()
    if not nav or not here or (nav.Has and not nav:Has(world)) then return end
    return (here == world or nav.Get and nav:Get("links")) and nav or nil
end
local function onMap(place)
    if not (CreateVector2D and UiMapPoint) then return end
    local map, at = Read.Call(Read.Api("C_Map", "GetMapPosFromWorldPos"), place[3], CreateVector2D(place[4], place[5]))
    if not map or not at or not Read.Call(Read.Api("C_Map", "CanSetUserWaypointOnMap"), map) then return end
    return { map, at.x, at.y }
end
-- La marca del juego es una sola: solo se quita si sigue siendo la nuestra.
local function ours(mark)
    local now = Read.Call(Read.Api("C_Map", "GetUserWaypoint"))
    return now and now.uiMapID == mark[1] and math.abs(now.position.x - mark[2]) < 0.001
        and math.abs(now.position.y - mark[3]) < 0.001
end
function Route.CanPoint(stop) return (reachable(stop.place[3]) or onMap(stop.place)) and true or false end

-- nil: no se ofrece; "go", "stop", "far" (en otro continente, o aquí no hay posición) o "door" (entrada de mazmorra).
function Route.State(entry)
    if guiding(entry) or markOf(entry, true) then return "stop" end
    local door = Places.Door(entry)
    if door then return Route.CanPoint(door) and "door" or nil end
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
local function rest()
    if active or LaurelsCharDB.route or next(LaurelsCharDB.marks or {}) or not ticker then return end
    ticker:Cancel()
    ticker = nil
end
local function finish(nav)
    local mark = active and active.mark
    active, LaurelsCharDB.route, LaurelsCharDB.routeStop = nil, nil, nil
    if mark and ours(mark) then C_Map.ClearUserWaypoint() end
    rest()
    if nav and not mark then
        if nav.owner == OWNER then nav:SetTail() end
        nav:Stop(OWNER)
    end
    changed()
end
local function halt() if active then finish(navigator() or Trailwise) end end
local function stops()
    local nav = navigator()
    return nav and nav.AddStop and nav.HasStop and nav.RemoveStop and nav or nil
end
local function unmark(nav, key, reached)
    local mark = marks[key]
    marks[key], LaurelsCharDB.marks[key] = nil, nil
    if mark and nav then nav:RemoveStop(mark.uid, reached) end
end
local function clear(entry)
    local nav, any = stops(), false
    for key, mark in pairs(marks) do
        if entry == nil or mark.entry == entry then any = true unmark(nav, key) end
    end
    if any then rest() changed() end
end
function Route.Stop() halt() clear() end
local function addMark(nav, entry, stop)
    local place = stop.place
    local uid = nav:AddStop(place[3], place[4], place[5],
        { from = "Laurels", title = stop.name, detail = (Achievements.Text(entry)), icon = entry[5] or 134400 })
    if not uid then return false end
    local key = keyOf(entry, place[2])
    LaurelsCharDB.marks = LaurelsCharDB.marks or {}
    marks[key], LaurelsCharDB.marks[key] = { entry = entry, stop = stop, uid = uid }, true
    return true
end

local function guide(nav)
    local stop, tail = active.list[1], {}
    local place = stop.place
    nav:Follow(place[3], place[4], place[5], { owner = OWNER, title = stop.name,
        detail = active.one and (Achievements.Text(active.entry))
            or NS.L.ROUTE_LEFT:format((Achievements.Text(active.entry)), #active.list) })
    if nav.owner ~= OWNER then return end
    for index = 2, math.min(#active.list, 8) do
        local after = active.list[index].place
        if after[3] ~= place[3] then break end
        tail[#tail + 1] = { after[4], after[5], title = active.list[index].name }
    end
    nav:SetTail(tail)
end

-- Lo que queda, sin lo descubierto ni lo que no se dejó descubrir.
local function remaining()
    local left, list = {}, {}
    if active.list[1].rare then return Rares.Stop(active.entry, active.one) and not active.reached and active.list or list end
    if active.list[1].door then return Places.Door(active.entry) and not active.reached and active.list or list end
    for _, one in ipairs(Places.Missing(active.entry)) do left[one.place[2]] = one end
    for _, stop in ipairs(active.list) do
        if left[stop.place[2]] and not active.tried[stop.place[2]] then list[#list + 1] = stop end
    end
    return list
end

-- `one` guarda desde cuándo se está allí; sin `nav`, no se va hacia ese sitio y el final del camino no cuenta.
local function stuck(one, place, nav, world, north, west)
    if world ~= place[3] then one.since = nil return false end
    local close = Places.Between(north, west, place[4], place[5]) <= CLOSE
    -- El centro puede no ser accesible: entonces vale el final del camino.
    if not close and nav and nav.Remaining and Places.Between(north, west, place[4], place[5]) <= math.max(place[6], place[7], CLOSE) then
        local yards = nav:Remaining()
        close = type(yards) == "number" and yards <= CLOSE / 2
    end
    if not close then one.since = nil return false end
    one.since = one.since or GetTime()
    return GetTime() - one.since >= PATIENCE
end

---------------------------------------------------------------- puntos sueltos
local function find(entry, area)
    if type(area) == "string" then return Rares.Stop(entry, area) or Places.Door(entry, area) end
    for _, stop in ipairs(Places.Missing(entry)) do if stop.place[2] == area then return stop end end
end
local function tend(world, north, west)
    local nav, any, moved = stops(), false, {}
    if not nav then return end
    for key in pairs(LaurelsCharDB.marks) do
        local id, area = key:match("^(%d+)|(.+)$")
        local entry, one = Achievements.byId[tonumber(id)], marks[key]
        local stop = entry and find(entry, tonumber(area) or area)
        if not one then
            -- Al volver a entrar se ponen otra vez las que había.
            if not stop then unmark(nav, key) elseif addMark(nav, entry, stop) then any = true end
        else
            local there, guided = nav:HasStop(one.uid)
            local place = one.stop.place
            if not there then
                unmark(nil, key)
                any = true
            elseif not stop or one.stop.door and world == place[3] and Places.Between(north, west, place[4], place[5]) <= CLOSE
                or not one.stop.door and stuck(one, place, guided and nav or nil, world, north, west)
                and not (one.stop.rare and Rares.Around(place)) then
                if stop and stop.rare then
                    -- Aquí no está: se prueba en el siguiente sitio donde se le ha visto.
                    Rares.Visited(place)
                    moved[#moved + 1] = { entry, Rares.Stop(entry, area, true) }
                end
                unmark(nav, key, true)
                any = true
            end
        end
    end
    for _, one in ipairs(moved) do if one[2] then addMark(nav, one[1], one[2]) end end
    if any then rest() changed() end
end

local function tick()
    if not Read.ready then return end
    local world, north, west = Places.Here()
    if world then Read.Begin() end
    if not active and LaurelsCharDB.route then
        -- Al volver a entrar sigue la que había; en una mazmorra se espera a salir.
        if not world then return end
        local entry, area = Achievements.byId[LaurelsCharDB.route], LaurelsCharDB.routeStop
        LaurelsCharDB.route, LaurelsCharDB.routeStop = nil, nil
        if entry then Route.Resume(entry, area) end
        return rest()
    end
    if world and next(LaurelsCharDB.marks or {}) then tend(world, north, west) end
    if not active then return end
    local nav = not active.mark and navigator() or nil
    if active.mark then
        if not ours(active.mark) then return finish() end
    elseif not nav then return finish()
    elseif nav.owner ~= OWNER and nav.owner ~= "corpse" then return finish(nav) end
    if not world then return end
    local first = active.list[1]
    if first.door then
        active.reached = world == first.place[3] and Places.Between(north, west, first.place[4], first.place[5]) <= CLOSE
    elseif first.rare then
        active.reached = stuck(active, first.place, nav, world, north, west) and not Rares.Around(first.place)
        if active.reached then Rares.Visited(first.place) end
    elseif not active.mark and stuck(active, first.place, nav, world, north, west) then active.tried[first.place[2]] = true end
    local list = remaining()
    if not list[1] then
        local entry, after = active.entry, first.rare and active.reached and Rares.Stop(active.entry, active.one, true)
        finish(nav)
        if after then Route.Point(entry, after) end
        return
    end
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
    halt()
    if Route.State(entry) ~= "go" then return false end
    clear(entry)
    local _, north, west = Places.Here()
    active = { entry = entry, list = Route.Order(Places.Missing(entry), north, west), tried = {} }
    LaurelsCharDB.route = entry[1]
    guide(navigator())
    watch()
    changed()
    return true
end
-- Un solo punto: { place, name }. Pulsarlo otra vez lo quita.
function Route.Point(entry, stop)
    local again, key = Route.Points(entry, stop), keyOf(entry, stop.place[2])
    halt()
    if marks[key] then
        unmark(stops(), key)
        rest()
        changed()
    end
    if again then return false end
    local nav = reachable(stop.place[3])
    if nav and stops() and addMark(nav, entry, stop) then
        watch()
        changed()
        return true
    end
    local pin = not nav and onMap(stop.place) or nil
    if not nav and not pin then return false end
    active = { entry = entry, list = { stop }, tried = {}, one = stop.place[2], mark = pin }
    LaurelsCharDB.route, LaurelsCharDB.routeStop = entry[1], active.one
    if nav then
        guide(nav)
    else
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(pin[1], pin[2], pin[3]))
        Read.Call(Read.Api("C_SuperTrack", "SetSuperTrackedUserWaypoint"), true)
    end
    watch()
    changed()
    return true
end
function Route.Resume(entry, key)
    if not key then return Route.Start(entry) end
    local stop = Places.Door(entry) or find(entry, key)
    return stop ~= nil and (Route.Points(entry, stop) or Route.Point(entry, stop))
end
function Route.Toggle(entry)
    if guiding(entry) then return halt() end
    if markOf(entry, true) then return clear(entry) end
    local door = Places.Door(entry)
    if door then return Route.Point(entry, door) end
    Route.Start(entry)
end

NS.Events:On("PLAYER_ENTERING_WORLD", function() if LaurelsCharDB.route or next(LaurelsCharDB.marks or {}) then watch() end end)
