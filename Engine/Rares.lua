local _, NS = ...
-- Dónde aparecen los raros de un logro: los sitios conocidos (Data/Rares.lua) y los que este jugador va viendo.
-- Un raro ronda y tarda en salir: si no está en un sitio, se pasa al siguiente conocido.
NS.Rares = {}
local Rares = NS.Rares
local Read, Rules, World, Achievements, Places = NS.Read, NS.Rules, NS.World, NS.Achievements, NS.Places
local safe, call, api = Read.Safe, Read.Call, Read.Api
local KEEP, APART = 6, 60 -- sitios propios por raro, y yardas a partir de las que es otro sitio

local visited = {} -- ["mundo:norte:oeste"] = true: allí no estaba, en esta sesión
local lately = {} -- [clave] = cuándo se vio por última vez
local listeners = {}
function Rares.OnChange(fn) listeners[#listeners + 1] = fn end

local function keyOf(npc)
    local key = NS.Data.kill[npc]
    return key and NS.Data.rare[key] and key or nil
end
local group -- [clave del logro] = { criaturas que valen }
local function members(key)
    if not group then
        group = {}
        for npc, one in pairs(NS.Data.kill) do
            group[one] = group[one] or {}
            table.insert(group[one], npc)
        end
    end
    return group[key] or {}
end
local function ruleKey(rule)
    local key = rule[1] == "count" and tonumber((tostring(rule[2]):match("^kill:(%d+)$")))
    return key and NS.Data.rare[key] and key or nil
end
function Rares.Is(rule) return ruleKey(rule) ~= nil end

---------------------------------------------------------------- lo que se ve jugando
local function note(npc, world, north, west)
    LaurelsDB.rares = LaurelsDB.rares or {}
    local list, known = LaurelsDB.rares[npc] or {}, false
    for _, place in ipairs(list) do
        if place[1] == world and Places.Between(north, west, place[2], place[3]) < APART then known = true end
    end
    if known then return end
    -- Lo último visto, primero.
    table.insert(list, 1, { world, math.floor(north + 0.5), math.floor(west + 0.5) })
    list[KEEP + 1] = nil
    LaurelsDB.rares[npc] = list
    for _, fn in ipairs(listeners) do fn() end
end
local function seen(guid, vignette)
    local npc, kind = World.NpcID(guid)
    if (kind ~= "Creature" and kind ~= "Vehicle") or not keyOf(npc) or World.Instance() ~= "none" then return end
    lately[keyOf(npc)] = GetTime()
    -- El aviso del minimapa da el sitio exacto; una placa o un objetivo, solo que está cerca.
    if vignette then
        local map = safe(call(api("C_Map", "GetBestMapForUnit"), "player"))
        local at = map and call(api("C_VignetteInfo", "GetVignettePosition"), vignette, map)
        local world, where
        if at then world, where = call(api("C_Map", "GetWorldPosFromMapPos"), map, at) end
        world = safe(world)
        local north, west = where and safe(where.x), where and safe(where.y)
        if world and north and west then note(npc, world, north, west) end
        return
    end
    local world, north, west = Places.Here()
    if world then note(npc, world, north, west) end
end
NS.Events:On("NAME_PLATE_UNIT_ADDED", function(_, unit) seen(call(UnitGUID, unit)) end)
NS.Events:On("PLAYER_TARGET_CHANGED", function() seen(call(UnitGUID, "target")) end)
NS.Events:On("VIGNETTE_MINIMAP_UPDATED", function(_, guid, shown)
    guid = safe(guid)
    local info = type(guid) == "string" and safe(shown) and call(api("C_VignetteInfo", "GetVignetteInfo"), guid)
    if type(info) == "table" then seen(info.objectGUID, guid) end
end)

---------------------------------------------------------------- a dónde ir
local function spot(place) return place[1] .. ":" .. place[2] .. ":" .. place[3] end
-- Si se le acaba de ver, o se pelea con él, está allí: no hay que buscarlo en otro sitio.
function Rares.Around(place)
    local key = tonumber(place[2]:match("%d+"))
    local npc = World.NpcID(call(UnitGUID, "target"))
    return npc ~= nil and keyOf(npc) == key or lately[key] ~= nil and GetTime() - lately[key] < 60
end
function Rares.Visited(place) visited[place[3] .. ":" .. place[4] .. ":" .. place[5]] = true end
local function nearest(key, fresh)
    local world, north, west = Places.Here()
    local best, least
    local function weigh(list)
        for _, place in ipairs(list or {}) do
            local yards = place[1] == world and Places.Between(north, west, place[2], place[3]) or 1e6
            if visited[spot(place)] then yards = yards + 1e7 end
            if (not fresh or yards < 1e7) and (not best or yards < least) then best, least = place, yards end
        end
    end
    for _, npc in ipairs(members(key)) do
        weigh(LaurelsDB.rares and LaurelsDB.rares[npc])
        weigh((NS.Data.rares or {})[npc])
    end
    return best
end
-- Parada para un raro que falta: el sitio conocido más cercano, dejando para el final aquellos donde no estaba.
-- Con `fresh`, solo los que no se han mirado. `key` es "rare:<criatura>" o el requisito del logro.
function Rares.Stop(entry, key, fresh)
    if not Achievements.Mine(entry) or Achievements.EarnedAt(entry[1]) then return end
    local wanted = type(key) == "table" and ruleKey(key) or type(key) == "string" and tonumber((key:match("^rare:(%d+)$")))
    if not wanted then return end
    for _, rule in ipairs(entry[9]) do
        if ruleKey(rule) == wanted then
            local _, _, met = Rules.Check(rule[1], rule[2], rule[3])
            local place = not met and nearest(wanted, fresh)
            return place and { place = { 0, "rare:" .. wanted, place[1], place[2], place[3], 0, 0 }, rare = true,
                name = Achievements.Label(rule) } or nil
        end
    end
end
