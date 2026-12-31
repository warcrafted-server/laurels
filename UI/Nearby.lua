local _, NS = ...
-- Cuando algo que falta para un logro está cerca, un aviso pequeño y una marca encima.
-- El juego no da la posición de las criaturas: «cerca» es lo que él mismo enseña, sea con placa
-- de nombre, como raro en el minimapa o como objeto al alcance. De los lugares fijos (subzonas,
-- entradas de mazmorra y ciudades) sí se sabe dónde están: se mira cada poco (Engine/Places.lua).
local Read, World, Parts, Alert, Tooltip, Places = NS.Read, NS.World, NS.Parts, NS.Alert, NS.Tooltip, NS.Places
local safe, call, api = Read.Safe, Read.Call, Read.Api
local GAP, SECONDS, RETRY, LOOK = 60, 6, 5, 2
local SOFT = "softinteract"

NS.Settings:Define({ key = "alerts.nearby", type = "toggle", default = true, section = "general", label = "NEARBY_ALERT", order = 6 })
NS.Settings:Define({ key = "alerts.places", type = "toggle", default = true, section = "general", label = "PLACES_ALERT", order = 7 })

local active = {} -- lo que hay a la vista: por unidad de la placa, "softinteract" o "vignette:<guid>"
local told = {}   -- lo ya avisado en esta sesión, por zona y tipo
local lastAt

---------------------------------------------------------------- marca encima de la criatura
local pool, marks = {}, {}
local function buildMark()
    local mark = CreateFrame("Frame", nil, UIParent)
    mark:SetSize(24, 24)
    mark:EnableMouse(true)
    mark:SetMouseClickEnabled(false)
    mark.Icon = mark:CreateTexture(nil, "ARTWORK")
    mark.Icon:SetSize(18, 18)
    mark.Icon:SetPoint("CENTER")
    local edge = mark:CreateTexture(nil, "OVERLAY")
    edge:SetAllPoints()
    Parts.Atlas(edge, "Legacy-Tree-Frame-icon-frame")
    mark.Pulse = mark:CreateAnimationGroup()
    mark.Pulse:SetLooping("BOUNCE")
    local alpha = mark.Pulse:CreateAnimation("Alpha")
    alpha:SetFromAlpha(1)
    alpha:SetToAlpha(0.35)
    alpha:SetDuration(0.7)
    mark:SetScript("OnEnter", function(self) Parts.Tooltip(self, self.name, self.lines) end)
    mark:SetScript("OnLeave", Parts.HideTooltip)
    return mark
end
local function unmark(key)
    local mark = marks[key]
    if not mark then return end
    marks[key] = nil
    mark.Pulse:Stop()
    mark:Hide()
    mark:SetParent(UIParent)
    mark:ClearAllPoints()
    pool[#pool + 1] = mark
end
local function putMark(key, line, other)
    local plate = call(api("C_NamePlate", "GetNamePlateForUnit"), key)
    if not plate then return unmark(key) end
    local mark = marks[key]
    if not mark then
        mark = table.remove(pool) or buildMark()
        marks[key] = mark
        mark:SetParent(plate)
        mark:ClearAllPoints()
        mark:SetPoint("BOTTOM", plate, "TOP", 0, 4)
        mark:Show()
        mark.Pulse:Play()
    end
    mark.name, mark.lines = line.name, { line.todo, other and "|cffffd100" .. other.name .. "|r", other and other.todo }
    mark.Icon:SetTexture(line.icon or 134400)
end

---------------------------------------------------------------- qué falta
local function pending(key, thing)
    if not thing.vignette and safe(call(UnitIsDead, key)) then return nil end
    local lines = Tooltip.Lines(thing.kind, thing.id, thing.fold)
    -- Si hay que quererla y matarla, primero quererla: después ya no se puede.
    if lines[2] and lines[2].todo == NS.L.TIP_LOVE then return lines[2], lines[1] end
    return lines[1], lines[2]
end
local function tellKey(thing)
    local map = safe(call(api("C_Map", "GetBestMapForUnit"), "player"))
    local data = NS.Data
    local what = thing.kind == "unit" and ((data.love or {})[thing.id] or (data.kill or {})[thing.id]) or thing.id
    return ("%s:%s:%s"):format(tostring(map), thing.kind, tostring(what))
end
local function quiet()
    return InCombatLockdown() or safe(call(UnitAffectingCombat, "player")) or safe(call(UnitIsDeadOrGhost, "player"))
        or safe(call(UnitOnTaxi, "player")) or World.Instance() ~= "none"
end

---------------------------------------------------------------- aviso
local waiting
local consider
local function later(seconds)
    if waiting then return end
    waiting = true
    C_Timer.After(seconds, NS.Log:Wrap("Nearby:later", function() waiting = false; consider() end))
end
function consider()
    if not NS.Settings:Get("alerts.nearby") or quiet() then return end
    for key, thing in pairs(active) do
        local tell = tellKey(thing)
        local line = thing.name and not told[tell] and pending(key, thing)
        if line then
            local wait = lastAt and lastAt + GAP - GetTime() or 0
            if wait > 0 then return later(wait) end
            if Alert.Busy() then return later(RETRY) end
            told[tell], lastAt = true, GetTime()
            Alert.Small(line.icon, NS.L.NEARBY:format(thing.name), line.name, line.progress, line.todo, SECONDS)
            return later(GAP)
        end
    end
end
local function lookAround()
    if not NS.Settings:Get("alerts.places") or quiet() then return end
    if lastAt and GetTime() < lastAt + GAP or Alert.Busy() then return end
    local near = Places.Near()
    if not near then return end
    Places.Tell(near.key)
    lastAt = GetTime()
    local line = near.line
    Alert.Small(line.icon, near.here and near.name or NS.L.NEARBY:format(near.name), line.name, line.progress, line.todo, SECONDS)
end
local function refresh()
    local on = NS.Settings:Get("alerts.nearby") and World.Instance() == "none"
    for key, thing in pairs(active) do
        local line, other
        if on and not thing.vignette then line, other = pending(key, thing) end
        if line then putMark(key, line, other) else unmark(key) end
    end
    consider()
end
local queued
local function refreshSoon()
    if queued then return end
    queued = true
    C_Timer.After(0.3, NS.Log:Wrap("Nearby:refresh", function() queued = false; refresh() end))
end

---------------------------------------------------------------- qué hay a la vista
local function forget(key)
    active[key] = nil
    unmark(key)
end
local function thingFor(guid, name)
    local id, kind = World.NpcID(guid)
    name = safe(name)
    if type(name) ~= "string" or name == "" then name = nil end
    if kind == "Creature" or kind == "Vehicle" then return { kind = "unit", id = id, name = name } end
    if kind == "GameObject" then return { kind = "object", id = id, name = name, fold = name and strtrim(name):lower() } end
end
local function look(unit)
    forget(unit)
    local player = Tooltip.Player(unit)
    if player then
        local name = safe((call(UnitName, unit)))
        active[unit] = { kind = "player", id = player, name = type(name) == "string" and name or nil }
        return refreshSoon()
    end
    if safe(call(UnitPlayerControlled, unit)) then return end
    active[unit] = thingFor(call(UnitGUID, unit), (call(UnitName, unit)))
    if active[unit] then refreshSoon() end
end

NS.Events:On("NAME_PLATE_UNIT_ADDED", function(_, unit) look(unit) end)
NS.Events:On("NAME_PLATE_UNIT_REMOVED", function(_, unit) forget(unit) end)
NS.Events:On("PLAYER_SOFT_INTERACT_CHANGED", function() look(SOFT) end)
NS.Events:On("VIGNETTE_MINIMAP_UPDATED", function(_, guid, shown)
    guid = safe(guid)
    if type(guid) ~= "string" then return end
    local key = "vignette:" .. guid
    active[key] = nil
    local info = safe(shown) and call(api("C_VignetteInfo", "GetVignetteInfo"), guid)
    if type(info) ~= "table" or safe(info.isDead) then return end
    local thing = thingFor(info.objectGUID, info.name)
    if not thing then return end
    thing.vignette = true
    active[key] = thing
    refreshSoon()
end)
NS.Events:On("PLAYER_ENTERING_WORLD", function()
    for key, thing in pairs(active) do if thing.vignette then active[key] = nil end end
    refreshSoon()
end)
NS.Events:On("PLAYER_REGEN_ENABLED", refreshSoon)
NS.Events:On("PLAYER_LOGIN", function() C_Timer.NewTicker(LOOK, NS.Log:Wrap("Nearby:places", lookAround)) end)
NS.Count.OnChange(refreshSoon)
NS.Achievements.OnChange(refreshSoon)
NS.Settings:OnChange(function(key) if key == "alerts.nearby" then refreshSoon() end end)
