local _, NS = ...
-- Cada tipo de criterio de Data/Achievements.lua, con lo que llevas y lo que pide.
NS.Rules = {}
local Rules, Read, Count = NS.Rules, NS.Read, NS.Count

local function any(arg, test)
    if type(arg) ~= "table" then return test(arg) and 1 or 0 end
    for _, id in ipairs(arg) do if test(id) then return 1 end end
    return 0
end

local EXALTED = 8
local CHECKS = {
    level = function() return Read.Level() end,
    stat = function(id) return Read.Stat(id) end,
    gold = function(id) return math.floor(math.max(Read.Stat(id), Read.Money()) / 10000) end,
    count = function(key) return Count.Get(key) end,
    zone = function(id) return Read.Zone(id).done and 1 or 0 end,
    quest = function(arg) return any(arg, Read.QuestDone) end,
    item = function(arg) return any(arg, Read.HasItem) end,
    worn = function(arg) return any(arg, Read.WasWorn) end,
    mount = function(arg) return any(arg, Read.HasMount) end,
    spell = function(arg) return any(arg, Read.HasSpell) end,
    title = function(arg) return any(arg, Read.HasTitle) end,
    skill = function(id) return Read.Skill(id) end,
    primary = function() return Read.BestPrimary() end,
    weapons = function(rank) return Read.WeaponsAt(rank) end,
    gear = function(quality) return Read.GearAt(quality) end,
    faction = function(id) return (Read.Reaction(id) or 0) >= EXALTED and 1 or 0 end,
    exalted = function() return Read.Exalted() end,
    mounts = function() return Read.MountCount() end,
    tabards = function() return Read.Tabards() end,
    banktabs = function() return Read.BankTabs() end,
    maxclasses = function() return Read.ClassesAtMax() end,
    maxfaction = function(faction) return Read.FactionAtMax(faction) and 1 or 0 end,
    boss = function(arg)
        local seen = arg[1] ~= 0 and Count.Get("boss:" .. arg[1]) or 0
        return math.max(seen, arg[2] and arg[2] ~= 0 and Read.Stat(arg[2]) or 0)
    end,
    questcount = function(list)
        local done = 0
        for _, id in ipairs(list) do if Read.QuestDone(id) then done = done + 1 end end
        return done
    end,
    ach = function(id) return NS.Achievements.EarnedAt(id) and 1 or 0 end,
}
Rules.Checks = CHECKS

function Rules.Check(kind, arg, need)
    local check = CHECKS[kind]
    local have = check and tonumber(check(arg)) or 0
    return math.min(have, need), need, have >= need
end
