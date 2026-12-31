local _, NS = ...
-- Logros de este personaje: qué se vuelve a mirar cuando pasa algo, y qué se ha conseguido y cuándo.
NS.Achievements = { byId = {}, listeners = {}, earnedListeners = {} }
local Achievements, Read, Rules = NS.Achievements, NS.Read, NS.Rules
local BATCH = 60

local list = NS.Data.achievements
local byType, byCount, previous = {}, {}, {}
for order, entry in ipairs(list) do
    Achievements.byId[entry[1]] = entry
    entry.order = order
    for _, rule in ipairs(entry[9]) do
        byType[rule[1]] = byType[rule[1]] or {}
        byType[rule[1]][entry] = true
        if rule[1] == "count" then
            byCount[rule[2]] = byCount[rule[2]] or {}
            byCount[rule[2]][entry] = true
        end
    end
end
for _, entry in ipairs(list) do
    if entry[6] and Achievements.byId[entry[6]] then previous[entry[6]] = entry end
end

---------------------------------------------------------------- textos
local function spanish() return NS.L._active ~= nil and NS.L._active == NS.L._esES end
function Achievements.Text(entry)
    local text = spanish() and entry[7] or entry[8]
    return text[1], text[2]
end
local NAMES = {
    class = function(id) local info = Read.Call(Read.Api("C_CreatureInfo", "GetClassInfo"), id); return info and info.className end,
    race = function(id) local info = Read.Call(Read.Api("C_CreatureInfo", "GetRaceInfo"), id); return info and info.raceName end,
}
function Achievements.Label(rule)
    local label = spanish() and rule[4] or rule[5] or rule[4]
    if not label then
        local other = rule[1] == "ach" and Achievements.byId[rule[2]]
        return other and (Achievements.Text(other)) or ""
    end
    local kind, id = label:match("^@(%a+):(%d+)$")
    return kind and NAMES[kind] and Read.Safe(NAMES[kind](tonumber(id))) or label
end
function Achievements.CategoryName(category) return spanish() and category[3] or category[4] end

---------------------------------------------------------------- consultas
function Achievements.Mine(entry) return entry[4] == nil or entry[4] == Read.Faction() end
function Achievements.EarnedAt(id) return LaurelsCharDB.earned and LaurelsCharDB.earned[id] end
function Achievements.Previous(entry) return previous[entry[1]] end
function Achievements.Series(entry)
    local first = entry
    while previous[first[1]] do first = previous[first[1]] end
    local series = {}
    while first do
        series[#series + 1] = first
        first = first[6] and Achievements.byId[first[6]]
    end
    return series
end
-- Los criterios de otra facción no cuentan ni se enseñan.
local function applies(rule)
    if rule[1] ~= "ach" then return true end
    local other = Achievements.byId[rule[2]]
    return other ~= nil and Achievements.Mine(other)
end
function Achievements.Progress(entry)
    local rows, done, earned = {}, 0, Achievements.EarnedAt(entry[1])
    for _, rule in ipairs(entry[9]) do
        if applies(rule) then
            local have, need, met = Rules.Check(rule[1], rule[2], rule[3])
            if earned and not entry[10] then have, met = need, true end
            rows[#rows + 1] = { rule = rule, have = have, need = need, done = met }
            if met then done = done + 1 end
        end
    end
    local need = math.min(entry[10] or #rows, #rows)
    return rows, done, need, need > 0 and done >= need
end
function Achievements.Totals(category)
    local points, earnedPoints, total, earned = 0, 0, 0, 0
    for _, entry in ipairs(list) do
        if Achievements.Mine(entry) and (not category or Achievements.InCategory(entry, category)) then
            local got = Achievements.EarnedAt(entry[1])
            -- Las proezas no se cuentan entre lo que falta: muchas ya no están al alcance de todos.
            if got or entry[2] ~= "feats" or category == "feats" then
                total, points = total + 1, points + entry[3]
                if got then earned, earnedPoints = earned + 1, earnedPoints + entry[3] end
            end
        end
    end
    return earned, total, earnedPoints, points
end
local parents = {}
for _, category in ipairs(NS.Data.categories) do parents[category[1]] = category[2] or false end
function Achievements.InCategory(entry, key) return entry[2] == key or parents[entry[2]] == key end
function Achievements.Recent(limit)
    local found = {}
    for id, when in pairs(LaurelsCharDB.earned or {}) do
        local entry = Achievements.byId[id]
        if entry then found[#found + 1] = { entry = entry, when = when } end
    end
    table.sort(found, function(a, b)
        if a.when ~= b.when then return a.when > b.when end
        return a.entry.order < b.entry.order
    end)
    for index = #found, limit + 1, -1 do found[index] = nil end
    return found
end

function Achievements.OnChange(fn) Achievements.listeners[#Achievements.listeners + 1] = fn end
function Achievements.OnEarned(fn) Achievements.earnedListeners[#Achievements.earnedListeners + 1] = fn end

---------------------------------------------------------------- comprobación
local queue, queued, running = {}, {}, false
local function push(entry)
    if queued[entry] or Achievements.EarnedAt(entry[1]) or not Achievements.Mine(entry) then return end
    queued[entry] = true
    queue[#queue + 1] = entry
end
local function award(entry)
    local id = entry[1]
    -- Lo que ya se cumplía al instalar el addon, o al llegar un logro nuevo, no tiene fecha ni aviso.
    local before = not LaurelsCharDB.settled or not LaurelsCharDB.known[id]
    LaurelsCharDB.earned[id] = before and 0 or time()
    if before then LaurelsCharDB.silent = (LaurelsCharDB.silent or 0) + 1 else
        for _, fn in ipairs(Achievements.earnedListeners) do fn(entry) end
    end
    Achievements.Mark("ach")
end
local function step()
    if not Read.ready then running = false return end
    Read.Begin()
    for _ = 1, BATCH do
        local entry = table.remove(queue, 1)
        if not entry then break end
        queued[entry] = nil
        local _, _, _, done = Achievements.Progress(entry)
        if done then award(entry) end
        LaurelsCharDB.known[entry[1]] = true
    end
    if #queue > 0 then C_Timer.After(0.05, step) return end
    running = false
    if Achievements.settling then
        Achievements.settling = nil
        LaurelsCharDB.settled = true
    end
    if LaurelsCharDB.silent and LaurelsCharDB.settled then
        NS.Say(NS.L.ALREADY_EARNED:format(LaurelsCharDB.silent))
        LaurelsCharDB.silent = nil
    end
    for _, fn in ipairs(Achievements.listeners) do fn() end
end
function Achievements.Mark(...)
    for index = 1, select("#", ...) do
        for entry in pairs(byType[select(index, ...)] or {}) do push(entry) end
    end
    if Read.ready and not running then
        running = true
        C_Timer.After(1, function()
            if Read.ready then Read.NoteCharacter() end
            step()
        end)
    end
end
local function markAll()
    for _, entry in ipairs(list) do push(entry) end
    Achievements.Mark()
end

local started
function Achievements:Start()
    LaurelsCharDB.earned = LaurelsCharDB.earned or {}
    LaurelsCharDB.known = LaurelsCharDB.known or {}
    if started then Achievements.Mark() return end
    started = true
    markAll()
    -- Hay datos que el servidor manda más tarde: la segunda vuelta también es callada la primera vez.
    C_Timer.After(20, function()
        Achievements.settling = true
        markAll()
    end)
end

local function on(event, ...)
    local kinds = { ... }
    NS.Events:On(event, function() if started then Achievements.Mark(unpack(kinds)) end end)
end
on("PLAYER_LEVEL_UP", "level", "maxclasses", "maxfaction")
on("ACHIEVEMENT_EARNED", "zone", "stat")
on("CRITERIA_UPDATE", "stat", "gold", "boss")
on("ZONE_CHANGED", "zone")
on("ZONE_CHANGED_NEW_AREA", "zone")
on("UPDATE_FACTION", "faction", "exalted")
on("SKILL_LINES_CHANGED", "skill", "primary", "weapons")
on("QUEST_TURNED_IN", "quest", "questcount")
on("BAG_UPDATE_DELAYED", "item", "tabards")
on("PLAYER_EQUIPMENT_CHANGED", "gear", "worn", "tabards", "item")
on("NEW_MOUNT_ADDED", "mount", "mounts")
on("COMPANION_LEARNED", "mount", "mounts")
on("SPELLS_CHANGED", "spell")
on("KNOWN_TITLES_UPDATE", "title")
on("PLAYERBANKSLOTS_CHANGED", "banktabs", "item", "tabards")
on("BANK_TABS_CHANGED", "banktabs")
on("BANKFRAME_OPENED", "banktabs", "item", "tabards")
NS.Count.OnChange(function(key)
    if not started then return end
    for entry in pairs(byCount[key] or {}) do push(entry) end
    if key:sub(1, 5) == "boss:" then Achievements.Mark("boss") else Achievements.Mark() end
end)
