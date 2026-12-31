local _, NS = ...
-- Lo que el cliente sabe del personaje. Todo pasa por aquí protegido: una función que falte,
-- que falle o que devuelva un valor secreto da «no se sabe» (nil), nunca un error.
NS.Read = { cache = {}, ready = false }
local Read = NS.Read

local WEAPONS = { 43, 44, 45, 46, 54, 55, 136, 160, 162, 172, 173, 176, 226, 228, 229, 473 }
local PRIMARY = { 164, 165, 171, 182, 186, 197, 202, 333, 393 }
local SECONDARY = { 129, 185, 356 }
-- El cliente repite cada profesión con otro número para esta versión del juego.
local TWIN = {
    [171] = 2937, [164] = 2938, [185] = 2939, [333] = 2940, [202] = 2941, [129] = 2942,
    [356] = 2943, [182] = 2944, [165] = 2945, [186] = 2946, [393] = 2947, [197] = 2948,
}
local ALLIANCE_FACTIONS = { [47] = true, [54] = true, [69] = true, [72] = true, [509] = true, [730] = true, [890] = true, [589] = true }
local EXALTED, REVERED, HONORED = 8, 7, 6

function Read.Safe(value)
    if type(issecretvalue) == "function" and issecretvalue(value) then return nil end
    return value
end
local safe = Read.Safe

local function pass(ok, ...)
    if ok then return ... end
end
function Read.Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    return pass(pcall(fn, ...))
end
local call = Read.Call

-- Función de una tabla del cliente («C_Reputation», «GetFactionDataByID»).
function Read.Api(space, name)
    local holder = _G[space]
    return type(holder) == "table" and holder[name] or nil
end
local api = Read.Api

-- Cada tanda de comprobaciones empieza con la memoria vacía.
function Read.Begin() Read.cache = {} end
local function cached(key, build)
    local value = Read.cache[key]
    if value == nil then
        value = build()
        Read.cache[key] = value
    end
    return value
end

local function kept()
    LaurelsCharDB.kept = LaurelsCharDB.kept or {}
    return LaurelsCharDB.kept
end
-- Lo que se ha visto alguna vez sigue valiendo aunque después se venda, se guarde o se oculte.
local function remember(key, value)
    local store = kept()
    if value and value > (store[key] or 0) then store[key] = value end
    return store[key] or 0
end

function Read.Level() return safe(call(UnitLevel, "player")) or 0 end
function Read.Faction()
    local faction = safe(call(UnitFactionGroup, "player"))
    return faction
end

---------------------------------------------------------------- estadísticas del cliente
-- Cantidad de una estadística; los importes de oro solo están en su criterio.
function Read.Stat(id)
    local text = safe(call(GetStatistic, id))
    -- «1.234» es un número ya agrupado: la cantidad exacta está en el criterio.
    if type(text) == "number" or type(text) == "string" and text:match("^%d+$") then return tonumber(text) end
    local _, _, _, quantity = call(GetAchievementCriteriaInfo, id, 1)
    return tonumber((safe(quantity))) or 0
end

-- Exploración: el cliente lleva la cuenta de cada subzona del logro original.
function Read.Zone(id)
    return cached("zone" .. id, function()
        local _, name, _, completed = call(GetAchievementInfo, id)
        local result = { have = 0, need = 0, rows = {} }
        local total = safe(call(GetAchievementNumCriteria, id)) or 0
        for index = 1, total do
            local label, _, done, _, _, _, _, asset = call(GetAchievementCriteriaInfo, id, index)
            label, done = safe(label), safe(done) and true or false
            result.need = result.need + 1
            if done then result.have = result.have + 1 end
            result.rows[index] = { label = label or "", done = done, asset = safe(asset) }
        end
        result.known = safe(name) ~= nil
        result.done = safe(completed) and true or (result.need > 0 and result.have >= result.need)
        return result
    end)
end

---------------------------------------------------------------- habilidades
local function skills()
    return cached("skills", function()
        local found = {}
        local total = safe(call(api("C_SkillInfo", "GetNumSkillLines"))) or 0
        for index = 1, total do
            local info = call(api("C_SkillInfo", "GetSkillLineInfo"), index)
            if type(info) == "table" and not safe(info.isHeader) then
                local id, rank = safe(info.skillID), safe(info.rank)
                if id and rank then
                    found[id] = math.max(found[id] or 0, rank)
                end
            end
        end
        return found
    end)
end
local function rankNow(id)
    local rank = skills()[id] or 0
    if TWIN[id] then rank = math.max(rank, skills()[TWIN[id]] or 0) end
    return rank
end
function Read.Skill(id) return remember("skill:" .. id, rankNow(id)) end
-- Las estadísticas enseñan lo que se sabe hoy, no una profesión ya olvidada.
local function maxedNow(list)
    local count = 0
    for _, id in ipairs(list) do if rankNow(id) >= 300 then count = count + 1 end end
    return count
end
local function best(list)
    local top = 0
    for _, id in ipairs(list) do top = math.max(top, Read.Skill(id)) end
    return top
end
local function atLeast(list, rank)
    local count = 0
    for _, id in ipairs(list) do
        if Read.Skill(id) >= rank then count = count + 1 end
    end
    return count
end
function Read.BestPrimary() return best(PRIMARY) end
function Read.WeaponsAt(rank) return atLeast(WEAPONS, rank) end

---------------------------------------------------------------- reputación
function Read.NoteFactions()
    local seen = LaurelsCharDB.seenFactions or {}
    LaurelsCharDB.seenFactions = seen
    local total = safe(call(api("C_Reputation", "GetNumFactions"))) or 0
    for index = 1, total do
        local info = call(api("C_Reputation", "GetFactionDataByIndex"), index)
        if type(info) == "table" then
            local id = safe(info.factionID)
            if id and id > 0 and (not safe(info.isHeader) or safe(info.isHeaderWithRep)) then seen[id] = true end
        end
    end
    return seen
end
function Read.Reaction(id)
    return cached("faction" .. id, function()
        local info = call(api("C_Reputation", "GetFactionDataByID"), id)
        return type(info) == "table" and safe(info.reaction) or 0
    end)
end
local function factionsAt(reaction, only)
    local count = 0
    for id in pairs(cached("factions", Read.NoteFactions)) do
        if (not only or only[id]) and Read.Reaction(id) >= reaction then count = count + 1 end
    end
    return count
end
function Read.Exalted() return factionsAt(EXALTED) end

---------------------------------------------------------------- monturas y mascotas
local function mounts()
    return cached("mounts", function()
        local result = { spells = {}, count = 0 }
        local mine = Read.Faction() == "Alliance" and 1 or 0
        local ids = call(api("C_MountJournal", "GetMountIDs"))
        for _, id in ipairs(type(ids) == "table" and ids or {}) do
            local name, spellID, _, _, _, _, _, factional, side, hidden, collected = call(api("C_MountJournal", "GetMountInfoByID"), id)
            local usable = not safe(hidden) and not (safe(factional) and safe(side) ~= mine)
            if name and safe(collected) and safe(spellID) and usable then
                result.spells[spellID] = true
                result.count = result.count + 1
            end
        end
        return result
    end)
end
function Read.MountCount() return remember("mounts", mounts().count) end
function Read.HasMount(spellID) return mounts().spells[spellID] == true end
function Read.Pets()
    local _, owned = call(api("C_PetJournal", "GetNumPets"))
    return safe(owned) or 0
end

---------------------------------------------------------------- objetos, hechizos, misiones y títulos
function Read.HasSpell(id)
    return safe(call(IsPlayerSpell, id)) or safe(call(IsSpellKnown, id)) or false
end
function Read.HasItem(id)
    if (kept()["item:" .. id] or 0) > 0 then return true end
    local count = safe(call(api("C_Item", "GetItemCount"), id, true)) or 0
    if count == 0 and Read.IsWorn(id) then count = 1 end
    return remember("item:" .. id, count) > 0
end
local function equipped()
    return cached("equipped", function()
        local worn = {}
        for slot = 1, 19 do
            local id = safe(call(GetInventoryItemID, "player", slot))
            if id then worn[id] = slot end
        end
        return worn
    end)
end
function Read.IsWorn(id) return equipped()[id] ~= nil end
-- Sin la memoria de la tanda: para mirar en el momento de hacer algo.
function Read.IsWornNow(id)
    for slot = 1, 19 do
        if safe(call(GetInventoryItemID, "player", slot)) == id then return true end
    end
    return false
end
function Read.WasWorn(id)
    if (kept()["worn:" .. id] or 0) > 0 then return true end
    return Read.IsWorn(id) and remember("worn:" .. id, 1) > 0
end
function Read.QuestDone(id)
    return safe(call(api("C_QuestLog", "IsQuestFlaggedCompleted"), id)) == true
end
function Read.HasTitle(id) return safe(call(IsTitleKnown, id)) == true end

-- Huecos con una calidad o mejor. La camisa y el tabardo no cuentan, y un arma de dos manos ocupa dos.
function Read.GearAt(quality)
    local count = 0
    for slot = 1, 17 do
        if slot ~= 4 then
            local grade = safe(call(GetInventoryItemQuality, "player", slot))
            if grade and grade >= quality then
                count = count + 1
                if slot == 16 and not safe(call(GetInventoryItemID, "player", 17)) then
                    local id = safe(call(GetInventoryItemID, "player", 16))
                    local _, _, _, place = call(api("C_Item", "GetItemInfoInstant"), id)
                    if safe(place) == "INVTYPE_2HWEAPON" then count = count + 1 end
                end
            end
        end
    end
    return count
end

local function noteTabard(found, id)
    if not id then return end
    local _, _, _, place = call(api("C_Item", "GetItemInfoInstant"), id)
    if safe(place) == "INVTYPE_TABARD" then found[id] = true end
end
-- Tabardos distintos que ha tenido el personaje: bolsas, lo que lleva puesto y el banco cuando está abierto.
function Read.Tabards()
    return cached("tabards", function()
        local found = LaurelsCharDB.tabards or {}
        LaurelsCharDB.tabards = found
        for id in pairs(equipped()) do noteTabard(found, id) end
        for bag = 0, 17 do
            local slots = safe(call(api("C_Container", "GetContainerNumSlots"), bag)) or 0
            for slot = 1, slots do
                noteTabard(found, safe(call(api("C_Container", "GetContainerItemID"), bag, slot)))
            end
        end
        local count = 0
        for _ in pairs(found) do count = count + 1 end
        return count
    end)
end

function Read.BankTabs()
    local kind = Enum and Enum.BankType and Enum.BankType.Character
    if not kind then return kept().bankTabs or 0 end
    local tabs = safe(call(api("C_Bank", "FetchNumPurchasedBankTabs"), kind)) or 0
    -- La primera pestaña es la de siempre: no se compra.
    return remember("bankTabs", math.max(tabs - 1, 0))
end

---------------------------------------------------------------- personajes de la cuenta
function Read.NoteCharacter()
    local name, realm = safe(call(UnitName, "player")), safe(call(GetRealmName))
    local _, class = call(UnitClass, "player")
    local guid = safe(call(UnitGUID, "player"))
    local level = Read.Level()
    if not (name or guid) or level == 0 then return end
    LaurelsDB.characters = LaurelsDB.characters or {}
    LaurelsDB.characters[guid or (name .. "-" .. (realm or ""))] = { level = level, class = safe(class), faction = Read.Faction() }
end
local function maxLevel()
    local level = safe(call(GetMaxLevelForPlayerExpansion))
    return level and level > 0 and level or 60
end
Read.MaxLevel = maxLevel
function Read.ClassesAtMax()
    local classes, count = {}, 0
    for _, who in pairs(LaurelsDB.characters or {}) do
        if who.level >= maxLevel() and who.class and not classes[who.class] then
            classes[who.class] = true
            count = count + 1
        end
    end
    return count
end
function Read.FactionAtMax(faction)
    for _, who in pairs(LaurelsDB.characters or {}) do
        if who.level >= maxLevel() and who.faction == faction then return true end
    end
    return false
end

---------------------------------------------------------------- estadísticas que el cliente deja vacías
Read.extra = {
    allianceExalted = function() return Read.Faction() == "Alliance" and factionsAt(EXALTED, ALLIANCE_FACTIONS) or 0 end,
    exalted = function() return factionsAt(EXALTED) end,
    revered = function() return factionsAt(REVERED) end,
    honored = function() return factionsAt(HONORED) end,
    primaryMaxed = function() return maxedNow(PRIMARY) end,
    secondaryMaxed = function() return maxedNow(SECONDARY) end,
    weaponsMaxed = function() return maxedNow(WEAPONS) end,
    firstAid = function() return Read.Skill(129) end,
    bankTabs = function() return Read.BankTabs() end,
    mounts = function() return Read.MountCount() end,
    pets = function() return Read.Pets() end,
    epicsEquipped = function() return Read.GearAt(4) end,
}

-- Al salir, el cliente da ceros antes de cerrar: solo se lee entre la entrada y la salida.
local entry = 0
NS.Events:On("PLAYER_ENTERING_WORLD", function()
    entry = entry + 1
    local mine = entry
    local function open()
        if mine ~= entry then return end
        Read.ready = true
        if NS.Achievements then NS.Achievements:Start() end
    end
    if NS.Compat:has("C_Timer.After") then C_Timer.After(3, open) else open() end
end)
NS.Events:On("PLAYER_LEAVING_WORLD", function()
    entry = entry + 1
    Read.ready = false
end)
