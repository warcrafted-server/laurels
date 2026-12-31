local _, NS = ...
-- Contadores propios: lo que el juego no guarda en ningún sitio, desde que se instala el addon.
NS.Count = { listeners = {}, lastDistinct = {} }
local Count = NS.Count

local function store()
    LaurelsCharDB.counters = LaurelsCharDB.counters or {}
    return LaurelsCharDB.counters
end
local function changed(key)
    for _, fn in ipairs(Count.listeners) do fn(key) end
end

function Count.OnChange(fn) Count.listeners[#Count.listeners + 1] = fn end
function Count.Get(key) return store()[key] or 0 end
function Count.Add(key, amount)
    store()[key] = Count.Get(key) + (amount or 1)
    changed(key)
end
-- Mejor marca: solo sube.
function Count.Best(key, value)
    if (tonumber(value) or 0) > Count.Get(key) then
        store()[key] = value
        changed(key)
    end
end
-- Cosas distintas: cada una cuenta una vez.
function Count.Distinct(group, id)
    LaurelsCharDB.distinct = LaurelsCharDB.distinct or {}
    local seen = LaurelsCharDB.distinct[group] or {}
    LaurelsCharDB.distinct[group] = seen
    if seen[id] then return end
    seen[id] = true
    Count.lastDistinct[group] = id
    Count.Add("distinct:" .. group)
end
