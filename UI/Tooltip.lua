local _, NS = ...
-- Al pasar el ratón por una criatura, un objeto o algo del mundo que cuenta para un logro
-- pendiente, el recuadro dice cuál es y qué hay que hacer. Lo que ya está hecho no sale.
NS.Tooltip = {}
local Tooltip = NS.Tooltip
local Read, Rules, World, Achievements = NS.Read, NS.Rules, NS.World, NS.Achievements
local safe = Read.Safe
local MAX, KEEP = 2, 1

NS.Settings:Define({ key = "tooltip.show", type = "toggle", default = true, section = "general", label = "TOOLTIPS", order = 4 })

-- La regla de los jefes va por encuentro o por estadística: aquí, qué criatura es cada uno.
-- { criatura, logro, criterio }
local BOSSES = {
    { 11519, 629, 1 }, { 639, 628, 1 }, { 3654, 630, 1 }, { 4275, 631, 1 }, { 4829, 632, 1 }, { 1716, 633, 1 },
    { 4421, 635, 1 }, { 7800, 634, 1 }, { 7358, 636, 1 }, { 3977, 637, 1 }, { 2748, 638, 1 }, { 7267, 639, 1 },
    { 12201, 640, 1 }, { 5709, 641, 1 }, { 9019, 642, 1 }, { 9568, 643, 1 }, { 11492, 644, 1 }, { 11496, 644, 2 },
    { 11501, 644, 3 }, { 1853, 645, 1 }, { 10813, 646, 1 }, { 10440, 646, 2 }, { 10363, 1307, 1 }, { 10184, 684, 1 },
    { 14834, 688, 1 }, { 15114, 560, 1 }, { 15339, 689, 1 }, { 11502, 686, 1 }, { 11583, 685, 1 }, { 15727, 687, 1 },
}
-- La jarra se coge vacía de la mesa y se llena en el barril: lo que cuenta es beberse la llena.
local MUG = { item = 21171, spell = 25851, objects = { 180905, 180699 }, items = { 21174 },
    names = { "Jarra festiva", "Festive Mug", "Barril festivo", "Festive Keg" } }
local FRUITCAKE = 21215
local PETALS = 22218

---------------------------------------------------------------- índice
-- Cada lista guarda { entry, rule, action, extra } por criatura, objeto, hechizo, objeto del mundo, nombre
-- o jugador (por raza, por clase o por las dos).
local npcs, items, spells, objects, names, players, distinct
local function add(where, key, entry, rule, action, extra)
    where[key] = where[key] or {}
    table.insert(where[key], { entry = entry, rule = rule, action = action, extra = extra })
end
local function each(value, fn)
    if type(value) == "table" then for _, id in ipairs(value) do fn(id) end elseif value then fn(value) end
end
local function fold(name) return strtrim(name):lower() end
local ITEM_ACTION = { item = "TIP_GET", worn = "TIP_WEAR" }
local COUNT_ACTION = { use = "TIP_USE", useburst = "TIP_USE", craft = "TIP_CRAFT", fish = "TIP_CATCH" }
local function build()
    npcs, items, spells, objects, names, players, distinct = {}, {}, {}, {}, {}, {}, {}
    local byKey = {}
    for npc, key in pairs(NS.Data.kill or {}) do
        byKey["kill:" .. key] = byKey["kill:" .. key] or {}
        table.insert(byKey["kill:" .. key], npc)
    end
    for npc, key in pairs(NS.Data.love or {}) do
        byKey["love:" .. key] = byKey["love:" .. key] or {}
        table.insert(byKey["love:" .. key], npc)
    end
    for _, entry in ipairs(NS.Data.achievements) do
        for _, rule in ipairs(entry[9]) do
            local kind, arg = rule[1], rule[2]
            if ITEM_ACTION[kind] then
                each(arg, function(id) add(items, id, entry, rule, ITEM_ACTION[kind]) end)
            elseif kind == "mount" then
                each(arg, function(id) add(spells, id, entry, rule, "TIP_MOUNT") end)
            elseif kind == "count" then
                local what, rest = arg:match("^(%a+):?(.*)$")
                if what == "kill" or what == "love" then
                    each(byKey[arg], function(npc) add(npcs, npc, entry, rule, what == "kill" and "TIP_KILL" or "TIP_LOVE") end)
                elseif COUNT_ACTION[what] then
                    local id = tonumber(rest:match("^%d+"))
                    if id then add(items, id, entry, rule, COUNT_ACTION[what]) end
                elseif what == "useon" then
                    local item, npc = rest:match("^(%d+):(%d+)$")
                    if item then add(npcs, tonumber(npc), entry, rule, "TIP_USEON", tonumber(item)) end
                elseif what == "petals" then
                    add(players, arg, entry, rule, "TIP_USEON", PETALS)
                elseif what == "hitclass" or what == "hitrace" then
                    add(players, arg, entry, rule, "TIP_KILL")
                elseif what == "read" then
                    for _, title in ipairs({ rest, rule[4] or rest }) do
                        names[fold(title)] = { { entry = entry, rule = rule, action = "TIP_READ" } }
                    end
                elseif what == "wreckage" then
                    for id in pairs(World.WRECKS) do add(objects, id, entry, rule, "TIP_FISH") end
                    for _, name in ipairs({ rule[4], rule[5] }) do add(names, fold(name), entry, rule, "TIP_FISH") end
                elseif what == "fruitcake" then
                    add(items, FRUITCAKE, entry, rule)
                elseif what == "distinct" then
                    distinct[rest] = distinct[rest] or {}
                    table.insert(distinct[rest], { entry = entry, rule = rule })
                end
            end
        end
    end
    for _, series in pairs(distinct) do table.sort(series, function(a, b) return a.rule[3] < b.rule[3] end) end
    for _, boss in ipairs(BOSSES) do
        local entry = Achievements.byId[boss[2]]
        if entry then add(npcs, boss[1], entry, entry[9][boss[3]], "TIP_KILL") end
    end
end

---------------------------------------------------------------- lo que falta
local function pending(entry, rule)
    if Achievements.EarnedAt(entry[1]) or not Achievements.Mine(entry) then return false end
    local _, _, met = Rules.Check(rule[1], rule[2], rule[3])
    return not met
end
local function progress(entry)
    local rows, done, need = Achievements.Progress(entry)
    if #rows == 1 then done, need = rows[1].have, rows[1].need end
    return need > 1 and ("%d/%d"):format(done, need) or nil
end
local function itemName(id)
    local name = safe(Read.Call(Read.Api("C_Item", "GetItemNameByID"), id))
    return type(name) == "string" and name or nil
end
local function put(found, entry, action, extra)
    if #found >= MAX then return end
    for _, line in ipairs(found) do if line.entry == entry then return end end
    local name, desc = Achievements.Text(entry)
    local todo = action and NS.L[action] or desc
    if action == "TIP_USEON" then
        extra = itemName(extra)
        todo = extra and todo:format(extra) or desc
    end
    found[#found + 1] = { entry = entry, icon = entry[5], name = name, progress = progress(entry), todo = todo }
end
local function collect(found, list)
    for _, match in ipairs(list or {}) do
        if pending(match.entry, match.rule) then put(found, match.entry, match.action, match.extra) end
    end
end
-- Cosas distintas: solo si esta es nueva, y de la serie, el escalón que toca.
local function collectNew(found, group, action, ...)
    local seen = LaurelsCharDB.distinct and LaurelsCharDB.distinct[group] or {}
    for index = 1, select("#", ...) do if seen[(select(index, ...))] then return end end
    for _, match in ipairs(distinct[group] or {}) do
        if pending(match.entry, match.rule) then put(found, match.entry, action) return end
    end
end
local kinds
local function kindOf(spell)
    if not kinds then
        kinds = {}
        for _, group in ipairs({ "food", "drink" }) do
            for _, id in ipairs(NS.Data.consumables[group] or {}) do kinds[id] = group end
        end
    end
    return kinds[spell]
end

local function forUnit(found, npc)
    collect(found, npcs[npc])
    local key = (NS.Data.kill or {})[npc]
    if key and (NS.Data.rare or {})[key] then collectNew(found, "rares", "TIP_KILL", key) end
end
local function mug(found) collectNew(found, "drink", "TIP_MUG", MUG.item, "s:" .. MUG.spell) end
local function forItem(found, item)
    collect(found, items[item])
    for _, empty in ipairs(MUG.items) do if item == empty then mug(found) return end end
    local _, spell = Read.Call(Read.Api("C_Item", "GetItemSpell"), item)
    spell = tonumber(safe(spell))
    if not spell then return end
    collect(found, spells[spell])
    local group = kindOf(spell)
    if group then collectNew(found, group, group == "food" and "TIP_EAT" or "TIP_DRINK", item, "s:" .. spell) end
end
local function forObject(found, id, name)
    collect(found, id and objects[id] or name and names[name])
    for _, object in ipairs(MUG.objects) do if id == object then mug(found) return end end
    for _, text in ipairs(MUG.names) do if name == fold(text) then mug(found) return end end
end
-- Un jugador es «raza:clase:1» si se le puede atacar y «raza:clase:0» si no.
function Tooltip.Player(unit)
    if not safe(Read.Call(UnitIsPlayer, unit)) then return nil end
    local _, _, race = Read.Call(UnitRace, unit)
    local _, _, class = Read.Call(UnitClass, unit)
    race, class = safe(race), safe(class)
    if race and class then
        return ("%s:%s:%d"):format(race, class, safe(Read.Call(UnitCanAttack, "player", unit)) and 1 or 0)
    end
end
local function forPlayer(found, key)
    local race, class, enemy = key:match("^(%d+):(%d+):(%d)$")
    if not race then return end
    if enemy == "1" then
        collect(found, players["hitclass:" .. class])
        collect(found, players["hitrace:" .. race])
    end
    local petals = safe(Read.Call(Read.Api("C_Item", "GetItemCount"), PETALS))
    if type(petals) == "number" and petals > 0 then collect(found, players["petals:" .. race .. ":" .. class]) end
end

-- El juego repinta el recuadro varias veces por segundo: el resultado vale un momento.
local last = {}
NS.Count.OnChange(function() last = {} end)
function Tooltip.Lines(kind, id, name)
    if not Read.ready then return {} end
    local now, key = GetTime(), kind .. ":" .. tostring(id) .. ":" .. tostring(name)
    if last.key == key and now - last.at < KEEP then return last.lines end
    if not npcs then build() end
    Read.Begin()
    local found = {}
    if kind == "unit" then forUnit(found, id)
    elseif kind == "player" then forPlayer(found, id)
    elseif kind == "item" then forItem(found, id)
    else forObject(found, id, name) end
    last = { key = key, at = now, lines = found }
    return found
end

---------------------------------------------------------------- recuadro del juego
local function paint(tooltip, lines)
    for index, line in ipairs(lines) do
        local title = ("|T%s:16:16:0:0:64:64:5:59:5:59|t %s"):format(tostring(line.icon), line.name)
        if line.progress then title = title .. "  |cffffffff" .. line.progress .. "|r" end
        tooltip:AddLine(title, 1, 0.82, 0)
        tooltip:AddLine(line.todo, 0.5, 0.9, 0.5, true)
        if index == #lines then tooltip:AddLine("Addon: Laurels", 0.5, 0.5, 0.5) end
    end
end
Tooltip.Paint = paint
local HANDLERS = {
    Unit = function(data)
        local id, kind = World.NpcID(data.guid)
        if id and (kind == "Creature" or kind == "Vehicle") then return Tooltip.Lines("unit", id) end
        local guid = safe(data.guid)
        local unit = World.IsPlayerGUID(guid) and safe(Read.Call(UnitTokenFromGUID, guid))
        local player = unit and Tooltip.Player(unit)
        if player then return Tooltip.Lines("player", player) end
    end,
    Item = function(data)
        local id = safe(data.id)
        if type(id) == "number" then return Tooltip.Lines("item", id) end
    end,
    Object = function(data)
        local id, kind = World.NpcID(data.guid)
        local first = data.lines and data.lines[1]
        local name = first and safe(first.leftText)
        name = type(name) == "string" and fold(name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) or nil
        if kind ~= "GameObject" then id = nil end
        if id or name then return Tooltip.Lines("object", id, name) end
    end,
}
local failed
local function hook()
    local kinds_, register = Enum and Enum.TooltipDataType, Read.Api("TooltipDataProcessor", "AddTooltipPostCall")
    if not (kinds_ and register) then return end
    for name, handler in pairs(HANDLERS) do
        if kinds_[name] then
            register(kinds_[name], function(tooltip, data)
                if failed or not data or not NS.Settings:Get("tooltip.show") then return end
                if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
                -- Un fallo aquí se repetiría con cada recuadro: se avisa una vez y se deja de escribir.
                local ok, result = pcall(function()
                    local lines = handler(data)
                    if lines and #lines > 0 then paint(tooltip, lines) end
                end)
                if not ok then
                    failed = true
                    geterrorhandler()(result)
                end
            end)
        end
    end
end
NS.Events:On("PLAYER_LOGIN", hook)
