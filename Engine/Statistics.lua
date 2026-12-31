local _, NS = ...
-- Las estadísticas del cliente, con sus nombres y su orden, y lo que el cliente deja vacío.
NS.Statistics = {}
local Statistics, Read, Count = NS.Statistics, NS.Read, NS.Count
local safe, call = Read.Safe, Read.Call
local EMPTY = "--"

local catalog
local function rowsOf(id)
    local rows, seen = {}, {}
    for index = 1, safe(call(GetCategoryNumAchievements, id)) or 0 do
        local _, _, statID = call(GetStatistic, id, index)
        statID = safe(statID) or safe(call(GetAchievementInfo, id, index))
        if statID and not seen[statID] and not NS.Data.hiddenStatistics[statID] then
            seen[statID] = true
            local _, name = call(GetAchievementInfo, statID)
            name = safe(name)
            if name and name ~= "" then rows[#rows + 1] = { id = statID, name = name } end
        end
    end
    return rows
end
function Statistics.Categories()
    if catalog then return catalog end
    local found = {}
    for _, id in ipairs(call(GetStatisticsCategoryList) or {}) do
        local name, parent = call(GetCategoryInfo, id)
        name = safe(name)
        if name then
            found[#found + 1] = {
                id = id, name = name, parent = (safe(parent) or -1) > 0 and parent or nil,
                order = NS.Data.statisticOrder[id] or 100 + #found, rows = rowsOf(id),
            }
        end
    end
    table.sort(found, function(a, b) return a.order < b.order end)
    -- Al entrar pueden estar las categorías y aún no sus filas: entonces se vuelve a preguntar.
    local total = 0
    for _, category in ipairs(found) do total = total + #category.rows end
    if total > 0 then catalog = found end
    return found
end

local function grouped(value)
    return type(BreakUpLargeNumbers) == "function" and BreakUpLargeNumbers(value) or tostring(value)
end
function Statistics.Value(id)
    local text = safe(call(GetStatistic, id))
    local own, extra = NS.Data.ownStatistics[id], NS.Data.readStatistics[id]
    if own or extra then
        local value = own and Count.Get(own) or tonumber(safe(call(Read.extra[extra]))) or 0
        value = math.max(value, Read.Stat(id))
        return value > 0 and grouped(value) or EMPTY
    end
    if text == nil or text == "" then return EMPTY end
    return tostring(text)
end
-- Resultado de una búsqueda: las mismas categorías, solo con lo que coincide.
function Statistics.Search(words)
    local fold = NS.Parts.Fold
    words = fold(strtrim(words or ""))
    local found = {}
    for _, category in ipairs(Statistics.Categories()) do
        local rows = {}
        for _, row in ipairs(category.rows) do
            if fold(row.name):find(words, 1, true) or fold(category.name):find(words, 1, true) then rows[#rows + 1] = row end
        end
        if #rows > 0 then found[#found + 1] = { id = category.id, name = category.name, parent = category.parent, rows = rows } end
    end
    return found
end
