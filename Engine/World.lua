local _, NS = ...
-- Lo que el personaje hace fuera de los campos de batalla y el cliente no apunta.
NS.World = {}
local World, Read, Count = NS.World, NS.Read, NS.Count
local safe, call, api = Read.Safe, Read.Call, Read.Api

local HEARTHSTONE, LOVE_FOOL, WHELP, BOBBER = 8690, 16111, 10161, 35591
local ORPHAN_CALLS = { [23012] = true, [23013] = true }
local WINTER_HATS, FRUITCAKE = { 21524, 21525 }, 25990
local SLOW_FALLS = {
    130, 1706, 10729, 12438, 16593, 17168, 23010, 24742, 24927, 27986, 461329, 466270, 1251394, 1259416, 1271020,
    1285839, 1292399, 1308663,
}
local ROSE_PETALS = 27571
-- Hechizo → objeto que se usa.
local ITEM_SPELLS = {
    [27662] = 22200, [27720] = 22236, [27723] = 22237, [27721] = 22238, [27722] = 22239,
}
-- Estos caramelos no lanzan ningún hechizo: solo se ven al pulsar el objeto.
local SILENT_ITEMS = { [21816] = true, [21817] = true, [21818] = true, [21819] = true, [21820] = true, [21821] = true, [21822] = true, [21823] = true }
-- Varitas de Halloween: las usa otro sobre ti, así que se reconoce el disfraz, distinto para cada sexo.
local COSTUMES = {
    [20397] = { 24708, 24709 }, [20398] = { 24710, 24711 }, [20399] = { 24712, 24713 }, [20409] = { 24735, 24736 },
    [20410] = { 24732 }, [20411] = { 24723 }, [20414] = { 24740 },
}
local TARGET_SPELLS = { [21343] = 17202, [26004] = 21519 }
local BURSTS = { [26327] = { "useburst:21576:25", 25 }, [25822] = { "useburst:21747:30", 30 } }
local CRAFTS = { [21143] = 17197, [21144] = 17198 }
-- Ciudades por su mapa: las que tienen logro.
local CITIES = { [1453] = "Alliance", [1455] = "Alliance", [1457] = "Alliance", [1454] = "Horde", [1456] = "Horde", [1458] = "Horde" }
World.Cities = CITIES

local kinds
local function consumableKinds(spellID)
    if not kinds then
        kinds = {}
        for kind, spells in pairs(NS.Data.consumables or {}) do
            for _, id in ipairs(spells) do
                kinds[id] = kinds[id] or {}
                kinds[id][#kinds[id] + 1] = kind
            end
        end
    end
    return kinds[spellID]
end

function World.NpcID(guid)
    guid = safe(guid)
    if type(guid) ~= "string" then return nil end
    local kind, _, _, _, _, id = strsplit("-", guid)
    if kind == "Creature" or kind == "Vehicle" or kind == "Pet" or kind == "GameObject" then return tonumber(id), kind end
end
local npcID = World.NpcID
function World.IsPlayerGUID(guid)
    guid = safe(guid)
    return type(guid) == "string" and guid:sub(1, 7) == "Player-"
end
function World.City()
    local map = safe(call(api("C_Map", "GetBestMapForUnit"), "player"))
    if CITIES[map] then return map, CITIES[map] end
end
function World.InArea(id)
    local name = safe(call(api("C_Map", "GetAreaInfo"), id))
    if not name then return false end
    return name == safe(call(GetSubZoneText)) or name == safe(call(GetMinimapZoneText)) or name == safe(call(GetRealZoneText))
end
function World.Instance()
    local _, kind, _, _, _, _, _, id = call(GetInstanceInfo)
    return safe(kind) or "none", safe(id)
end

---------------------------------------------------------------- objetos usados
local lastItem, lastItemAt = nil, 0
local function usedItem(id)
    id = safe(id)
    if not id then return end
    lastItem, lastItemAt = id, GetTime()
    if SILENT_ITEMS[id] then Count.Add("use:" .. id) end
end
local function itemFromLink(value)
    if type(value) == "number" then return value end
    return type(value) == "string" and tonumber(value:match("item:(%d+)")) or nil
end

-- Muchos alimentos lanzan dos hechizos a la vez: por cada bocado, uno.
local lastConsumed = {}
local function consumed(spellID)
    local list = consumableKinds(spellID)
    if not list then return end
    local now = GetTime()
    for _, kind in ipairs(list) do
        if now - (lastConsumed[kind] or -10) >= 1 then
            lastConsumed[kind] = now
            Count.Add(kind)
            if kind == "food" or kind == "drink" then
                Count.Distinct(kind, now - lastItemAt < 1.5 and lastItem or "s:" .. spellID)
            end
        end
    end
end

local bursts = {}
local function burst(spellID)
    local rule = BURSTS[spellID]
    if not rule then return end
    local now, list = GetTime(), bursts[spellID] or {}
    list[#list + 1] = now
    while list[1] and now - list[1] > rule[2] do table.remove(list, 1) end
    bursts[spellID] = list
    Count.Best(rule[1], #list)
end

local orphanAt
local function cast(_, unit, _, spellID)
    if unit ~= "player" then return end
    spellID = safe(spellID)
    if not spellID then return end
    consumed(spellID)
    burst(spellID)
    if ITEM_SPELLS[spellID] then Count.Add("use:" .. ITEM_SPELLS[spellID]) end
    if CRAFTS[spellID] then Count.Add("craft:" .. CRAFTS[spellID]) end
    if TARGET_SPELLS[spellID] then
        local target = npcID(call(UnitGUID, "target"))
        if target then Count.Add("useon:" .. TARGET_SPELLS[spellID] .. ":" .. target) end
    elseif spellID == ROSE_PETALS and safe(call(UnitIsPlayer, "target")) then
        local _, _, race = call(UnitRace, "target")
        local _, _, class = call(UnitClass, "target")
        race, class = safe(race), safe(class)
        if race and class then Count.Add("petals:" .. race .. ":" .. class) end
    elseif spellID == FRUITCAKE then
        for _, hat in ipairs(WINTER_HATS) do
            if Read.IsWornNow(hat) then Count.Add("fruitcake") break end
        end
    elseif ORPHAN_CALLS[spellID] then
        orphanAt = GetTime()
    elseif spellID == HEARTHSTONE and orphanAt and GetTime() - orphanAt < 1800 then
        Count.Add("orphanhome")
    end
end

local function costume(_, unit)
    if unit ~= "player" then return end
    for item, spells in pairs(COSTUMES) do
        if Count.Get("use:" .. item) == 0 then
            for _, spell in ipairs(spells) do
                if call(api("C_UnitAuras", "GetPlayerAuraBySpellID"), spell) then Count.Best("use:" .. item, 1) end
            end
        end
    end
end

---------------------------------------------------------------- emociones
local PITY_PLACES = {
    { "pity:ring", area = 1741 }, { "pity:ring", area = 2177 }, { "pity:smith", area = 3421 },
    { "pity:stratholme", instance = 329 }, { "pity:naxxramas", instance = 533 },
}
local huggedAt
local function emote(token, unit)
    token = safe(token)
    if type(token) ~= "string" then return end
    token = token:upper()
    unit = type(unit) == "string" and safe(call(UnitExists, unit)) and unit or "target"
    if token == "HUG" then
        -- El cliente puede pasar por los dos enganches con un solo abrazo.
        if huggedAt == GetTime() then return end
        if safe(call(UnitIsPlayer, unit)) and safe(call(UnitIsDead, unit)) and safe(call(UnitIsEnemy, "player", unit)) then
            huggedAt = GetTime()
            Count.Add("hug")
        end
        return
    end
    if token ~= "LOVE" and token ~= "PITY" then return end
    local npc = npcID(call(UnitGUID, unit))
    if not npc then return end
    if token == "LOVE" then
        local key = (NS.Data.love or {})[npc]
        if key then Count.Best("love:" .. key, 1) end
    elseif npc == LOVE_FOOL then
        local _, instance = World.Instance()
        for _, place in ipairs(PITY_PLACES) do
            if place.instance and place.instance == instance or place.area and World.InArea(place.area) then
                Count.Best(place[1], 1)
            end
        end
    end
end

---------------------------------------------------------------- muertes ajenas
local dead, whelps = {}, {}
local function killed(guid)
    local npc = npcID(guid)
    if not npc then return end
    local key = (NS.Data.kill or {})[npc]
    if not key and npc ~= WHELP then return end
    local now = GetTime()
    if dead[guid] and now - dead[guid] < 60 then return end
    for other, when in pairs(dead) do if now - when >= 60 then dead[other] = nil end end
    dead[guid] = now
    if key then
        Count.Add("kill:" .. key)
        if (NS.Data.rare or {})[key] then Count.Distinct("rares", key) end
    end
    if npc == WHELP then
        whelps[#whelps + 1] = now
        while whelps[1] and now - whelps[1] > 15 do table.remove(whelps, 1) end
        Count.Best("whelps", #whelps)
    end
end
local function partyKill(_, attacker, target)
    attacker, target = safe(attacker), safe(target)
    if not target then return end
    if World.IsPlayerGUID(target) then
        if attacker and attacker == safe(call(UnitGUID, "player")) then NS.Battle.KillingBlow(target) end
        return
    end
    killed(target)
end
local function unitDied(_, guid)
    guid = safe(guid)
    if not guid then return end
    NS.Battle.UnitDied(guid)
    -- Un jefe al que ayudas a matar: cuenta aunque el golpe final sea de otro grupo.
    if safe(call(UnitAffectingCombat, "player")) then killed(guid) end
end

---------------------------------------------------------------- muertes propias
local RAID_SIZES = { [309] = 20, [509] = 20, [409] = 40, [469] = 40, [531] = 40, [533] = 40, [249] = 40 }
local function died()
    local kind, instance = World.Instance()
    if kind == "party" or kind == "raid" then
        Count.Add("deaths:instance")
        if kind == "party" then Count.Add("deaths:party") else
            local _, _, _, _, size = call(GetInstanceInfo)
            size = RAID_SIZES[instance] or safe(size) or 40
            Count.Add("deaths:raid" .. (size <= 10 and 10 or size <= 20 and 20 or 40))
        end
    end
    NS.Battle.Died()
end

---------------------------------------------------------------- caídas
-- Yardas de caída por el tiempo en el aire; un salto primero sube y resta altura.
local GRAVITY, JUMP, TOP_SPEED = 19.29, 7.96, 60.15
local falling, jumped, slowed, lastTick = nil, -10, false, 0
function World.FallHeight(seconds, fromJump)
    local start = fromJump and JUMP or 0
    local toTop = (TOP_SPEED + start) / GRAVITY
    local time1 = math.min(seconds, toTop)
    return GRAVITY * time1 * time1 / 2 - start * time1 + math.max(seconds - toTop, 0) * TOP_SPEED
end
local function watchFall()
    if Count.Get("fall") > 0 then return end
    local now = GetTime()
    -- Tras una pantalla de carga o un tirón no se sabe cuánto se ha caído de verdad.
    if now - lastTick > 0.5 then falling = nil end
    lastTick = now
    if safe(call(IsFalling)) then
        if not falling then falling, slowed = now, false end
        for _, spell in ipairs(SLOW_FALLS) do
            if call(api("C_UnitAuras", "GetPlayerAuraBySpellID"), spell) then slowed = true end
        end
        return
    end
    if not falling then return end
    local started, height = falling, World.FallHeight(now - falling, falling - jumped < 0.3)
    falling = nil
    if slowed or height < 65 or now - started > 20 then return end
    C_Timer.After(1, function()
        if not safe(call(UnitIsDeadOrGhost, "player")) then Count.Best("fall", 1) end
    end)
end

---------------------------------------------------------------- pesca, libros, misiones y tiradas
local WRECKS = { [180655] = true, [180662] = true, [180685] = true, [180751] = true, [180901] = true, [186283] = true }
World.WRECKS = WRECKS
local function looted()
    if not safe(call(IsFishingLoot)) then return end
    local city = World.City()
    if city then Count.Add("fishcity:" .. city) end
    for slot = 1, safe(call(GetNumLootItems)) or 0 do
        local id = itemFromLink(safe(call(GetLootSlotLink, slot)))
        if id then Count.Add("fish:" .. id) end
        if slot == 1 then
            local source, kind = npcID(call(GetLootSourceInfo, slot))
            if kind == "GameObject" and source ~= BOBBER then
                Count.Add(WRECKS[source] and "wreckage" or "schoolfish")
            end
        end
    end
end

local books
local function reading()
    local title = safe(call(ItemTextGetItem))
    if type(title) ~= "string" then return end
    if not books then
        books = {}
        for _, entry in ipairs(NS.Data.achievements) do
            for _, rule in ipairs(entry[9]) do
                if rule[1] == "count" and rule[2]:sub(1, 5) == "read:" then
                    books[strtrim(rule[2]:sub(6)):lower()] = rule[2]
                    if rule[4] then books[strtrim(rule[4]):lower()] = rule[2] end
                    if rule[5] then books[strtrim(rule[5]):lower()] = rule[2] end
                end
            end
        end
    end
    local key = books[strtrim(title):lower()]
    if key then Count.Best(key, 1) end
end

local DUNGEON_TAG = 81
local function turnedIn(_, questID)
    local tag = call(api("C_QuestLog", "GetQuestTagInfo"), safe(questID))
    if type(tag) == "table" and safe(tag.tagID) == DUNGEON_TAG or World.Instance() == "party" then Count.Add("dungeonquest") end
end

local function rollWon(_, link, _, rollType, roll)
    roll, rollType, link = safe(roll), safe(rollType), safe(link)
    if roll ~= 100 then return end
    local _, _, quality = call(api("C_Item", "GetItemInfo"), link)
    quality = safe(quality) or safe(call(api("C_Item", "GetItemQualityByID"), link)) or 0
    if quality < 3 then return end
    if rollType == 1 then Count.Best("roll:need", 1) elseif rollType == 2 then Count.Best("roll:greed", 1) end
end

local function encounterEnd(_, id, _, _, _, success)
    id = safe(id)
    if id and safe(success) == 1 then Count.Add("boss:" .. id) end
end

---------------------------------------------------------------- enganches
local function hook(...)
    if type(hooksecurefunc) == "function" then pcall(hooksecurefunc, ...) end
end
NS.Events:On("PLAYER_LOGIN", function()
    if api("C_Container", "UseContainerItem") then
        hook(C_Container, "UseContainerItem", function(bag, slot)
            usedItem(call(api("C_Container", "GetContainerItemID"), bag, slot))
        end)
    end
    if type(UseAction) == "function" then
        hook("UseAction", function(slot)
            local kind, id = call(GetActionInfo, slot)
            if safe(kind) == "item" then usedItem(id) end
        end)
    end
    if api("C_Item", "UseItemByName") then
        hook(C_Item, "UseItemByName", function(name)
            name = safe(name)
            usedItem(itemFromLink(name) or call(api("C_Item", "GetItemInfoInstant"), name))
        end)
    end
    if type(DoEmote) == "function" then hook("DoEmote", emote) end
    if api("C_ChatInfo", "PerformEmote") and C_ChatInfo.PerformEmote ~= DoEmote then hook(C_ChatInfo, "PerformEmote", emote) end
    if type(JumpOrAscendStart) == "function" then hook("JumpOrAscendStart", function() jumped = GetTime() end) end
    if type(IsFalling) == "function" and C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(0.1, NS.Log:Wrap("World:fall", watchFall))
    end
end)
NS.Events:On("UNIT_SPELLCAST_SUCCEEDED", cast)
NS.Events:On("UNIT_AURA", costume)
NS.Events:On("PARTY_KILL", partyKill)
NS.Events:On("UNIT_DIED", unitDied)
NS.Events:On("PLAYER_DEAD", died)
NS.Events:On("LOOT_OPENED", looted)
NS.Events:On("ITEM_TEXT_READY", reading)
NS.Events:On("QUEST_TURNED_IN", turnedIn)
NS.Events:On("LOOT_ITEM_ROLL_WON", rollWon)
NS.Events:On("ENCOUNTER_END", encounterEnd)
